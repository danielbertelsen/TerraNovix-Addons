#!/usr/bin/env bash
# Runs the Nordic Ruins test against a TerraNovix checkout (the real core, no Godot).
#   bash tests/kjor_tester.sh <terranovix-checkout>
# The engine is built once into /tmp/tnxlib (shared with the other addons' tests; a few minutes the first time).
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
python3 "$HERE/workshop_test.py"
make -s -C "$LIB" -j"$(nproc)" libtnx.a
g++ -std=c++17 -O1 -DTNX_BENCH -I"$CORE/native/src" -I"$CORE/native/lua" -I"$CORE/native/bench" "$HERE/ruins_test.cpp" "$LIB/libtnx.a" -o "$LIB/ruins_test" -lpthread
g++ -std=c++17 -O1 -DTNX_BENCH -I"$CORE/native/src" -I"$CORE/native/lua" -I"$CORE/native/bench" "$HERE/depths_test.cpp" "$LIB/libtnx.a" -o "$LIB/depths_test" -lpthread
"$LIB/depths_test" "$REPO" "$CORE"
for s in 1643506164 878579719; do "$LIB/depths_test" "$REPO" "$CORE" world $s 6 nordic_biomes nordic_building_blocks; done
pids=()
for s in 878579719 1 4242; do "$LIB/ruins_test" "$REPO" $s & pids+=($!); done
for p in "${pids[@]}"; do wait "$p"; done
