#!/usr/bin/env bash
# Adanmış sunucuyu doğrudan çalıştırır.
# Kullanım: GODOT=/yol/godot server/run_server.sh [port]
set -e
GODOT="${GODOT:-godot}"
PORT="${1:-9080}"
cd "$(dirname "$0")/.."
[ -d .godot ] || "$GODOT" --headless --path . --import >/dev/null 2>&1 || true
exec "$GODOT" --headless --path . -- --server --port="$PORT"
