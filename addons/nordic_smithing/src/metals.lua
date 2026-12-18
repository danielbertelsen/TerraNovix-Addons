-- The metals the smithy knows. Base iron, copper and gold always; with Nordic Ores also its smeltable metals, read from
-- its register nordic_ores:materials (Ores is an optional dependency, so it is loaded first when it is there).
--
-- Each metal gets a shared fluid in the namespace metal: (API 1.122). The first addon that registers it makes it, every
-- other addon that registers the same id uses it, so molten iron from Nordic Ores and Nordic Smithing is the same fluid.
-- Keep the numbers below in step with other addons that register the same ids (the first definition wins).
local M = {}

-- density (kg/m3), melting point (C), colour of the molten metal
local DATA = {
    iron = { 7000, 1538, "#ff7a2a" }, copper = { 8000, 1085, "#ff8a4a" }, gold = { 17300, 1064, "#ffc23a" },
    tin = { 7000, 232, "#e6e1d8" }, zinc = { 6600, 420, "#d9dde0" }, lead = { 10700, 327, "#a0a6b4" },
    silver = { 9300, 962, "#f0f0f6" }, aluminium = { 2400, 660, "#e8ecef" }, nickel = { 7800, 1455, "#ffb066" },
    titanium = { 4100, 1668, "#ffd2a0" }, tungsten = { 17600, 3422, "#fff2c8" }, uranium = { 17300, 1132, "#c8ff9a" },
    lithium = { 510, 181, "#f4f4ff" }, cobalt = { 7700, 1495, "#9ab4ff" }, platinum = { 19800, 1768, "#fff8e8" },
    chromium = { 6300, 1907, "#ffe4c8" },
    bronze = { 8800, 950, "#d9a05a" }, brass = { 8500, 930, "#e8c25a" }, steel = { 7850, 1450, "#c4ccd6" },
}

M.list = {
    { id = "iron", raw = "base:iron_ore", ingot = "base:iron_ingot" },
    { id = "copper", raw = "base:copper_ore", ingot = "base:copper_ingot" },
    { id = "gold", raw = "base:gold_ore", ingot = "base:gold_ingot" },
}
M.ores = tnx.mods.is_loaded("nordic_ores")

if M.ores then
    local known = {}
    for _, m in ipairs(M.list) do known[m.id] = m end
    for _, e in ipairs(tnx.extensions.list("nordic_ores:materials")) do
        local d = e.data or {}
        local id = e.id:match("^nordic_ores:(.+)$")
        if id and d.kind == "metal" and d.smeltable and d.raw and d.product then
            local crushed = "nordic_ores:crushed_" .. id -- Ores has crushed ore for every smeltable metal
            if known[id] then
                known[id].crushed = crushed
            else
                local m = { id = id, raw = d.raw, ingot = d.product, crushed = crushed }
                M.list[#M.list + 1] = m
                known[id] = m
            end
        end
    end
end

-- Alloys (alloys.lua): bronze and brass have ingots of our own; steel uses the ingot of Nordic Machines when it is loaded
-- and an ingot of our own when it is not (so steel is always there).
local alloys = require("alloys")
M.alloys = alloys.list
for _, a in ipairs(alloys.list) do M.list[#M.list + 1] = { id = a.id, ingot = a.ingot, alloy = true } end

M.by_id = {}
for _, m in ipairs(M.list) do
    M.by_id[m.id] = m
    m.fluid = "metal:" .. m.id
    local d = DATA[m.id] or { 7000, 1200, "#ff9040" }
    m.density, m.melt, m.color = d[1], d[2], d[3]
    tnx.register_fluid({ id = m.fluid, shared = true, density = m.density, color = m.color, temperature = m.melt + 100,
                         category = "nordic_smithing:smithing" }) -- the source block in our tab (when this addon makes it)
end

-- Members of the smelter's tags from Nordic Ores (base metals are in tags.json).
do -- alloy ingots melt back into the tank 1:1
    local ingots = {}
    for _, a in ipairs(alloys.list) do ingots[#ingots + 1] = a.ingot end
    tnx.add_to_tag("nordic_smithing:smeltable", ingots)
    tnx.add_to_tag("nordic_smithing:ingots", ingots)
end

if M.ores then
    local raw, smeltable, ingots = {}, {}, {}
    for _, m in ipairs(M.list) do
        if m.raw and not m.raw:match("^base:") then
            raw[#raw + 1] = m.raw
            smeltable[#smeltable + 1] = m.raw
            ingots[#ingots + 1] = m.ingot
        end
        if m.crushed then smeltable[#smeltable + 1] = m.crushed end
    end
    for _, id in ipairs(ingots) do smeltable[#smeltable + 1] = id end -- ingots melt back into the tank (1:1)
    tnx.add_to_tag("nordic_smithing:raw_ore", raw)
    tnx.add_to_tag("nordic_smithing:smeltable", smeltable)
    tnx.add_to_tag("nordic_smithing:ingots", ingots)
end

return M
