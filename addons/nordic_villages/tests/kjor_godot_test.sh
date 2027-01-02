#!/usr/bin/env bash
# Kjører nv_spill_test.gd i det ekte spillet (bygd game/bin og importert prosjekt: tools/godot_oppsett.sh i TerraNovix).
#   bash tests/kjor_godot_test.sh <terranovix-checkout> [mappe for bilder]
#   TEST=nv_raid_test.gd ADDONS=nordic_enemies  røverangrepet
#   ADDONS=nordic_farming,nordic_ruins  andre addons fra repoet som skal være med
# Bruker sin egen datamappe, så verdener og innstillinger på maskinen røres ikke.
set -euo pipefail
CORE=$(cd "${1:?gi stien til TerraNovix}" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
GODOT="${GODOT:-/tmp/gd/Godot_v4.5-stable_linux.x86_64}"
export XDG_DATA_HOME=$(mktemp -d)
export APPDATA="$XDG_DATA_HOME" # Windows bryr seg ikke om XDG: uten denne brukes mappa med dine egne addons og verdener
NAME=$(sed -n 's/^config\/name="\(.*\)"/\1/p' "$CORE/game/project.godot")
MODS="$XDG_DATA_HOME/godot/app_userdata/$NAME/mods"
mkdir -p "$MODS"
ADDONS="${ADDONS:-}"
for id in nordic_villages ${ADDONS//,/ }; do cp -r "$HERE/../../$id/src" "$MODS/$id"; done
cp -r "$HERE/probe" "$MODS/nv_probe"
RUN=("$GODOT" --headless)
EXTRA=(--addons "${ADDONS:-}")
if [ -n "${2:-}" ]; then
  mkdir -p "$2"
  RUN=(xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --rendering-driver vulkan)
  EXTRA+=(--bilder "$(cd "$2" && pwd)")
fi
LOG="${LOG:-$XDG_DATA_HOME/logg.txt}"
timeout "${TID:-600}" "${RUN[@]}" --path "$CORE/game" --script "$HERE/${TEST:-nv_spill_test.gd}" -- --intern-server --innstillingsfil user://nv.cfg "${EXTRA[@]}" 2>&1 |
  tee "$LOG" | grep -E "^  (ok|FEIL|  |[a-zæøå])|ALT OK|FEIL$|\[mod nordic_v|\[mod nordic_e|SCRIPT ERROR|som ikke finnes" || true
! grep -qE "FEIL|SCRIPT ERROR|som ikke finnes|nordic_villages.*unknown" "$LOG" && grep -q "ALT OK" "$LOG"
