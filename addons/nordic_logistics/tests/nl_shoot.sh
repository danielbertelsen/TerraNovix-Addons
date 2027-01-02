#!/usr/bin/env bash
# Takes the pictures of nl_shoot.gd in the real game (needs a built game/bin and an imported project: tools/godot_oppsett.sh in TerraNovix).
#   bash tests/nl_shoot.sh <terranovix-checkout> <folder for the pictures>     (BARE=autocrafting: only that line, and a film of it)
set -euo pipefail
CORE=$(cd "${1:?gi stien til TerraNovix}" && pwd)
mkdir -p "${2:?gi mappa bildene skal i}"
OUT=$(cd "$2" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
GODOT="${GODOT:-/tmp/gd/Godot_v4.5-stable_linux.x86_64}"
export HOME=$(mktemp -d)
export XDG_DATA_HOME="$HOME/data" XDG_DOCUMENTS_DIR="$HOME/Documents"
export APPDATA="$XDG_DATA_HOME" # Windows bryr seg ikke om XDG: uten denne brukes mappa med dine egne addons og verdener
NAME=$(sed -n 's/^config\/name="\(.*\)"/\1/p' "$CORE/game/project.godot")
MODS="$XDG_DATA_HOME/godot/app_userdata/$NAME/mods"
mkdir -p "$MODS" "$XDG_DOCUMENTS_DIR"
for id in nordic_machines nordic_building_blocks nordic_logistics; do cp -r "$HERE/../../$id/src" "$MODS/$id"; done
cp -r "$HERE/nl_hook" "$MODS/nl_hook"
timeout "${TID:-300}" xvfb-run -a -s "-screen 0 ${STR:-1600x900}x24" "$GODOT" --audio-driver Dummy ${DRIVER:---rendering-driver vulkan} --resolution "${STR:-1600x900}" --path "$CORE/game" \
  --script "$HERE/nl_shoot.gd" -- --intern-server --innstillingsfil user://nl.cfg --bilder "$OUT" ${BARE:+--bare "$BARE"} > "$OUT/logg.txt" 2>&1 || true
grep -E "picture|SCRIPT ERROR|nordic_logistics.*(error|feil)|nl_hook|no block" "$OUT/logg.txt" || tail -5 "$OUT/logg.txt"
