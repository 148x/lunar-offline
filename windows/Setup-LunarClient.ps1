param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[A-Za-z0-9_]{3,16}$')]
    [string]$Username,

    [Parameter(Mandatory = $true)]
    [string]$BackendIp,

    [string]$LunarRoot = (Join-Path $env:USERPROFILE ".lunarclient"),

    [string[]]$ExtraHosts = @(),

    [string]$LunarExePath,

    [switch]$Force,
    [switch]$UseJavaToolOptions,
    [switch]$SkipLauncherPatch
)

$ErrorActionPreference = "Stop"

$parsedIp = $null
if (-not [System.Net.IPAddress]::TryParse($BackendIp, [ref]$parsedIp)) {
    throw "-BackendIp must be the public IPv4 or IPv6 address of the backend host, not a hostname."
}
if ($parsedIp.AddressFamily -ne [System.Net.Sockets.AddressFamily]::InterNetwork) {
    throw "-BackendIp must be an IPv4 address because the generated hosts file only maps IPv4."
}

$running = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like "*Lunar*" })
if ($running.Count -gt 0 -and -not $Force) {
    Write-Warning "Lunar Client looks open. Close the Lunar launcher and game, then rerun this script (or use -Force)."
    exit 1
}

$Dist = Join-Path (Split-Path $PSScriptRoot -Parent) "dist"
$AgentSrc = Join-Path $Dist "lunaraccfix-agent.jar"
$TrustSrc = Join-Path $Dist "trust.p12"
foreach ($required in @($AgentSrc, $TrustSrc)) {
    if (-not (Test-Path -LiteralPath $required)) {
        throw "Missing package file: $required"
    }
}
if (-not (Test-Path -LiteralPath $LunarRoot)) {
    throw "Lunar Client data folder not found: $LunarRoot. Install/run Lunar Client once first, or pass -LunarRoot."
}

$OfflineDir = Join-Path $LunarRoot "lunar-offline"
New-Item -ItemType Directory -Force -Path $OfflineDir | Out-Null

$AgentDest = Join-Path $OfflineDir "lunaraccfix-agent.jar"
$TrustDest = Join-Path $OfflineDir "trust.p12"
$HostsPath = Join-Path $OfflineDir "hosts"
Copy-Item -LiteralPath $AgentSrc -Destination $AgentDest -Force
Copy-Item -LiteralPath $TrustSrc -Destination $TrustDest -Force

