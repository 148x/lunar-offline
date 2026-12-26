#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$DIR/.." && pwd)"
PORT="${PORT:-443}"
BIND="${BIND:-0.0.0.0}"
JAVA="${JAVA:-java}"
CP="$DIR/out:$ROOT/dist/lunar.jar"
CERT="${CERT:-$ROOT/dist/certs/server.p12}"
RUN="$DIR/run"
PIDFILE="$RUN/backend.pid"

if ! command -v "$JAVA" >/dev/null 2>&1; then
    echo "java not found on PATH; install Java 17+ or set JAVA=/path/to/java" >&2
    exit 1
fi
if [ ! -f "$ROOT/dist/lunar.jar" ]; then
    echo "missing $ROOT/dist/lunar.jar" >&2
    exit 1
fi
if [ ! -f "$CERT" ]; then
    echo "missing $CERT" >&2
    exit 1
fi

mkdir -p "$RUN"
if [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
    echo "LunarFake already running (pid $(cat "$PIDFILE"))"
    exit 0
fi
rm -f "$PIDFILE"

nohup "$JAVA" ${JAVA_OPTS:-} -cp "$CP" LunarFake "$PORT" "$CERT" prometheus "$RUN/record.txt" "$BIND" \
    >"$RUN/backend.log" 2>&1 &
PID=$!
echo "$PID" >"$PIDFILE"

for _ in $(seq 1 40); do
    if ! kill -0 "$PID" 2>/dev/null; then
        echo "LunarFake exited during startup; log:" >&2
        cat "$RUN/backend.log" >&2
        exit 1
    fi
    if (echo >"/dev/tcp/127.0.0.1/$PORT") >/dev/null 2>&1; then
        echo "LunarFake listening on $BIND:$PORT (pid $PID)"
        echo "log: $RUN/backend.log"
        echo "record: $RUN/record.txt"
        exit 0
    fi
    sleep 0.25
done

echo "LunarFake did not open port $PORT within 10s; log:" >&2
cat "$RUN/backend.log" >&2
exit 1
