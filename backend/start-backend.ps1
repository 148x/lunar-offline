param(
    [int]$Port = 443,
    [string]$BindAddress = "0.0.0.0",
    [switch]$OpenFirewall
)

$ErrorActionPreference = "Stop"
$Root = Split-Path $PSScriptRoot -Parent
$Dist = Join-Path $Root "dist"
$RunDir = Join-Path $PSScriptRoot "run"
$PidFile = Join-Path $RunDir "backend.pid"
$LogFile = Join-Path $RunDir "backend.log"
$LunarJar = Join-Path $Dist "lunar.jar"
$Cert = Join-Path $Dist "certs\server.p12"

if ($env:JAVA_HOME -and (Test-Path (Join-Path $env:JAVA_HOME "bin\java.exe"))) {
    $Java = Join-Path $env:JAVA_HOME "bin\java.exe"
} else {
    $JavaCmd = Get-Command java.exe -ErrorAction SilentlyContinue
    if (-not $JavaCmd) {
        throw "java.exe not found. Install Java 17+ or set JAVA_HOME."
    }
    $Java = $JavaCmd.Source
}
foreach ($required in @($LunarJar, $Cert)) {
    if (-not (Test-Path -LiteralPath $required)) {
        throw "Missing required file: $required"
    }
}

New-Item -ItemType Directory -Force -Path $RunDir | Out-Null
if (Test-Path -LiteralPath $PidFile) {
    $oldPid = [int](Get-Content -LiteralPath $PidFile -Raw)
    $oldProc = Get-Process -Id $oldPid -ErrorAction SilentlyContinue
    if ($oldProc) {
        Write-Host "LunarFake already running (pid $oldPid)"
        exit 0
    }
    Remove-Item -LiteralPath $PidFile -Force
}

if ($OpenFirewall) {
    try {
        New-NetFirewallRule -DisplayName "Lunar Offline Backend TCP $Port" -Direction Inbound `
            -Protocol TCP -LocalPort $Port -Action Allow -ErrorAction Stop | Out-Null
        Write-Host "Windows Firewall rule added for TCP $Port"
    } catch {
        Write-Warning "Could not add firewall rule (run PowerShell as Administrator): $($_.Exception.Message)"
    }
}

$classPath = (Join-Path $PSScriptRoot "out") + ";" + $LunarJar
$record = Join-Path $RunDir "record.txt"
$argLine = '-cp "{0}" LunarFake {1} "{2}" prometheus "{3}" "{4}"' -f $classPath, $Port, $Cert, $record, $BindAddress
$proc = Start-Process -FilePath $Java -ArgumentList $argLine -WorkingDirectory $Root `
    -RedirectStandardOutput $LogFile -RedirectStandardError (Join-Path $RunDir "backend.err.log") `
    -WindowStyle Hidden -PassThru
Set-Content -LiteralPath $PidFile -Value $proc.Id -Encoding ASCII

$ready = $false
for ($i = 0; $i -lt 40; $i++) {
    Start-Sleep -Milliseconds 250
    if ($proc.HasExited) { break }
    try {
        $client = New-Object System.Net.Sockets.TcpClient
        $client.Connect("127.0.0.1", $Port)
        $client.Close()
        $ready = $true
        break
    } catch {
    }
}
if (-not $proc.HasExited -and $ready) {
    Write-Host "LunarFake listening on ${BindAddress}:$Port (pid $($proc.Id))"
    Write-Host "log: $LogFile"
    exit 0
}
if (Test-Path -LiteralPath $LogFile) { Get-Content -LiteralPath $LogFile | Write-Error }
throw "LunarFake failed to start"