# Patch the Electron launcher so the offline account is accepted. Tested with Lunar Launcher 3.8.11-ow.
function Invoke-LunarLauncherPatch {
    param([string]$ExePath)
    if ($SkipLauncherPatch) {
        Write-Host "Launcher patch: skipped (-SkipLauncherPatch)"
        return
    }
    if (-not $ExePath) {
        $candidates = @(
            (Join-Path $env:LOCALAPPDATA "Programs\Lunar Client\Lunar Client.exe"),
            (Join-Path $env:LOCALAPPDATA "Programs\lunarclient\Lunar Client.exe"),
            (Join-Path $env:LOCALAPPDATA "Lunar Client\Lunar Client.exe"),
            (Join-Path $env:USERPROFILE ".lunarclient\Lunar Client.exe"),
            (Join-Path $env:ProgramFiles "Lunar Client\Lunar Client.exe")
        )
        foreach ($candidate in $candidates) {
            if (Test-Path -LiteralPath $candidate) { $ExePath = $candidate; break }
        }
        if (-not $ExePath) {
            foreach ($searchRoot in @((Join-Path $env:LOCALAPPDATA "Programs"), (Join-Path $env:USERPROFILE ".lunarclient"))) {
                if (Test-Path -LiteralPath $searchRoot) {
                    $found = Get-ChildItem -LiteralPath $searchRoot -Recurse -Depth 2 -Filter "Lunar Client.exe" -File -ErrorAction SilentlyContinue | Select-Object -First 1
                    if ($found) { $ExePath = $found.FullName; break }
                }
            }
        }
    }
    if (-not $ExePath -or -not (Test-Path -LiteralPath $ExePath)) {
        Write-Warning "Lunar Client.exe not found. Offline account validation bypass was not applied. Rerun with -LunarExePath 'C:\path\to\Lunar Client.exe'."
        return
    }
    $exeFull = (Resolve-Path -LiteralPath $ExePath).Path
    $asarPath = Join-Path (Split-Path $exeFull -Parent) "resources\app.asar"
    if (-not (Test-Path -LiteralPath $asarPath)) {
        Write-Warning "app.asar not found next to $exeFull; launcher not patched."
        return
    }
    if (-not ("LunarOfflineLauncherPatcher" -as [type])) {
        Add-Type -TypeDefinition @'
using System;
using System.IO;
using System.Text;

public static class LunarOfflineLauncherPatcher {
    const string Sentinel = "dL7pKGdnNz796PbbjQWNKmHXBZaB9tsX";

    static int Find(byte[] data, byte[] needle, int start) {
        for (int i = start; i <= data.Length - needle.Length; i++) {
            bool ok = true;
            for (int j = 0; j < needle.Length; j++) {
                if (data[i + j] != needle[j]) { ok = false; break; }
            }
            if (ok) return i;
        }
        return -1;
    }

    static byte[] ReplaceFirst(byte[] data, byte[] find, byte[] repl) {
        int idx = Find(data, find, 0);
        if (idx < 0) return null;
        byte[] result = new byte[data.Length - find.Length + repl.Length];
        Array.Copy(data, 0, result, 0, idx);
        Array.Copy(repl, 0, result, idx, repl.Length);
        Array.Copy(data, idx + find.Length, result, idx + repl.Length, data.Length - idx - find.Length);
        return result;
    }

    public static string PatchFuse(string exePath) {
        byte[] data = File.ReadAllBytes(exePath);
        byte[] sentinel = Encoding.ASCII.GetBytes(Sentinel);
        int idx = Find(data, sentinel, 0);
        if (idx < 0) return "fuse-sentinel-not-found";
        int version = data[idx + sentinel.Length];
        int count = data[idx + sentinel.Length + 1];
        int states = idx + sentinel.Length + 2;
        if (version != 1 || count < 5) return "fuse-unexpected-layout";
        if (data[states + 4] == (byte)'0') return "fuse-already-patched";
        if (data[states + 4] != (byte)'1') return "fuse-unknown-state";
        string backup = exePath + ".backup";
        if (!File.Exists(backup)) File.Copy(exePath, backup, true);
        data[states + 4] = (byte)'0';
        File.WriteAllBytes(exePath, data);
        return "fuse-patched";
    }

    public static string PatchAsarAt(string asarPath, long offset, int size,
                                     string orig1b64, string rep1b64,
                                     string orig2b64, string rep2b64) {
        byte[] data = File.ReadAllBytes(asarPath);
        if (offset < 0 || size <= 0 || offset + size > data.Length) return "asar-bad-offset";
        byte[] segment = new byte[size];
        Array.Copy(data, offset, segment, 0, size);
        byte[] orig1 = Convert.FromBase64String(orig1b64);
        byte[] rep1 = Convert.FromBase64String(rep1b64);
        byte[] orig2 = Convert.FromBase64String(orig2b64);
        byte[] rep2 = Convert.FromBase64String(rep2b64);
        if (Find(segment, rep1, 0) >= 0 && Find(segment, rep2, 0) >= 0) return "asar-already-patched";
        byte[] temp = ReplaceFirst(segment, orig1, rep1);
        if (temp == null) return "original-pattern-1-not-found";
        byte[] patched = ReplaceFirst(temp, orig2, rep2);
        if (patched == null) return "original-pattern-2-not-found";
        if (patched.Length > size) return "patched-too-large";
        byte[] outp = new byte[size];
        Array.Copy(patched, outp, patched.Length);
        for (int i = patched.Length; i < size; i++) outp[i] = (byte)' ';
        string backup = asarPath + ".backup";
        if (!File.Exists(backup)) File.Copy(asarPath, backup, true);
        Array.Copy(outp, 0, data, offset, size);
        File.WriteAllBytes(asarPath, data);
        return "asar-patched";
    }
}
'@
    }

    $fuseResult = [LunarOfflineLauncherPatcher]::PatchFuse($exeFull)
    Write-Host "Launcher fuse: $fuseResult"

    $br = $null
    $fs = [System.IO.File]::OpenRead($asarPath)
    try {
        $br = New-Object System.IO.BinaryReader($fs)
        $null = $br.ReadUInt32()
        $headerSize = $br.ReadUInt32()
        $null = $br.ReadUInt32()
        $jsonLen = $br.ReadUInt32()
        $jsonBytes = $br.ReadBytes([int]$jsonLen)
    } finally {
        if ($br) { $br.Dispose() }
        $fs.Dispose()
    }
    $header = [System.Text.Encoding]::UTF8.GetString($jsonBytes) | ConvertFrom-Json
    $entry = $header.'dist-electron'.files.electron.files.'main.js'
    if (-not $entry) {
        Write-Warning "main.js not found in app.asar; launcher not patched."
        return
    }
    $offset = [int64](8 + [int64]$headerSize) + [int64]$entry.offset
    $size = [int]$entry.size
    $asarResult = [LunarOfflineLauncherPatcher]::PatchAsarAt(
        $asarPath, $offset, $size,
        'aW52YWxpZDohZS5yZWZyZXNoVG9rZW4=',
        'aW52YWxpZDohMQ==',
        'ZSx0O2lmKFthLFtlLHRdXT1hd2FpdCB0aGlzLmV4ZWN1dGVXaXRoQWNjZXNzVG9rZW4oYSxhc3luYyBlPT57bGV0IHQ9JE50KGUuYWNjZXNzVG9rZW4pO3JldHVyblthd2FpdCBaTnQoZS5hY2Nlc3NUb2tlbiksdF19KSwhZSl0aHJvdyBuZXcgQlYoe2NvZGU6elYuTk9fT1dORVJTSElQLG1lc3NhZ2U6YFRoaXMgTWljcm9zb2Z0IGFjY291bnQgaGFzIG5vdCBwdXJjaGFzZWQgTWluZWNyYWZ0OiBKYXZhIEVkaXRpb24uYH0pOyRWLmluZm8oYEFjY291bnQgJHthLm1pbmVjcmFmdFByb2ZpbGUubmFtZX0gc3VjY2Vzc2Z1bGx5IHZhbGlkYXRlZCB0byBvd24gTWluZWNyYWZ0LCBwcm9jZWVkaW5nIHdpdGggcHJvZmlsZSByZXRyaWV2YWwuLi5gKTtsZXR7dXNlcm5hbWU6bix1dWlkOnIsbmFtZUNoYW5nZURhdGE6aSxhdHRyaWJ1dGVzOm99PWF3YWl0IGVQdCh7cmVxdWVzdDphd2FpdCB0LGFjY2Vzc1Rva2VuOmEuYWNjZXNzVG9rZW4scmVtb3RlSWQ6YS5yZW1vdGVJZCxmbG93OmhVKGEpLmZsb3d9KTtpZigkVi5pbmZvKGBTdWNjZXNzZnVsbHkgcmV0cmlldmVkIE1pbmVjcmFmdCBwcm9maWxlIGZvciBhY2NvdW50ICR7YS5taW5lY3JhZnRQcm9maWxlLm5hbWV9LCBjaGVja2luZyBtdWx0aXBsYXllciBwcml2aWxlZ2VzLi4uYCksbz8ucHJpdmlsZWdlcy5tdWx0aXBsYXllclNlcnZlcj09PSExKXRocm93IG5ldyBCVih7Y29kZTp6Vi5OT19NVUxUSVBMQVlFUl9BQ0NFU1MsbWVzc2FnZTpgQWNjb3VudCBkb2VzIG5vdCBoYXZlIG11bHRpcGxheWVyIGFjY2VzcywgY2Fubm90IGF1dGhlbnRpY2F0ZS5gfSk7aWYoJFYuaW5mbyhgU3VjY2Vzc2Z1bGx5IHZhbGlkYXRlZCBhY2NvdW50ICR7YS5taW5lY3JhZnRQcm9maWxlLm5hbWV9IG93bnMgTWluZWNyYWZ0LCBjaGVja2luZyBiYW5uZWQgc3RhdHVzLi4uYCksbz8uYmFubmVkU2NvcGVzLnNvbWUoZT0+ZS5leHBpcmVzPT09bnVsbHx8KDAsa0IuZGVmYXVsdCkoZS5leHBpcmVzKS5pc0FmdGVyKCgwLGtCLmRlZmF1bHQpKCkpKSl0aHJvdyBuZXcgQlYoe2NvZGU6elYuQkFOTkVELG1lc3NhZ2U6YFRoaXMgYWNjb3VudCBoYXMgYmVlbiBiYW5uZWQgZnJvbSBhY2Nlc3NpbmcgTWluZWNyYWZ0IHNlcnZpY2VzLmB9KTskVi5pbmZvKGBBY2NvdW50ICR7YS5taW5lY3JhZnRQcm9maWxlLm5hbWV9IGhhcyBtdWx0aXBsYXllciBhY2Nlc3MgYW5kIGlzIG5vdCBiYW5uZWQsIHByb2NlZWRpbmcgd2l0aCBsb2dpbi4uLmApLG4hPT1hLm1pbmVjcmFmdFByb2ZpbGUubmFtZSYmKCRWLmluZm8oYFVzZXJuYW1lIGhhcyBjaGFuZ2VkIGZyb20gJHthLm1pbmVjcmFmdFByb2ZpbGUubmFtZX0gdG8gJHtufSwgdXBkYXRpbmcgYWNjb3VudHMgZmlsZS4uLmApLGF3YWl0IG5IKGFzeW5jKCk9PntsZXQgZT1hd2FpdCBySCgpLHQ9ZS5hY2NvdW50c1thLmxvY2FsSWRdO2lmKCF0KXRocm93IG5ldyBCVih7Y29kZTp6Vi5BQ0NPVU5UX0VESVRfUkFDRV9DT05ESVRJT04sbWVzc2FnZTpgQWNjb3VudCAke2EubWluZWNyYWZ0UHJvZmlsZS5uYW1lfSBub3QgZm91bmQgaW4gYWNjb3VudHMgZmlsZSwgY2Fubm90IHVwZGF0ZSB1c2VybmFtZS5gfSk7dC5taW5lY3JhZnRQcm9maWxlLm5hbWU9bixhd2FpdCBpSChlKX0pKSxPbyh7dXVpZDokRShyKSx1c2VybmFtZTpuLGluc3RhbGxhdGlvbklkOkdULG92ZXJ3b2xmTXVpZDpYVH0pLERvKGBhY2NvdW50Lmd1ZXN0YCwhMSksJC5nZXRNb2R1bGUoYGFzc2V0c2VydmVyYCk/LmNyZWF0ZUNsaWVudCh7dXNlcm5hbWU6bixwbGF5ZXJJZDpyLG5hbWVDaGFuZ2VEYXRhOmksYXR0cmlidXRlczpvfSksWi5zdG9yZS5kaXNwYXRjaChIRih7dXVpZDpyRChhLm1pbmVjcmFmdFByb2ZpbGUuaWQpLGxvYWRpbmc6ITF9KSl9Y2F0Y2goZSl7dGhyb3cgVlYoZSkmJlt6Vi5JTlZBTElEX1NFU1NJT04selYuTk9fT1dORVJTSElQLHpWLk5PX01VTFRJUExBWUVSX0FDQ0VTUyx6Vi5CQU5ORUQselYuQUNDT1VOVF9FRElUX1JBQ0VfQ09ORElUSU9OXS5pbmNsdWRlcyhlLmNvZGUpJiZhd2FpdCB0aGlzLmludmFsaWRhdGVBY2NvdW50KGEpLFouc3RvcmUuZGlzcGF0Y2goSEYoe3V1aWQ6ckQoYS5taW5lY3JhZnRQcm9maWxlLmlkKSxsb2FkaW5nOiExfSkpLHV6dChlLGhVKGEpLmZsb3cpLA==',
        'bj1hLm1pbmVjcmFmdFByb2ZpbGUubmFtZSxyPWEubWluZWNyYWZ0UHJvZmlsZS5pZCxpPXZvaWQgMCxvPXtwcml2aWxlZ2VzOnttdWx0aXBsYXllclNlcnZlcjohMH0sYmFubmVkU2NvcGVzOltdfTskVi5pbmZvKGBBY2NvdW50ICR7YS5taW5lY3JhZnRQcm9maWxlLm5hbWV9IGhhcyBtdWx0aXBsYXllciBhY2Nlc3MgYW5kIGlzIG5vdCBiYW5uZWQsIHByb2NlZWRpbmcgd2l0aCBsb2dpbi4uLmApLE9vKHt1dWlkOiRFKHIpLHVzZXJuYW1lOm4saW5zdGFsbGF0aW9uSWQ6R1Qsb3ZlcndvbGZNdWlkOlhUfSksRG8oYGFjY291bnQuZ3Vlc3RgLCExKSxaLnN0b3JlLmRpc3BhdGNoKEhGKHt1dWlkOnJEKGEubWluZWNyYWZ0UHJvZmlsZS5pZCksbG9hZGluZzohMX0pKX1jYXRjaChlKXtaLnN0b3JlLmRpc3BhdGNoKEhGKHt1dWlkOnJEKGEubWluZWNyYWZ0UHJvZmlsZS5pZCksbG9hZGluZzohMX0pKSx1enQoZSxoVShhKS5mbG93KTt0aHJvdyA='
    )
    Write-Host "Launcher asar: $asarResult"
    if ($asarResult -like '*not-found*') {
        Write-Warning "Unsupported Lunar Launcher main.js. This patch is tested with 3.8.11-ow."
    } elseif ($asarResult -in @('asar-patched','asar-already-patched') -and $fuseResult -match 'fuse-(patched|already-patched)') {
        Write-Host "Lunar launcher ready for offline accounts: $exeFull"
    }
}

