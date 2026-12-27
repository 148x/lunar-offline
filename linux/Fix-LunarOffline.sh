#!/usr/bin/env bash
# One-command repair/status/restart helper for the Lunar offline setup on Linux.
#
#   lunar-fix            start backend, repair launcher + update if needed, show status
#   lunar-fix status     diagnostics only (no changes)
#   lunar-fix play       stop Lunar, apply any update, reopen patched launcher
#   lunar-fix logs       recent backend service logs
#   lunar-fix install-service
#   lunar-fix uninstall-service
#
# No sudo is needed when net.ipv4.ip_unprivileged_port_start <= 443.
set -euo pipefail

SELF="$(readlink -f "${BASH_SOURCE[0]}")"
REPO="$(cd "$(dirname "$SELF")/.." && pwd)"
if [[ -n "${LUNAR_REPO:-}" ]]; then
    REPO="$LUNAR_REPO"
fi

LUNAR_DIR="${LUNAR_DIR:-$HOME/.lunarclient}"
PATCHED_APP="${PATCHED_APP:-$HOME/.local/share/lunarclient-patched/app}"
WRAPPER="${WRAPPER:-$HOME/.local/bin/lunarclient}"
DESKTOP="${DESKTOP:-$HOME/.local/share/applications/lunarclient.desktop}"
AUTOSTART="${AUTOSTART:-$HOME/.config/autostart/lunarclient.desktop}"
STATE_DIR="${STATE_DIR:-${XDG_STATE_HOME:-$HOME/.local/state}/lunar-offline-backend}"
SERVICE_NAME="lunar-offline-backend.service"
SERVICE_FILE="${SERVICE_FILE:-$HOME/.config/systemd/user/$SERVICE_NAME}"
BACKEND_OUT="$REPO/backend/out"
BACKEND_JAR="$REPO/dist/lunar.jar"
BACKEND_CERT="$REPO/dist/certs/server.p12"
PATCHER="$REPO/tools/patch_launcher.py"
MARKER="$PATCHED_APP/.lunar-offline-source.sha256"
PORT="${PORT:-443}"
BIND="${BIND:-0.0.0.0}"
FUSE_SENTINEL="dL7pKGdnNz796PbbjQWNKmHXBZaB9tsX"

