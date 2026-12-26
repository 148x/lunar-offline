#!/usr/bin/env python3
"""Patch a Linux Lunar Client (Electron) launcher for offline accounts.

Tested with Lunar Client Launcher 3.8.11-ow.

The script:
  * disables Electron's EnableEmbeddedAsarIntegrityValidation fuse;
  * replaces the Microsoft ownership check in resources/app.asar main.js
    with an offline-account-compatible path;
  * keeps main.js the same byte length so the asar header stays valid.

Existing launcher files are backed up once as *.backup.
"""

from __future__ import annotations

import argparse
import base64
import json
import os
import shutil
import struct
import sys

FUSE_SENTINEL = b"dL7pKGdnNz796PbbjQWNKmHXBZaB9tsX"
FUSE_INDEX_ASAR_INTEGRITY = 4

ORIG1 = base64.b64decode("aW52YWxpZDohZS5yZWZyZXNoVG9rZW4=")
REP1 = base64.b64decode("aW52YWxpZDohMQ==")
ORIG2 = base64.b64decode(
    "ZSx0O2lmKFthLFtlLHRdXT1hd2FpdCB0aGlzLmV4ZWN1dGVXaXRoQWNjZXNzVG9rZW4oYSxhc3luYyBlPT57"
    "bGV0IHQ9JE50KGUuYWNjZXNzVG9rZW4pO3JldHVyblthd2FpdCBaTnQoZS5hY2Nlc3NUb2tlbiksdF19"
    "KSwhZSl0aHJvdyBuZXcgQlYoe2NvZGU6elYuTk9fT1dORVJTSElQLG1lc3NhZ2U6YFRoaXMgTWljcm9z"
    "b2Z0IGFjY291bnQgaGFzIG5vdCBwdXJjaGFzZWQgTWluZWNyYWZ0OiBKYXZhIEVkaXRpb24uYH0pOyRW"
    "LmluZm8oYEFjY291bnQgJHthLm1pbmVjcmFmdFByb2ZpbGUubmFtZX0gc3VjY2Vzc2Z1bGx5IHZhbGlk"
    "YXRlZCB0byBvd24gTWluZWNyYWZ0LCBwcm9jZWVkaW5nIHdpdGggcHJvZmlsZSByZXRyaWV2YWwuLi5g"
    "KTtsZXR7dXNlcm5hbWU6bix1dWlkOnIsbmFtZUNoYW5nZURhdGE6aSxhdHRyaWJ1dGVzOm99PWF3YWl0"
    "IGVQdCh7cmVxdWVzdDphd2FpdCB0LGFjY2Vzc1Rva2VuOmEuYWNjZXNzVG9rZW4scmVtb3RlSWQ6YS5y"
    "ZW1vdGVJZCxmbG93OmhVKGEpLmZsb3d9KTtpZigkVi5pbmZvKGBTdWNjZXNzZnVsbHkgcmV0cmlldmVk"
    "IE1pbmVjcmFmdCBwcm9maWxlIGZvciBhY2NvdW50ICR7YS5taW5lY3JhZnRQcm9maWxlLm5hbWV9LCBj"
    "aGVja2luZyBtdWx0aXBsYXllciBwcml2aWxlZ2VzLi4uYCksbz8ucHJpdmlsZWdlcy5tdWx0aXBsYXll"
    "clNlcnZlcj09PSExKXRocm93IG5ldyBCVih7Y29kZTp6Vi5OT19NVUxUSVBMQVlFUl9BQ0NFU1MsbWVz"
    "c2FnZTpgQWNjb3VudCBkb2VzIG5vdCBoYXZlIG11bHRpcGxheWVyIGFjY2VzcywgY2Fubm90IGF1dGhl"
    "bnRpY2F0ZS5gfSk7aWYoJFYuaW5mbyhgU3VjY2Vzc2Z1bGx5IHZhbGlkYXRlZCBhY2NvdW50ICR7YS5t"
    "aW5lY3JhZnRQcm9maWxlLm5hbWV9IG93bnMgTWluZWNyYWZ0LCBjaGVja2luZyBiYW5uZWQgc3RhdHVz"
    "Li4uYCksbz8uYmFubmVkU2NvcGVzLnNvbWUoZT0+ZS5leHBpcmVzPT09bnVsbHx8KDAsa0IuZGVmYXVs"
    "dCkoZS5leHBpcmVzKS5pc0FmdGVyKCgwLGtCLmRlZmF1bHQpKCkpKSl0aHJvdyBuZXcgQlYoe2NvZGU6"
    "elYuQkFOTkVELG1lc3NhZ2U6YFRoaXMgYWNjb3VudCBoYXMgYmVlbiBiYW5uZWQgZnJvbSBhY2Nlc3Np"
    "bmcgTWluZWNyYWZ0IHNlcnZpY2VzLmB9KTskVi5pbmZvKGBBY2NvdW50ICR7YS5taW5lY3JhZnRQcm9m"
    "aWxlLm5hbWV9IGhhcyBtdWx0aXBsYXllciBhY2Nlc3MgYW5kIGlzIG5vdCBiYW5uZWQsIHByb2NlZWRp"
    "bmcgd2l0aCBsb2dpbi4uLmApLG4hPT1hLm1pbmVjcmFmdFByb2ZpbGUubmFtZSYmKCRWLmluZm8oYFVz"
    "ZXJuYW1lIGhhcyBjaGFuZ2VkIGZyb20gJHthLm1pbmVjcmFmdFByb2ZpbGUubmFtZX0gdG8gJHtufSwg"
    "dXBkYXRpbmcgYWNjb3VudHMgZmlsZS4uLmApLGF3YWl0IG5IKGFzeW5jKCk9PntsZXQgZT1hd2FpdCBy"
    "SCgpLHQ9ZS5hY2NvdW50c1thLmxvY2FsSWRdO2lmKCF0KXRocm93IG5ldyBCVih7Y29kZTp6Vi5BQ0NP"
    "VU5UX0VESVRfUkFDRV9DT05ESVRJT04sbWVzc2FnZTpgQWNjb3VudCAke2EubWluZWNyYWZ0UHJvZmls"
    "ZS5uYW1lfSBub3QgZm91bmQgaW4gYWNjb3VudHMgZmlsZSwgY2Fubm90IHVwZGF0ZSB1c2VybmFtZS5g"
    "fSk7dC5taW5lY3JhZnRQcm9maWxlLm5hbWU9bixhd2FpdCBpSChlKX0pKSxPbyh7dXVpZDokRShyKSx1"
    "c2VybmFtZTpuLGluc3RhbGxhdGlvbklkOkdULG92ZXJ3b2xmTXVpZDpYVH0pLERvKGBhY2NvdW50Lmd1"
    "ZXN0YCwhMSksJC5nZXRNb2R1bGUoYGFzc2V0c2VydmVyYCk/LmNyZWF0ZUNsaWVudCh7dXNlcm5hbWU6"
    "bixwbGF5ZXJJZDpyLG5hbWVDaGFuZ2VEYXRhOmksYXR0cmlidXRlczpvfSksWi5zdG9yZS5kaXNwYXRj"
    "aChIRih7dXVpZDpyRChhLm1pbmVjcmFmdFByb2ZpbGUuaWQpLGxvYWRpbmc6ITF9KSl9Y2F0Y2goZSl7"
    "dGhyb3cgVlYoZSkmJlt6Vi5JTlZBTElEX1NFU1NJT04selYuTk9fT1dORVJTSElQLHpWLk5PX01VTFRJ"
    "UExBWUVSX0FDQ0VTUyx6Vi5CQU5ORUQselYuQUNDT1VOVF9FRElUX1JBQ0VfQ09ORElUSU9OXS5pbmNs"
    "dWRlcyhlLmNvZGUpJiZhd2FpdCB0aGlzLmludmFsaWRhdGVBY2NvdW50KGEpLFouc3RvcmUuZGlzcGF0"
    "Y2goSEYoe3V1aWQ6ckQoYS5taW5lY3JhZnRQcm9maWxlLmlkKSxsb2FkaW5nOiExfSkpLHV6dChlLGhV"
    "KGEpLmZsb3cpLA=="
)
REP2 = base64.b64decode(
    "bj1hLm1pbmVjcmFmdFByb2ZpbGUubmFtZSxyPWEubWluZWNyYWZ0UHJvZmlsZS5pZCxpPXZvaWQgMCxvPXtw"
    "cml2aWxlZ2VzOnttdWx0aXBsYXllclNlcnZlcjohMH0sYmFubmVkU2NvcGVzOltdfTskVi5pbmZvKGBB"
    "Y2NvdW50ICR7YS5taW5lY3JhZnRQcm9maWxlLm5hbWV9IGhhcyBtdWx0aXBsYXllciBhY2Nlc3MgYW5k"
    "IGlzIG5vdCBiYW5uZWQsIHByb2NlZWRpbmcgd2l0aCBsb2dpbi4uLmApLE9vKHt1dWlkOiRFKHIpLHVz"
    "ZXJuYW1lOm4saW5zdGFsbGF0aW9uSWQ6R1Qsb3ZlcndvbGZNdWlkOlhUfSksRG8oYGFjY291bnQuZ3Vl"
    "c3RgLCExKSxaLnN0b3JlLmRpc3BhdGNoKEhGKHt1dWlkOnJEKGEubWluZWNyYWZ0UHJvZmlsZS5pZCks"
    "bG9hZGluZzohMX0pKX1jYXRjaChlKXtaLnN0b3JlLmRpc3BhdGNoKEhGKHt1dWlkOnJEKGEubWluZWNy"
    "YWZ0UHJvZmlsZS5pZCksbG9hZGluZzohMX0pKSx1enQoZSxoVShhKS5mbG93KTt0aHJvdyA="
)


