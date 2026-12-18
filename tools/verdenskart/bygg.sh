#!/usr/bin/env bash
# Bygger verdenskart (biomkart og snitt gjennom berget) mot kjernen i spillrepoet. Bare g++, ingen Godot.
#   bash tools/verdenskart/bygg.sh /sti/til/terranovix [/tmp/verdenskart] [kilde.cpp]
# Med kilde.cpp bygges et annet program mot de samme objektfilene (for eksempel en addons egen generatortest).
# Objektfilene til kjernen legges i /tmp/verdenskart.obj/ (eller $OBJ) og gjenbrukes neste gang (bygg på nytt med RENT=1).
set -euo pipefail
SPILL=${1:?"sti til spillrepoet (terranovix)"}
UT=${2:-/tmp/verdenskart}
KILDE=${3:-}
HER=$(cd "$(dirname "$0")" && pwd)
OBJ="${OBJ:-/tmp/verdenskart.obj}"
if [ "${RENT:-0}" = 1 ]; then rm -rf "$OBJ"; fi
mkdir -p "$OBJ"
N="$SPILL/native"
FLAGG=(-O2 -DTNX_BENCH -I"$N/src" -I"$N/lua")
bygg() { # kilde objekt
	local s=$1 o=$2
	[ -f "$o" ] && [ "$o" -nt "$s" ] && return 0
	case "$s" in
		*.c) gcc -O2 -I"$N/lua" -c "$s" -o "$o" ;;
		*) g++ -std=c++17 "${FLAGG[@]}" -c "$s" -o "$o" ;;
	esac
}

jobber=$(nproc)
# Alle .cpp under core (core/mod har undermapper fra TerraNovix PR 390) og Lua-kjernen.
for s in $(find "$N/src/core" -name '*.cpp' | sort) "$N"/lua/*.c; do
	r=${s#"$N"/}; r=${r//\//.}; o="$OBJ/${r%.*}.o"
	bygg "$s" "$o" &
	while [ "$(jobs -rp | wc -l)" -ge "$jobber" ]; do sleep 0.2; done
done
wait
g++ -std=c++17 "${FLAGG[@]}" -I"$N/bench" "${KILDE:-$HER/verdenskart.cpp}" -I"$HER" "$OBJ"/*.o -o "$UT" -lpthread
echo "bygget $UT"