say()  { printf '%s\n' "$*"; }
warn() { printf 'WARN: %s\n' "$*" >&2; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

find_java() {
    if [[ -n "${JAVA_BIN:-}" && -x "$JAVA_BIN" ]]; then
        printf '%s\n' "$JAVA_BIN"
    elif command -v java >/dev/null 2>&1; then
        command -v java
    elif [[ -x /usr/bin/java ]]; then
        printf '%s\n' /usr/bin/java
    elif [[ -x /usr/sbin/java ]]; then
        printf '%s\n' /usr/sbin/java
    else
        return 1
    fi
}

port_open() {
    ss -ltn 2>/dev/null | grep -qE "[:.]${PORT}[[:space:]]"
}

file_sha256() {
    sha256sum "$1" | awk '{print $1}'
}

ensure_state_record() {
    mkdir -p "$STATE_DIR"
    if [[ ! -f "$STATE_DIR/record.txt" ]]; then
        if [[ -r "$REPO/backend/run/record.txt" ]]; then
            cp "$REPO/backend/run/record.txt" "$STATE_DIR/record.txt"
        else
            : > "$STATE_DIR/record.txt"
        fi
    fi
}

backend_foreground() {
    local java_bin
    java_bin="$(find_java)" || die "java not found"
    [[ -f "$BACKEND_JAR" ]] || die "missing $BACKEND_JAR"
    [[ -f "$BACKEND_CERT" ]] || die "missing $BACKEND_CERT"
    ensure_state_record
    exec "$java_bin" -cp "$BACKEND_OUT:$BACKEND_JAR" LunarFake "$PORT" "$BACKEND_CERT" \
        prometheus "$STATE_DIR/record.txt" "$BIND"
}

install_self_link() {
    mkdir -p "$HOME/.local/bin"
    local link="$HOME/.local/bin/lunar-fix"
    if [[ "$(readlink -f "$link" 2>/dev/null || true)" != "$SELF" ]]; then
        ln -sfn "$SELF" "$link"
    fi
}

install_service() {
    install_self_link
    mkdir -p "$(dirname "$SERVICE_FILE")" "$STATE_DIR"
    local tmp
    tmp="$(mktemp)"
    cat > "$tmp" <<EOF
[Unit]
Description=Lunar Offline Fake Backend (port $PORT)
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=%h/.local/bin/lunar-fix --backend-foreground
Restart=on-failure
RestartSec=2

[Install]
WantedBy=default.target
EOF
    local changed=0
    if ! cmp -s "$tmp" "$SERVICE_FILE" 2>/dev/null; then
        mv "$tmp" "$SERVICE_FILE"
        changed=1
    else
        rm -f "$tmp"
    fi
    if command -v systemctl >/dev/null 2>&1 && systemctl --user show-environment >/dev/null 2>&1; then
        if [[ "$changed" -eq 1 ]]; then
            systemctl --user daemon-reload
        fi
        systemctl --user enable "$SERVICE_NAME" >/dev/null
    else
        rm -f "$tmp"
    fi
}

start_backend() {
    ensure_state_record
    if port_open; then
        if pgrep -f "LunarFake $PORT" >/dev/null 2>&1; then
            say "Backend already listening on $BIND:$PORT"
            return 0
        fi
        die "port $PORT is used by another process (not LunarFake)"
    fi

    local limit
    limit="$(sysctl -n net.ipv4.ip_unprivileged_port_start 2>/dev/null || echo 1024)"
    if [[ "$limit" -gt "$PORT" ]]; then
        die "port $PORT needs root. Run: echo 'net.ipv4.ip_unprivileged_port_start=$PORT' | sudo tee /etc/sysctl.d/99-lunar-fake.conf && sudo sysctl --system"
    fi
    [[ -f "$BACKEND_JAR" ]] || die "missing $BACKEND_JAR (run linux/Setup-LunarClient.sh first or check LUNAR_REPO)"
    [[ -f "$BACKEND_CERT" ]] || die "missing $BACKEND_CERT"
    [[ -d "$BACKEND_OUT" ]] || die "missing $BACKEND_OUT (build backend with backend/start-backend.sh)"

    install_service
    if command -v systemctl >/dev/null 2>&1 && systemctl --user show-environment >/dev/null 2>&1; then
        systemctl --user start "$SERVICE_NAME"
        for _ in $(seq 1 40); do
            if port_open; then
                say "Backend started 0.0.0.0:$PORT (systemd user service)"
                return 0
            fi
            if ! systemctl --user is-active --quiet "$SERVICE_NAME"; then
                journalctl --user -u "$SERVICE_NAME" -n 15 --no-pager >&2 || true
                die "backend service exited during startup"
            fi
            sleep 0.25
        done
        journalctl --user -u "$SERVICE_NAME" -n 15 --no-pager >&2 || true
        die "backend did not open port $PORT within 10s"
    fi

    local java_bin pid
    java_bin="$(find_java)" || die "java not found"
    nohup "$java_bin" -cp "$BACKEND_OUT:$BACKEND_JAR" LunarFake "$PORT" "$BACKEND_CERT" \
        prometheus "$STATE_DIR/record.txt" "$BIND" >"$STATE_DIR/backend.log" 2>&1 &
    pid=$!
    printf '%s\n' "$pid" > "$STATE_DIR/backend.pid"
    for _ in $(seq 1 40); do
        if ! kill -0 "$pid" 2>/dev/null; then
            tail -20 "$STATE_DIR/backend.log" >&2 || true
            die "backend exited during startup"
        fi
        if port_open; then
            say "Backend started 0.0.0.0:$PORT (pid $pid)"
            return 0
        fi
        sleep 0.25
    done
    die "backend did not open port $PORT within 10s"
}

launcher_ok() {
    local app="${1:-$PATCHED_APP}"
    python3 - "$app" <<'PY'
import os, sys
app = sys.argv[1]
apprun = os.path.join(app, "AppRun")
binary = os.path.join(app, "lunarclient")
asar = os.path.join(app, "resources", "app.asar")
if not (os.path.isfile(apprun) and os.access(apprun, os.X_OK)
        and os.path.isfile(binary) and os.path.isfile(asar)):
    raise SystemExit(1)
with open(asar, "rb") as f:
    data = f.read()
if b"invalid:!1" not in data or b"invalid:!e.refreshToken" in data:
    raise SystemExit(1)
sentinel = b"dL7pKGdnNz796PbbjQWNKmHXBZaB9tsX"
with open(binary, "rb") as f:
    data = f.read()
i = data.find(sentinel)
if i < 0:
    raise SystemExit(1)
if data[i + len(sentinel)] != 1 or data[i + len(sentinel) + 1] <= 4:
    raise SystemExit(1)
state = data[i + len(sentinel) + 2 + 4]
raise SystemExit(0 if state == ord("0") else 1)
PY
}

find_official_appimage() {
    local candidate best="" best_mtime=0 mtime
    local candidates=()
    if [[ -n "${LUNAR_APPIMAGE:-}" ]]; then
        candidates+=("$LUNAR_APPIMAGE")
    fi
    candidates+=(
        "/opt/lunarclient/lunarclient.AppImage"
        "$HOME/Applications/lunarclient.AppImage"
        "$HOME/Applications/Lunar Client.AppImage"
        "$HOME/Downloads/lunarclient.AppImage"
        "$HOME/Downloads/Lunar Client.AppImage"
    )
    if [[ -L /usr/bin/lunarclient ]]; then
        candidate="$(readlink -f /usr/bin/lunarclient 2>/dev/null || true)"
        [[ -n "$candidate" ]] && candidates+=("$candidate")
    fi
    for candidate in "${candidates[@]}"; do
        [[ -n "$candidate" && -f "$candidate" && -x "$candidate" && "$candidate" != *.sh ]] || continue
        mtime="$(stat -c %Y "$candidate" 2>/dev/null || echo 0)"
        if [[ "$mtime" -gt "$best_mtime" ]]; then
            best="$candidate"
            best_mtime="$mtime"
        fi
    done
    if [[ -n "$best" ]]; then
        printf '%s\n' "$best"
        return 0
    fi
    return 1
}

refresh_launcher() {
    local appimage="" appimage_sha="" current_ok=0 need_extract=0 reason=""
    local patched_running=0 marker="$MARKER"

    if pgrep -f -- "^${PATCHED_APP}/" >/dev/null 2>&1; then
        patched_running=1
    fi
    if launcher_ok; then
        current_ok=1
    fi

    # Repair an unpatched/corrupt extracted app in place only when Lunar is closed.
    if [[ "$current_ok" -eq 0 && -d "$PATCHED_APP" ]]; then
        if [[ "$patched_running" -eq 1 ]]; then
            warn "patched launcher is running and looks unpatched; close Lunar first"
        elif [[ -f "$PATCHER" ]]; then
            say "Launcher patch incomplete; trying in-place patch..."
            if python3 "$PATCHER" "$PATCHED_APP" >/dev/null 2>&1 && launcher_ok; then
                current_ok=1
                say "Launcher patched in place."
            else
                warn "in-place launcher patch failed"
            fi
        fi
    fi

    appimage="$(find_official_appimage || true)"
    if [[ -n "$appimage" ]]; then
        appimage_sha="$(file_sha256 "$appimage")"
        if [[ "$current_ok" -eq 1 ]]; then
            if [[ -f "$marker" ]]; then
                if [[ "$(cat "$marker" 2>/dev/null || true)" != "$appimage_sha" ]]; then
                    need_extract=1
                    reason="official AppImage changed (Lunar update detected)"
                fi
            else
                local asar_mtime img_mtime
                asar_mtime="$(stat -c %Y "$PATCHED_APP/resources/app.asar" 2>/dev/null || echo 0)"
                img_mtime="$(stat -c %Y "$appimage" 2>/dev/null || echo 0)"
                if [[ "$img_mtime" -gt "$asar_mtime" ]]; then
                    need_extract=1
                    reason="official AppImage is newer than patched copy"
                else
                    printf '%s\n' "$appimage_sha" > "$marker"
                    say "Recorded current Lunar AppImage as patch source."
                fi
            fi
        else
            need_extract=1
            reason="patched launcher missing or invalid"
        fi
    fi

    if [[ "$need_extract" -eq 0 && "$current_ok" -eq 0 ]]; then
        die "patched Lunar launcher missing/invalid and official AppImage not found. Run linux/Setup-LunarClient.sh"
    fi
    if [[ "$need_extract" -eq 0 ]]; then
        return 0
    fi

    if [[ "$patched_running" -eq 1 ]]; then
        warn "$reason, but Lunar is running. Close Lunar then run: lunar-fix (or: lunar-fix play)"
        return 0
    fi
    [[ -n "$appimage" ]] || die "official AppImage not found; cannot rebuild patched launcher"
    [[ -f "$PATCHER" ]] || die "missing patcher: $PATCHER"

    say "$reason; rebuilding patched launcher from: $appimage"
    local parent tmp new_app backup
    parent="$(dirname "$PATCHED_APP")"
    mkdir -p "$parent"
    tmp="$(mktemp -d "$parent/.lunarclient-new.XXXXXX")"
    if ! (cd "$tmp" && "$appimage" --appimage-extract >/dev/null 2>&1); then
        rm -rf "$tmp"
        if [[ "$current_ok" -eq 1 ]]; then
            warn "AppImage extraction failed; keeping old patched launcher"
            return 0
        fi
        die "AppImage extraction failed: $appimage"
    fi
    new_app="$tmp/squashfs-root"
    if [[ ! -d "$new_app" || ! -f "$new_app/resources/app.asar" || ! -f "$new_app/lunarclient" ]]; then
        rm -rf "$tmp"
        if [[ "$current_ok" -eq 1 ]]; then
            warn "AppImage extraction was incomplete; keeping old patched launcher"
            return 0
        fi
        die "AppImage extraction was incomplete: $appimage"
    fi
    chmod +x "$new_app/AppRun" "$new_app/lunarclient" 2>/dev/null || true

    say "Patching extracted launcher..."
    if ! python3 "$PATCHER" "$new_app" >/dev/null 2>&1 || ! launcher_ok "$new_app"; then
        rm -rf "$tmp"
        if [[ "$current_ok" -eq 1 ]]; then
            warn "new Lunar launcher could not be patched (Electron fuse or main.js changed). Keeping working old copy."
            warn "Update tools/patch_launcher.py for the new launcher version before relying on this update."
            return 0
        fi
        die "new Lunar launcher could not be patched. It may have changed fuse or main.js; update tools/patch_launcher.py"
    fi
    rm -f "$new_app/lunarclient.backup" "$new_app/resources/app.asar.backup"

    backup="${PATCHED_APP}.bak-before-update"
    rm -rf "$backup"
    if [[ -d "$PATCHED_APP" ]]; then
        mv "$PATCHED_APP" "$backup" || { rm -rf "$tmp"; die "could not move old patched launcher"; }
    fi
    if ! mv "$new_app" "$PATCHED_APP"; then
        [[ -d "$backup" ]] && mv "$backup" "$PATCHED_APP" || true
        rm -rf "$tmp"
        die "failed to install updated launcher; restored old copy"
    fi
    rm -rf "$tmp"
    printf '%s\n' "$appimage_sha" > "$MARKER"
    say "Patched launcher updated. Previous copy: $backup"
}

launcher_state() {
    if ! launcher_ok; then
        printf 'INVALID (run: lunar-fix)'
        return
    fi
    local appimage sha current
    appimage="$(find_official_appimage || true)"
    if [[ -z "$appimage" ]]; then
        printf 'patched (official AppImage not found)'
        return
    fi
    sha="$(file_sha256 "$appimage")"
    if [[ ! -f "$MARKER" ]]; then
        printf 'patched (source not checked; run: lunar-fix)'
        return
    fi
    current="$(cat "$MARKER" 2>/dev/null || true)"
    if [[ "$current" == "$sha" ]]; then
        printf 'patched (up to date)'
    else
        printf 'patched (Lunar update pending; run: lunar-fix)'
    fi
}

write_entry() {
    local target="$1" hidden="$2" icon="$3"
    local content
    if [[ "$hidden" == "1" ]]; then
        content="[Desktop Entry]
Name=Lunar Client
Exec=$WRAPPER --hidden
TryExec=$PATCHED_APP/AppRun
Terminal=false
Type=Application
Icon=$icon
StartupWMClass=lunarclient
X-AppImage-Version=3.8.11-ow
Comment=Electron launcher for Lunar Client
MimeType=application/x-lcpack;application/x-dawnpack;application/x-modrinth-modpack+zip;x-scheme-handler/lunarclient;
Categories=Game;"
    else
        content="[Desktop Entry]
Name=Lunar Client
Exec=$WRAPPER %U
TryExec=$PATCHED_APP/AppRun
Terminal=false
Type=Application
Icon=$icon
StartupWMClass=lunarclient
X-AppImage-Version=3.8.11-ow
Comment=Electron launcher for Lunar Client
MimeType=application/x-lcpack;application/x-dawnpack;application/x-modrinth-modpack+zip;x-scheme-handler/lunarclient;
Categories=Game;"
    fi

    mkdir -p "$(dirname "$target")"
    if [[ -f "$target" ]] && [[ "$(cat "$target")" == "$content" ]]; then
        return 0
    fi
    if [[ -f "$target" && ! -f "$target.bak-before-lunar-fix" ]]; then
        cp -p "$target" "$target.bak-before-lunar-fix"
    fi
    printf '%s\n' "$content" > "$target"
    chmod 644 "$target"
}

fix_launcher() {
    refresh_launcher
    [[ -x "$PATCHED_APP/AppRun" ]] || die "patched launcher missing at $PATCHED_APP. Run linux/Setup-LunarClient.sh first."
    local desired_wrapper="#!/bin/bash
exec \"\$HOME/.local/share/lunarclient-patched/app/AppRun\" \"\$@\""
    mkdir -p "$(dirname "$WRAPPER")"
    if [[ ! -f "$WRAPPER" ]] || [[ "$(cat "$WRAPPER")" != "$desired_wrapper" ]]; then
        printf '%s\n' "$desired_wrapper" > "$WRAPPER"
        chmod +x "$WRAPPER"
        say "Created launcher wrapper: $WRAPPER"
    fi
    local icon=""
    icon="$(grep -m1 '^Icon=' "$DESKTOP" 2>/dev/null | cut -d= -f2- || true)"
    if [[ -z "$icon" || ! -e "$icon" ]]; then
        icon="$PATCHED_APP/.DirIcon"
    fi
    write_entry "$DESKTOP" 0 "$icon"
    write_entry "$AUTOSTART" 1 "$icon"
    command -v update-desktop-database >/dev/null 2>&1 && \
        update-desktop-database "$HOME/.local/share/applications" >/dev/null 2>&1 || true
}

lunar_processes() {
    {
        pgrep -f -- "^${LUNAR_DIR}/jre/.*/bin/java" 2>/dev/null || true
        pgrep -f -- "^/opt/lunarclient/lunarclient\.AppImage" 2>/dev/null || true
        pgrep -f -- "^/tmp/\.mount_lunar[^ ]*/" 2>/dev/null || true
        pgrep -f -- "^${PATCHED_APP}/" 2>/dev/null || true
    } | sort -u
}

stop_lunar() {
    local pids
    mapfile -t pids < <(lunar_processes)
    if [[ "${#pids[@]}" -eq 0 ]]; then
        return 0
    fi
    say "Stopping Lunar (${#pids[@]} processes)..."
    kill "${pids[@]}" 2>/dev/null || true
    for _ in $(seq 1 16); do
        mapfile -t pids < <(lunar_processes)
        [[ "${#pids[@]}" -eq 0 ]] && break
        sleep 0.25
    done
    if [[ "${#pids[@]}" -gt 0 ]]; then
        kill -9 "${pids[@]}" 2>/dev/null || true
        sleep 0.5
    fi
    if [[ -f "$LUNAR_DIR/running-instances.json" ]]; then
        printf '[]\n' > "$LUNAR_DIR/running-instances.json"
    fi
}

launch_lunar() {
    nohup "$WRAPPER" >/dev/null 2>&1 &
    sleep 2
    if pgrep -f -- "^${PATCHED_APP}/lunarclient" >/dev/null 2>&1; then
        say "Patched Lunar launcher started. Click Play for 1.8.9."
    else
        warn "patched launcher did not stay running; try: $WRAPPER"
    fi
}

check_game_config() {
    python3 - "$LUNAR_DIR" <<'PY'
import json, os, re, sqlite3, sys
root = sys.argv[1]
issues = []
versions = []
db = os.path.join(root, "db", "profiles.db")
if not os.path.isfile(db):
    issues.append("profiles.db missing")
else:
    try:
        con = sqlite3.connect("file:" + db + "?mode=ro", uri=True)
        rows = con.execute(
            "SELECT game_version, major_game_version, jvm_arguments, environment_variables, pre_launch_command "
            "FROM profiles WHERE major_game_version IN ('1.8','26') "
            "OR game_version LIKE '1.8%' OR game_version LIKE '26.%'"
        ).fetchall()
        con.close()
        if not rows:
            issues.append("no 1.8/26 profile")
        for game_version, major, jvm, env, pre in rows:
            versions.append(str(game_version))
            jvm = jvm or ""
            if not re.search(r"-Dlunar\.offline\.username=\S+", jvm):
                issues.append(f"{game_version}: offline username missing")
            m = re.search(r"-javaagent:(\S+)", jvm)
            if not m or not os.path.isfile(m.group(1)):
                issues.append(f"{game_version}: agent jar missing")
            m = re.search(r"-Djavax\.net\.ssl\.trustStore=(\S+)", jvm)
            if not m or not os.path.isfile(m.group(1)):
                issues.append(f"{game_version}: truststore missing")
            preload_ok = False
            try:
                for item in json.loads(env or "[]"):
                    if item.get("key") == "LD_PRELOAD" and os.path.isfile(item.get("value", "")):
                        preload_ok = True
            except Exception:
                pass
            if not preload_ok:
                issues.append(f"{game_version}: LD_PRELOAD hostfix missing")
    except Exception as exc:
        issues.append("profiles.db unreadable")

accounts = os.path.join(root, "settings", "game", "accounts.json")
username = ""
if not os.path.isfile(accounts):
    issues.append("accounts.json missing")
else:
    try:
        with open(accounts, encoding="utf-8-sig") as f:
            doc = json.load(f)
        active = doc.get("activeAccountLocalId")
        accs = doc.get("accounts") or {}
        acc = accs.get(active) if isinstance(accs, dict) else None
        if not acc:
            issues.append("no active account")
        else:
            username = (acc.get("minecraftProfile") or {}).get("name") or acc.get("username") or ""
            if not username:
                issues.append("active account has no username")
    except Exception:
        issues.append("accounts.json invalid")

if issues:
    print("WARN: " + "; ".join(issues[:3]))
else:
    ver = ", ".join(versions)
    user = f"; user {username}" if username else ""
    print(f"OK ({ver}{user})")
PY
}

repair_game_config() {
    local backend_ip="${BACKEND_IP:-127.0.0.1}"
    python3 - "$LUNAR_DIR" "$REPO" "$STATE_DIR" "$backend_ip" "${LUNAR_OFFLINE_USERNAME:-}" <<'PY'
import base64
import datetime
import filecmp
import hashlib
import json
import os
import re
import shlex
import shutil
import sqlite3
import subprocess
import sys
import time
import uuid

root, repo, state_dir, backend_ip, env_username = sys.argv[1:6]
os.makedirs(state_dir, exist_ok=True)
state_user_file = os.path.join(state_dir, "username")
account_path = os.path.join(root, "settings", "game", "accounts.json")
profiles_db = os.path.join(root, "db", "profiles.db")
changes = []


def read_account():
    if not os.path.isfile(account_path):
        return None, None, None
    try:
        with open(account_path, encoding="utf-8-sig") as f:
            doc = json.load(f)
        accounts = doc.get("accounts") or {}
        active = doc.get("activeAccountLocalId")
        account = accounts.get(active) if isinstance(accounts, dict) else None
        if not isinstance(account, dict):
            return doc, None, None
        name = (account.get("minecraftProfile") or {}).get("name") or account.get("username")
        return doc, account, name
    except Exception:
        return None, None, None


doc, active_account, account_name = read_account()
rows = []
if os.path.isfile(profiles_db):
    try:
        con = sqlite3.connect(profiles_db, timeout=10)
        rows = con.execute(
            "SELECT id, game_version, jvm_arguments, environment_variables FROM profiles "
            "WHERE major_game_version IN ('1.8','26') "
            "OR game_version LIKE '1.8%' OR game_version LIKE '26.%'"
        ).fetchall()
        con.close()
    except Exception:
        rows = []

state_username = ""
if os.path.isfile(state_user_file):
    state_username = open(state_user_file, encoding="utf-8").read().strip()

username = env_username or account_name or state_username or ""
if not username:
    for _, _, jvm, _ in rows:
        m = re.search(r"-Dlunar\.offline\.username=(\S+)", jvm or "")
        if m:
            username = m.group(1)
            break
if not username:
    raise SystemExit("cannot determine offline username; set LUNAR_OFFLINE_USERNAME")
if username != state_username:
    with open(state_user_file, "w", encoding="utf-8") as f:
        f.write(username + "\n")

# Find existing paths first so custom/legacy layouts keep working.
agent = trust = hostfix = None
for _, _, jvm, env in rows:
    jvm = jvm or ""
    if not agent:
        m = re.search(r"-javaagent:(\S+)", jvm)
        if m and os.path.isfile(m.group(1)):
            agent = m.group(1)
    if not trust:
        m = re.search(r"-Djavax\.net\.ssl\.trustStore=(\S+)", jvm)
        if m and os.path.isfile(m.group(1)):
            trust = m.group(1)
    if not hostfix:
        try:
            for item in json.loads(env or "[]"):
                if item.get("key") == "LD_PRELOAD" and os.path.isfile(item.get("value", "")):
                    hostfix = item.get("value")
        except Exception:
            pass

for candidate in (
    os.path.join(root, "lunaraccfix-agent.jar"),
    os.path.join(root, "lunar-offline", "lunaraccfix-agent.jar"),
    os.path.join(root, "lunar-fake", "lunaraccfix-agent.jar"),
):
    if not agent and os.path.isfile(candidate):
        agent = candidate
for candidate in (
    os.path.join(root, "lunar-fake", "trust.p12"),
    os.path.join(root, "lunar-offline", "trust.p12"),
    os.path.join(root, "trust.p12"),
):
    if not trust and os.path.isfile(candidate):
        trust = candidate
for candidate in (
    os.path.join(root, "lunar-fake", "hostfix.so"),
    os.path.join(root, "lunar-offline", "hostfix.so"),
):
    if not hostfix and os.path.isfile(candidate):
        hostfix = candidate

if os.path.isdir(os.path.join(root, "lunar-fake")):
    default_dir = os.path.join(root, "lunar-fake")
else:
    default_dir = os.path.join(root, "lunar-offline")
os.makedirs(default_dir, exist_ok=True)

src = os.path.join(repo, "dist", "lunaraccfix-agent.jar")
if not agent:
    agent = os.path.join(default_dir, "lunaraccfix-agent.jar")
if os.path.isfile(src):
    existed = os.path.isfile(agent)
    if not existed or not filecmp.cmp(src, agent, shallow=False):
        shutil.copy2(src, agent)
        changes.append("agent jar updated" if existed else "agent jar restored")
if not trust:
    trust = os.path.join(default_dir, "trust.p12")
    src = os.path.join(repo, "dist", "trust.p12")
    shutil.copy2(src, trust)
    changes.append("truststore restored")
if not hostfix:
    hostfix = os.path.join(default_dir, "hostfix.so")
    src = os.path.join(repo, "linux", "hostfix.c")
    subprocess.run(
        [
            "gcc", "-shared", "-fPIC", "-O2", "-Wall", "-Wextra",
            f'-DBACKEND_IP="{backend_ip}"', "-o", hostfix, src, "-ldl",
        ],
        check=True,
    )
    changes.append("hostfix compiled")

# Keep or create a valid offline account token (13-day dummy token).
need_account_write = False
need_new_account = active_account is None or account_name != username
if not need_new_account:
    exp = None
    exp_str = active_account.get("accessTokenExpiresAt")
    if isinstance(exp_str, str):
        try:
            exp = int(datetime.datetime.fromisoformat(exp_str.replace("Z", "+00:00")).timestamp())
        except Exception:
            exp = None
    if exp is None:
        token = active_account.get("accessToken") or ""
        parts = token.split(".")
        if len(parts) >= 2:
            try:
                payload = parts[1] + "=" * (-len(parts[1]) % 4)
                exp = int(json.loads(base64.urlsafe_b64decode(payload)).get("exp"))
            except Exception:
                exp = None
    if exp is None or exp < int(time.time()) + 86400 or not active_account.get("refreshToken"):
        need_account_write = True

if need_new_account or need_account_write:
    digest = bytearray(hashlib.md5(("OfflinePlayer:" + username).encode("utf-8")).digest())
    digest[6] = (digest[6] & 0x0F) | 0x30
    digest[8] = (digest[8] & 0x3F) | 0x80
    offline_uuid = uuid.UUID(bytes=bytes(digest))
    compact = offline_uuid.hex
    now = int(time.time())
    exp = now + 1123200
    exp_iso = datetime.datetime.fromtimestamp(exp, datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%S.000Z")
    header = base64.urlsafe_b64encode(b'{"alg":"none","typ":"JWT"}').rstrip(b"=").decode()
    payload_obj = {"iat": now, "exp": exp, "xuid": "0000000000000000"}
    payload = base64.urlsafe_b64encode(
        json.dumps(payload_obj, separators=(",", ":")).encode()
    ).rstrip(b"=").decode()
    token = f"{header}.{payload}.x"
    if need_new_account or not isinstance(doc, dict):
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
        changes.append("offline account created")
    else:
        active_account["accessToken"] = token
        active_account["accessTokenExpiresAt"] = exp_iso
        active_account["refreshToken"] = "lunar-offline"
        active_account.setdefault("localId", compact)
        active_account.setdefault("remoteId", compact)
        active_account.setdefault("type", "Xbox")
        active_account["minecraftProfile"] = active_account.get("minecraftProfile") or {}
        active_account["minecraftProfile"]["id"] = compact
        active_account["minecraftProfile"]["name"] = username
        active_account["username"] = username
        doc["activeAccountLocalId"] = compact
        doc.setdefault("accounts", {})[compact] = active_account
        changes.append("account token refreshed")
    os.makedirs(os.path.dirname(account_path), exist_ok=True)
    if os.path.isfile(account_path) and not os.path.isfile(account_path + ".bak-before-lunar-fix"):
        shutil.copy2(account_path, account_path + ".bak-before-lunar-fix")
    tmp = account_path + ".tmp"
    with open(tmp, "w", encoding="utf-8", newline="\n") as f:
        json.dump(doc, f, indent=2)
        f.write("\n")
    os.replace(tmp, account_path)

# Disable Prometheus jars which replace Lunar websocket RPC stubs.
disabled_prom = 0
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
            disabled_prom += 1
if disabled_prom:
    changes.append(f"disabled {disabled_prom} Prometheus jar(s)")

required = [
    f"-javaagent:{agent}",
    f"-Djavax.net.ssl.trustStore={trust}",
    "-Djavax.net.ssl.trustStorePassword=changeit",
    "-Djavax.net.ssl.trustStoreType=PKCS12",
    f"-Dlunar.offline.username={username}",
]
managed_prefixes = (
    "-javaagent:",
    "-Djavax.net.ssl.trustStore=",
    "-Djavax.net.ssl.trustStorePassword=",
    "-Djavax.net.ssl.trustStoreType=",
    "-Dlunar.offline.username=",
    "-Dlunar.offline.debugLog",
)
profile_updates = []
for row_id, game_version, jvm, env in rows:
    jvm = jvm or ""
    try:
        tokens = shlex.split(jvm)
    except Exception:
        tokens = jvm.split()
    managed_present = [t for t in tokens if t.startswith(managed_prefixes)]
    jvm_ok = all(t in tokens for t in required) and all(t in required for t in managed_present)
    new_jvm = jvm
    if not jvm_ok:
        kept = [t for t in tokens if not t.startswith(managed_prefixes)]
        new_jvm = " ".join(required + kept)
    try:
        envs = json.loads(env or "[]")
        if not isinstance(envs, list):
            envs = []
    except Exception:
        envs = []
    preloads = [e.get("value") for e in envs if isinstance(e, dict) and e.get("key") == "LD_PRELOAD"]
    env_ok = len(preloads) == 1 and preloads[0] == hostfix
    new_env = env
    if not env_ok:
        others = [e for e in envs if not (isinstance(e, dict) and e.get("key") == "LD_PRELOAD")]
        new_env = json.dumps([{"key": "LD_PRELOAD", "value": hostfix}] + others)
    if new_jvm != jvm or new_env != env:
        profile_updates.append((new_jvm, new_env, row_id))

if profile_updates:
    if os.path.isfile(profiles_db) and not os.path.isfile(profiles_db + ".bak-before-lunar-fix"):
        shutil.copy2(profiles_db, profiles_db + ".bak-before-lunar-fix")
    con = sqlite3.connect(profiles_db, timeout=10)
    try:
        for new_jvm, new_env, row_id in profile_updates:
            con.execute(
                "UPDATE profiles SET jvm_arguments=?, environment_variables=? WHERE id=?",
                (new_jvm, new_env, row_id),
            )
        con.commit()
    finally:
        con.close()
    changes.append(f"updated {len(profile_updates)} profile(s)")

if changes:
    print("repaired (" + ", ".join(changes) + ")")
else:
    print("OK (no changes needed)")
PY
}

check_hosts() {
    if grep -vE '^[[:space:]]*(#|$)' /etc/hosts | grep -qE 'lunarclientprod\.com|sessionserver\.mojang\.com'; then
        printf 'WARN: Lunar/Mojang localhost override found in /etc/hosts'
    else
        printf 'OK (no Lunar/Mojang localhost overrides)'
    fi
}

require_ready() {
    local errors=() state cfg hosts
    port_open || errors+=("backend not listening on $PORT")
    if command -v systemctl >/dev/null 2>&1 && systemctl --user show-environment >/dev/null 2>&1; then
        systemctl --user is-active --quiet "$SERVICE_NAME" || errors+=("backend service not active")
    fi
    pgrep -f "LunarFake $PORT" >/dev/null 2>&1 || errors+=("LunarFake process missing")
    launcher_ok || errors+=("patched launcher invalid")
    state="$(launcher_state)"
    if [[ "$state" != *"up to date"* && "$state" != *"official AppImage not found"* && "$state" != *"source not checked"* ]]; then
        errors+=("launcher state: $state")
    fi
    cfg="$(check_game_config)"
    [[ "$cfg" == OK* ]] || errors+=("game config: $cfg")
    hosts="$(check_hosts)"
    [[ "$hosts" == OK* ]] || errors+=("hosts: $hosts")
    [[ -f "$DESKTOP" ]] && grep -qx "Exec=$WRAPPER %U" "$DESKTOP" || errors+=("desktop entry not patched")
    [[ -f "$AUTOSTART" ]] && grep -qx "Exec=$WRAPPER --hidden" "$AUTOSTART" || errors+=("autostart entry not patched")
    if command -v tailscale >/dev/null 2>&1; then
        tailscale status >/dev/null 2>&1 || errors+=("Tailscale is down")
    fi
    if [[ "${#errors[@]}" -gt 0 ]]; then
        printf 'NOT READY:\n' >&2
        printf '  - %s\n' "${errors[@]}" >&2
        return 1
    fi
    say "READY: backend + launcher + game config OK. Open Lunar Client and click Play."
}

show_status() {
    local backend_state="stopped" listening="no" service_state="not installed"
    if port_open; then
        listening="yes"
        backend_state="running"
    fi
    if command -v systemctl >/dev/null 2>&1 && systemctl --user list-unit-files "$SERVICE_NAME" --no-legend 2>/dev/null | grep -q "$SERVICE_NAME"; then
        service_state="$(systemctl --user is-active "$SERVICE_NAME" 2>/dev/null || true)"
    fi
    say "Backend:    $backend_state (port $PORT listening: $listening, service: $service_state)"
    if pgrep -f "LunarFake $PORT" >/dev/null 2>&1; then
        pgrep -af "LunarFake $PORT" | head -1 | cut -c1-180 | sed 's/^/            /'
    fi

    if command -v tailscale >/dev/null 2>&1; then
        local ts_ip ts_online
        ts_ip="$(tailscale ip -4 2>/dev/null | head -1 || true)"
        if tailscale status >/dev/null 2>&1; then ts_online="up"; else ts_online="down"; fi
        say "Tailscale:  $ts_online${ts_ip:+ ($ts_ip)}"
    else
        say "Tailscale:  not installed"
    fi

    say "Launcher:   $(launcher_state)"
    say "Game cfg:   $(check_game_config)"
    say "Hosts:      $(check_hosts)"

    if [[ -f "$DESKTOP" ]] && grep -qx "Exec=$WRAPPER %U" "$DESKTOP"; then
        say "Desktop:    patched wrapper"
    else
        say "Desktop:    NOT using patched wrapper"
    fi
    if [[ -f "$AUTOSTART" ]] && grep -qx "Exec=$WRAPPER --hidden" "$AUTOSTART"; then
        say "Autostart:  patched wrapper"
    else
        say "Autostart:  NOT using patched wrapper"
    fi

    local launcher_paths game_pids
    launcher_paths="$(pgrep -af -- "^/opt/lunarclient/lunarclient\.AppImage|^/tmp/\.mount_lunar[^ ]*/lunarclient|^${PATCHED_APP}/lunarclient" 2>/dev/null | head -2 | awk '{print $1" "$2}' | tr '\n' ' ' || true)"
    if [[ -n "$launcher_paths" ]]; then
        say "Lunar proc: $launcher_paths"
        if pgrep -f -- "^/opt/lunarclient/lunarclient\.AppImage|^/tmp/\.mount_lunar[^ ]*/" >/dev/null 2>&1; then
            warn "official/unpatched launcher is running; run: lunar-fix play"
        fi
    else
        say "Lunar proc: not running"
    fi
    game_pids="$(pgrep -f -- "^${LUNAR_DIR}/jre/.*/bin/java" 2>/dev/null | tr '\n' ' ' || true)"
    if [[ -n "$game_pids" ]]; then
        say "Game:       running (pid $game_pids)"
        grep -E '\[LC Assets\] Connection established|Setting user:|Finished Lunar initialization|Exception|FATAL' \
            "$LUNAR_DIR/profiles/1.8/logs/latest.log" 2>/dev/null | tail -3 | sed 's/^/            /' || true
    else
        say "Game:       not running"
    fi
}

usage() {
    cat <<'EOF'
Usage: lunar-fix [repair|status|play|logs|install-service|uninstall-service]

  repair             Start backend, repair launcher entries, update/patch launcher
                     from the official AppImage if Lunar updated, then show status.
                     Default command.
  status             Show backend, Tailscale, launcher update, game config, and game state.
  play               Stop Lunar, apply any launcher update, open the patched launcher.
                     Also kills a running game.
  logs               Show recent backend service logs.
  install-service    Install/enable the systemd user backend service.
  uninstall-service  Stop and remove the systemd user backend service.

Environment:
  LUNAR_REPO         Repo path if the script is not inside the repo.
  LUNAR_APPIMAGE     Official Lunar AppImage path override.
  JAVA_BIN           Java executable override.
  PORT / BIND        Backend port/bind address (default 443 / 0.0.0.0).
EOF
}

cmd="${1:-repair}"
case "$cmd" in
    --backend-foreground)
        backend_foreground
        ;;
    repair|fix)
        fix_launcher
        say "Game cfg:   $(repair_game_config)"
        start_backend
        show_status
        require_ready
        ;;
    status|check)
        show_status
        ;;
    play|restart)
        stop_lunar
        fix_launcher
        say "Game cfg:   $(repair_game_config)"
        start_backend
        launch_lunar
        show_status
        require_ready
        ;;
    logs)
        journalctl --user -u "$SERVICE_NAME" -n 50 --no-pager
        ;;
    install-service)
        fix_launcher
        say "Game cfg:   $(repair_game_config)"
        install_service
        start_backend
        show_status
        require_ready
        ;;
    uninstall-service)
        if command -v systemctl >/dev/null 2>&1 && systemctl --user show-environment >/dev/null 2>&1; then
            systemctl --user disable --now "$SERVICE_NAME" >/dev/null 2>&1 || true
            rm -f "$SERVICE_FILE"
            systemctl --user daemon-reload
        else
            rm -f "$SERVICE_FILE"
        fi
        say "Removed $SERVICE_NAME"
        ;;
    -h|--help|help)
        usage
        ;;
    *)
        usage >&2
        exit 2
        ;;
esac
