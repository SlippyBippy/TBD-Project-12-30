#!/usr/bin/env bash
# Headless swarm benchmark. Cases run one at a time so they do not disturb each other's timing.
# Usage: tools/bench.sh [approaches] [counts]   e.g. tools/bench.sh "staggered" "200 300"
set -euo pipefail
cd "$(dirname "$0")/.."
LOG="$(mktemp)"; trap 'rm -f "$LOG"' EXIT
GODOT="${GODOT:-.godot-bin/godot}"
"$GODOT" --headless --path . --import >/dev/null 2>&1
echo "approach,enemies,frame_mean_ms,frame_p95_ms,frame_p99_ms,step_mean_ms,step_p95_ms,step_p99_ms,end_distance_m"
run() { "$GODOT" --headless --fixed-fps 60 --path . res://benchmarks/swarm_bench.tscn -- "$1" "$2" 2>&1 | tee "$LOG" | grep '^ROW' | cut -d, -f2- || { cat "$LOG"; exit 1; }; }
run none 0
for a in ${1:-nodes packed staggered}; do for n in ${2:-100 200 300 500}; do run "$a" "$n"; done; done
