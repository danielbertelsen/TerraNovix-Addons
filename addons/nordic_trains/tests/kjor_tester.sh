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
"$LIB/trains_test" "$HERE/../src"
