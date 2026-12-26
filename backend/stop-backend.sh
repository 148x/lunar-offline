#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PIDFILE="$DIR/run/backend.pid"
if [ ! -f "$PIDFILE" ]; then
    echo "LunarFake not running (no pid file)"
    exit 0
fi
PID="$(cat "$PIDFILE")"
if kill -0 "$PID" 2>/dev/null; then
    kill "$PID"
    for _ in $(seq 1 20); do
        kill -0 "$PID" 2>/dev/null || break
        sleep 0.25
    done
    kill -0 "$PID" 2>/dev/null && kill -9 "$PID" 2>/dev/null || true
    echo "stopped LunarFake (pid $PID)"
else
    echo "LunarFake was not running (stale pid $PID)"
fi
rm -f "$PIDFILE"
