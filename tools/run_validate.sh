#!/usr/bin/env bash
# Runs the headless validators and fails on any engine-reported script error.
# Usage: GODOT=/path/to/godot4 tools/run_validate.sh
set -u
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
python3 tools/static_check.py || exit 1
status=0
for script in res://demo/validate.gd res://demo/unit_tests.gd; do
  echo "== $script"
  out="$("$GODOT" --headless --path . --script "$script" 2>&1)"
  code=$?
  echo "$out" | tail -n 25
  if [ $code -ne 0 ] || echo "$out" | grep -qE "SCRIPT ERROR|Parse Error|ERROR:"; then
    echo "!! $script FAILED"; status=1
  fi
done
exit $status
