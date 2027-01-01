#!/usr/bin/env bash
# Kjører tests/minecarts_test.cpp og tests/trains_test.cpp mot et TerraNovix-repo (den ekte mod-motoren, ingen Godot).
#   bash tests/kjor_tester.sh <terranovix-checkout>
# Motoren bygges én gang av tools/kjernetester.sh og ligger i /tmp/tnt_kjerne.
set -euo pipefail
CORE=$(cd "${1:?gi stien til TerraNovix}" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
LIB=${UT:-/tmp/tnt_kjerne}
[ -f "$LIB/libkjerne.a" ] || UT="$LIB" BEHOLD=1 bash "$CORE/tools/kjernetester.sh" curve_rail_test
cd "$CORE/native"
OUT=$(mktemp -d)
for name in minecarts_test trains_test; do
  g++ -std=c++17 -O1 -DTNX_BENCH -Isrc -Ilua -Ibench "$HERE/$name.cpp" "$LIB/libkjerne.a" -lpthread -o "$OUT/$name" & pids+=($!)
done
for p in "${pids[@]}"; do wait "$p"; done
("$OUT/minecarts_test" "$HERE/../src" >"$OUT/0" 2>&1 || touch "$OUT/0.feil") &
for part in 1 2 3 4 5 6; do ("$OUT/trains_test" "$HERE/../src" $part >"$OUT/$part" 2>&1 || touch "$OUT/$part.feil") & done
wait
cat "$OUT"/[0-6]
! ls "$OUT"/*.feil >/dev/null 2>&1
