-- Ore fields under the bedrock (punkt 711): hidden deposits the core works out from the seed (register_deposit), so they cost
-- no blocks and no generation. Drills empty them; the geological scanner finds them.
-- main is what every drill gets, side what a tier 2 drill also gets, rare what only tier 3 gets.
local PREFIX = "nordic_ores:"
local EVERYWHERE = { cell = 512, amount = { 3000, 10000 } }
local LOWLAND = { cell = 512, amount = { 3000, 10000 },
    biomes = { "base:plains", "base:coast", "base:swamp", "base:desert", "base:ocean" } }
-- the mountains are a small part of the land, so their fields lie closer together there
local MOUNTAIN = { cell = 320, amount = { 1000, 4000 }, biomes = { "base:peaks", "base:volcano" } }

local M = { list = {
    { id = "iron", main = "iron", side = "nickel", rare = "chromium", where = EVERYWHERE },
    { id = "copper", main = "copper", side = "zinc", rare = "cobalt", where = EVERYWHERE },
    { id = "tin", main = "tin", side = "quartz", rare = "lithium", where = EVERYWHERE },
    { id = "lead", main = "lead", side = "fluorite", rare = "silver", where = EVERYWHERE },
    { id = "coal", main = "coal", side = "sulfur", rare = "graphite", where = EVERYWHERE },
    { id = "aluminium", main = "aluminium", side = "limestone", rare = "silver", where = EVERYWHERE },
    { id = "salt", main = "salt", side = "potash", rare = "phosphate", where = LOWLAND },
    { id = "gold", main = "gold", side = "titanium", rare = "diamond", where = MOUNTAIN },
    { id = "tungsten", main = "tungsten", side = "uranium", rare = "platinum", where = MOUNTAIN },
} }
M.by_type = {}

local SIZES = { small = 0.5, normal = 1, large = 2, huge = 5 }
local scale = SIZES[tnx.settings.get("field_size")] or 1

for _, f in ipairs(M.list) do
    f.type = PREFIX .. f.id .. "_field"
    M.by_type[f.type] = f
    tnx.register_deposit({
        id = f.type, kind = "ore_field", cell = f.where.cell, chance = 80, biomes = f.where.biomes,
        y = 0, radius = { 20, 36 }, thickness = 1, frames = { 0 },
        amount = { math.floor(f.where.amount[1] * scale), math.floor(f.where.amount[2] * scale) },
    })
end

-- The fields with ore left whose middle is within `radius` blocks along the ground, nearest first.
-- `ore` (optional): only those that hold it.
function M.near(x, z, radius, ore)
    local found = {}
    for _, d in ipairs(tnx.deposits.near(x, 0, z, radius, { kind = "ore_field", max = 64 })) do
        local f = M.by_type[d.type]
        if f and (not ore or f.main == ore or f.side == ore or f.rare == ore) then
            d.field = f
            found[#found + 1] = d
        end
    end
    return found
end

return M