Invoke-LunarLauncherPatch -ExePath $LunarExePath

# Offline UUID matches Java UUID.nameUUIDFromBytes("OfflinePlayer:" + username).
function Get-OfflineUuid([string]$Name) {
    $md5 = [System.Security.Cryptography.MD5]::Create()
    try {
        $hash = $md5.ComputeHash([System.Text.Encoding]::UTF8.GetBytes("OfflinePlayer:$Name"))
    } finally {
        $md5.Dispose()
    }
    $hash[6] = [byte](($hash[6] -band 0x0f) -bor 0x30)
    $hash[8] = [byte](($hash[8] -band 0x3f) -bor 0x80)
    $hex = -join ($hash | ForEach-Object { $_.ToString("x2") })
    $dashed = "{0}-{1}-{2}-{3}-{4}" -f $hex.Substring(0, 8), $hex.Substring(8, 4), $hex.Substring(12, 4), $hex.Substring(16, 4), $hex.Substring(20, 12)
    return @{ Dashed = $dashed; Compact = $hex }
}

$uuid = Get-OfflineUuid -Name $Username

# hosts file used only by the game JVM via -Djdk.net.hosts.file.
$servedHosts = @(
    "authenticator.lunarclientprod.com",
    "websocket.lunarclientprod.com",
    "api.lunarclientprod.com",
    "sessionserver.mojang.com"
)
$passthroughHosts = @(
    "textures.lunarclientcdn.com",
    "maven-cache.lunarclientprod.com",
    "cdn.modrinth.com",
    "launcher.mojang.com",
    "launchermeta.mojang.com",
    "piston-data.mojang.com",
    "piston-meta.mojang.com",
    "libraries.minecraft.net",
    "resources.download.minecraft.net",
    "repo1.maven.org",
    "maven.fabricmc.net",
    "maven.minecraftforge.net",
    "files.minecraftforge.net",
    "discovery.minecraftservices.com",
    "api.mojang.com",
    "authserver.mojang.com",
    "textures.minecraft.net",
    "www.minecraftskins.com",
    "littleskin.cn"
)

