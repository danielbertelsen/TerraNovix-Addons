local M = "nordic_rails:"
local function r(id, ing, count)
  local t = {}
  for _, i in ipairs(ing) do t[#t + 1] = { item = i[1], count = i[2] } end
  tnx.register_recipe({ id = M .. id, type = "process", station = "base:workbench", ingredients = t,
    result = { item = M .. id, count = count or 1 } })
end
-- Gruvevogner
r("rail", { { "base:iron_ingot", 3 }, { "base:stick", 1 } }, 16)
r("rail_tool", { { "base:iron_ingot", 2 }, { M .. "rail", 4 } })
r("minecart", { { "base:iron_ingot", 5 } })
r("powered_rail", { { "base:gold_ingot", 1 }, { "base:copper_ingot", 2 }, { "base:iron_ingot", 1 } }, 4)
r("brake_rail", { { "base:iron_ingot", 2 }, { "base:stick", 1 } }, 4)
r("detector_rail", { { "base:iron_ingot", 1 }, { "base:copper_ingot", 1 }, { "base:stone", 1 } }, 4)
r("chest_minecart", { { M .. "minecart", 1 }, { "base:chest", 1 } })
r("switch_motor", { { "base:iron_ingot", 2 }, { "base:copper_ingot", 1 } })
r("cart_hook", { { "base:iron_ingot", 2 } })

r("switch_key", { { "base:iron_ingot", 2 }, { "base:stick", 2 } })

-- Tog
r("track", { { "base:iron_ingot", 3 }, { "#base:planks", 2 }, { "base:gravel", 2 } }, 16)
r("track_layer", { { "base:iron_ingot", 4 }, { M .. "track", 4 } })
r("frame_7", { { "base:iron_ingot", 12 }, { "#base:planks", 8 } })
r("frame_11", { { "base:iron_ingot", 16 }, { "#base:planks", 12 } })
r("frame_15", { { "base:iron_ingot", 20 }, { "#base:planks", 16 } })
r("drive_bogie", { { "base:iron_ingot", 8 }, { "base:copper_ingot", 6 } })
r("tunnel_borer", { { M .. "frame_11", 1 }, { M .. "drive_bogie", 2 }, { "base:iron_ingot", 32 }, { "base:diamond", 4 } })
r("exhaust", { { "base:iron_ingot", 3 } })
r("fuel_box", { { "base:iron_ingot", 4 }, { "#base:planks", 4 } })
r("signal", { { "base:iron_ingot", 2 }, { "base:copper_ingot", 1 }, { "base:glass", 1 } }, 2)
r("cargo_hatch", { { "base:iron_ingot", 4 }, { "base:chest", 2 } })
r("loading_ramp", { { "base:iron_ingot", 4 }, { "base:chest", 2 }, { "base:copper_ingot", 1 } })
r("unloading_ramp", { { "base:iron_ingot", 4 }, { "base:chest", 2 }, { "base:gold_ingot", 1 } })
if tnx.mods.is_loaded("nordic_logistics") then
  r("fluid_hatch", { { "base:iron_ingot", 6 }, { "base:glass", 2 } })
  r("fluid_loader", { { "base:iron_ingot", 6 }, { "base:glass", 2 }, { "base:copper_ingot", 1 } })
  r("fluid_unloader", { { "base:iron_ingot", 6 }, { "base:glass", 2 }, { "base:gold_ingot", 1 } })
end
r("station", { { "base:iron_ingot", 1 }, { "#base:planks", 2 } })
r("train_computer", { { "base:iron_ingot", 4 }, { "base:copper_ingot", 4 }, { "base:glass", 1 }, { "base:gold_ingot", 1 } })
for _, c in ipairs(require("trains/blocks").PAINT) do
  r("wagon_wall_" .. c, { { "base:iron_ingot", 1 }, { "#base:planks", 1 } }, 8)
  r("wagon_corner_" .. c, { { "base:iron_ingot", 1 }, { "#base:planks", 1 } }, 4)
  r("wagon_window_" .. c, { { "base:iron_ingot", 1 }, { "base:glass", 2 } }, 8)
  r("wagon_door_" .. c, { { "base:iron_ingot", 2 }, { "base:glass", 1 } })
end
r("wagon_roof", { { "base:iron_ingot", 1 } }, 8)
if require("trains/blocks").POWERED then
  r("feeder_cabinet", { { "base:iron_ingot", 6 }, { "base:copper_ingot", 8 } })
  r("feeder_housing", { { "base:iron_ingot", 2 } }, 2)
  r("electric_motor", { { "base:iron_ingot", 6 }, { "base:copper_ingot", 10 }, { "base:gold_ingot", 1 } })
end
r("driver_seat", { { "base:iron_ingot", 3 }, { "#base:planks", 3 }, { "base:copper_ingot", 1 } })
