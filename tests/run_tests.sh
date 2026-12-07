#!/usr/bin/env bash
# Kullanım: GODOT=/path/to/godot tests/run_tests.sh
set -e
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . -s res://tests/test_rules.gd
"$GODOT" --headless --path . -s res://tests/test_sim.gd
"$GODOT" --headless --path . -s res://tests/test_101.gd