$lines = New-Object System.Collections.Generic.List[string]
$lines.Add("127.0.0.1 localhost")
try {
    $localIp = [System.Net.Dns]::GetHostAddresses($env:COMPUTERNAME) |
        Where-Object { $_.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetwork } |
        Select-Object -First 1
    if ($localIp) {
        $lines.Add("$($localIp.IPAddressToString) $env:COMPUTERNAME")
    }
} catch {
}
foreach ($hostName in $servedHosts) {
    $lines.Add("$BackendIp $hostName")
}
$serverHosts = @(
    "play.mineberry.org",
    "mc.mineberry.org",
    "go.mineberry.org",
    "mcsl.mineberry.net",
    "play.mineberry.net",
    "mc.mineberry.net",
    "mineberry.org",
    "www.mineberry.org"
)
foreach ($extra in $ExtraHosts) {
    if ($extra -and $extra.Trim().Length -gt 0) {
        $serverHosts += $extra.Trim()
    }
}
$serverHosts = @($serverHosts | Select-Object -Unique)
foreach ($hostName in $serverHosts) {
    try {
        $ip = [System.Net.Dns]::GetHostAddresses($hostName) |
            Where-Object { $_.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetwork } |
            Select-Object -First 1
        if ($ip) {
            $lines.Add("$($ip.IPAddressToString) $hostName")
            Write-Host "Server host: $hostName -> $($ip.IPAddressToString)"
        } else {
            Write-Warning "Could not resolve server host $hostName; left out of hosts file"
        }
    } catch {
        Write-Warning "Could not resolve server host $hostName; left out of hosts file"
    }
}
foreach ($hostName in $passthroughHosts) {
    try {
        $ip = [System.Net.Dns]::GetHostAddresses($hostName) |
            Where-Object { $_.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetwork } |
            Select-Object -First 1
        if ($ip) {
            $lines.Add("$($ip.IPAddressToString) $hostName")
        } else {
            Write-Warning "Could not resolve $hostName; left out of hosts file"
        }
    } catch {
        Write-Warning "Could not resolve $hostName; left out of hosts file"
    }
}
[System.IO.File]::WriteAllText($HostsPath, (($lines -join "`r`n") + "`r`n"), [System.Text.Encoding]::ASCII)

