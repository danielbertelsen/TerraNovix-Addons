#!/usr/bin/env bash
# Kjører tests/boats_test.cpp mot et TerraNovix-repo (den ekte mod-motoren, ingen Godot).
#   bash tests/kjor_tester.sh <terranovix-checkout>
# Motoren bygges én gang av tools/kjernetester.sh og ligger i /tmp/tnb_kjerne.
set -euo pipefail
CORE=$(cd "${1:?gi stien til TerraNovix}" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
LIB=${UT:-/tmp/tnb_kjerne}
[ -f "$LIB/libkjerne.a" ] || UT="$LIB" BEHOLD=1 bash "$CORE/tools/kjernetester.sh" flood_test
cd "$CORE/native"
g++ -std=c++17 -O1 -DTNX_BENCH -Isrc -Ilua -Ibench "$HERE/boats_test.cpp" "$LIB/libkjerne.a" -lpthread -o "$LIB/boats_test"
OUT=$(mktemp -d)
for part in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18; do ("$LIB/boats_test" "$HERE/../src" $part >"$OUT/$part" 2>&1 || touch "$OUT/$part.feil") & done
wait
for part in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18; do cat "$OUT/$part"; done
! ls "$OUT"/*.feil >/dev/null 2>&1
