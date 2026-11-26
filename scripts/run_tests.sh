#!/usr/bin/env bash
set -e
GODOT="${GODOT:-godot}"
"$GODOT" --headless -s res://scripts/run_tests.gd
echo "run_tests.sh passed"