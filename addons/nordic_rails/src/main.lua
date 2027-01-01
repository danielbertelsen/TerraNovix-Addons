-- Nordic Rails: gruvevogner på smale skinner (carts/) og brede tog spilleren bygger selv (trains/). Kurver, banefølging og
-- koblinger skjer i C++ i kjernen; Lua legger ruta og svarer på klikk. Det begge bruker, ligger i tracks.lua og switches.lua.
require("carts/rails")
require("carts/plates")
require("carts/cart")
require("trains/track")
require("trains/blocks")
require("trains/cars")
require("trains/couple")
require("trains/drive")
require("trains/cargo")
require("trains/bore_window")
require("switches")
require("recipes")
