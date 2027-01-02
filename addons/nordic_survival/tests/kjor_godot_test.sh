#!/usr/bin/env bash
# Kjører survival_spill_test.gd i det ekte spillet (bygd game/bin og importert prosjekt: tools/godot_oppsett.sh i TerraNovix).
#   bash tests/kjor_godot_test.sh <terranovix-checkout> [mappe for bilder]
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
cp -r "$HERE/../src" "$MODS/nordic_survival"
cp -r "$HERE/probe" "$MODS/survival_probe"
cp -r "$HERE/../../nordic_ruins/src" "$MODS/nordic_ruins"
RUN=("$GODOT" --headless)
EXTRA=(${BARE_MAT:+--bare-mat} ${BARE_ROYK:+--bare-royk} ${BARE_VINDU:+--bare-vindu})
if [ -n "${2:-}" ]; then
  mkdir -p "$2"
  RUN=(xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --rendering-driver vulkan)
  EXTRA+=(--bilder "$(cd "$2" && pwd)")
fi
timeout "${TID:-600}" "${RUN[@]}" --path "$CORE/game" --script "$HERE/survival_spill_test.gd" -- --innstillingsfil user://ns.cfg --intern-server "${EXTRA[@]}" 2>&1 |
  tee "$XDG_DATA_HOME/logg.txt" | grep -E "  ok |  FEIL|ALT OK|FEIL$|\[mod nordic|\[mod surv|SCRIPT ERROR|som ikke finnes" || true
! grep -qE "FEIL|SCRIPT ERROR|som ikke finnes" "$XDG_DATA_HOME/logg.txt" && grep -q "ALT OK" "$XDG_DATA_HOME/logg.txt"
