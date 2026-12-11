-- Prospecting tools. They read the real ore blocks around the player (loaded chunks only) in small boxes, a few per tick.
--   hammer   16 blocks: the nearest ore, nothing else
--   detector 32 blocks: every ore type found, with amount and distance
--   scanner  64 blocks: also direction (offset from you), depth range and amount
local catalog = require("catalog")
local PREFIX = "nordic_ores:"
local MESSAGE = "nordic_ores.prospect"
local BOX = 24
local BOXES_PER_TICK = 4
local TOOLS = {
    [PREFIX .. "prospectors_hammer"] = { radius = 16, mode = "near" },
    [PREFIX .. "ore_detector"] = { radius = 32, mode = "list" },
    [PREFIX .. "geological_scanner"] = { radius = 64, mode = "full" },
}
local ORE_TAG = "#" .. PREFIX .. "ore_blocks"
local known = {}
for _, ore in ipairs(catalog.ores) do known[ore.id] = true end

local jobs = {}

local function ore_of(block)
    local id, rich = block:match("^nordic_ores:(%a+)_ore_%a+_rich$"), 2
    if not id then id, rich = block:match("^nordic_ores:(%a+)_ore_%a+$"), 1 end
    if id and known[id] then return id, rich end
end

local function boxes(px, py, pz, radius)
    local list = {}
    local y_low, y_high = math.max(0, py - radius), py + radius
    for x = px - radius, px + radius, BOX do
        for y = y_low, y_high, BOX do
            for z = pz - radius, pz + radius, BOX do
                list[#list + 1] = {
                    x, y, z,
                    math.min(x + BOX - 1, px + radius), math.min(y + BOX - 1, y_high), math.min(z + BOX - 1, pz + radius),
                }
            end
        end
    end
    table.sort(list, function(a, b)
        local function d(c) return (c[1] - px) ^ 2 + (c[2] - py) ^ 2 + (c[3] - pz) ^ 2 end
        return d(a) < d(b)
    end)
    return list
end

local function finish(job)
    local found = {}
    for id, e in pairs(job.ores) do found[#found + 1] = { id = id, e = e } end
    table.sort(found, function(a, b) return a.e.distance < b.e.distance end)
    if #found == 0 then
        tnx.players.message(job.player, MESSAGE .. ".empty", { radius = job.radius })
    elseif job.mode == "near" then
        local f = found[1]
        tnx.players.message(job.player, MESSAGE .. "_near." .. f.id, {
            distance = string.format("%.0f", f.e.distance), dx = f.e.dx, dy = f.e.dy, dz = f.e.dz })
    else
        for _, f in ipairs(found) do
            local e = f.e
            if job.mode == "list" then
                tnx.players.message(job.player, MESSAGE .. "_list." .. f.id, {
                    count = e.count, distance = string.format("%.0f", e.distance) })
            else
                tnx.players.message(job.player, MESSAGE .. "_full." .. f.id, {
                    count = e.count, distance = string.format("%.0f", e.distance),
                    dx = e.dx, dy = e.dy, dz = e.dz, ymin = e.ymin, ymax = e.ymax })
            end
        end
    end
    if job.unloaded > 0 then
        tnx.players.message(job.player, MESSAGE .. ".unloaded", { count = job.unloaded })
    end
end

local function absorb(job, r)
    job.unloaded = job.unloaded + (r.unloaded or 0)
    for block, n in pairs(r.counts or {}) do
        local id, weight = ore_of(block)
        if id then
            local e = job.ores[id]
            if not e then
                e = { count = 0, distance = math.huge, ymin = math.huge, ymax = -math.huge, dx = 0, dy = 0, dz = 0 }
                job.ores[id] = e
            end
            e.count = e.count + n * weight
        end
    end
    for _, p in ipairs(r.positions or {}) do
        local id = ore_of(p.block)
        local e = id and job.ores[id]
        if e then
            local dx, dy, dz = p.x - job.x, p.y - job.y, p.z - job.z
            local d = math.sqrt(dx * dx + dy * dy + dz * dz)
            if d < e.distance then e.distance, e.dx, e.dy, e.dz = d, dx, dy, dz end
            e.ymin, e.ymax = math.min(e.ymin, p.y), math.max(e.ymax, p.y)
        end
    end
end

tnx.on("item_used", function(event)
    local tool = TOOLS[event.item]
    if not tool or jobs[event.player] then return end
    for _, player in ipairs(tnx.players.list()) do
        if player.id == event.player then
            local x, y, z = math.floor(player.x), math.floor(player.y), math.floor(player.z)
            jobs[player.id] = {
                player = player.id, x = x, y = y, z = z, radius = tool.radius, mode = tool.mode,
                boxes = boxes(x, y, z, tool.radius), index = 1, ores = {}, unloaded = 0,
            }
            tnx.players.message(player.id, MESSAGE .. ".start", { radius = tool.radius })
            return
        end
    end
end)

tnx.on("tick", function()
    for player, job in pairs(jobs) do
        for _ = 1, BOXES_PER_TICK do
            local b = job.boxes[job.index]
            if not b then break end
            job.index = job.index + 1
            local ok, r = pcall(tnx.world.scan, b[1], b[2], b[3], b[4], b[5], b[6],
                { blocks = { ORE_TAG }, positions = true, max = 4096 })
            if ok and r then absorb(job, r) end
        end
        if job.index > #job.boxes then
            jobs[player] = nil
            finish(job)
        end
    end
end)

tnx.on("player_left", function(event) jobs[event.id] = nil end)
tnx.on("world_stopping", function() jobs = {} end)