def patch_fuse(binary_path: str) -> None:
    if not os.path.isfile(binary_path):
        print(f"warning: launcher binary not found, skipping fuse patch: {binary_path}", file=sys.stderr)
        return
    data = bytearray(open(binary_path, "rb").read())
    idx = data.find(FUSE_SENTINEL)
    if idx < 0:
        print("warning: Electron fuse sentinel not found; skipping fuse patch", file=sys.stderr)
        return
    version = data[idx + len(FUSE_SENTINEL)]
    count = data[idx + len(FUSE_SENTINEL) + 1]
    states = idx + len(FUSE_SENTINEL) + 2
    if version != 1 or count <= FUSE_INDEX_ASAR_INTEGRITY:
        print(f"warning: unexpected Electron fuse layout (version={version}, count={count})", file=sys.stderr)
        return
    state = data[states + FUSE_INDEX_ASAR_INTEGRITY]
    if state == ord("0"):
        print("Launcher fuse: EmbeddedAsarIntegrityValidation already disabled")
        return
    if state != ord("1"):
        print(f"warning: unexpected asar integrity fuse state {state!r}", file=sys.stderr)
        return
    backup = binary_path + ".backup"
    if not os.path.exists(backup):
        shutil.copy2(binary_path, backup)
    data[states + FUSE_INDEX_ASAR_INTEGRITY] = ord("0")
    with open(binary_path, "wb") as f:
        f.write(data)
    print("Launcher fuse: disabled EmbeddedAsarIntegrityValidation")


