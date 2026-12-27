# Lunar Client Offline Backend + Linux/Windows Setup

Use Lunar Client with chosen offline usernames and a shared fake Lunar backend. The backend unlocks all cosmetics, badges, emotes, sprays, Lunar+ features, outfits, and friend/presence features. It is intended for private use with friends on a trusted network.

Tested with Lunar Client Launcher `3.8.11-ow`, Minecraft `1.8.9`, and Minecraft `26.x` (for example `26.1.2` / `26.3`).

> **Note:** This project is not affiliated with Lunar Client or Mojang. It uses a demo TLS certificate and accepts offline identities without Mojang verification. Do not expose it as a public authentication service. Keep `dist/certs/server.p12` private and use it only on a trusted server or Tailscale network.

## What works

- Chosen offline username, offline UUID (`OfflinePlayer:<username>`), and a 13-day dummy Lunar account.
- All Lunar cosmetics, outfits, badges, emotes, sprays, Lunar+ colors and rank features.
- Friends: requests, accept/deny/cancel/remove, pins, online/offline status, current server location, Join Server.
- Cosmetic/friend/emote/spray pushes between connected clients.
- Shared backend over public IPv4 or Tailscale.
- Linux and Windows client setup scripts. Both patch the Lunar Electron launcher for offline account validation.
- Linux game traffic is redirected only inside the Minecraft JVM with `LD_PRELOAD` (`hostfix.so`). The real Lunar launcher API still works, so Launch data fetch does not hit the self-signed backend certificate.
- Windows game traffic is redirected with `-Djdk.net.hosts.file`; the system hosts file and launcher API are untouched.
- Mineberry hostnames are resolved automatically on Windows. Other servers work normally on Linux.

## Not included

- Minecraft worlds or gameplay hosting. Join a cracked/offline-mode server such as Mineberry.
- Lunar party/group chat, direct messages, hosted worlds, radio, store, gifts, payments.
- Online-mode servers that require real Mojang authentication.
- Persistent backend state. Restarting the backend resets friends, outfits and equipped cosmetics.

## Requirements

Backend host:

- Java 17+.
- Inbound TCP 443 reachable by all players.
- Best option: a small Linux VPS or a host with a real public IPv4. If your ISP uses CGNAT, use a VPS or Tailscale.
- Linux: `curl`/browser not needed; only the files in this repo.
- Windows host: PowerShell and router port-forwarding on TCP 443.

Linux player:

- Lunar Client installed (`lunarclient.AppImage`). Start it once and create/run a Minecraft profile, then close it completely.
- `python3`, `gcc`, and `sqlite3` support through Python's built-in `sqlite3` module.

Windows player:

- Lunar Client installed with `Lunar Client.exe` and a `1.8.9` and/or `26.x` profile created once.
- PowerShell 5+ (built into Windows 10/11). Python is optional; the script uses bundled `sqlite3.exe` as fallback.

Players must use different usernames: 3-16 characters, letters/numbers/underscore only.

---

## 1. Start the backend

Clone the repo on the backend host:

```bash
git clone https://github.com/akashwastakenfr/lunar-offline.git
cd lunar-offline
```

### Linux backend host (recommended)

Install Java 17+ if needed (Ubuntu/Debian example):

```bash
sudo apt update
sudo apt install -y openjdk-17-jre-headless
```

Open TCP 443 in both the provider firewall and OS firewall. For UFW:

```bash
sudo ufw allow 443/tcp
```

Start the backend:

```bash
chmod +x backend/start-backend.sh backend/stop-backend.sh linux/Setup-LunarClient.sh
sudo ./backend/start-backend.sh
```

Expected line:

```text
LunarFake listening on 0.0.0.0:443 (pid ...)
```

Backend log:

```bash
tail -f backend/run/backend.log
```

Stop:

```bash
sudo ./backend/stop-backend.sh
```

### Windows backend host alternative

Run `Start-Backend.bat` as Administrator. It starts the backend and adds a Windows Firewall rule for TCP 443. Forward TCP 443 on your router to that PC's LAN IPv4 address. If you are behind CGNAT, use a Linux VPS instead.

### Find the backend address

Use one of these as `<BACKEND_IP>`:

- Public IPv4 address for a VPS or port-forwarded host, for example `203.0.113.10`.
- Tailscale IPv4 address such as `100.x.y.z` if all players are on the same tailnet.
- `127.0.0.1` only when the backend runs on the same PC as the player.

Test from another PC:

```powershell
Test-NetConnection <BACKEND_IP> -Port 443
```

or on Linux:

