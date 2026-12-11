-- Mechanical power sources for every Nordic Ores machine: a hand crank (right-click it) and a creative-only motor.
-- A source gives the machine's shaft full speed while it touches a block of the formed structure.
local base = require("machine_base")
local PREFIX = "nordic_ores:"
local CRANK = PREFIX .. "hand_crank"
local MOTOR = PREFIX .. "creative_motor"
local CLICK_SECONDS, MAX_SECONDS = 3, 12
local REFRESH = 10

local now, elapsed = 0, 0
local crank_until = {}
local driven = {}
local around = {}   -- machine key -> { cells, at }

local key = base.key
local sides = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }

-- The cells that touch the structure from outside, worked out from the formed blocks and kept for a while.
local function touching(x, y, z)
    local k = key(x, y, z)
    local cached = around[k]
    if cached and now - cached.at < REFRESH then return cached.cells end
    local cells = {}
    local structure = tnx.multiblock.info(x, y, z)
    if structure and structure.formed and structure.blocks then
        local inside = {}
        for _, b in ipairs(structure.blocks) do inside[key(b.x, b.y, b.z)] = true end
        local seen = {}
        for _, b in ipairs(structure.blocks) do
            for _, d in ipairs(sides) do
                local px, py, pz = b.x + d[1], b.y + d[2], b.z + d[3]
                local pk = key(px, py, pz)
                if not inside[pk] and not seen[pk] then
                    seen[pk] = true
                    cells[#cells + 1] = { x = px, y = py, z = pz, k = pk }
                end
            end
        end
    end
    around[k] = { cells = cells, at = now }
    return cells
end

local function powered(x, y, z)
    for _, c in ipairs(touching(x, y, z)) do
        local block = tnx.world.get_block(c)
        if block == MOTOR then return true end
        if block == CRANK and (crank_until[c.k] or 0) > now then return true end
    end
    return false
end

tnx.on("block_used", function(event)
    if event.block ~= CRANK or (event.frame or 0) ~= 0 or (event.item or "") ~= "" then return end
    local pos = { x = event.x, y = event.y, z = event.z }
    if not tnx.areas.can("player:" .. event.player, "use", pos).allowed then return end
    local k = key(pos.x, pos.y, pos.z)
    crank_until[k] = math.min(math.max(crank_until[k] or now, now) + CLICK_SECONDS, now + MAX_SECONDS)
end)

tnx.on("tick", function(event)
    now = now + event.dt
    elapsed = elapsed + event.dt
    if elapsed < 0.5 then return end
    elapsed = 0
    local seen = {}
    for _, def in ipairs(base.machines) do
        for _, m in ipairs(tnx.machines.list(def.id)) do
            local k = key(m.x, m.y, m.z)
            seen[k] = true
            local on = powered(m.x, m.y, m.z)
            if driven[k] ~= on then
                local rpm, torque = 0, 0
                if on then rpm, torque = def.shaft.rpm, def.shaft.torque end
                if pcall(tnx.machines.configure, m.x, m.y, m.z, { rpm = rpm, torque = torque }) then driven[k] = on end
            end
        end
    end
    for k in pairs(driven) do
        if not seen[k] then driven[k], around[k] = nil, nil end
    end
    for k, until_ in pairs(crank_until) do
        if until_ <= now then crank_until[k] = nil end
    end
end)

tnx.on("world_stopping", function() crank_until, driven, around = {}, {}, {} end)
