local M = "nordic_rails:"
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
-- Gruvevogner
r("rail", { { "base:iron_ingot", 3 }, { "base:stick", 1 } }, 16)
r("rail_tool", { { "base:iron_ingot", 2 }, { M .. "rail", 4 } })
r("minecart", { { "base:iron_ingot", 5 } }, 1, { "A A", "AAA" })
r("powered_rail", { { "base:gold_ingot", 1 }, { "base:copper_ingot", 2 }, { "base:iron_ingot", 1 } }, 4)
r("brake_rail", { { "base:iron_ingot", 2 }, { "base:stick", 1 } }, 4, { "ABA" })
r("detector_rail", { { "base:iron_ingot", 1 }, { "base:copper_ingot", 1 }, { "base:stone", 1 } }, 4)
r("chest_minecart", { { M .. "minecart", 1 }, { "base:chest", 1 } })
r("switch_motor", { { "base:iron_ingot", 2 }, { "base:copper_ingot", 1 } })
r("cart_hook", { { "base:iron_ingot", 2 } }, 3, { "AAA", "AA ", "A  " })

r("switch_key", { { "base:iron_ingot", 2 }, { "base:stick", 2 } }, 1, { "AA", "B ", "B " })

-- Tog
r("track", { { "base:iron_ingot", 3 }, { "#base:planks", 2 }, { "base:gravel", 2 } }, 16)
r("track_layer", { { "base:iron_ingot", 4 }, { M .. "track", 4 } })
r("frame_7", { { "base:iron_ingot", 7 }, { "#base:logs", 2 } })
r("frame_11", { { M .. "frame_7", 1 }, { "base:iron_ingot", 4 }, { "#base:logs", 1 } })
r("frame_15", { { M .. "frame_11", 1 }, { "base:iron_ingot", 4 }, { "#base:logs", 1 } })
r("drive_bogie", { { "base:iron_ingot", 5 }, { "base:copper_ingot", 4 } }, 1, { "BBB", "BAA", "AAA" })
r("tunnel_borer", { { M .. "frame_11", 1 }, { M .. "drive_bogie", 2 }, { "base:iron_ingot", 2 }, { "base:diamond", 4 } })
r("exhaust", { { "base:iron_ingot", 3 } }, 1, { "AA", "A " })
r("fuel_box", { { "base:iron_ingot", 4 }, { "#base:planks", 4 } }, 1, { "BBB", "BAA", "AA " })
r("signal", { { "base:iron_ingot", 2 }, { "base:copper_ingot", 1 }, { "base:glass", 1 } }, 2)
r("cargo_hatch", { { "base:iron_ingot", 4 }, { "base:chest", 2 } })
r("loading_ramp", { { "base:iron_ingot", 4 }, { "base:chest", 2 }, { "base:copper_ingot", 1 } }, 1, { "AAA", "ACB", "B  " })
r("unloading_ramp", { { "base:iron_ingot", 4 }, { "base:chest", 2 }, { "base:gold_ingot", 1 } }, 1, { "AAA", "ACB", "B  " })
if tnx.mods.is_loaded("nordic_logistics") then
  r("fluid_hatch", { { "base:iron_ingot", 6 }, { "base:glass", 2 } }, 1, { "BBA", "AAA", "AA " })
  r("fluid_loader", { { "base:iron_ingot", 6 }, { "base:glass", 2 }, { "base:copper_ingot", 1 } }, 1, { "BBA", "AAA", "AAC" })
  r("fluid_unloader", { { "base:iron_ingot", 6 }, { "base:glass", 2 }, { "base:gold_ingot", 1 } }, 1, { "BBA", "AAA", "AAC" })
end
r("station", { { "base:iron_ingot", 1 }, { "#base:planks", 2 } }, 1, { "A", "B", "B" })
r("train_computer", { { "base:iron_ingot", 3 }, { "base:copper_ingot", 4 }, { "base:glass", 1 }, { "base:gold_ingot", 1 } }, 1, { "AAA", "BBB", "BDC" })
-- the colours are made of the same things, so each has its own way to lay them (wall, corner, window, door)
local LAY = {
  red = { { "AA", "BB" }, { "B", "A" }, { "B", "B", "A" }, { "B", "A", "A" } },
  green = { { "B ", " A" }, { "A", "B" }, { "A", "B", "B" }, { "A", "A", "B" } },
  cream = { { "A ", " B" }, { "AB" }, { "ABB" }, { "AAB" } },
}
for _, c in ipairs(require("trains/blocks").PAINT) do
  local lay = assert(LAY[c], c)
  r("wagon_wall_" .. c, { { "base:iron_ingot", 1 }, { "#base:planks", 1 } }, c == "red" and 16 or 8, lay[1])
  r("wagon_corner_" .. c, { { "base:iron_ingot", 1 }, { "#base:planks", 1 } }, 4, lay[2])
  r("wagon_window_" .. c, { { "base:iron_ingot", 1 }, { "base:glass", 2 } }, 8, lay[3])
  r("wagon_door_" .. c, { { "base:iron_ingot", 2 }, { "base:glass", 1 } }, 1, lay[4])
end
r("wagon_roof", { { "base:iron_ingot", 1 } }, 16, { "A A" })
if require("trains/blocks").POWERED then
  r("feeder_cabinet", { { "base:iron_ingot", 4 }, { "base:copper_ingot", 5 } })
  r("feeder_housing", { { "base:iron_ingot", 2 } }, 6, { "AAA", "AA ", " A " })
  r("electric_motor", { { "base:iron_ingot", 3 }, { "base:copper_ingot", 5 }, { "base:gold_ingot", 1 } })
end
r("driver_seat", { { "base:iron_ingot", 3 }, { "#base:planks", 3 }, { "base:copper_ingot", 1 } })
