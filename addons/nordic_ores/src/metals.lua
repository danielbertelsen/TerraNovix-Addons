-- Molten metal, as the shared fluids "metal:<id>" (API 1.122). Nordic Smithing registers the same ids, so iron from the
-- arc furnace and iron from the smithy are one fluid. Keep the numbers in step with nordic_smithing/src/metals.lua
-- (the first definition wins). 1 m3 is BARS ingots, as for a bucket.
local M = { BARS = 9, list = {}, by_id = {} }

-- id, density (kg/m3), melting point (C), colour, ingot (nil: cast in Nordic Smithing)
local DATA = {
    { "iron", 7000, 1538, "#ff7a2a", "base:iron_ingot" }, { "copper", 8000, 1085, "#ff8a4a", "base:copper_ingot" },
    { "gold", 17300, 1064, "#ffc23a", "base:gold_ingot" }, { "tin", 7000, 232, "#e6e1d8" },
    { "zinc", 6600, 420, "#d9dde0" }, { "lead", 10700, 327, "#a0a6b4" }, { "silver", 9300, 962, "#f0f0f6" },
    { "aluminium", 2400, 660, "#e8ecef" }, { "nickel", 7800, 1455, "#ffb066" }, { "titanium", 4100, 1668, "#ffd2a0" },
    { "tungsten", 17600, 3422, "#fff2c8" }, { "uranium", 17300, 1132, "#c8ff9a" }, { "lithium", 510, 181, "#f4f4ff" },
    { "cobalt", 7700, 1495, "#9ab4ff" }, { "platinum", 19800, 1768, "#fff8e8" }, { "chromium", 6300, 1907, "#ffe4c8" },
    { "bronze", 8800, 950, "#d9a05a", false }, { "brass", 8500, 930, "#e8c25a", false }, { "steel", 7850, 1450, "#c4ccd6", false },
    { "stainless_steel", 8000, 1400, "#dfe6ee" },
}

for _, d in ipairs(DATA) do
    local m = { id = d[1], fluid = "metal:" .. d[1], color = d[4] }
    if d[5] ~= false then m.ingot = d[5] or ("nordic_ores:" .. d[1] .. "_ingot") end
    M.list[#M.list + 1] = m
    M.by_id[m.id] = m
    tnx.register_fluid({ id = m.fluid, shared = true, density = d[2], color = d[4], temperature = d[3] + 100 })
end

return M