# Dummy account valid for 13 days. The agent supplies the real offline identity to the game.
function ConvertTo-Base64Url([string]$Value) {
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($Value)
    return [Convert]::ToBase64String($bytes).TrimEnd([char]'=').Replace('+', '-').Replace('/', '_')
}

$now = [DateTimeOffset]::UtcNow
$iat = $now.ToUnixTimeSeconds()
$expUnix = $iat + 1123200
$expIso = [DateTimeOffset]::FromUnixTimeSeconds($expUnix).UtcDateTime.ToString("yyyy-MM-ddTHH:mm:ss.000Z")
$header = ConvertTo-Base64Url '{"alg":"none","typ":"JWT"}'
$payload = ConvertTo-Base64Url ('{"iat":' + $iat + ',"exp":' + $expUnix + ',"xuid":"0000000000000000"}')
$token = "$header.$payload.x"

$account = [ordered]@{
    accessToken             = $token
    accessTokenExpiresAt    = $expIso
    eligibleForMigration    = $false
    hasMultipleProfiles     = $false
    legacy                  = $true
    persistent              = $true
    localId                 = $uuid.Compact
    refreshToken            = "lunar-offline"
    remoteId                = $uuid.Compact
    minecraftProfile        = [ordered]@{
        id   = $uuid.Compact
        name = $Username
    }
    type                    = "Xbox"
    username                = $Username
}
$accounts = @{}
$accounts[$uuid.Compact] = $account
$accountDoc = [ordered]@{
    activeAccountLocalId = $uuid.Compact
    accounts             = $accounts
}

