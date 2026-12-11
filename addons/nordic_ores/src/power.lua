-- Mechanical power sources for the crusher: a hand crank (right-click it) and a creative-only motor.
-- A source gives the crusher's shaft full speed while it touches the crusher's 3x3x3 structure.
local PREFIX = "nordic_ores:"
local MACHINE = PREFIX .. "crusher"
local CRANK = PREFIX .. "hand_crank"
local MOTOR = PREFIX .. "creative_motor"
local RPM, TORQUE = 60, 100
local CLICK_SECONDS, MAX_SECONDS = 3, 12

local now, elapsed = 0, 0
local crank_until = {}
local driven = {}

local function key(x, y, z) return x .. "," .. y .. "," .. z end

-- The 54 positions that touch the faces of the 3x3x3 cube around the controller.
local touching = {}
for _, side in ipairs({ -2, 2 }) do
    for a = -1, 1 do
        for b = -1, 1 do
            touching[#touching + 1] = { side, a, b }
            touching[#touching + 1] = { a, side, b }
            touching[#touching + 1] = { a, b, side }
        end
    end
end

local function powered(x, y, z)
    for _, d in ipairs(touching) do
        local px, py, pz = x + d[1], y + d[2], z + d[3]
        local block = tnx.world.get_block({ x = px, y = py, z = pz })
        if block == MOTOR then return true end
        if block == CRANK and (crank_until[key(px, py, pz)] or 0) > now then return true end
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
    for _, m in ipairs(tnx.machines.list(MACHINE)) do
        local k = key(m.x, m.y, m.z)
        seen[k] = true
        local on = powered(m.x, m.y, m.z)
        if driven[k] ~= on then
            if pcall(tnx.machines.configure, m.x, m.y, m.z, { rpm = on and RPM or 0, torque = on and TORQUE or 0 }) then
                driven[k] = on
            end
        end
    end
    for k in pairs(driven) do
        if not seen[k] then driven[k] = nil end
    end
    for k, until_ in pairs(crank_until) do
        if until_ <= now then crank_until[k] = nil end
    end
end)

tnx.on("world_stopping", function() crank_until, driven = {}, {} end)
