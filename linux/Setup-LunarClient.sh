#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST="$ROOT/dist"
LUNAR_ROOT="${LUNAR_ROOT:-$HOME/.lunarclient}"
APPIMAGE="${LUNAR_APPIMAGE:-}"
USERNAME=""
BACKEND_IP=""
EXTRA_HOSTS=()
FORCE=0
SKIP_LAUNCHER_PATCH=0

usage() {
    cat <<'EOF'
Usage: linux/Setup-LunarClient.sh [options]

Configures Lunar Client on Linux for an offline username and a shared
LunarFake backend. Also patches the installed Electron launcher so the
offline account is accepted.

Options:
  -u, --username NAME       Offline username (3-16 chars: A-Z a-z 0-9 _)
  -b, --backend-ip IP       Backend IPv4 address (127.0.0.1 if local)
  -e, --extra-host HOST     Extra Minecraft server hostname (repeatable)
      --lunar-root PATH     Lunar data dir (default: ~/.lunarclient)
      --appimage PATH       Lunar Client AppImage to extract/patch
      --skip-launcher-patch Do not patch/extract the launcher
  -f, --force               Continue even if Lunar Client is running
  -h, --help                Show this help

Examples:
  ./linux/Setup-LunarClient.sh --username Alice --backend-ip 203.0.113.10
  ./linux/Setup-LunarClient.sh -u Bob -b 127.0.0.1 -e play.mineberry.org
EOF
}

