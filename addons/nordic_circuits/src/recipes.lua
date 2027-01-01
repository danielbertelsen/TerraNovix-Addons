-- Oppskrifter på arbeidsbenken. Lampene farges med fargestoffene fra Nordic Farming hvis den er på.
local U = require("util")
local M = U.M

local function r(id, ing, count, pattern)
  local d = { id = M .. id, station = "base:workbench", result = { item = M .. id, count = count or 1 } }
  if pattern then -- the letters follow the ingredients: A is the first
    d.type, d.pattern, d.key = "shaped", pattern, {}
    for n, i in ipairs(ing) do d.key[string.char(64 + n)] = i[1] end
  else -- laid anywhere in the grid
    d.type, d.ingredients = "shapeless", {}
    for _, i in ipairs(ing) do d.ingredients[#d.ingredients + 1] = { item = i[1], count = i[2] } end
  end
  tnx.register_recipe(d)
end

local WIRE = M .. "wire"
r("wire", { { "base:copper_ingot", 1 } }, 8)
r("lever", { { "base:stone", 1 }, { "base:stick", 1 } }, 1, { "B", "A" })
r("stone_button", { { "base:stone", 1 } }, 2, { "A ", " A" })
r("wood_button", { { "#base:planks", 1 } }, 3, { "A A", " A " })
r("stone_plate", { { "base:stone", 2 } }, 1, { "AA" })
r("wood_plate", { { "#base:planks", 2 } }, 1, { "AA" })
r("tripwire", { { WIRE, 1 }, { "base:stick", 2 } }, 4)
r("and_gate", { { "base:stone", 3 }, { WIRE, 3 } })
r("or_gate", { { "base:stone", 3 }, { WIRE, 2 } })
r("not_gate", { { "base:stone", 3 }, { WIRE, 1 } })
r("rs_latch", { { "base:stone", 3 }, { WIRE, 4 } })
r("delay", { { "base:stone", 3 }, { WIRE, 1 }, { "base:stick", 1 } })
r("lamp_white", { { "base:glass", 1 }, { "base:torch", 1 }, { WIRE, 1 } })
r("piston", { { "#base:planks", 3 }, { "base:stone", 4 }, { "base:iron_ingot", 1 }, { WIRE, 1 } })
r("dispenser", { { "base:stone", 7 }, { WIRE, 1 }, { "base:stick", 1 } })
r("plc_cpu", { { "base:iron_ingot", 4 }, { "base:glass", 1 }, { M .. "and_gate", 2 }, { M .. "rs_latch", 2 } })
r("plc_psu", { { "base:iron_ingot", 4 }, { "base:copper_ingot", 3 }, { WIRE, 2 } })
r("io_module", { { "base:iron_ingot", 2 }, { M .. "or_gate", 1 }, { M .. "bundled", 1 } })
r("io_port", { { "base:iron_ingot", 2 }, { M .. "or_gate", 1 }, { WIRE, 1 } })
r("signal_hatch", { { "base:iron_ingot", 2 }, { M .. "and_gate", 1 }, { M .. "bundled", 1 } })
r("bus_connector", { { "base:iron_ingot", 1 }, { M .. "bus_cable", 2 } })
r("bus_radio", { { "base:iron_ingot", 2 }, { "base:copper_ingot", 2 }, { M .. "bus_connector", 1 } })
r("screen", { { "base:iron_ingot", 2 }, { "base:glass", 2 }, { WIRE, 2 } })
r("bus_cable", { { "base:copper_ingot", 1 }, { "base:wool", 1 } }, 8)
r("insulated_white", { { WIRE, 4 }, { "base:wool", 1 } }, 4)
r("bundled", { { "#" .. M .. "insulated", 6 }, { "base:wool", 1 } })

local insulated = {}
for c in U.sorted(WIRE_COLORS) do insulated[#insulated + 1] = M .. "insulated_" .. c end
tnx.add_to_tag(M .. "insulated", insulated)

local lamps = {}
for c in U.sorted(LAMP_COLORS) do lamps[#lamps + 1] = M .. "lamp_" .. c end
tnx.add_to_tag(M .. "lamps", lamps)
if tnx.mods.is_loaded("nordic_farming") then
  for c in U.sorted(LAMP_COLORS) do
    tnx.register_recipe({ id = M .. "dye_lamp_" .. c, type = "shapeless", station = "base:workbench",
      ingredients = { { item = "#" .. M .. "lamps", count = 1 }, { item = "nordic_farming:dye_" .. c, count = 1 } },
      result = { item = M .. "lamp_" .. c, count = 1 } })
    tnx.register_recipe({ id = M .. "dye_insulated_" .. c, type = "shapeless", station = "base:workbench",
      ingredients = { { item = "#" .. M .. "insulated", count = 4 }, { item = "nordic_farming:dye_" .. c, count = 1 } },
      result = { item = M .. "insulated_" .. c, count = 4 } })
  end
end
