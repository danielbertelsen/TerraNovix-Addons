#!/usr/bin/env bash
# Runs the Nordic Villages test against a TerraNovix checkout (the real generator, no Godot).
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
make -s -C "$LIB" -j"$(nproc)" libtnx.a
g++ -std=c++17 -O1 -DTNX_BENCH -I"$CORE/native/src" -I"$CORE/native/lua" -I"$CORE/native/bench" "$HERE/village_test.cpp" "$LIB/libtnx.a" -o "$LIB/village_test" -lpthread
# The five parts at the same time
FAIL=0
for i in 0 1 2 3 4; do "$LIB/village_test" "$REPO" "$i" > "$LIB/village_$i.log" 2>&1 & PIDS[i]=$!; done
for i in 0 1 2 3 4; do wait "${PIDS[i]}" || FAIL=1; cat "$LIB/village_$i.log"; done
exit $FAIL
