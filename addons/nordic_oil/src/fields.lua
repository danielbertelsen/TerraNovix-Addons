-- The oil fields under the bedrock (register_deposit: worked out from the seed, no blocks), and the scanner that finds them.
-- Most lie under the sea and they are far bigger there, so that offshore rigs pay off.
local SIZES = { small = 0.5, normal = 1, large = 2, huge = 5 }
local scale = SIZES[tnx.settings.get("field_size")] or 1
local TEXT = "nordic_oil.scanner."
local RANGE, SHOWN = 1024, 6

local function field(id, cell, chance, radius, low, high, biomes)
    tnx.register_deposit({ id = id, kind = "oil", resource = "tnx:oil", cell = cell, chance = chance, biomes = biomes,
        y = 0, radius = radius, thickness = 1, frames = { 0 },
        amount = { math.floor(low * scale), math.floor(high * scale) } })
end
field("nordic_oil:sea_field", 384, 75, { 30, 60 }, 40000, 150000, { "base:ocean" })
field("nordic_oil:land_field", 768, 35, { 20, 36 }, 10000, 30000) -- any biome, also those of other addons

local COMPASS = { "e", "se", "s", "sw", "w", "nw", "n", "ne" }

tnx.on("item_used", function(e)
    if e.item ~= "nordic_oil:oil_scanner" then return end
    local me
    for _, p in ipairs(tnx.players.list()) do if p.id == e.player then me = p end end
    if not me or (me.frame or 0) ~= 0 then return end
    local rows = {}
    for _, d in ipairs(tnx.deposits.near(math.floor(me.x), 0, math.floor(me.z), RANGE, { kind = "oil", max = 32 })) do
        if d.remaining >= 1 and #rows < SHOWN then
            local dx, dz = d.x - me.x, d.z - me.z
            local flat = math.floor(math.sqrt(dx * dx + dz * dz) + 0.5)
            local dir = COMPASS[math.floor((math.atan(dz, dx) / (math.pi / 4)) % 8 + 0.5) % 8 + 1]
            rows[#rows + 1] = { id = "row_" .. #rows + 1, text = TEXT .. (flat <= d.radius and "here." or "away.") .. dir,
                args = { distance = flat, amount = math.floor(d.remaining) } }
        end
    end
    if #rows == 0 then tnx.players.message(e.player, TEXT .. "nothing") return end
    tnx.ui.open(e.player, "oil_scan", { title = TEXT .. "title", width = 620,
        widgets = { { type = "list", id = "fields", rows = rows, height = math.max(80, #rows * 40) } } })
end)