$settingsDir = Join-Path $LunarRoot "settings\game"
New-Item -ItemType Directory -Force -Path $settingsDir | Out-Null
$accountsPath = Join-Path $settingsDir "accounts.json"
if (Test-Path -LiteralPath $accountsPath) {
    Copy-Item -LiteralPath $accountsPath -Destination ($accountsPath + ".bak-offline") -Force
}
$json = ConvertTo-Json -InputObject $accountDoc -Depth 10
[System.IO.File]::WriteAllText($accountsPath, $json, (New-Object System.Text.UTF8Encoding($false)))

# Disable Prometheus mod jars: they replace the client websocket RPC stubs and block server pushes.
$disabledCount = 0
$profilesDir = Join-Path $LunarRoot "profiles"
if (Test-Path -LiteralPath $profilesDir) {
    $jars = @(Get-ChildItem -LiteralPath $profilesDir -Recurse -File -Filter "prometheus-*.jar" -ErrorAction SilentlyContinue)
    foreach ($jar in $jars) {
        $disabledPath = $jar.FullName + ".disabled"
        if (Test-Path -LiteralPath $disabledPath) {
            Remove-Item -LiteralPath $jar.FullName -Force
        } else {
            Move-Item -LiteralPath $jar.FullName -Destination $disabledPath -Force
        }
        $disabledCount++
        Write-Host "Disabled Prometheus mod: $($jar.FullName)"
    }
}