die() {
    echo "error: $*" >&2
    exit 1
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -u|--username)
            [[ $# -ge 2 ]] || die "$1 requires a value"
            USERNAME="$2"; shift 2 ;;
        -b|--backend-ip)
            [[ $# -ge 2 ]] || die "$1 requires a value"
            BACKEND_IP="$2"; shift 2 ;;
        -e|--extra-host)
            [[ $# -ge 2 ]] || die "$1 requires a value"
            EXTRA_HOSTS+=("$2"); shift 2 ;;
        --lunar-root)
            [[ $# -ge 2 ]] || die "$1 requires a value"
            LUNAR_ROOT="$2"; shift 2 ;;
        --appimage)
            [[ $# -ge 2 ]] || die "$1 requires a value"
            APPIMAGE="$2"; shift 2 ;;
        --skip-launcher-patch)
            SKIP_LAUNCHER_PATCH=1; shift ;;
        -f|--force)
            FORCE=1; shift ;;
        -h|--help)
            usage; exit 0 ;;
        *)
            die "unknown option: $1 (try --help)" ;;
    esac
done

if [[ -z "$USERNAME" ]]; then
    read -r -p "Choose your username (3-16 letters, numbers, underscore): " USERNAME
fi
if [[ -z "$BACKEND_IP" ]]; then
    read -r -p "Backend IPv4 address (e.g. 203.0.113.10 or 127.0.0.1): " BACKEND_IP
fi
if [[ ${#EXTRA_HOSTS[@]} -eq 0 && -t 0 ]]; then
    read -r -p "Extra server hostname (leave blank for Mineberry): " extra || true
    if [[ -n "${extra:-}" ]]; then
        EXTRA_HOSTS+=("$extra")
    fi
fi

[[ "$USERNAME" =~ ^[A-Za-z0-9_]{3,16}$ ]] || die "username must be 3-16 characters: letters, numbers, underscore only"
if [[ ! "$BACKEND_IP" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
    die "backend IP must be an IPv4 address, not a hostname"
fi
IFS=. read -r o1 o2 o3 o4 <<< "$BACKEND_IP"
for octet in "$o1" "$o2" "$o3" "$o4"; do
    ((10#$octet <= 255)) || die "invalid IPv4 address: $BACKEND_IP"
done

LUNAR_ROOT="${LUNAR_ROOT/#\~/$HOME}"
OFFLINE_DIR="$LUNAR_ROOT/lunar-offline"

[[ -d "$LUNAR_ROOT" ]] || die "Lunar Client data folder not found: $LUNAR_ROOT. Run Lunar Client once, close it, then rerun setup."
for required in "$DIST/lunaraccfix-agent.jar" "$DIST/trust.p12" "$ROOT/linux/hostfix.c" "$ROOT/tools/patch_launcher.py"; do
    [[ -f "$required" ]] || die "missing package file: $required"
done
command -v python3 >/dev/null 2>&1 || die "python3 is required (install python)"
command -v gcc >/dev/null 2>&1 || die "gcc is required to build hostfix.so (install gcc/binutils)"

if [[ $FORCE -ne 1 ]] && pgrep -f 'lunarclient-patched/app/lunarclient' >/dev/null 2>&1; then
    die "Lunar Client is running. Close the launcher and game, then rerun (or use --force)."
fi

find_appimage() {
    local candidate
    local candidates=(
        "$APPIMAGE"
        "/opt/lunarclient/lunarclient.AppImage"
        "$HOME/Applications/lunarclient.AppImage"
        "$HOME/Applications/Lunar Client.AppImage"
        "$HOME/Downloads/lunarclient.AppImage"
        "$HOME/Downloads/Lunar Client.AppImage"
    )
    if [[ -L /usr/bin/lunarclient ]]; then
        candidate="$(readlink -f /usr/bin/lunarclient || true)"
        candidates+=("$candidate")
    fi
    for candidate in "${candidates[@]}"; do
        if [[ -n "$candidate" && -f "$candidate" && -x "$candidate" && "$candidate" != *.sh ]]; then
            echo "$candidate"
            return 0
        fi
    done
    if command -v find >/dev/null 2>&1; then
        candidate="$(find "$HOME/Applications" "$HOME/Downloads" -maxdepth 1 -type f -iname '*lunar*appimage' -perm -u+x 2>/dev/null | head -n 1 || true)"
        if [[ -n "$candidate" ]]; then
            echo "$candidate"
            return 0
        fi
    fi
    return 1
}

patch_launcher() {
    if [[ $SKIP_LAUNCHER_PATCH -eq 1 ]]; then
        echo "Launcher patch: skipped (--skip-launcher-patch)"
        return
    fi

    local app_dir="$HOME/.local/share/lunarclient-patched/app"
    local asar="$app_dir/resources/app.asar"
    local launcher_bin="$app_dir/lunarclient"

    if [[ ! -f "$asar" || ! -x "$launcher_bin" ]]; then
        local appimage
        appimage="$(find_appimage || true)"
        [[ -n "$appimage" ]] || die "Lunar Client AppImage not found. Install Lunar Client or pass --appimage /path/to/lunarclient.AppImage"
        echo "Extracting Lunar Client AppImage: $appimage"
        local tmp
        tmp="$(mktemp -d)"
        (
            cd "$tmp"
            "$appimage" --appimage-extract >/dev/null
        ) || { rm -rf "$tmp"; die "AppImage extraction failed: $appimage"; }
        [[ -d "$tmp/squashfs-root" ]] || { rm -rf "$tmp"; die "AppImage did not produce squashfs-root"; }
        mkdir -p "$(dirname "$app_dir")"
        if [[ -e "$app_dir" ]]; then
            rm -rf "$app_dir"
        fi
        mv "$tmp/squashfs-root" "$app_dir"
        rm -rf "$tmp"
        chmod +x "$app_dir/AppRun" "$app_dir/lunarclient"
    else
        echo "Using existing launcher directory: $app_dir"
    fi

    python3 "$ROOT/tools/patch_launcher.py" "$app_dir"

    mkdir -p "$HOME/.local/bin" "$HOME/.local/share/applications"
    local wrapper="$HOME/.local/bin/lunarclient"
    if [[ -f "$wrapper" && ! -f "$wrapper.bak-before-lunaroffline" ]]; then
        cp -p "$wrapper" "$wrapper.bak-before-lunaroffline"
    fi
    cat >"$wrapper" <<EOF
#!/bin/bash
exec "$app_dir/AppRun" "\$@"
EOF
    chmod +x "$wrapper"

    local desktop="$HOME/.local/share/applications/lunarclient.desktop"
    if [[ -f "$desktop" && ! -f "$desktop.bak-before-lunaroffline" ]]; then
        cp -p "$desktop" "$desktop.bak-before-lunaroffline"
    fi
    cat >"$desktop" <<EOF
[Desktop Entry]
Name=Lunar Client
Exec=$wrapper %U
TryExec=$app_dir/AppRun
Terminal=false
Type=Application
Icon=$app_dir/lunarclient.png
StartupWMClass=lunarclient
Comment=Electron launcher for Lunar Client
MimeType=application/x-lcpack;application/x-dawnpack;application/x-modrinth-modpack+zip;x-scheme-handler/lunarclient;
Categories=Game;
EOF
    echo "Launcher entry: $desktop"
}

mkdir -p "$OFFLINE_DIR"
AGENT_DEST="$OFFLINE_DIR/lunaraccfix-agent.jar"
TRUST_DEST="$OFFLINE_DIR/trust.p12"
HOSTFIX_DEST="$OFFLINE_DIR/hostfix.so"
cp -f "$DIST/lunaraccfix-agent.jar" "$AGENT_DEST"
cp -f "$DIST/trust.p12" "$TRUST_DEST"

echo "Building game-only DNS override -> $BACKEND_IP"
gcc -shared -fPIC -O2 -Wall -Wextra -DBACKEND_IP="\"$BACKEND_IP\"" \
    -o "$HOSTFIX_DEST" "$ROOT/linux/hostfix.c" -ldl

patch_launcher

export LUNAR_OFFLINE_USERNAME="$USERNAME"
export LUNAR_OFFLINE_ROOT="$LUNAR_ROOT"
export LUNAR_OFFLINE_BACKEND_IP="$BACKEND_IP"
export LUNAR_OFFLINE_AGENT="$AGENT_DEST"
export LUNAR_OFFLINE_TRUST="$TRUST_DEST"
export LUNAR_OFFLINE_HOSTFIX="$HOSTFIX_DEST"
export LUNAR_OFFLINE_EXTRA_HOSTS="$(printf '%s\n' "${EXTRA_HOSTS[@]:-}")"

python3 - <<'PY'
import base64
import datetime
import hashlib
import json
import os
import shutil
import sqlite3
import time
import uuid

username = os.environ["LUNAR_OFFLINE_USERNAME"]
root = os.path.expanduser(os.environ["LUNAR_OFFLINE_ROOT"])
agent = os.environ["LUNAR_OFFLINE_AGENT"]
trust = os.environ["LUNAR_OFFLINE_TRUST"]
hostfix = os.environ["LUNAR_OFFLINE_HOSTFIX"]

# Java UUID.nameUUIDFromBytes("OfflinePlayer:" + username)
digest = bytearray(hashlib.md5(("OfflinePlayer:" + username).encode("utf-8")).digest())
digest[6] = (digest[6] & 0x0F) | 0x30
digest[8] = (digest[8] & 0x3F) | 0x80
offline_uuid = uuid.UUID(bytes=bytes(digest))
compact = offline_uuid.hex
dashed = str(offline_uuid)


def b64url(raw: bytes) -> str:
    return base64.urlsafe_b64encode(raw).rstrip(b"=").decode("ascii")


now = int(time.time())
exp = now + 1123200  # 13 days
exp_iso = datetime.datetime.fromtimestamp(exp, datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%S.000Z")
header = b64url(b'{"alg":"none","typ":"JWT"}')
payload = b64url(json.dumps({"iat": now, "exp": exp, "xuid": "0000000000000000"}, separators=(",", ":")).encode())
token = f"{header}.{payload}.x"

account = {
    "accessToken": token,
    "accessTokenExpiresAt": exp_iso,
    "eligibleForMigration": False,
    "hasMultipleProfiles": False,
    "legacy": True,
    "persistent": True,
    "localId": compact,
    "refreshToken": "lunar-offline",
    "remoteId": compact,
    "minecraftProfile": {"id": compact, "name": username},
    "type": "Xbox",
    "username": username,
}
doc = {"activeAccountLocalId": compact, "accounts": {compact: account}}

settings_dir = os.path.join(root, "settings", "game")
os.makedirs(settings_dir, exist_ok=True)
accounts_path = os.path.join(settings_dir, "accounts.json")
if os.path.exists(accounts_path):
    shutil.copy2(accounts_path, accounts_path + ".bak-offline")
with open(accounts_path, "w", encoding="utf-8", newline="\n") as f:
    json.dump(doc, f, indent=2)
    f.write("\n")
print(f"Account: {username} ({dashed})")

# Disable Prometheus jars: they replace the client websocket RPC stubs and
# block cosmetic/friend pushes from the backend.
disabled = 0
profiles_dir = os.path.join(root, "profiles")
if os.path.isdir(profiles_dir):
    for dirpath, _, filenames in os.walk(profiles_dir):
        for name in sorted(filenames):
            if not (name.startswith("prometheus-") and name.endswith(".jar")):
                continue
            jar = os.path.join(dirpath, name)
            disabled_path = jar + ".disabled"
            if os.path.exists(disabled_path):
                os.remove(jar)
            else:
                os.replace(jar, disabled_path)
            disabled += 1
            print(f"Disabled Prometheus mod: {jar}")
print(f"Prometheus jars disabled: {disabled}")

jvm_args = (
    f"-javaagent:{agent} "
    f"-Dlunar.offline.username={username} "
    f"-Djavax.net.ssl.trustStore={trust} "
    "-Djavax.net.ssl.trustStorePassword=changeit "
    "-Djavax.net.ssl.trustStoreType=PKCS12"
)
env_vars = json.dumps([{"key": "LD_PRELOAD", "value": hostfix}])

profiles_db = os.path.join(root, "db", "profiles.db")
if not os.path.exists(profiles_db):
    print("warning: profiles.db not found; launch Lunar Client once to create a profile, then rerun setup", flush=True)
else:
    backup = profiles_db + ".bak-offline"
    if not os.path.exists(backup):
        shutil.copy2(profiles_db, backup)
    con = sqlite3.connect(profiles_db, timeout=10)
    try:
        cur = con.cursor()
        rows = cur.execute(
            "SELECT id FROM profiles WHERE major_game_version IN ('1.8','26') "
            "OR game_version LIKE '1.8%' OR game_version LIKE '26.%'"
        ).fetchall()
        for (row_id,) in rows:
            cur.execute(
                "UPDATE profiles SET jvm_arguments=?, environment_variables=?, "
                "pre_launch_command=CASE WHEN pre_launch_command LIKE '%lunar-fake%' "
                "THEN NULL ELSE pre_launch_command END WHERE id=?",
                (jvm_args, env_vars, row_id),
            )
        con.commit()
        print(f"Updated profiles: {len(rows)} (1.8/26.x)")
        if not rows:
            print("warning: no 1.8 or 26.x profile found; launch Lunar Client once, create/run a profile, then rerun setup")
    finally:
        con.close()

print()
print("Lunar offline Linux setup complete.")
print(f"  Username : {username}")
print(f"  UUID     : {dashed}")
print(f"  Backend  : {os.environ['LUNAR_OFFLINE_BACKEND_IP']}:443")
print(f"  Agent    : {agent}")
print(f"  Trust    : {trust}")
print(f"  Hostfix  : {hostfix}")
print("Launch Lunar Client from the app menu or run: ~/.local/bin/lunarclient")
print("Keep the backend running and TCP 443 open before launching.")
PY

if [[ -n "${EXTRA_HOSTS[*]:-}" ]]; then
    echo "Extra server hostnames were noted for documentation only; Linux game traffic is not restricted by hosts, so normal DNS already resolves them."
fi

mkdir -p "$HOME/.local/bin"
chmod +x "$ROOT/linux/Fix-LunarOffline.sh"
ln -sfn "$ROOT/linux/Fix-LunarOffline.sh" "$HOME/.local/bin/lunar-fix"
echo "Repair helper installed: ~/.local/bin/lunar-fix"
echo "Run it before Lunar Client (starts backend, repairs launcher/config, verifies setup)."