```bash
nc -vz <BACKEND_IP> 443
```

---

## 2. Set up a Linux player

Close Lunar Client launcher and game first. From the repo root on the Linux player's PC:

```bash
chmod +x linux/Setup-LunarClient.sh
./linux/Setup-LunarClient.sh --username Alice --backend-ip 203.0.113.10
```

Use `--backend-ip 127.0.0.1` when the backend runs on that same Linux PC. Add extra server hostname if desired:

```bash
./linux/Setup-LunarClient.sh \
  --username Bob \
  --backend-ip 203.0.113.10 \
  --extra-host play.example.com
```

What the script does:

- Finds the installed Lunar Client AppImage, extracts it to `~/.local/share/lunarclient-patched/app`, and backs up existing files.
- Disables Electron's embedded asar integrity fuse in the launcher binary.
- Patches `resources/app.asar` `main.js` to bypass Microsoft ownership validation.
- Creates `~/.local/bin/lunarclient` and updates `~/.local/share/applications/lunarclient.desktop`.
- Compiles `linux/hostfix.c` to `~/.lunarclient/lunar-offline/hostfix.so` with your backend IP baked in.
- Writes `~/.lunarclient/lunar-offline/` files: agent jar, truststore, hostfix library.
- Writes `~/.lunarclient/settings/game/accounts.json` as BOM-free UTF-8 with your offline account.
- Disables `prometheus-*.jar` mods under `~/.lunarclient/profiles`.
- Updates all `1.8` and `26.x` rows in `profiles.db`: JVM agent/truststore/username arguments and `LD_PRELOAD=hostfix.so`.

If the AppImage is not found automatically, pass its path:

```bash
./linux/Setup-LunarClient.sh --username Alice --backend-ip 203.0.113.10 \
  --appimage /opt/lunarclient/lunarclient.AppImage
```

Launch Lunar Client from the application menu or:

```bash
~/.local/bin/lunarclient
```

### Important Linux `/etc/hosts` warning

Do **not** add `lunarclientprod.com` or `sessionserver.mojang.com` entries to `/etc/hosts`. Mapping them to `127.0.0.1` makes the launcher hit the local fake backend with its self-signed certificate and fail with:

```text
self signed certificate in certificate chain
Failed to fetch Launch data
```

Linux redirection is handled only by `LD_PRELOAD=hostfix.so` inside the game process. If `/etc/hosts` contains a line like this, remove it:

```text
127.0.0.1 authenticator.lunarclientprod.com websocket.lunarclientprod.com api.lunarclientprod.com sessionserver.mojang.com
```

Example:

```bash
sudo sed -i '/^127\.0\.0\.1[[:space:]]\+authenticator\.lunarclientprod\.com/d' /etc/hosts
getent ahosts api.lunarclientprod.com
```

---

## 3. Set up a Windows player

Close the Lunar Client launcher and game completely. From an elevated or normal PowerShell in the repo root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\Setup-LunarClient.ps1 `
  -Username Alice -BackendIp 203.0.113.10
```

Or double-click `Setup-LunarClient.bat` and answer the prompts.

If Lunar Client is installed in a nonstandard folder, pass `-LunarExePath`:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\Setup-LunarClient.ps1 `
  -Username Alice -BackendIp 203.0.113.10 `
  -LunarExePath 'C:\Users\User\AppData\Local\Programs\Lunar Client\Lunar Client.exe'