def patch_asar(asar_path: str) -> None:
    if not os.path.isfile(asar_path):
        raise SystemExit(f"missing launcher app.asar: {asar_path}")
    data = bytearray(open(asar_path, "rb").read())
    if len(data) < 16:
        raise SystemExit("app.asar is too small")
    _, header_size, _, json_len = struct.unpack_from("<IIII", data, 0)
    header = json.loads(bytes(data[16 : 16 + json_len]).decode("utf-8"))
    try:
        entry = header["files"]["dist-electron"]["files"]["electron"]["files"]["main.js"]
    except KeyError as exc:
        raise SystemExit("main.js not found in app.asar; unsupported launcher layout") from exc
    base = 8 + header_size
    offset = base + int(entry["offset"])
    size = int(entry["size"])
    segment = bytes(data[offset : offset + size])
    if REP1 in segment and REP2 in segment:
        print("Launcher asar: already patched")
        return
    if ORIG1 not in segment or ORIG2 not in segment:
        raise SystemExit(
            "Unsupported Lunar launcher main.js. This patch is tested with Launcher 3.8.11-ow."
        )
    patched = segment.replace(ORIG1, REP1, 1).replace(ORIG2, REP2, 1)
    if len(patched) > len(segment):
        raise SystemExit("internal error: patched main.js grew unexpectedly")
    patched = patched.ljust(len(segment), b" ")
    backup = asar_path + ".backup"
    if not os.path.exists(backup):
        shutil.copy2(asar_path, backup)
    data[offset : offset + size] = patched
    with open(asar_path, "wb") as f:
        f.write(data)
    print("Launcher asar: patched offline account validation")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("app_dir", help="directory containing lunarclient binary and resources/app.asar")
    args = parser.parse_args()
    app_dir = os.path.abspath(os.path.expanduser(args.app_dir))
    patch_fuse(os.path.join(app_dir, "lunarclient"))
    patch_asar(os.path.join(app_dir, "resources", "app.asar"))


if __name__ == "__main__":
    main()
