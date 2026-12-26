#!/bin/bash
# V2-PROG-017 step 7: the table of full against lasting health, over chains of up to 5 fights.
# Usage: scripts/risk-chain.sh <output folder> [chains per cell, default 12] [processes, default 6]
# Reads and writes only the output folder: its own HOME and test saves, so no real save is touched.
# Table meaning: docs/stories/v2-prog-017/step7-chains.md
set -euo pipefail
out=$(mkdir -p "$1" && cd "$1" && pwd); chains=${2:-12}; jobs=${3:-6}; root=$(cd "$(dirname "$0")/.." && pwd)
export out root GODOT="${GODOT:-godot}"
[ "$(uname)" = Darwin ] && [ -x /opt/homebrew/bin/godot ] && GODOT=/opt/homebrew/bin/godot
run() { # realm size first count
  local d="$out/$1-$2-$3"; mkdir -p "$d/home" "$d/saves"
  HOME="$d/home" ECHOES_TEST_SAVE_DIR="$d/saves/" RISK_PROBE_CHAIN=$4 RISK_PROBE_SEED_START=$3 RISK_PROBE_REALM=$1 RISK_PROBE_SIZE=$2 \
    perl -e 'alarm shift; exec @ARGV' 5400 "$GODOT" --headless --quit --path "$root" -- tests "=risk_probe" > "$d/log.txt" 2>&1 || true
}
export -f run
{ for ((s = 0; s < chains; s += 2)); do n=$((chains - s < 2 ? 1 : 2))
    for cell in "first 3" "first 5" "later 3" "later 5"; do echo "$cell $s $n"; done; done
  for ((s = 0; s < 25; s += 3)); do echo "lost 0 $s 3"; done
} | xargs -P "$jobs" -L 1 bash -c 'run "$@"' _
grep -h "❌" "$out"/*/log.txt || true
python3 "$root/scripts/risk_chain_table.py" "$out"