```

Extra servers can be added with `-ExtraHosts`:

```powershell
... -ExtraHosts play.example.com, mc.example.com
```

What the script does:

- Finds `Lunar Client.exe` and its `resources\app.asar`. Common install locations are searched automatically.
- Backs up the launcher as `Lunar Client.exe.backup` and `app.asar.backup`, disables the asar integrity fuse, and patches the offline account validation path.
- Copies `dist/lunaraccfix-agent.jar`, `dist/trust.p12`, and writes `%USERPROFILE%\.lunarclient\lunar-offline\hosts`.
- Writes `%USERPROFILE%\.lunarclient\settings\game\accounts.json` as UTF-8 without BOM.
- Disables `prometheus-*.jar` mods under `%USERPROFILE%\.lunarclient\profiles`.
- Updates `1.8` and `26.x` profile rows in `profiles.db` using Python if available, otherwise bundled `dist\tools\sqlite3.exe`.

The launcher patch targets Lunar Launcher `3.8.11-ow`. If Lunar updates and changes `main.js`, the script reports `Unsupported Lunar Launcher main.js` or `original-pattern-*-not-found` instead of silently breaking.

Launch Lunar Client normally after setup. Do not use the Windows system hosts file for Lunar hosts; the script uses per-game `-Djdk.net.hosts.file` instead.

---

## 4. Play and verify

1. Start the backend before launching the game.
2. Launch Lunar Client and choose Minecraft `1.8.9` or `26.x`.
3. Check the account is your chosen username.
4. Join a cracked/offline-mode server. For Mineberry, add `play.mineberry.org`.
5. On Mineberry, register/login in chat if asked:
   ```text
   /register <password> <password>
   /login <password>
   ```
6. Open Lunar friends and add the other player by exact username.
7. Join the same server/mode, stand near each other, and equip cosmetics, outfits, badges, emotes, sprays, or Lunar+ colors.

Backend log should show the handshake and RPCs:

```bash
tail -f backend/run/backend.log
```

```text
handshake <offline-uuid> <username>
rpc lunarclient.websocket.cosmetic.v2.CosmeticService Login
rpc lunarclient.websocket.friend.v1.FriendService Login
```

### Discord Rich Presence

Lunar exposes Discord RPC through `discord-ipc-0`. It works with Discord desktop clients that provide that IPC socket.

- In Lunar launcher settings, enable Discord Rich Presence.
- Turn off "Hide when idle" if you want activity visible while the launcher is open and no game is running.
- Start your Discord client **before** Lunar. Some clients (including Serein) create `discord-ipc-0` only after their game detection starts. Lunar retries with backoff; look for this line in `~/.lunarclient/logs/launcher/main.log`:
  ```text
  [DiscordRP] Client has connected!
  ```
- If the socket appears late, wait up to 5 minutes for Lunar's retry or restart Lunar after Discord is ready.
- Browser-only Discord does not provide the local IPC socket.

---

## 5. Rerun and maintenance

### Linux one-command repair: `lunar-fix`

After running `linux/Setup-LunarClient.sh`, the setup installs `~/.local/bin/lunar-fix` (a symlink to `linux/Fix-LunarOffline.sh`). If you cloned manually without setup, install it with:

```bash
chmod +x linux/Fix-LunarOffline.sh
ln -sfn "$PWD/linux/Fix-LunarOffline.sh" ~/.local/bin/lunar-fix
lunar-fix
```

Run it before opening Lunar Client:

```bash
lunar-fix          # repair + verify; safe to run every time
lunar-fix status   # diagnostics only, no changes
lunar-fix play     # stop Lunar, repair/update, reopen patched launcher
lunar-fix logs     # backend service journal
```

What `lunar-fix` checks and repairs:

- Starts `LunarFake` on `0.0.0.0:443` and installs/enables the systemd user service `lunar-offline-backend.service`, so the backend starts automatically at login.
- Detects a Lunar AppImage update by comparing the official file's SHA-256 with `~/.local/share/lunarclient-patched/app/.lunar-offline-source.sha256`.
- On update, extracts the new AppImage into a temporary directory, applies the Electron fuse + `app.asar` patch, validates both patches, then swaps it in atomically. If the new Electron fuse or `main.js` layout changed, it keeps the working old copy and reports `NOT READY` instead of installing a broken launcher. The previous copy is kept at `~/.local/share/lunarclient-patched/app.bak-before-update`.
- Restores the `~/.local/bin/lunarclient` wrapper, `~/.local/share/applications/lunarclient.desktop`, and `~/.config/autostart/lunarclient.desktop` if Lunar's official AppImage overwrote them.
- Repairs the offline game config: restores missing auth agent, truststore, or `hostfix.so`; compiles `hostfix.so` for `127.0.0.1` if missing; refreshes the 13-day dummy token before expiry; disables `prometheus-*.jar`; and updates `1.8`/`26.x` rows in `profiles.db` with agent, truststore, offline username, and `LD_PRELOAD`.
- Checks `/etc/hosts` has no Lunar/Mojang localhost mappings, Tailscale is up, backend port 443 is listening, and the `1.8.9` / `26.x` profile config is valid. It exits nonzero with `NOT READY` if anything still needs attention.
- Backend state is stored in `~/.local/state/lunar-offline-backend/record.txt`; service logs are available with `journalctl --user -u lunar-offline-backend.service`.

On Windows, rerun `windows\Setup-LunarClient.ps1` after a Lunar update if the launcher patch needs reapplying.

Rerun setup when:

- You change username or backend IP.
- You add another server hostname.
- `lunar-fix` reports `NOT READY` for a launcher or profile issue that needs fresh setup.

Rerunning setup does not reset backend state while the backend stays running. Restarting the backend resets friends, outfits and equipped cosmetics.

---

## Troubleshooting

### Linux launcher fails: `self signed certificate in certificate chain`

Check `/etc/hosts` and remove any Lunar/Mojang mapping to `127.0.0.1` (see warning above). Game-only traffic belongs in `LD_PRELOAD=hostfix.so`; the launcher must use real DNS.

### Game cannot log in / auth timeout

- Backend must be running and TCP 443 reachable.
- Check backend log for `handshake <uuid> <username>`.
- Linux: confirm the profile's `environment_variables` contains `LD_PRELOAD` pointing to `hostfix.so`.
- Windows: confirm `%USERPROFILE%\.lunarclient\lunar-offline\hosts` maps Lunar hosts to the backend IP.

### Account shown as invalid / ownership check fails

- Launcher patch did not apply. Rerun setup. Linux prints `Launcher asar: patched offline account validation`; Windows prints `Launcher asar: asar-patched`.
- Check backup files were created next to the launcher.
- If Lunar updated, the patch patterns may need updating for the new launcher version.

### `profiles.db` was not updated

- Close Lunar Client completely so the database is not locked.
- Launch Lunar Client once and create/run a `1.8.9` or `26.x` profile, close it, then rerun setup.
- Linux output prints the JVM arguments; Windows prints them so you can paste them into Edit Profile -> JVM Arguments.

### Log says `Setting user: Player`

Minecraft prints `Setting user: Player` during vanilla bootstrap before Lunar applies the offline session. Once initialization finishes, Lunar prints `[LC] Setting user: <username>` and the patched agent supplies the offline UUID. If `[LC] Setting user:` never appears, startup is still stuck or crashed.

### Game stuck on `Finalizing...`

Run `lunar-fix play` (Linux) or `Play-Lunar.bat` (Windows). The repair refreshes the embedded agent jar and removes `-Dlunar.offline.debugLog` from profiles: the old per-class debug logging could deadlock Forge initialization. Do not set `-Dlunar.offline.debugLog` on the game profile.

### Cosmetics/friends do not sync

- Both players must connect to the same backend IP.
- Both profiles must have the agent and truststore configured.
- Disable active `prometheus-*.jar` mods (`setup` does this automatically).
- Both players must be on the same server/world near each other.
- Check backend log for `CosmeticService` messages while equipping something.

### Windows shader freeze

Heavy shader packs plus Distant Horizons can freeze low-RAM PCs. Keep Distant Horizons installed but set `rendererMode = "DISABLED"` in `.minecraft\config\DistantHorizons.toml`, enable Iris shaders in `.minecraft\config\iris.properties` (`enableShaders=true`), and allocate enough RAM (for example 8192 MB for 26.x with shaders). The setup scripts do not edit your mod or shader settings.

---

## Repo layout

```text
README.md                         this tutorial
Setup-LunarClient.bat             Windows one-click client setup wrapper
Start-Backend.bat / Stop-Backend.bat
windows/
  Setup-LunarClient.ps1           Windows client setup + launcher patch
