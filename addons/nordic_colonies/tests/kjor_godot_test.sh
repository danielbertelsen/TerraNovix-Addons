#!/usr/bin/env bash
# Setter alle byggene i structures/ inn i byggeverkstedet i det ekte spillet og sammenligner hver celle med fila.
# Trenger bygd game/bin og importert prosjekt (tools/godot_oppsett.sh i TerraNovix).
#   bash tests/kjor_godot_test.sh <terranovix-checkout> [mappe for bilder]
#   BIOMES=1 TEST=nc_biomes_test.gd bash tests/kjor_godot_test.sh <terranovix-checkout>   alle byggene finnes med Nordic Biomes (og uten BIOMES)
#   FARMING=1 TEST=nc_farm_test.gd bash tests/kjor_godot_test.sh <terranovix-checkout>   bonden med Nordic Farming (og uten FARMING); nc_colony_test.gd prøver maten
#   LOGISTICS=1 TEST=nc_storage_test.gd bash tests/kjor_godot_test.sh <terranovix-checkout>   maten ligger i en skuff fra Nordic Logistics (ADDONS=mappe: hent den derfra)
#   ORES=1 TEST=nc_machine_test.gd bash tests/kjor_godot_test.sh <terranovix-checkout>   knuseren og smelteverket
#   TEST=nc_colony_test.gd bash tests/kjor_godot_test.sh <terranovix-checkout>   kolonien: rådhus, senger, innflytting, natt
# Bruker sin egen hjemmemappe, så verdener, innstillinger og strukturer på maskinen røres ikke.
set -euo pipefail
CORE=$(cd "${1:?gi stien til TerraNovix}" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
PACK=$(mktemp -d)
python3 "$HERE/../tools/pack.py" "$PACK"
for f in structures.lua plans.lua; do cmp -s "$PACK/$f" "$HERE/../src/$f" || { echo "FEIL: src/$f er ikke laget av structures/ (kjør tools/pack.py src)"; exit 1; }; done
GODOT="${GODOT:-/tmp/gd/Godot_v4.5-stable_linux.x86_64}"
export HOME=$(mktemp -d)
export XDG_DATA_HOME="$HOME/data" XDG_DOCUMENTS_DIR="$HOME/Documents"
export APPDATA="$XDG_DATA_HOME" # Windows bryr seg ikke om XDG: uten denne brukes mappa med dine egne addons og verdener
NAME=$(sed -n 's/^config\/name="\(.*\)"/\1/p' "$CORE/game/project.godot")
MODS="$XDG_DATA_HOME/godot/app_userdata/$NAME/mods"
mkdir -p "$MODS" "$XDG_DOCUMENTS_DIR"
for id in nordic_villages nordic_building_blocks nordic_colonies; do cp -r "$HERE/../../$id/src" "$MODS/$id"; done
if [ "${BIOMES:-}" = 1 ]; then cp -r "$HERE/../../nordic_biomes/src" "$MODS/nordic_biomes"; fi
if [ "${FARMING:-}" = 1 ]; then cp -r "$HERE/../../nordic_farming/src" "$MODS/nordic_farming"; fi
if [ "${LOGISTICS:-}" = 1 ]; then for id in nordic_machines nordic_logistics; do cp -r "${ADDONS:-$HERE/../..}/$id/src" "$MODS/$id"; done; fi
if [ "${ORES:-}" = 1 ]; then for id in nordic_machines nordic_ores nordic_smithing; do cp -r "$HERE/../../$id/src" "$MODS/$id"; done; fi
cp -r "$HERE/nc_hook" "$MODS/nc_hook" # bare for kolonitesten: gjør innbyggerne sultne eller kalde
RUN=("$GODOT" --headless)
EXTRA=()
if [ "${FARMING:-}" = 1 ]; then EXTRA=(--farming); fi
if [ -n "${2:-}" ]; then
  mkdir -p "$2"
  RUN=(xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --rendering-driver vulkan)
  EXTRA+=(--bilder "$(cd "$2" && pwd)")
fi
LOG="${LOG:-$HOME/logg.txt}"
# En skriptfeil stopper testskriptet, men spillet går videre til tidsgrensa: stopp det med en gang, så testen feiler straks.
( while sleep 3; do if grep -q "SCRIPT ERROR" "$LOG" 2>/dev/null; then sleep 2; pkill -f -- "--script $HERE/${TEST:-nc_spill_test.gd}" || true; break; fi; done ) &
VAKT=$!
trap 'kill $VAKT 2>/dev/null || true' EXIT
timeout "${TID:-900}" "${RUN[@]}" --path "$CORE/game" --script "$HERE/${TEST:-nc_spill_test.gd}" -- --intern-server --innstillingsfil user://nc.cfg --strukturer "$HERE/../structures" "${EXTRA[@]}" 2>&1 |
  tee "$LOG" | grep -E "^  (ok|FEIL|[a-zæøå])|ALT OK|FEIL$|SCRIPT ERROR|\[mod nordic_c" || true
! grep -qE "FEIL|SCRIPT ERROR|nordic_colonies.*(error|feil)" "$LOG" && grep -q "ALT OK" "$LOG"
