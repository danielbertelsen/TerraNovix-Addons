#!/usr/bin/env bash
# Kjører nt_spill_test.gd i det ekte spillet (bygd game/bin og importert prosjekt: tools/godot_oppsett.sh i TerraNovix).
#   bash tests/kjor_tog_spill_test.sh <terranovix-checkout> [mappe for bilder]
# TEST=nt_bore_spill_test.gd kjører tunnelboren i stedet for togene.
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
cp -r "$HERE/../src" "$MODS/nordic_rails"
cp -r "$HERE/../../nordic_power/src" "$MODS/nordic_power" # 22 kV-klemma til mateskapet
cp -r "$HERE/../../nordic_machines/src" "$MODS/nordic_machines" # Nordic Power trenger den
mkdir -p "$MODS/gen"
echo '{ "format": 1, "id": "gen", "name": "gen", "version": "1.0.0", "api": "1.206", "runtime": "lua", "main": "main.lua" }' >"$MODS/gen/mod.json"
cat >"$MODS/gen/main.lua" <<'LUA'
tnx.register_block({ id = "gen:source", color = "#ffffff" })
tnx.register_grid_node({ block = "gen:source", resource = "tnx:power", role = "source", voltage = 22000, rate = 300000 })
LUA
RUN=("$GODOT" --headless)
EXTRA=()
if [ -n "${2:-}" ]; then
  mkdir -p "$2"
  RUN=(xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --rendering-driver vulkan)
  EXTRA=(--bilder "$(cd "$2" && pwd)")
fi
timeout "${TID:-300}" "${RUN[@]}" --path "$CORE/game" --script "$HERE/${TEST:-nt_spill_test.gd}" -- --intern-server --innstillingsfil user://nt.cfg "${EXTRA[@]}" 2>&1 |
  tee "$XDG_DATA_HOME/logg.txt" | grep -E "  ok |  FEIL|  spilleren|ALT OK|FEIL$|\[mod nordic|SCRIPT ERROR|som ikke finnes" || true
! grep -qE "FEIL|SCRIPT ERROR|som ikke finnes" "$XDG_DATA_HOME/logg.txt" && grep -q "ALT OK" "$XDG_DATA_HOME/logg.txt"
