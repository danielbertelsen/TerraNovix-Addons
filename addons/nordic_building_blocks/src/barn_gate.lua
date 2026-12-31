local prefix = "nordic_building_blocks:"
local air = "base:air"
local open = prefix .. "barn_gate"
local closed = prefix .. "barn_gate_closed"
local moving = prefix .. "barn_gate_moving"
local barrier = prefix .. "barn_gate_barrier"
local journalKey = "barn_gate_transitions"
local anchors = { [open] = true, [closed] = true, [moving] = true }
local journal
local playback = {}
local animationTimeout = 1.2

local function offset(pos, x, y, z)
    return { x = pos.x + x, y = pos.y + y, z = pos.z + z, frame = pos.frame or 0 }
end

local function key(pos)
    return string.format("%d:%d:%d:%d", pos.frame or 0, pos.x, pos.y, pos.z)
end

local function state()
    if journal == nil then
        journal = tnx.data.get(journalKey) or {}
    end
    return journal
end

local function eachCell(anchor, sweep, visit)
    for z = sweep and -2 or 0, 0 do
        for y = 0, 3 do
            for x = 1, 4 do
                if visit(offset(anchor, x, y, z)) == false then
                    return false
                end
            end
        end
    end
    return true
end

local function reserved(pos)
    for z = 0, 2 do
        for y = -3, 0 do
            for x = -4, -1 do
                if anchors[tnx.world.get_block(offset(pos, x, y, z))] then
                    return true
                end
            end
        end
    end
    return false
end

local function overlapsGate(pos)
    -- Two 4 x 4 x 3 reservations intersect only within these anchor offsets.
    for z = -2, 2 do
        for y = -3, 3 do
            for x = -3, 3 do
                if anchors[tnx.world.get_block(offset(pos, x, y, z))] then
                    return true
                end
            end
        end
    end
    return false
end

local function clearSweep(anchor, player, allowBarriers)
    return eachCell(anchor, true, function(pos)
        local block = tnx.world.get_block(pos)
        if block ~= air and not (allowBarriers and pos.z == anchor.z and block == barrier) then
            return false
        end
        return tnx.areas.can(player, "build", pos).allowed
    end)
end

local function clearOfPlayers(pos)
    for _, player in ipairs(tnx.players.list()) do
        if (player.frame or 0) == (pos.frame or 0)
            and player.x > pos.x + 0.65 and player.x < pos.x + 5.35
            and player.y > pos.y - 1.85 and player.y < pos.y + 4.1
            and player.z > pos.z + 0.05 and player.z < pos.z + 0.95 then
            return false
        end
    end
    return true
end

-- Reserve air cells by rejecting placement. Only the closed gate uses physical blockers.
tnx.on("before_block_change", function(event)
    if event.player == 0 then
        return
    end
    if event.old == moving or event.old == barrier then
        return false
    end
    if event.new == open then
        local player = "player:" .. event.player
        if reserved(event) or not clearSweep(event, player, false) or overlapsGate(event) then
            return { cancel = true, reason = "nordic_building_blocks.gate.needs_space" }
        end
    elseif event.new ~= air and reserved(event) then
        return { cancel = true, reason = "nordic_building_blocks.gate.reserved" }
    end
end)

local function setBarriers(anchor, desired)
    local synchronized = true
    eachCell(anchor, false, function(pos)
        local actual = tnx.world.get_block(pos)
        if actual == nil then
            synchronized = false
        elseif actual == air and desired == barrier or actual == barrier and desired == air then
            tnx.world.set_block(pos, desired)
            synchronized = false
        end
    end)
    return synchronized
end

tnx.on("block_changed", function(event)
    if anchors[event.old] and not anchors[event.new] then
        local pos = offset(event, 0, 0, 0)
        pos.target = air
        local pending = state()
        pending[key(pos)] = pos
        tnx.data.set(journalKey, pending)
    end
end, { blocks = { "nordic_building_blocks:*" } })

local function unavailable(player, reason)
    tnx.players.message(player, "nordic_building_blocks.gate." .. reason)
end

tnx.on("block_used", function(event)
    if event.item ~= "" or (event.block ~= open and event.block ~= closed) then
        return
    end
    local pos = offset(event, 0, 0, 0)
    local id = key(pos)
    local pending = state()
    if pending[id] or tnx.world.get_block(pos) ~= event.block then
        return
    end
    local player = "player:" .. event.player
    if not tnx.areas.can(player, "use", pos).allowed or not tnx.areas.can(player, "build", pos).allowed then
        return
    end
    if not clearSweep(pos, player, true) or (event.block == open and not clearOfPlayers(pos)) then
        unavailable(event.player, "needs_space")
        return
    end
    pos.target = event.block == open and closed or open
    pending[id] = pos
    if not tnx.data.set(journalKey, pending).ok then
        pending[id] = nil
        unavailable(event.player, "storage_disabled")
        return
    end
    playback[id] = { elapsed = 0 }
    tnx.world.set_block(pos, moving)
end)

local function updateGate(id, pos, actual, dt)
    local active = playback[id]
    if pos.target == air then
        return setBarriers(pos, air)
    end
    if actual ~= moving then
        -- The move or its final block update can be queued for the next server tick.
        if active and not active.effect and actual ~= pos.target and active.elapsed < 1 then
            active.elapsed = active.elapsed + dt
            return false
        end
        return true
    end

    if active then
        if not active.effect then
            local effectId = ("gate_" .. id):gsub("-", "m"):gsub(":", "_")
            if #effectId <= 32 then
                tnx.fx.set(effectId, pos, {
                    range = 32,
                    model = {
                        id = prefix .. "barn_gate_motion",
                        texture = prefix .. "barn_gate_spruce_motion",
                        animation = pos.target == open and "gate_open" or "gate_close",
                    },
                })
            end
            tnx.play_sound(prefix .. "creak", pos.x + 0.5, pos.y + 1, pos.z + 0.5)
            active.effect = effectId
            active.elapsed = 0
        end
        active.elapsed = active.elapsed + dt
        if active.elapsed < 0.55 then
            return false
        end
    end

    -- A saved transition also finishes here after reloading, without replaying its animation.
    if not eachCell(pos, false, function(cell) return tnx.world.get_block(cell) ~= nil end) then
        return false
    end
    if pos.target == closed then
        local unobstructed = eachCell(pos, false, function(cell)
            local block = tnx.world.get_block(cell)
            return block == air or block == barrier
        end)
        if not unobstructed or not clearOfPlayers(pos) then
            pos.target = open
            tnx.data.set(journalKey, state())
        end
    end
    local desired = pos.target == closed and barrier or air
    if setBarriers(pos, desired) then
        tnx.world.set_block(pos, pos.target)
    end
    return false
end

tnx.on("tick", function(event)
    local pending = state()
    for id, pos in pairs(pending) do
        local actual = tnx.world.get_block(pos)
        local complete = actual ~= nil and updateGate(id, pos, actual, event.dt)
        local active = playback[id]
        if active and active.effect and active.effect ~= "" then
            active.effectAge = (active.effectAge or 0) + event.dt
            if (complete or active.effectAge >= animationTimeout) and #active.effect <= 32 then
                tnx.fx.remove(active.effect)
                -- Keep a marker so a stalled transition cannot restart the effect.
                active.effect = ""
            end
        end
        if complete then
            playback[id] = nil
            pending[id] = nil
            tnx.data.set(journalKey, pending)
        end
    end
end)
