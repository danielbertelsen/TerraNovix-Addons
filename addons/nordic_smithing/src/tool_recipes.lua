-- Redirect the generated tool recipes to the tool bench, keeping the base equipment patterns.
local P = "nordic_smithing:"
local materials = {
    { name = "bronze", ingredient = P .. "bronze_ingot" },
    { name = "steel", ingredient = "#" .. P .. "steel_ingots" },
}
if tnx.mods.is_loaded("nordic_enemies") then
    materials[#materials + 1] = { name = "draug_iron", ingredient = "nordic_enemies:draug_iron" }
end
local tools = {
    { name = "pickaxe", pattern = { "MMM", " S ", " S " } },
    { name = "axe", pattern = { "MM", "MS", " S" } },
    { name = "shovel", pattern = { "M", "S", "S" } },
    { name = "sword", pattern = { "M", "M", "S" } },
}

for _, material in ipairs(materials) do
    for _, tool in ipairs(tools) do
        local id = P .. material.name .. "_" .. tool.name
        tnx.replace_recipe({
            id = id,
            type = "shaped",
            station = P .. "tool_bench",
            pattern = tool.pattern,
            key = { M = material.ingredient, S = "#base:sticks" },
            result = { item = id },
        })
    end
end
