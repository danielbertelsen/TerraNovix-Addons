-- Oil you can see: small ponds on flat ground and pockets in the rock. Real fluid blocks that a pumpjack empties.
-- Everything is worked out from the cell's own hash, so every chunk paints its own part of the same pond.
local OIL = "nordic_oil:crude"
local NO_POND = { ["base:ocean"] = true, ["base:coast"] = true, ["base:peaks"] = true, ["base:volcano"] = true }
local ROCK = { ["base:stone"] = true, ["base:deepstone"] = true, ["base:granite"] = true, ["base:slate"] = true, ["base:basalt"] = true }
local POND_CELL, POCKET_CELL = 96, 112

local function hash(seed, x, z, salt)
    local n = seed ~ (x * 0x632be5ab) ~ (z * 0x9e3779b9) ~ (salt * 0x68e31da4)
    n = (n ~ (n >> 30)) * 0xbf58476d1ce4e5b9
    n = (n ~ (n >> 27)) * 0x94d049bb133111eb
    return (n ~ (n >> 31)) & 0x7fffffffffff
end

-- The anchors whose cell can reach into this chunk.
local function anchors(g, cell, reach, salt, visit)
    for ax = (g.x0 - reach) // cell, (g.x0 + g.size - 1 + reach) // cell do
        for az = (g.z0 - reach) // cell, (g.z0 + g.size - 1 + reach) // cell do
            local r = hash(g.seed, ax, az, salt)
            visit(ax * cell + r % cell, az * cell + (r >> 12) % cell, r >> 24)
        end
    end
end

local function inside(g, x, y, z)
    return x >= g.x0 and x < g.x0 + g.size and y >= g.y0 and y < g.y0 + g.size and z >= g.z0 and z < g.z0 + g.size
end

-- A pond: one or two blocks deep, only where the whole rim is at the same height or higher (oil does not run downhill).
-- `bare`: only empty the air over the pond. The plants are placed after the oil and do not look at what is under them.
local function pond(g, x, z, r, bare)
    if r % 100 >= 50 then return end
    local radius = 3 + (r >> 8) % 4
    if x + radius + 1 < g.x0 or x - radius - 1 >= g.x0 + g.size or z + radius + 1 < g.z0 or z - radius - 1 >= g.z0 + g.size then return end
    local mid = g.surface(x, z)
    if NO_POND[mid.biome] or mid.water > 0 then return end
    local h = mid.height
    if h - 2 >= g.y0 + g.size then return end -- wholly under the pond: spare the rim check
    local cells = {}
    for dx = -radius - 1, radius + 1 do
        for dz = -radius - 1, radius + 1 do
            local d = dx * dx + dz * dz
            if d <= (radius + 1) * (radius + 1) + 1 then
                local s = g.surface(x + dx, z + dz)
                if s.height < h or s.water > 0 then return end
                if d <= radius * radius then cells[#cells + 1] = { x + dx, z + dz, s.height, d <= 1 } end
            end
        end
    end
    for _, c in ipairs(cells) do
        local cx, cz, top, deep = c[1], c[2], c[3], c[4]
        if bare then
            for y = h, top + 1 do if inside(g, cx, y, cz) then g.set(cx, y, cz, "air") end end
            goto continue
        end
        -- height is the first free y: the ground is at height - 1
        for y = h, top do if inside(g, cx, y, cz) then g.set(cx, y, cz, "air") end end
        if inside(g, cx, h - 1, cz) then g.set(cx, h - 1, cz, OIL) end
        if deep and inside(g, cx, h - 2, cz) then g.set(cx, h - 2, cz, OIL) end
        ::continue::
    end
end

-- A pocket: a flat ball in the rock, the lower half oil and the upper half empty. 100 to 1000 m3.
local function pocket(g, x, z, r)
    if r % 100 >= 30 then return end
    local rx, ry = 5 + (r >> 8) % 5, 3 + (r >> 16) % 2
    local y = 50 + (r >> 24) % 50
    if y - ry >= g.y0 + g.size or y + ry < g.y0 then return end
    if x + rx < g.x0 or x - rx >= g.x0 + g.size or z + rx < g.z0 or z - rx >= g.z0 + g.size then return end
    if g.surface(x, z).height < y + ry + 8 then return end
    for px = math.max(g.x0, x - rx), math.min(g.x0 + g.size - 1, x + rx) do
        for pz = math.max(g.z0, z - rx), math.min(g.z0 + g.size - 1, z + rx) do
            for py = math.max(g.y0, y - ry), math.min(g.y0 + g.size - 1, y + ry) do
                local d = ((px - x) / rx) ^ 2 + ((py - y) / ry) ^ 2 + ((pz - z) / rx) ^ 2
                if d <= 1 then
                    local b = g.get(px, py, pz)
                    if ROCK[b] then g.set(px, py, pz, py <= y and OIL or "air") end
                end
            end
        end
    end
end

-- before the trees, so none stands in a pond
tnx.on_generate({ stage = "ores" }, function(g)
    if g.world_type == "base:flat" then return end
    anchors(g, POND_CELL, 8, 7301, function(x, z, r) pond(g, x, z, r) end)
    anchors(g, POCKET_CELL, 10, 7302, function(x, z, r) pocket(g, x, z, r) end)
end)

tnx.on_generate({ stage = "final" }, function(g)
    if g.world_type == "base:flat" then return end
    anchors(g, POND_CELL, 8, 7301, function(x, z, r) pond(g, x, z, r, true) end)
end)
