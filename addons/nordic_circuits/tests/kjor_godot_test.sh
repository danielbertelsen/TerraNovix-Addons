#!/usr/bin/env bash
# Kjører nc_godot_test.gd mot et TerraNovix-repo med bygd game/bin (tools/godot_oppsett.sh) og importert prosjekt.
#   bash tests/kjor_godot_test.sh <terranovix-checkout>
set -euo pipefail
CORE=$(cd "${1:?gi stien til TerraNovix}" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
GODOT="${GODOT:-/tmp/gd/Godot_v4.5-stable_linux.x86_64}"
MODS=$(mktemp -d)
cp -r "$HERE/../src" "$MODS/nordic_circuits"
cd "$CORE" && timeout 300 "$GODOT" --headless --path game --script "$HERE/nc_godot_test.gd" -- "$MODS" 2>&1 | grep -E "  ok |FEIL|ALT OK|ERROR: \[mod|WARNING: \[mod|\[mod nordic|SCRIPT ERROR"
