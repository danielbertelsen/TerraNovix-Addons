// A small Lua 5.4 host for tests/test_window.lua: the libraries the TerraNovix checkout has (no os, io or package).
#include "lua.h"
#include "lualib.h"
#include "lauxlib.h"
#include <stdio.h>
static const luaL_Reg libs[] = { {LUA_GNAME, luaopen_base}, {LUA_TABLIBNAME, luaopen_table},
  {LUA_STRLIBNAME, luaopen_string}, {LUA_MATHLIBNAME, luaopen_math}, {NULL, NULL} };
int main(int argc, char **argv) {
  lua_State *L = luaL_newstate();
  for (const luaL_Reg *l = libs; l->func; l++) { luaL_requiref(L, l->name, l->func, 1); lua_pop(L, 1); }
  lua_newtable(L); for (int i = 2; i < argc; i++) { lua_pushstring(L, argv[i]); lua_rawseti(L, -2, i - 1); } lua_setglobal(L, "arg");
  if (luaL_dofile(L, argv[1]) != LUA_OK) { fprintf(stderr, "%s\n", lua_tostring(L, -1)); return 1; }
  return 0;
}
