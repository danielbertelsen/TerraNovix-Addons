-- What Nordic Recipes shows for the smelter and the casting basin (point 623): their recipes end in the tank or in a mould, not
-- in an output slot, so the game's own list of machine recipes cannot say what comes out. Without Nordic Recipes tnx.extend does nothing.
local metals = require("metals")
local alloys = require("alloys")
local parts = require("cast_parts")
local smelter = require("smelter")

local P = "nordic_smithing:"
local BASIN = P .. "casting_basin"

local function add(id, station, time, inputs, output, count)
    tnx.extend("nordic_recipes:recipes", P .. id, { layout = "flow", columns = 2, station = station, time = time, inputs = inputs,
        outputs = { { item = output, count = count } } })
end

for _, m in ipairs(metals.list) do
    if m.raw then add("view_melt_" .. m.id, smelter.CTRL, 8, { { item = m.raw, count = 2 } }, m.ingot, 3) end
    if m.crushed then add("view_crushed_" .. m.id, smelter.CTRL, 4, { { item = m.crushed } }, m.ingot, 1) end
    for kind, mould in pairs(parts.by_kind) do
        if mould.outputs and mould.outputs[m.id] then
            add("view_cast_" .. m.id .. "_" .. kind, BASIN, nil, { { item = m.ingot, count = mould.units }, { item = mould.item } }, mould.outputs[m.id], 1)
        end
    end
end
for _, a in ipairs(alloys.list) do
    local inputs = {}
    for _, m in ipairs(metals.list) do
        if a.parts[m.id] then inputs[#inputs + 1] = { item = m.ingot, count = a.parts[m.id] } end
    end
    if a.item then inputs[#inputs + 1] = { item = a.item } end
    add("view_alloy_" .. a.id, smelter.CTRL, nil, inputs, a.ingot, a.units)
end
