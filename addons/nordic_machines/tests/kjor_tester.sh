#!/usr/bin/env bash
# Runs the Nordic Machines tests against a TerraNovix checkout (the real mod engine, no Godot).
#   bash tests/kjor_tester.sh <terranovix-checkout>
# The engine is built once into /tmp/tnxlib (g++ over native/src/core, core/mod and lua; a few minutes the first time).
set -euo pipefail
CORE=$(cd "${1:?gi stien til TerraNovix}" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../../.." && pwd)
LIB=/tmp/tnxlib
python3 "$CORE/tools/versjon.py" --skriv > /dev/null  # version.gen.h and api_version.gen.h
mkdir -p "$LIB"
cat > "$LIB/Makefile" <<MK
SRC=$CORE/native
CXX_SRCS=\$(shell find \$(SRC)/src/core -name '*.cpp')
C_SRCS=\$(filter-out \$(SRC)/lua/lua.c \$(SRC)/lua/luac.c,\$(wildcard \$(SRC)/lua/*.c))
OBJS=\$(patsubst \$(SRC)/%,obj/%,\$(CXX_SRCS:.cpp=.o)) \$(patsubst \$(SRC)/%,obj/%,\$(C_SRCS:.c=.o))
libtnx.a: \$(OBJS)
	ar rcs \$@ \$^
obj/%.o: \$(SRC)/%.cpp
	@mkdir -p \$(dir \$@); g++ -std=c++17 -O1 -DTNX_BENCH -I\$(SRC)/src -I\$(SRC)/lua -c \$< -o \$@
obj/%.o: \$(SRC)/%.c
	@mkdir -p \$(dir \$@); gcc -O1 -I\$(SRC)/lua -c \$< -o \$@
MK
make -s -C "$LIB" -j"$(nproc)" libtnx.a
OUT=$(mktemp -d)
build() { g++ -std=c++17 -O1 -DTNX_BENCH -I"$CORE/native/src" -I"$CORE/native/lua" -I"$CORE/native/bench" "$HERE/$1.cpp" "$LIB/libtnx.a" -o "$LIB/$1" -lpthread; }
(build parts_test && "$LIB/parts_test" "$REPO" >"$OUT/0" 2>&1 || touch "$OUT/0.feil") &
build chimney_test
for part in 1 2; do ("$LIB/chimney_test" "$CORE" "$REPO" $part >"$OUT/$part" 2>&1 || touch "$OUT/$part.feil") & done
wait
cat "$OUT"/[012]
! ls "$OUT"/*.feil >/dev/null 2>&1
