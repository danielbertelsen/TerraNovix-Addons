local catalog = require("catalog")
local ores = catalog.ores
local hosts = {
    ["base:stone"] = "stone",
    ["base:deepstone"] = "deepstone",
    ["base:granite"] = "granite",
    ["base:slate"] = "slate",
    ["base:basalt"] = "basalt",
}

require("debug_scanner")(ores, hosts)

tnx.register_extension_point({
    id = "nordic_ores:materials",
    fields = { material = "string", kind = "string", raw = "string", product = "string", smeltable = "boolean" },
})
for _, ore in ipairs(ores) do
    tnx.extend("nordic_ores:materials", "nordic_ores:" .. ore.id, {
        material = ore.material, kind = ore.kind, raw = ore.raw,
        product = ore.product, smeltable = ore.smeltable,
    })
end

-- Integer mixing keeps negative coordinates and all world-seed bits in play.
local function hash(seed, x, y, z, salt)
    local n = seed ~ (x * 0x632be5ab) ~ (y * 0x85157af5) ~ (z * 0x9e3779b9) ~ (salt * 0x68e31da4)
    n = (n ~ (n >> 30)) * 0xbf58476d1ce4e5b9
    n = (n ~ (n >> 27)) * 0x94d049bb133111eb
    return n ~ (n >> 31)
end

local function ocean(surface)
    return surface.biome == "base:ocean" and surface.water > surface.height
end

local function mountain(g, surface)
    return surface.biome == "base:peaks" or surface.biome == "base:volcano"
        or surface.height >= g.sea_level + 65
end

local function surface_lookup(g)
    local columns = {}
    return function(x, z)
        local row = columns[x]
        if not row then
            row = {}
            columns[x] = row
        end
        if not row[z] then row[z] = g.surface(x, z) end
        return row[z]
    end
end

local function choose_ore(surface, y, random)
    local depth = surface.height - y
    local is_ocean = ocean(surface)
    local total = 0
    for _, ore in ipairs(ores) do
        if depth >= ore.shallow and depth <= ore.deep and (not ore.ocean or is_ocean) then
            total = total + ore.weight
        end
    end
    if total == 0 then return nil end
    local roll = random % total
    for _, ore in ipairs(ores) do
        if depth >= ore.shallow and depth <= ore.deep and (not ore.ocean or is_ocean) then
            roll = roll - ore.weight
            if roll < 0 then return ore end
        end
    end
end

local function paint(g, surface_at, ore, x, y, z, rx, ry, rz, salt)
    local min_y = math.max(g.y0, y - ry, 3)
    local max_y = math.min(g.y0 + g.size - 1, y + ry)
    if min_y > max_y then return end
    local prefix = "nordic_ores:" .. ore.id .. "_ore_"
    for px = math.max(g.x0, x - rx), math.min(g.x0 + g.size - 1, x + rx) do
        local dx = ((px - x) / rx)^2
        for pz = math.max(g.z0, z - rz), math.min(g.z0 + g.size - 1, z + rz) do
            local radius = dx + ((pz - z) / rz)^2
            if radius <= 1 and (not ore.ocean or ocean(surface_at(px, pz))) then
                for py = min_y, max_y do
                    local distance = radius + ((py - y) / ry)^2
                    if distance <= 1 then
                        local host = hosts[g.get(px, py, pz)]
                        if host then
                            local roll = hash(g.seed, px, py, pz, salt) % 100
                            if distance <= 0.72 or roll < 80 then
                                local quality = roll < 10 and "_rich" or ""
                                g.set(px, py, pz, prefix .. host .. quality)
                            end
                        end
                    end
                end
            end
        end
    end
end

local deposits = {
    { cell = 24, tries = 3, chance = 54, extra = 29, reach = 3, x = 2, y = 1, z = 2, variation = 2, salt = 13 },
    { cell = 64, tries = 2, chance = 41, extra = 24, reach = 7, x = 4, y = 2, z = 3, variation = 3, salt = 29 },
    { cell = 144, tries = 1, chance = 32, extra = 29, reach = 14, x = 10, y = 5, z = 8, variation = 5, salt = 53 },
}

