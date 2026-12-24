local M = "nordic_boats:"
local function r(id, ing, count)
  local t = {}
  for _, i in ipairs(ing) do t[#t + 1] = { item = i[1], count = i[2] } end
  tnx.register_recipe({ id = M .. id, type = "process", station = "base:workbench", ingredients = t, result = { item = M .. id, count = count or 1 } })
end
r("rowboat", { { "#base:planks", 12 }, { "base:stick", 4 } })
r("boat_hook", { { "base:iron_ingot", 1 }, { "base:stick", 3 } })
r("motorboat", { { "#base:planks", 48 }, { "base:iron_ingot", 16 }, { M .. "engine", 1 }, { M .. "fuel_box", 1 }, { M .. "helm", 1 }, { M .. "bilge_pump", 1 } })
r("engine", { { "base:iron_ingot", 10 }, { "base:copper_ingot", 6 } })
r("fuel_box", { { "base:iron_ingot", 4 }, { "#base:planks", 4 } })
r("helm", { { "base:iron_ingot", 2 }, { "#base:planks", 4 }, { "base:copper_ingot", 1 } })
r("bilge_pump", { { "base:iron_ingot", 3 }, { "base:copper_ingot", 1 } })
-- Til reparasjoner og påbygg.
r("hull", { { "#base:planks", 4 }, { "base:iron_ingot", 1 } }, 4)
r("hull_corner", { { M .. "hull", 1 } })
r("rail", { { "base:stick", 4 }, { "base:iron_ingot", 1 } }, 6)
r("rail_end", { { M .. "rail", 1 } })
r("rail_bow", { { M .. "rail", 1 } })
r("mast", { { "#base:planks", 2 } }, 2)
r("row_floor", { { "#base:planks", 1 } })
r("row_side", { { "#base:planks", 1 } }, 2)
r("row_corner", { { "#base:planks", 1 } })
r("row_end", { { "#base:planks", 1 } })
r("thwart", { { "#base:planks", 1 } }, 2)
r("thwart_side", { { "#base:planks", 1 } })
