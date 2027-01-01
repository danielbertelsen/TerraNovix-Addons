-- Redirect the generated tool recipes to the tool bench, keeping the base equipment patterns, and put cast heads on handles.
local P = "nordic_smithing:"
local parts = require("cast_parts")
local BENCH = P .. "tool_bench"
local materials = {
    { name = "bronze", ingredient = P .. "bronze_ingot" },
    { name = "steel", ingredient = "#" .. P .. "steel_ingots" },
}
if tnx.mods.is_loaded("nordic_enemies") then
    materials[#materials + 1] = { name = "draug_iron", ingredient = "nordic_enemies:draug_iron" }
end
local tools = {
    { name = "pickaxe", pattern = { "MMM", " S ", " S " }, head = "pickaxe_head", handle = { "H", "S", "S" } },
    { name = "axe", pattern = { "MM", "MS", " S" }, head = "axe_head", handle = { "H", "S", "S" } },
    { name = "shovel", pattern = { "M", "S", "S" }, head = "shovel_head", handle = { "H", "S", "S" } },
    { name = "sword", pattern = { "M", "M", "S" }, head = "sword_blade", handle = { "H", "S" } },
}

for _, material in ipairs(materials) do
    for _, tool in ipairs(tools) do
        local id = P .. material.name .. "_" .. tool.name
        tnx.replace_recipe({
            id = id,
            type = "shaped",
            station = BENCH,
            pattern = tool.pattern,
            key = { M = material.ingredient, S = "#base:sticks" },
            result = { item = id },
        })
    end
end

-- Hoes have no cast head: all of them, also the levels above steel, are made of bars at the tool bench. The generated
-- recipes asked for the processes smithing and forge, which nothing gives any more.
local hoes = {}
for _, material in ipairs(materials) do hoes[#hoes + 1] = material end
for _, level in ipairs(require("gear_levels")) do hoes[#hoes + 1] = { name = level.name, ingredient = level.ingot } end
for _, material in ipairs(hoes) do
    local id = P .. material.name .. "_hoe"
    tnx.replace_recipe({ id = id, type = "shaped", station = BENCH, pattern = { "MM", " S", " S" },
        key = { M = material.ingredient, S = "#base:sticks" }, result = { item = id } })
end

-- A cast head and a handle. The levels above steel (gear_levels.lua) have no other recipe, so theirs takes the generated one's place.
local cast_only = {}
for _, level in ipairs(require("gear_levels")) do cast_only[level.name] = true end
for metal, prefix in pairs(parts.tools) do
    for _, tool in ipairs(tools) do
        local result = prefix .. "_" .. tool.name
        local recipe = { type = "shaped", station = BENCH, pattern = tool.handle, result = { item = result },
            key = { H = parts.by_kind[tool.head].outputs[metal], S = "#base:sticks" } }
        recipe.id = cast_only[metal] and result or (P .. "cast_" .. metal .. "_" .. tool.name)
        if cast_only[metal] then tnx.replace_recipe(recipe) else tnx.register_recipe(recipe) end
    end
end
