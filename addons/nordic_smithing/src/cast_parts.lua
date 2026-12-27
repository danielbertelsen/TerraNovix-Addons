local P = "nordic_smithing:"
local known_metals = require("metals").list
local kinds = { "pickaxe_head", "shovel_head", "axe_head", "sword_blade" }
local Parts = { by_mould = {}, by_kind = {} }
local CATEGORY = P .. "smithing"

local function add(kind, recipe)
    Parts.by_kind[kind] = recipe
    Parts.by_mould[recipe.item] = kind
end

add("ingot", { item = P .. "ingot_mould", units = 1 })
for _, kind in ipairs(kinds) do
    local item = P .. kind .. "_mould"
    local outputs = {}
    add(kind, { item = item, units = 3, outputs = outputs })
    tnx.register_item({
        id = item, category = CATEGORY, color = "#9a5b3c", stack = 16, texture = item,
        model = { id = item, texture = P .. "smithing_atlas", scale = 0.70 },
    })
    tnx.register_recipe({
        id = item, type = "process", station = "base:workbench",
        ingredients = { { item = "base:clay", count = 3 } }, result = { item = item },
    })
    for _, metal in ipairs(known_metals) do
        local id = P .. "cast_" .. metal.id .. "_" .. kind
        outputs[metal.id] = id
        tnx.register_item({
            id = id, color = metal.color, category = CATEGORY, stack = 16, texture = id,
            model = { id = P .. "cast_" .. kind, texture = P .. "solid_" .. metal.id, scale = 0.72 },
        })
    end
end

function Parts.result(mould, metal)
    if mould.outputs then return mould.outputs[metal.id] end
    return metal.ingot
end

return Parts
