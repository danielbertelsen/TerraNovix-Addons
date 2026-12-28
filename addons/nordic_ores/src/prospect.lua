-- Prospecting tools. They read the real ore blocks around the player (loaded chunks only) in small boxes, a few per tick.
--   hammer   16 blocks: the nearest ore, nothing else
--   detector 32 blocks: every ore type found, with amount and distance
--   scanner  64 blocks: also offset, depth range and amount, and the ore fields under the bedrock within 256 blocks (fields.lua)
-- Every result also says where the nearest one is relative to where the player looks (ahead/behind, left/right, up/down).
-- The key "O" (prospect_target) while holding a tool opens a window to search for one ore only.
local catalog = require("catalog")
local fields = require("fields")
local PREFIX = "nordic_ores:"
local MESSAGE = "nordic_ores.prospect"
local BOX = 24
local BOXES_PER_TICK = 4
local FIELD_RADIUS, FIELDS_SHOWN = 256, 5
local TOOLS = {
    [PREFIX .. "prospectors_hammer"] = { radius = 16, mode = "near" },
    [PREFIX .. "ore_detector"] = { radius = 32, mode = "list" },
    [PREFIX .. "geological_scanner"] = { radius = 64, mode = "full" },
}
local ORE_TAG = "#" .. PREFIX .. "ore_blocks"
local known = {}
for _, ore in ipairs(catalog.ores) do known[ore.id] = true end

local HOSTS = { "stone", "deepstone", "granite", "slate", "basalt" }
local WINDOW, RESULT = "prospect_target", "prospect_result"
local KEY = "prospect_target"

local jobs = {}
local targets = {}   -- player id -> ore id (nil = every ore)

tnx.register_key({ id = KEY, key = "O", text = MESSAGE .. ".key" })