function Quote-PathArg([string]$Value) {
    if ($Value -match '\s') {
        return '"' + $Value + '"'
    }
    return $Value
}

$jvmArgs = "-javaagent:" + (Quote-PathArg $AgentDest) +
    " -Dlunar.offline.username=" + $Username +
    " -Djdk.net.hosts.file=" + (Quote-PathArg $HostsPath) +
    " -Djavax.net.ssl.trustStore=" + (Quote-PathArg $TrustDest) +
    " -Djavax.net.ssl.trustStorePassword=changeit" +
    " -Djavax.net.ssl.trustStoreType=PKCS12"

$pySource = @'
import sqlite3
import sys

db_path, jvm_args = sys.argv[1], sys.argv[2]
con = sqlite3.connect(db_path, timeout=10)
cur = con.cursor()
rows = cur.execute(
    "SELECT id, pre_launch_command, environment_variables FROM profiles "
    "WHERE major_game_version IN ('1.8','26') OR game_version LIKE '1.8%' OR game_version LIKE '26.%'"
).fetchall()
if not rows:
    con.close()
    print("no 1.8 profiles")
    sys.exit(3)
for row_id, pre_launch, env_vars in rows:
    if pre_launch and ("lunar-fake" in pre_launch or pre_launch.strip().lower().endswith(".sh")):
        pre_launch = None
    if env_vars and ("LD_PRELOAD" in env_vars or "lunar-fake" in env_vars):
        env_vars = None
    cur.execute(
        "UPDATE profiles SET jvm_arguments=?, pre_launch_command=?, environment_variables=? WHERE id=?",
        (jvm_args, pre_launch, env_vars, row_id),
    )
con.commit()
con.close()
print("updated %d profile(s)" % len(rows))
'@

