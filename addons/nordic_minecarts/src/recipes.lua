local M = "nordic_minecarts:"
local function r(id, ing, count)
  local t = {}
  for _, i in ipairs(ing) do t[#t + 1] = { item = i[1], count = i[2] } end
  tnx.register_recipe({ id = M .. id, type = "process", station = "base:workbench", ingredients = t,
    result = { item = M .. id, count = count or 1 } })
end
r("rail", { { "base:iron_ingot", 3 }, { "base:stick", 1 } }, 16)
r("rail_tool", { { "base:iron_ingot", 2 }, { M .. "rail", 4 } })
r("wrench", { { "base:iron_ingot", 3 }, { "base:stick", 1 } })
r("minecart", { { "base:iron_ingot", 5 } })
r("switch_key", { { "base:iron_ingot", 2 }, { "base:stick", 1 } })
