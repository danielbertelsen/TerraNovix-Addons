#!/usr/bin/env bash
# Runs the Nordic Smithing tests against a TerraNovix checkout (the real mod engine, no Godot).
#   bash tests/kjor_tester.sh <terranovix-checkout>
# The engine is built once into /tmp/tnxlib (g++ over native/src/core, core/mod and lua; a few minutes the first time).
set -euo pipefail
CORE=$(cd "${1:?gi stien til TerraNovix}" && pwd)
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../../.." && pwd)
LIB=/tmp/tnxlib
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
g++ -std=c++17 -O1 -DTNX_BENCH -I"$CORE/native/src" -I"$CORE/native/lua" -I"$CORE/native/bench" "$HERE/smelter_test.cpp" "$LIB/libtnx.a" -o "$LIB/smelter_test" -lpthread
"$LIB/smelter_test" "$CORE" "$REPO"
"$LIB/smelter_test" "$CORE" "$REPO" ores
g++ -std=c++17 -O1 -DTNX_BENCH -I"$CORE/native/src" -I"$CORE/native/lua" -I"$CORE/native/bench" "$HERE/press_test.cpp" "$LIB/libtnx.a" -o "$LIB/press_test" -lpthread
"$LIB/press_test" "$CORE" "$REPO"
gcc -O1 -I"$CORE/native/lua" "$HERE/lua_host.c" "$LIB"/obj/lua/*.o -lm -o "$LIB/lua54"
"$LIB/lua54" "$HERE/test_window.lua" "$REPO/addons/nordic_smithing/src"
