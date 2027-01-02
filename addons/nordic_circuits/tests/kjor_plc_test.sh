#!/usr/bin/env bash
# Kjører plc_spill_test.gd i det ekte spillet (bygd game/bin og importert prosjekt: tools/godot_oppsett.sh i TerraNovix).
#   bash tests/kjor_plc_test.sh <terranovix-checkout> [mappe for bilder]
#   TEST=machines_spill_test bash tests/kjor_plc_test.sh ..   (styringslukene på alle maskinene)
#   TEST=hatch_spill_test bash tests/kjor_plc_test.sh ..   (styringslukene på reaktoren i Nordic Nuclear)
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
for id in nordic_ores nordic_machines nordic_logistics nordic_power nordic_farming nordic_nuclear nordic_oil nordic_rails nordic_circuits; do cp -r "$HERE/../../$id/src" "$MODS/$id"; done
[ "${TEST:-}" = hatch_spill_test ] && cp -r "$HERE/../../nordic_nuclear/tests/probe" "$MODS/nuclear_probe"
[ "${TEST:-}" = machines_spill_test ] && cp -r "$HERE/machines_probe" "$MODS/machines_probe"
RUN=("$GODOT" --headless)
EXTRA=()
if [ -n "${2:-}" ]; then
  mkdir -p "$2"
  RUN=(xvfb-run -a -s "-screen 0 1600x900x24" "$GODOT" --rendering-driver vulkan)
  EXTRA=(--bilder "$(cd "$2" && pwd)")
fi
timeout "${TID:-300}" "${RUN[@]}" --path "$CORE/game" --script "$HERE/${TEST:-plc_spill_test}.gd" -- --intern-server --innstillingsfil user://plc.cfg "${EXTRA[@]}" 2>&1 |
  tee "$XDG_DATA_HOME/logg.txt" | grep -E "  ok |  FEIL|  spilleren|  kan |ALT OK|FEIL$|\[mod nordic|SCRIPT ERROR|plassholderfarge.*nordic_circuits" || true
! grep -qE "FEIL|SCRIPT ERROR|plassholderfarge.*nordic_circuits" "$XDG_DATA_HOME/logg.txt" && grep -q "ALT OK" "$XDG_DATA_HOME/logg.txt"
