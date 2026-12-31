#!/usr/bin/env bash
# Runs the Nordic Nuclear tests against a TerraNovix checkout (the real mod engine, no Godot).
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
g++ -std=c++17 -O1 -DTNX_BENCH -I"$CORE/native/src" -I"$CORE/native/lua" -I"$CORE/native/bench" "$HERE/nuclear_test.cpp" "$LIB/libtnx.a" -o "$LIB/nuclear_test" -lpthread
OUT=$(mktemp -d)
for part in 1 2 3 4 5 6 7 8 9 10 11; do ("$LIB/nuclear_test" "$CORE" "$REPO" $part >"$OUT/$part" 2>&1 || touch "$OUT/$part.feil") & done
wait
for part in 1 2 3 4 5 6 7 8 9 10 11; do cat "$OUT/$part"; done
! ls "$OUT"/*.feil >/dev/null 2>&1
