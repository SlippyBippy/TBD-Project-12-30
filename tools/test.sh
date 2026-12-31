#!/usr/bin/env bash
# Imports the project, then runs each test file headless in its own process, in parallel.
# Non-zero exit on any failure or script error. --fixed-fps steps physics without real-time waits.
set -uo pipefail
cd "$(dirname "$0")/.."
export GODOT="${GODOT:-.godot-bin/godot}"
export OUT="$(mktemp -d)"; trap 'rm -rf "$OUT"' EXIT
"$GODOT" --headless --path . --import >"$OUT/import.log" 2>&1
if grep -E "SCRIPT ERROR|Parse Error|Failed to load script" "$OUT/import.log"; then echo "IMPORT FAILED"; exit 1; fi

run_one() {
	local name; name="$(basename "$1" .gd)"
	local log="$OUT/$name.log"
	# Separate user folders, so parallel runs cannot touch each other's files.
	XDG_DATA_HOME="$OUT/$name" "$GODOT" --headless --fixed-fps 60 --path . -s res://addons/gut/gut_cmdln.gd \
		-gtest="res://$1" -gexit >"$log" 2>&1
	local code=$?
	if [ $code -eq 0 ] && grep -q "All tests passed" "$log" && ! grep -qE "SCRIPT ERROR|Parse Error" "$log"; then
		echo "PASS $name ($(grep -E '^Passing Tests' "$log" | grep -oE '[0-9]+') tests, $(grep -E '^Time' "$log" | grep -oE '[0-9.]+s'))"
	else
		cat "$log"; echo "FAIL $name"; return 1
	fi
}
export -f run_one
find tests -name 'test_*.gd' | sort | xargs -P "$(nproc)" -I{} bash -c 'run_one {}'
CODE=$?
[ $CODE -eq 0 ] && echo "ALL TESTS PASSED" || echo "TESTS FAILED"
exit $CODE
