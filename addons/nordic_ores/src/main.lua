local catalog = require("catalog")
local ores = catalog.ores
local hosts = {
    ["base:stone"] = "stone",
    ["base:deepstone"] = "deepstone",
    ["base:granite"] = "granite",
    ["base:slate"] = "slate",
    ["base:basalt"] = "basalt",
    -- rocks of Nordic Biomes: the ore gets the look of the nearest base rock
    ["nordic_biomes:gneiss"] = "granite",
    ["nordic_biomes:gabbro"] = "basalt",
    ["nordic_biomes:tuff"] = "deepstone",
    ["nordic_biomes:limestone"] = "stone",
}
-- How much of each ore a rock holds, against plain stone (1 where nothing is said).
local granite = { gold = 2, tin = 2.5, tungsten = 3, uranium = 3, lithium = 2.5, quartz = 2, fluorite = 2, silver = 1.5,
    coal = 0.1, salt = 0, limestone = 0, phosphate = 0.2, potash = 0.2, graphite = 0.5 }
local basalt = { iron = 1.8, copper = 1.8, nickel = 3, cobalt = 2.5, chromium = 3, platinum = 3, titanium = 2.5, diamond = 2.5, sulfur = 1.5,
    coal = 0.1, salt = 0, limestone = 0, phosphate = 0.2, potash = 0.2, quartz = 0.4, tin = 0.3 }
local rich_in = {
    ["base:granite"] = granite, ["nordic_biomes:gneiss"] = granite,
    ["base:basalt"] = basalt, ["nordic_biomes:gabbro"] = basalt,
    ["base:slate"] = { coal = 2, graphite = 2.5, sulfur = 1.8, silver = 1.8, lead = 1.8, zinc = 1.6, chromium = 0.3, platinum = 0.3, diamond = 0.3 },
    ["nordic_biomes:tuff"] = { sulfur = 3, copper = 1.8, gold = 1.8, silver = 1.8, fluorite = 1.5, coal = 0.2, salt = 0.3, limestone = 0.2 },
    ["nordic_biomes:limestone"] = { limestone = 3, lead = 2.2, zinc = 2.2, salt = 2, phosphate = 2.5, potash = 2, coal = 1.5, fluorite = 1.8,
        chromium = 0, platinum = 0, uranium = 0.3, diamond = 0, nickel = 0.2 },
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

local weights = { plain = {} } -- weights[rock][i]: the weight of ores[i] there, times 10 to stay whole
for i, ore in ipairs(ores) do weights.plain[i] = ore.weight * 10 end
for rock, rich in pairs(rich_in) do
    weights[rock] = {}
    for i, ore in ipairs(ores) do weights[rock][i] = math.floor(ore.weight * 10 * (rich[ore.id] or 1) + 0.5) end
end

local function choose_ore(surface, y, random, rock)
    local weight = weights[rock] or weights.plain
    local depth = surface.height - y
    local is_ocean = ocean(surface)
    local total = 0
    for i, ore in ipairs(ores) do
        if depth >= ore.shallow and depth <= ore.deep and (not ore.ocean or is_ocean) then
            total = total + weight[i]
        end
    end
    if total == 0 then return nil end
    local roll = random % total
    for i, ore in ipairs(ores) do
        if depth >= ore.shallow and depth <= ore.deep and (not ore.ocean or is_ocean) then
            roll = roll - weight[i]
            if roll < 0 then return ore end
        end
    end
end

-- ore_in(rock) gives the ore this deposit has in that rock (nil = none), so a deposit across two rocks may hold two ores and
-- every chunk agrees without looking at blocks outside itself.
local function paint(g, surface_at, ore_in, x, y, z, rx, ry, rz, salt)
    local min_y = math.max(g.y0, y - ry, 3)
    local max_y = math.min(g.y0 + g.size - 1, y + ry)
    if min_y > max_y then return end
    for px = math.max(g.x0, x - rx), math.min(g.x0 + g.size - 1, x + rx) do
        local dx = ((px - x) / rx)^2
        for pz = math.max(g.z0, z - rz), math.min(g.z0 + g.size - 1, z + rz) do
            local radius = dx + ((pz - z) / rz)^2
            if radius <= 1 then
                for py = min_y, max_y do
                    local distance = radius + ((py - y) / ry)^2
                    if distance <= 1 then
                        local rock = g.get(px, py, pz)
                        local host = hosts[rock]
                        local ore = host and ore_in(rock)
                        if ore and (not ore.ocean or ocean(surface_at(px, pz))) then
                            local roll = hash(g.seed, px, py, pz, salt) % 100
                            if distance <= 0.72 or roll < 80 then
                                local quality = roll < 10 and "_rich" or ""
                                g.set(px, py, pz, "nordic_ores:" .. ore.id .. "_ore_" .. host .. quality)
                            end
                        end
                    end
                end
            end
        end
    end
end

-- The world's own choice (Create world): how many veins, and how large (a radius: 1.26 is twice the ore, 1.55 four times).
local FREQUENCY = ({ rare = 0.5, normal = 1, often = 2, very_often = 3 })[tnx.settings.get("vein_frequency")] or 1
local SIZE = ({ small = 0.75, normal = 1, large = 1.26, huge = 1.55 })[tnx.settings.get("vein_size")] or 1
-- Radii are whole blocks: r (0 to 1, from the vein's own hash) decides which way each vein rounds, so the average is right.
-- Outcrops use 0.5: the plain nearest number.
local function sized(radius, r) return math.max(1, math.floor(radius * SIZE + (r or 0.5))) end

local deposits = {
    { cell = 24, tries = 3, chance = 54, extra = 29, reach = 3, x = 2, y = 1, z = 2, variation = 2, salt = 13 },
    { cell = 64, tries = 2, chance = 41, extra = 24, reach = 7, x = 4, y = 2, z = 3, variation = 3, salt = 29 },
    { cell = 144, tries = 1, chance = 32, extra = 29, reach = 14, x = 10, y = 5, z = 8, variation = 5, salt = 53 },
}

for _, layer in ipairs(deposits) do
    layer.reach = math.ceil(layer.reach * SIZE)
    -- more veins are more tries, as the chance cannot go above 100 %
    if FREQUENCY > 1 then layer.tries = layer.tries * FREQUENCY end
end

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
                        if FREQUENCY < 1 then chance = chance * FREQUENCY end
                        local detail = hash(g.seed, ax, ay, az, salt + 79)
                        if (random >> 48) % 100 < chance then
                            local rx = layer.x + ((detail >> 16) % layer.variation)
                            local ry = layer.y + ((detail >> 29) % math.max(1, layer.variation // 2))
                            local rz = layer.z + ((detail >> 42) % layer.variation)
                            local up = ((detail >> 50) & 63) / 64
                            local found = {}
                            paint(g, surface_at, function(rock)
                                if found[rock] == nil then found[rock] = choose_ore(surface, y, detail & 0xffff, rock) or false end
                                return found[rock]
                            end, x, y, z, sized(rx, up), sized(ry, up), sized(rz, up), salt)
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
                local chance = (mountain(g, s) and 63 or 33) * FREQUENCY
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
    for_outcrops(g, surface_at, sized(4), function(ore, x, surface_y, z, _, biome)
        local depth = biome == "base:desert" and 13 or 6
        paint(g, surface_at, function() return ore end, x, surface_y - depth, z, sized(4), sized(2), sized(3), 211)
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
require("washer")
require("arc_furnace")
require("casting")
require("drill")
require("power")
require("prospect")
require("oxidize")
require("machine_parts")