$profileUpdated = $false
$profilesDb = Join-Path $LunarRoot "db\profiles.db"
if (Test-Path -LiteralPath $profilesDb) {
    $pyScript = Join-Path $OfflineDir "update-profile.py"
    [System.IO.File]::WriteAllText($pyScript, $pySource, (New-Object System.Text.UTF8Encoding($false)))
    Copy-Item -LiteralPath $profilesDb -Destination ($profilesDb + ".bak-offline") -Force
    $candidates = @(
        @{ Name = "py"; Prefix = @("-3") },
        @{ Name = "python"; Prefix = @() },
        @{ Name = "python3"; Prefix = @() }
    )
    foreach ($candidate in $candidates) {
        $cmd = Get-Command $candidate.Name -ErrorAction SilentlyContinue
        if (-not $cmd) { continue }
        try {
            $testArgs = @()
            $testArgs += $candidate.Prefix
            $testArgs += "--version"
            & $cmd.Source @testArgs *> $null
            if ($LASTEXITCODE -ne 0) { continue }
            $runArgs = @()
            $runArgs += $candidate.Prefix
            $runArgs += @($pyScript, $profilesDb, $jvmArgs)
            $out = & $cmd.Source @runArgs 2>&1
            if ($LASTEXITCODE -eq 0) {
                $profileUpdated = $true
                Write-Host "Updated 1.8/26.x profile JVM arguments: $out"
                break
            }
            Write-Warning "Profile update via $($candidate.Name) failed: $out"
        } catch {
            Write-Warning "Profile update via $($candidate.Name) failed: $($_.Exception.Message)"
        }
    }
    if (-not $profileUpdated) {
        $sqliteExe = Join-Path $Dist "tools\sqlite3.exe"
        if (Test-Path -LiteralPath $sqliteExe) {
            $jvmSql = $jvmArgs.Replace("'", "''")
            $sql = "UPDATE profiles SET jvm_arguments = '$jvmSql', " +
                "pre_launch_command = CASE WHEN pre_launch_command LIKE '%lunar-fake%' OR lower(pre_launch_command) LIKE '%.sh' THEN NULL ELSE pre_launch_command END, " +
                "environment_variables = CASE WHEN environment_variables LIKE '%LD_PRELOAD%' OR environment_variables LIKE '%lunar-fake%' THEN NULL ELSE environment_variables END " +
                "WHERE major_game_version IN ('1.8','26') OR game_version LIKE '1.8%' OR game_version LIKE '26.%';"
            $sqliteOut = $sql | & $sqliteExe $profilesDb 2>&1
            if ($LASTEXITCODE -eq 0) {
                $countText = (& $sqliteExe $profilesDb "SELECT count(*) FROM profiles WHERE major_game_version IN ('1.8','26') OR game_version LIKE '1.8%' OR game_version LIKE '26.%';" 2>&1 | Out-String).Trim()
                if ($LASTEXITCODE -eq 0 -and $countText -match '^[0-9]+$' -and [int]$countText -gt 0) {
                    $profileUpdated = $true
                    Write-Host "Updated 1.8/26.x profile JVM arguments with bundled sqlite3.exe ($countText profile(s))"
                } else {
                    Write-Warning "sqlite3.exe could not find a 1.8 profile to update: $countText"
                }
            } else {
                Write-Warning "sqlite3.exe profile update failed: $sqliteOut"
            }
        }
    }
} else {
    Write-Warning "profiles.db not found at $profilesDb"
}

if (-not $profileUpdated) {
    Write-Warning "Could not update profiles.db automatically (Python 3 missing, DB locked, or no 1.8/26.x profile)."
    Write-Host ""
    Write-Host "In Lunar Client Launcher, edit the 1.8.9 / 26.x profile and paste this into JVM Arguments:"
    Write-Host $jvmArgs
    Write-Host ""
    if ($UseJavaToolOptions) {
        [Environment]::SetEnvironmentVariable("JAVA_TOOL_OPTIONS", $jvmArgs, "User")
        Write-Host "Set user environment variable JAVA_TOOL_OPTIONS for Java processes."
        Write-Warning "JAVA_TOOL_OPTIONS affects every Java program run by this Windows user. Remove it later with: [Environment]::SetEnvironmentVariable('JAVA_TOOL_OPTIONS', `$null, 'User')"
    } else {
        Write-Host "Fallback without Python: rerun with -UseJavaToolOptions to set the user JAVA_TOOL_OPTIONS variable."
    }
}

Write-Host ""
Write-Host "Lunar offline Windows setup complete."
Write-Host "  Username : $Username"
Write-Host "  UUID     : $($uuid.Dashed)"
Write-Host "  Backend  : ${BackendIp}:443"
Write-Host "  Hosts    : $HostsPath"
Write-Host "  Trust    : $TrustDest"
Write-Host "  Agent    : $AgentDest"
Write-Host "  Prometheus jars disabled: $disabledCount"
Write-Host ""
Write-Host "Start Lunar Client, select the Minecraft 1.8.9 profile, and join a server."
Write-Host "Make sure TCP 443 is open on ${BackendIp} and the backend is running."
Write-Host "Rerun this script if the dummy account expires (13 days) or CDN IPs change."
