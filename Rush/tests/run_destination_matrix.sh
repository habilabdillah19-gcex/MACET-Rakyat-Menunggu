#!/usr/bin/env bash
set -u
cd "$(dirname "$0")/.."
out="${1:-tests/destination_matrix}"
mkdir -p "$out"
# Separate user:// storage per process; do not race stage progress during headless checks.
for role in ambulans patwal; do for lv in $(seq 1 20); do printf "%s %s\n" "$role" "$lv"; done; done |
 xargs -P "${MATRIX_WORKERS:-3}" -n 2 bash -c '
 role="$1"; lv="$2"
 base=$(mktemp -d /tmp/tot-dmatrix.XXXXXX)
 mkdir -p "$base"/{data,cache,config}
 export XDG_DATA_HOME="$base/data" XDG_CACHE_HOME="$base/cache" XDG_CONFIG_HOME="$base/config"
 seed=$((17011+lv+${MATRIX_SEED_OFFSET:-0}))
 log="$0/${role}_${lv}.txt"
 timeout 70 godot --headless --path . -- --level-audit --destination-audit --matrix-audit --"$role" --level="$lv" --seed="$seed" > "$log" 2>&1
 code=$?
 printf "%s %s exit=%s\n" "$role" "$lv" "$code"
 [ $code -eq 0 ] || tail -4 "$log"
 rm -rf "$base"
 ' "$out"
