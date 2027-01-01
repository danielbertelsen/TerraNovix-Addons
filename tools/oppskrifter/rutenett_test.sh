#!/usr/bin/env bash
# Lays every grid recipe in the real crafting grid, all addons on, and checks the result (rutenett_test.gd).
#   bash rutenett_test.sh <terranovix-checkout> [log file]   (needs tools/godot_oppsett.sh run in the checkout)
set -euo pipefail
CORE=$(cd "${1:?path to TerraNovix}" && pwd)
LOG="${2:-/tmp/rutenett_test.log}"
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
[ -d "$CORE/game/.godot" ] || timeout 600 "$GODOT" --headless --path "$CORE/game" --import >/dev/null 2>&1 || true
timeout 400 "$GODOT" --headless --path "$CORE/game" --script "$HERE/rutenett_test.gd" -- --intern-server --innstillingsfil user://nx.cfg > "$LOG" 2>&1 || true
grep -q RUTENETT_DONE "$LOG" || { echo "test did not finish, see $LOG"; grep -E "SCRIPT ERROR|FEIL|ERROR" "$LOG" | head -20; exit 1; }
grep "^RUTENETT" "$LOG" | grep -v DONE
! grep -q "RUTENETT FEIL" "$LOG"
