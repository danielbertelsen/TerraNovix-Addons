-- The levels of gear above steel, from the metals of Nordic Ores: cobalt (fast tools), titanium (light and strong) and tungsten
-- (lasts longest). They are too hard for hand work: the tool bench only makes the tools from cast heads (tool_recipes.lua).
-- Titanium and tungsten also give armour. Without Nordic Ores there is none of it.
local P, O = "nordic_smithing:", "nordic_ores:"
if not tnx.mods.is_loaded("nordic_ores") then return {} end

local levels = {
    { name = "cobalt", ingot = O .. "cobalt_ingot", color = "#5a6aa8", life = 650,
        tool = { tier = 3, speed = 9, attack = 2.7, weight = 1.5 } },
    { name = "titanium", ingot = O .. "titanium_ingot", color = "#a8a8b0", life = 1000,
        tool = { tier = 4, speed = 8.5, attack = 3.2, weight = 0.9 }, armor = { helmet = 4, chestplate = 6, leggings = 5, boots = 3 } },
    { name = "tungsten", ingot = O .. "tungsten_ingot", color = "#62666e", life = 2000,
        tool = { tier = 4, speed = 7.5, attack = 4, weight = 3 }, armor = { helmet = 4, chestplate = 7, leggings = 6, boots = 3 } },
}
local PIECES = {
    { name = "helmet", equip = "head", pattern = { "MMM", "M M" } },
    { name = "chestplate", equip = "chest", pattern = { "M M", "MMM", "MMM" } },
    { name = "leggings", equip = "legs", pattern = { "MMM", "M M", "M M" } },
    { name = "boots", equip = "feet", pattern = { "M M", "M M" }, parts = { "leg_r", "leg_l" } },
}

for _, l in ipairs(levels) do
    local t = l.tool
    tnx.register_tool_material({ id = P .. l.name, ingredient = l.ingot, repair = l.ingot, tier = t.tier, speed = t.speed,
        durability = l.life, attack = t.attack, weight = t.weight, color = l.color, time = 3, needs = { "smithing", "forge" } })
    for _, p in ipairs(l.armor and PIECES or {}) do
        local id = P .. l.name .. "_" .. p.name
        tnx.register_item({ id = id, texture = id, category = "combat", color = l.color, icon = "generic", equip = p.equip, armor = l.armor[p.name],
            worn = { color = l.color, parts = p.parts }, stack = 1, durability = l.life })
        tnx.register_recipe({ id = id, type = "shaped", station = P .. "armor_bench", pattern = p.pattern, key = { M = l.ingot }, result = { item = id } })
    end
end

return levels
