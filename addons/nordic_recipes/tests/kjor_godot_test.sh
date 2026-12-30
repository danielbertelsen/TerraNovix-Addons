#!/usr/bin/env bash
# Kjører nr_godot_test.gd mot et TerraNovix-repo med bygd game/bin (tools/godot_oppsett.sh) og importert prosjekt.
#   bash tests/kjor_godot_test.sh <terranovix-checkout>
set -euo pipefail
CORE=$(cd "${1:?gi stien til TerraNovix}" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
GODOT="${GODOT:-/tmp/gd/Godot_v4.5-stable_linux.x86_64}"
MODS=$(mktemp -d)
cp -r "$HERE/../src" "$MODS/nordic_recipes"
cp -r "$HERE/nr_lock" "$MODS/nr_lock"
cd "$CORE"
timeout 120 "$GODOT" --headless --path game --script "$HERE/nr_godot_test.gd" -- "$MODS" 2>&1 | grep -E "  ok |FEIL|ALT OK|ERROR: \[mod|WARNING: \[mod|\[mod nordic|SCRIPT ERROR"
