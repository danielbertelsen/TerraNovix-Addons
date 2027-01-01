#!/usr/bin/env bash
# Writes the raw log of everything the game knows with all addons on.
#   bash dump.sh <terranovix-checkout> <log file>   (needs tools/godot_oppsett.sh run in the checkout)
set -euo pipefail
CORE=$(cd "${1:?path to TerraNovix}" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
ADDONS=$(cd "$HERE/../../addons" && pwd)
GODOT="${GODOT:-/tmp/gd/Godot_v4.5-stable_linux.x86_64}"
export XDG_DATA_HOME=$(mktemp -d)
NAME=$(sed -n 's/^config\/name="\(.*\)"/\1/p' "$CORE/game/project.godot")
MODS="$XDG_DATA_HOME/godot/app_userdata/$NAME/mods"
mkdir -p "$MODS"
# ONLY="nordic_smithing nordic_machines" picks only those (name what they depend on too); unset: all
for d in "$ADDONS"/*/src; do
  id=$(basename "$(dirname "$d")")
  [ -z "${ONLY:-}" ] || [[ " $ONLY " == *" $id "* ]] && cp -r "$d" "$MODS/$id"
done
cp -r "$HERE/dump_hook" "$MODS/nx_dump"
[ -d "$CORE/game/.godot" ] || timeout 600 "$GODOT" --headless --path "$CORE/game" --import >/dev/null 2>&1 || true
timeout 400 "$GODOT" --headless --path "$CORE/game" --script "$HERE/dump.gd" -- --intern-server --innstillingsfil user://nx.cfg > "$2" 2>&1 || true
grep -q NXD_DONE "$2" || { echo "dump failed, see $2"; grep -E "SCRIPT ERROR|FEIL|ERROR" "$2" | head -20; exit 1; }
