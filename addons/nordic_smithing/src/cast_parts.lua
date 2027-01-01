local P = "nordic_smithing:"
local known_metals = require("metals").list
-- What a head costs in ingots is what the tool costs in metal at the bench.
local kinds = { { "pickaxe_head", 3 }, { "shovel_head", 1 }, { "axe_head", 3 }, { "sword_blade", 2 } }
local Parts = { by_mould = {}, by_kind = {}, tools = {} }
local CATEGORY = P .. "smithing"

-- The metals there are tools of, and what their tools are called. Other metals only go in the ingot mould.
for _, id in ipairs({ "copper", "iron", "gold" }) do Parts.tools[id] = "base:" .. id end
for _, id in ipairs({ "bronze", "steel" }) do Parts.tools[id] = P .. id end
for _, level in ipairs(require("gear_levels")) do Parts.tools[level.name] = P .. level.name end

local function add(kind, recipe)
    Parts.by_kind[kind] = recipe
    Parts.by_mould[recipe.item] = kind
end

add("ingot", { item = P .. "ingot_mould", units = 1 })
for _, k in ipairs(kinds) do
    local kind = k[1]
    local item = P .. kind .. "_mould"
    local outputs = {}
    add(kind, { item = item, units = k[2], outputs = outputs })
    tnx.register_item({
        id = item, category = CATEGORY, color = "#9a5b3c", stack = 16, texture = item,
        model = { id = item, texture = P .. "smithing_atlas", scale = 0.70 },
    })
    tnx.register_recipe({
        -- three clay each, so every mould has its own way to lay them (the ingot mould is three in a row)
        id = item, type = "shaped", station = "base:workbench", key = { A = "base:clay" }, result = { item = item },
        pattern = ({ pickaxe_head = { "A A", " A " }, shovel_head = { "A", "A", "A" }, axe_head = { "AA", "A " },
            sword_blade = { "A  ", " A ", "  A" } })[kind],
    })
    for _, metal in ipairs(known_metals) do
        if Parts.tools[metal.id] then
            local id = P .. "cast_" .. metal.id .. "_" .. kind
            outputs[metal.id] = id
            tnx.register_item({
                id = id, color = metal.color, category = CATEGORY, stack = 16, texture = id,
                model = { id = P .. "cast_" .. kind, texture = P .. "solid_" .. metal.id, scale = 0.72 },
            })
        end
    end
end

function Parts.result(mould, metal)
    if mould.outputs then return mould.outputs[metal.id] end
    return metal.ingot
end

return Parts
