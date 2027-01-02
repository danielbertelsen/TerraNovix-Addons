#!/usr/bin/env bash
# Nordic Enemies in the real game. Needs a built game/bin and an imported project (tools/godot_oppsett.sh in TerraNovix).
#   bash tests/kjor_godot_test.sh <terranovix-checkout>
# Uses its own home folder, so worlds and settings on the machine are left alone.
set -euo pipefail
CORE=$(cd "${1:?gi stien til TerraNovix}" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
GODOT="${GODOT:-/tmp/gd/Godot_v4.5-stable_linux.x86_64}"
export HOME=$(mktemp -d)
export XDG_DATA_HOME="$HOME/data"
export APPDATA="$XDG_DATA_HOME" # Windows bryr seg ikke om XDG: uten denne brukes mappa med dine egne addons og verdener
NAME=$(sed -n 's/^config\/name="\(.*\)"/\1/p' "$CORE/game/project.godot")
MODS="$XDG_DATA_HOME/godot/app_userdata/$NAME/mods"
mkdir -p "$MODS"
cp -r "$HERE/../src" "$MODS/nordic_enemies"
if [ "${TEST:-}" = ne_camp_test.gd ]; then
  cp -r "$HERE/../../nordic_ruins/src" "$MODS/nordic_ruins"
  cp -r "$HERE/ne_hook" "$MODS/ne_hook" # only for this test: moves the player to a camp
fi
if [ "${TEST:-}" = ne_horde_test.gd ]; then
  cp -r "$HERE/ne_reg_hook" "$MODS/ne_reg_hook" # only for this test: another addon in the registers
fi
if [ "${TEST:-}" = ne_grave_test.gd ]; then
  cp -r "$HERE/../../nordic_ruins/src" "$MODS/nordic_ruins"
  cp -r "$HERE/ne_grave_hook" "$MODS/ne_grave_hook" # only for this test: moves the player to a grave
fi
LOG="${LOG:-$HOME/logg.txt}"
( while sleep 3; do if grep -q "SCRIPT ERROR" "$LOG" 2>/dev/null; then sleep 2; pkill -f -- "--script $HERE/${TEST:-ne_test.gd}" || true; break; fi; done ) &
VAKT=$!
trap 'kill $VAKT 2>/dev/null || true' EXIT
timeout "${TID:-600}" "$GODOT" --headless --path "$CORE/game" --script "$HERE/${TEST:-ne_test.gd}" -- --intern-server --innstillingsfil user://ne.cfg 2>&1 |
  tee "$LOG" | grep -E "^  (ok|FEIL)|ALT OK|FEIL$|SCRIPT ERROR|nordic_enemies|ne_hook|ne_grave_hook|nøkken|varulv" || true
! grep -qE "FEIL|SCRIPT ERROR|\[mod nordic_enemies.*(error|feil)" "$LOG" && grep -q "ALT OK" "$LOG"
