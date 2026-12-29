#!/usr/bin/env bash
# Kjører tests/minecarts_test.cpp mot et TerraNovix-repo (den ekte mod-motoren, ingen Godot).
#   bash tests/kjor_tester.sh <terranovix-checkout> [addonens src-mappe]
# Motoren bygges én gang av tools/kjernetester.sh og ligger i /tmp/tnt_kjerne.
set -euo pipefail
CORE=$(cd "${1:?gi stien til TerraNovix}" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
SRC=$(cd "${2:-$HERE/../src}" && pwd)
LIB=${UT:-/tmp/tnt_kjerne}
[ -f "$LIB/libkjerne.a" ] || UT="$LIB" BEHOLD=1 bash "$CORE/tools/kjernetester.sh" curve_rail_test
cd "$CORE/native"
g++ -std=c++17 -O1 -DTNX_BENCH -Isrc -Ilua -Ibench "$HERE/minecarts_test.cpp" "$LIB/libkjerne.a" -lpthread -o "$LIB/minecarts_test"
"$LIB/minecarts_test" "$SRC"