linux/
  Setup-LunarClient.sh            Linux client setup + launcher patch
  Fix-LunarOffline.sh             one-command repair/status/update helper (`lunar-fix`)
  hostfix.c                       game-only LD_PRELOAD getaddrinfo override
tools/
  patch_launcher.py               Linux Electron fuse + app.asar patcher
backend/
  src/LunarFake.java              fake Lunar backend source
  out/*.class                     compiled backend classes
  start-backend.sh / stop-backend.sh
  start-backend.ps1 / stop-backend.ps1
agent/
  src/lunaraccfix/agent/          offline identity/auth agent source
dist/
  lunaraccfix-agent.jar           built auth agent (inline username/UUID)
  lunar.jar                       Lunar game jar required by backend
  trust.p12                       game JVM truststore
  certs/server.p12                demo backend TLS cert/key (password: prometheus)
  certs/ca.pem                    demo CA certificate
  tools/sqlite3.exe               bundled SQLite CLI for Windows profile updates
```

## Security notes

- `dist/certs/server.p12`, `dist/certs/ca.pem`, and `dist/trust.p12` are demo credentials committed for reproducibility. Generate your own certificate for any public deployment.
- Trust `ca.pem` only inside the game JVM through `trust.p12`, never in the system certificate store.
- The backend accepts offline identities without Mojang verification. Use it only with people you trust.
- Windows setup only modifies the chosen Lunar launcher and `.lunarclient` files. It does not touch SKLauncher or other Minecraft installations.