local function generate_deposits(g, surface_at, layer)
    local size, reach = layer.cell, layer.reach
    local x_end, y_end, z_end = g.x0 + g.size - 1, g.y0 + g.size - 1, g.z0 + g.size - 1
    for ax = (g.x0 - reach) // size, (x_end + reach) // size do
        for az = (g.z0 - reach) // size, (z_end + reach) // size do
            for ay = math.max(0, (g.y0 - reach) // size), (y_end + reach) // size do
                for k = 1, layer.tries do
                    local salt = layer.salt + k
                    local random = hash(g.seed, ax, ay, az, salt)
                    local x = ax * size + (random & 0xffff) % size
                    local y = ay * size + ((random >> 16) & 0xffff) % size
                    local z = az * size + ((random >> 32) & 0xffff) % size
                    if y >= 4 and x >= g.x0 - reach and x <= x_end + reach
                        and y >= g.y0 - reach and y <= y_end + reach
                        and z >= g.z0 - reach and z <= z_end + reach then
                        local surface = surface_at(x, z)
                        local chance = layer.chance + (mountain(g, surface) and layer.extra or 0)
                        local detail = hash(g.seed, ax, ay, az, salt + 79)
                        if (random >> 48) % 100 < chance then
                            local ore = choose_ore(surface, y, detail & 0xffff)
                            if ore then
                                local rx = layer.x + ((detail >> 16) % layer.variation)
                                local ry = layer.y + ((detail >> 29) % math.max(1, layer.variation // 2))
                                local rz = layer.z + ((detail >> 42) % layer.variation)
                                paint(g, surface_at, ore, x, y, z, rx, ry, rz, salt)
                            end
                        end
                    end
                end
            end
        end
    end
end

local outcrop_ores = {}
for _, ore in ipairs(ores) do
    if ore.outcrop then outcrop_ores[#outcrop_ores + 1] = ore end
end

-- Every chunk recomputes the same anchor, including chunks above the deposit.
local function for_outcrops(g, surface_at, reach, visit)
    local cell = 40
    for ax = (g.x0 - reach) // cell, (g.x0 + g.size - 1 + reach) // cell do
        for az = (g.z0 - reach) // cell, (g.z0 + g.size - 1 + reach) // cell do
            local r = hash(g.seed, ax, 0, az, 211)
            local x = ax * cell + (r & 0xffff) % cell
            local z = az * cell + ((r >> 16) & 0xffff) % cell
            if x >= g.x0 - reach and x < g.x0 + g.size + reach
                and z >= g.z0 - reach and z < g.z0 + g.size + reach then
                local s = surface_at(x, z)
                local chance = mountain(g, s) and 63 or 33
                if s.water <= 0 and s.height > g.sea_level and ((r >> 32) % 100) < chance then
                    local ore = outcrop_ores[((r >> 48) % #outcrop_ores) + 1]
                    visit(ore, x, s.height - 1, z, r, s.biome)
                end
            end
        end
    end
end

tnx.on_generate({ stage = "ores", y_min = 3 }, function(g)
    if g.world_type == "base:flat" then return end
    local surface_at = surface_lookup(g)
    for_outcrops(g, surface_at, 4, function(ore, x, surface_y, z, _, biome)
        local depth = biome == "base:desert" and 13 or 6
        paint(g, surface_at, ore, x, surface_y - depth, z, 4, 2, 3, 211)
    end)
    for _, layer in ipairs(deposits) do generate_deposits(g, surface_at, layer) end
end)

local marker_ground = {
    ["base:grass"] = true, ["base:snowy_grass"] = true, ["base:dirt"] = true,
    ["base:gravel"] = true, ["base:moss"] = true, ["base:snow"] = true,
    ["base:sand"] = true, ["base:sandstone"] = true, ["base:clay"] = true, ["base:mud"] = true,
}
tnx.on_generate({ stage = "final" }, function(g)
    if g.world_type == "base:flat" then return end
    for_outcrops(g, surface_lookup(g), 0, function(ore, x, y, z, r)
        local ground = g.get(x, y, z)
        local host = hosts[ground]
        if host and r % 3 == 0 then
            g.set(x, y, z, "nordic_ores:" .. ore.id .. "_ore_" .. host)
        elseif host then
            g.set(x, y, z, "nordic_ores:" .. ore.id .. "_stain_" .. host)
        end

        local above = g.get(x, y + 1, z)
        local ground_is_in_chunk = y >= g.y0 and y < g.y0 + g.size
        if above == "air" and (host or marker_ground[ground] or not ground_is_in_chunk) then
            g.set(x, y + 1, z, "nordic_ores:" .. ore.id .. "_float")
        end
    end)
end)




require("crusher")
require("power")
require("prospect")
require("oxidize")