local function target_blocks(ore)
    local list = {}
    for _, host in ipairs(HOSTS) do
        list[#list + 1] = PREFIX .. ore .. "_ore_" .. host
        list[#list + 1] = PREFIX .. ore .. "_ore_" .. host .. "_rich"
    end
    return list
end

-- Direction relative to where the player looks: ahead/behind, left/right, up/down.
local function relative(job, dx, dy, dz)
    local fx, fz = job.fx, job.fz
    local ahead = math.floor(dx * fx + dz * fz + 0.5)
    local right = math.floor(dx * -fz + dz * fx + 0.5)
    local function part(n, plus, minus)
        if n > 0 then return plus, n elseif n < 0 then return minus, -n end
        return "none", 0
    end
    local f, fn = part(ahead, "ahead", "behind")
    local s, sn = part(right, "right", "left")
    local v, vn = part(dy, "up", "down")
    return MESSAGE .. ".dir." .. f .. "_" .. s .. "_" .. v, { ahead = fn, side = sn, height = vn }
end

-- The result is a list: the game shows only one message at a time. A row does not wrap and has room for about 786 px,
-- so the texts are short; drill_test checks them.
local function tell(job, text, args, color)
    local rows = job.rows
    rows[#rows + 1] = { id = "row_" .. #rows + 1, text = text, args = args, color = color }
end

local function tell_direction(job, e)
    local key, args = relative(job, e.dx, e.dy, e.dz)
    tell(job, key, args, "#a99d8d")
end

local function show(job)
    if #job.rows == 1 then
        tnx.players.message(job.player, job.rows[1].text, job.rows[1].args)
        return
    end
    tnx.ui.open(job.player, RESULT, { title = MESSAGE .. ".result_title", width = 860, widgets = {
        { type = "list", id = "result", rows = job.rows, height = math.max(80, math.min(480, #job.rows * 40)) } } })
end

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

-- Straight down does not matter for a field: the direction is along the ground.
local function tell_fields(job)
    local list = fields.near(job.x, job.z, FIELD_RADIUS, job.target)
    if #list == 0 then
        tell(job, MESSAGE .. ".no_field", { radius = FIELD_RADIUS })
    end
    for i = 1, math.min(#list, FIELDS_SHOWN) do
        local d = list[i]
        tell(job, MESSAGE .. "_field." .. d.field.id, nil, "#e7b36a")
        tell(job, MESSAGE .. ".field_left", {
            count = math.max(100, math.floor(d.remaining / 100 + 0.5) * 100), distance = math.floor(d.distance + 0.5) })
        tell_direction(job, { dx = d.x - job.x, dy = 0, dz = d.z - job.z })
    end
end

local function finish(job)
    local found = {}
    for id, e in pairs(job.ores) do found[#found + 1] = { id = id, e = e } end
    table.sort(found, function(a, b) return a.e.distance < b.e.distance end)
    if job.mode == "full" then tell_fields(job) end -- first: up to 26 ores would push them out of sight
    if #found == 0 then
        tell(job, MESSAGE .. ".empty", { radius = job.radius })
    elseif job.mode == "near" then
        local f = found[1]
        tell(job, MESSAGE .. "_near." .. f.id, {
            distance = string.format("%.0f", f.e.distance), dx = f.e.dx, dy = f.e.dy, dz = f.e.dz })
        tell_direction(job, f.e)
    else
        for _, f in ipairs(found) do
            local e = f.e
            if job.mode == "list" then
                tell(job, MESSAGE .. "_list." .. f.id, {
                    count = e.count, distance = string.format("%.0f", e.distance) })
                tell_direction(job, e)
            else
                tell(job, MESSAGE .. "_full." .. f.id, {
                    count = e.count, distance = string.format("%.0f", e.distance),
                    ymin = e.ymin, ymax = e.ymax })
                tell_direction(job, e)
            end
        end
    end
    if job.unloaded > 0 then
        tell(job, MESSAGE .. ".unloaded", { count = job.unloaded })
    end
    show(job)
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
            local look = player.look or { x = 0, z = -1 }
            local length = math.sqrt(look.x * look.x + look.z * look.z)
            local fx, fz = 0, -1
            if length > 0.01 then fx, fz = look.x / length, look.z / length end
            local target = targets[player.id]
            jobs[player.id] = {
                player = player.id, x = x, y = y, z = z, radius = tool.radius, mode = tool.mode,
                boxes = boxes(x, y, z, tool.radius), index = 1, ores = {}, rows = {}, unloaded = 0, fx = fx, fz = fz, target = target,
                filter = target and target_blocks(target) or { ORE_TAG },
            }
            if target then
                tnx.players.message(player.id, MESSAGE .. ".start_target." .. target, { radius = tool.radius })
            else
                tnx.players.message(player.id, MESSAGE .. ".start", { radius = tool.radius })
            end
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
                { blocks = job.filter, positions = true, max = 4096 })
            if ok and r then absorb(job, r) end
        end
        if job.index > #job.boxes then
            jobs[player] = nil
            finish(job)
        end
    end
end)

-- Choosing what to look for: press the key (O by default) while holding a prospecting tool.
local function open_targets(player)
    local current = targets[player]
    local widgets = { { type = "label", text = MESSAGE .. ".choose", size = 18 } }
    widgets[#widgets + 1] = { type = "button", id = "all", text = MESSAGE .. ".target.all", enabled = current ~= nil }
    for i, ore in ipairs(catalog.ores) do
        widgets[#widgets + 1] = { type = "button", id = "ore_" .. ore.id, text = MESSAGE .. ".target." .. ore.id,
            inline = (i - 1) % 4 ~= 0, enabled = current ~= ore.id }
    end
    tnx.ui.open(player, WINDOW, { title = MESSAGE .. ".choose_title", width = 560, widgets = widgets })
end

tnx.on("key_pressed", function(event)
    if event.key ~= KEY then return end
    local held = tnx.inventory.held(event.player)
    if held and TOOLS[held.item] then open_targets(event.player) end
end)

tnx.on("ui_action", function(event)
    if event.window ~= WINDOW then return end
    local id = event.button or ""
    if id == "all" then
        targets[event.player] = nil
        tnx.players.message(event.player, MESSAGE .. ".target_set.all")
    else
        local ore = id:match("^ore_(%a+)$")
        if not ore or not known[ore] then return end
        targets[event.player] = ore
        tnx.players.message(event.player, MESSAGE .. ".target_set." .. ore)
    end
    tnx.ui.close(event.player, WINDOW)
end)

tnx.on("player_left", function(event) jobs[event.id] = nil; targets[event.id] = nil end)
tnx.on("world_stopping", function() jobs, targets = {}, {} end)
