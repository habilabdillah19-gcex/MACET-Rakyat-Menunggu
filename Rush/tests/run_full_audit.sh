#!/usr/bin/env bash
# Run the 40 complete fictional stage-role QA passes; isolated save data per invocation.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$(mktemp -d)}"
mkdir -p "$OUT"
for level in $(seq 1 20); do
 for role in warga patwal; do
  WORK="$OUT/${role}_${level}"
  mkdir -p "$WORK"/{data,cache,config}
  XDG_DATA_HOME="$WORK/data" XDG_CACHE_HOME="$WORK/cache" XDG_CONFIG_HOME="$WORK/config" godot --headless --path "$ROOT" -- --level-audit --full-run --"$role" --level="$level" > "$OUT/${role}_${level}.log" 2>&1
  grep FULL_RUN_RESULT "$OUT/${role}_${level}.log"
 done
done
