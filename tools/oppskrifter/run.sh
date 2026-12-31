#!/usr/bin/env bash
# The recipe overview (punkt 782). Run again when the addons change:
#   bash tools/oppskrifter/run.sh <terranovix-checkout> [out folder]
# Needs a built checkout (bash tools/godot_oppsett.sh there). pip install scipy numpy for the loop search.
set -euo pipefail
CORE=$(cd "${1:?path to TerraNovix}" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=${2:-/tmp/oppskrifter}
mkdir -p "$OUT"
bash "$HERE/dump.sh" "$CORE" "$OUT/dump.log"
python3 "$HERE/analyze.py" "$CORE" "$OUT/dump.log" "$OUT"
echo "priser: $OUT/priser.csv   funn: $OUT/funn.json"
