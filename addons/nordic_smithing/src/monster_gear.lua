-- Gear from what the enemies of Nordic Enemies leave: tools and weapons of draug iron (a step above steel; the recipes move to
-- the tool bench in tool_recipes.lua) and armour of troll hide on a frame of steel. Without that addon there is none of it.
if not tnx.mods.is_loaded("nordic_enemies") then return end
local P = "nordic_smithing:"
local HIDE, LIFE = "#6f7a5a", 700

tnx.register_tool_material({ id = P .. "draug_iron", ingredient = "nordic_enemies:draug_iron", repair = "nordic_enemies:draug_iron",
    tier = 3, speed = 8, durability = LIFE, attack = 3.5, weight = 1.5, color = "#4f8f86", time = 3, needs = { "smithing", "forge" } })

local PIECES = {
    { name = "helmet", equip = "head", armor = 4, pattern = { "HHH", "S S" } },
    { name = "chestplate", equip = "chest", armor = 6, pattern = { "H H", "SHS", "HHH" } },
    { name = "leggings", equip = "legs", armor = 5, pattern = { "HHH", "S S", "S S" } },
    { name = "boots", equip = "feet", armor = 3, pattern = { "S S", "H H" }, parts = { "leg_r", "leg_l" } },
}
for _, p in ipairs(PIECES) do
    local id = P .. "troll_hide_" .. p.name
    tnx.register_item({ id = id, texture = id, category = "combat", color = HIDE, icon = "generic", equip = p.equip, armor = p.armor,
        worn = { color = HIDE, parts = p.parts }, stack = 1, durability = LIFE })
    tnx.register_recipe({ id = id, type = "shaped", station = P .. "armor_bench", pattern = p.pattern,
        key = { H = "nordic_enemies:troll_hide", S = "#" .. P .. "steel_ingots" }, result = { item = id } })
end
