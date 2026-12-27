-- Klærne: tre sett til hode, bryst, bein og føtter. warmth er grader, rain er andelen regn plagget holder ute (tnx:clothing).
local prefix = "nordic_survival:"
local PATTERN = {
  head = { "XXX" },
  chest = { "X X", "XXX" },
  legs = { "XXX", "X X" },
  feet = { "X X" },
}

local function set(material, color, worn, pieces)
  for _, p in ipairs(pieces) do
    local id = prefix .. p.id
    tnx.register_item({ id = id, category = prefix .. "survival", color = color, texture = id, stack = 1, equip = p.slot, worn = { color = worn, parts = p.slot == "feet" and { "leg_r", "leg_l" } or nil } })
    tnx.set_components(id, { components = { ["tnx:clothing"] = { warmth = p.warmth, rain = p.rain } } })
    tnx.register_recipe({ id = id, type = "shaped", station = "base:workbench", pattern = PATTERN[p.slot], key = { X = material }, result = { item = id } })
  end
end

set("base:leather", "#8a5a34", "#7d4f2c", { -- 8 grader, godt mot regn
  { id = "leather_hat", slot = "head", warmth = 2, rain = 0.2 },
  { id = "leather_coat", slot = "chest", warmth = 3, rain = 0.35 },
  { id = "leather_trousers", slot = "legs", warmth = 2, rain = 0.2 },
  { id = "leather_boots", slot = "feet", warmth = 1, rain = 0.1 },
})
set("base:wool", "#d9d2c0", "#cfc7b4", { -- 13 grader, litt mot regn
  { id = "wool_hat", slot = "head", warmth = 3, rain = 0.05 },
  { id = "wool_sweater", slot = "chest", warmth = 5, rain = 0.1 },
  { id = "wool_trousers", slot = "legs", warmth = 3, rain = 0.05 },
  { id = "wool_socks", slot = "feet", warmth = 2, rain = 0 },
})
if tnx.mods.is_loaded("nordic_animals") then -- 20 grader, middels mot regn
  set("nordic_animals:fur", "#7a6450", "#6b5644", {
    { id = "fur_hat", slot = "head", warmth = 4, rain = 0.1 },
    { id = "fur_coat", slot = "chest", warmth = 8, rain = 0.25 },
    { id = "fur_trousers", slot = "legs", warmth = 5, rain = 0.1 },
    { id = "fur_boots", slot = "feet", warmth = 3, rain = 0.05 },
  })
end
