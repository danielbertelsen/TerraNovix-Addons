#!/usr/bin/env bash
# Kjører tests/trains_test.cpp mot et TerraNovix-repo (den ekte mod-motoren, ingen Godot).
#   bash tests/kjor_tester.sh <terranovix-checkout>
# Motoren bygges én gang av tools/kjernetester.sh og ligger i /tmp/tnt_kjerne.
set -euo pipefail
CORE=$(cd "${1:?gi stien til TerraNovix}" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
LIB=${UT:-/tmp/tnt_kjerne}
[ -f "$LIB/libkjerne.a" ] || UT="$LIB" BEHOLD=1 bash "$CORE/tools/kjernetester.sh" curve_rail_test
cd "$CORE/native"
g++ -std=c++17 -O1 -DTNX_BENCH -Isrc -Ilua -Ibench "$HERE/trains_test.cpp" "$LIB/libkjerne.a" -lpthread -o "$LIB/trains_test"
OUT=$(mktemp -d)
for part in 1 2 3 4 5; do ("$LIB/trains_test" "$HERE/../src" $part >"$OUT/$part" 2>&1 || touch "$OUT/$part.feil") & done
wait
cat "$OUT"/[1-5]
! ls "$OUT"/*.feil >/dev/null 2>&1
