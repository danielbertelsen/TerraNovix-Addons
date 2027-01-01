-- The drilling rigs (punkt 711): shaft-driven multiblocks in three tiers that bore a 1x1, 2x2 or 3x3 hole down to the bedrock
-- and then bring up ore from the field below it (fields.lua). The core machine only makes "strokes": one per cycle, while the
-- shaft turns. The step spends a stroke on one layer of the hole or one ore from the field. A stroke that cannot be used
-- stays in the buffer, so a rig that has to wait stops and draws no power.
local base = require("machine_base")
local fields = require("fields")
local PREFIX = "nordic_ores:"
local FRAME, INLET = PREFIX .. "machine_frame", PREFIX .. "crusher_shaft_inlet"
local PIPE, BEDROCK = PREFIX .. "drill_pipe", "base:core_bedrock"
local STONE_HATCH = PREFIX .. "stone_hatch"
local STROKE = PREFIX .. "drill_stroke"
local STATE = PREFIX .. "drill_state"
local TEXT = "nordic_ores.drill."
local TAG = "nordic_ores:drill"
local HOLD = "drill:"

-- What the crusher cannot take (stone and minerals) goes here when the rig has one, so a belt to a crusher never stops.
tnx.register_grid_node({ block = STONE_HATCH, resource = "tnx:items", role = "storage", rate = 8, capacity = 64, slots = 8,
    container = "out", priority = -10 })

local raw, metal = {}, {}
for _, ore in ipairs(require("catalog").ores) do raw[ore.id], metal[ore.id] = ore.raw, ore.kind == "metal" end

-- y is the lowest layer that is paid for (-1 = not started), owner the player who placed the controller.
tnx.register_component_type({ id = STATE, fields = {
    y = { type = "integer", unit = "1", default = -1 }, arrived = { type = "boolean", default = false },
    owner = { type = "integer", unit = "1", default = 0 },
    stop = { type = "string", default = "" }, -- why it waits, for automation (a key under nordic_ores.drill.reason)
} })

local LEGS2, TOP2 = { "F  F", "    ", "    ", "F  F" }, { "FFFF", "FFFF", "FFFF", "FFFF" }
local LEGS3, TOP3 = { "F   F", "     ", "  R  ", "     ", "F   F" }, { "FFFFF", "FFFFF", "FFFFF", "FFFFF", "FFFFF" }
-- time: seconds per stroke at full speed. spin_up: seconds from standstill to full speed.
-- side, rare: how many of 20 ores are the field's side ore and its rare ore.
local TIERS = {
    { time = 4, spin_up = 60, side = 0, rare = 0, shaft = { rpm = 60, torque = 100, min_rpm = 20 },
        pattern = { { "FSF", "FHF", "FFF" }, { "FCF", "FRF", "FFF" }, { "F F", " R ", "F F" }, { "FFF", "FRF", "FFF" } } },
    { time = 2, spin_up = 20, side = 5, rare = 0, shaft = { rpm = 60, torque = 400, min_rpm = 20 },
        pattern = { { "FSFF", "FHHF", "FHHF", "FFFF" }, { "FCFF", "FRRF", "FRRF", "FFFF" }, LEGS2, LEGS2, TOP2 } },
    { time = 1, spin_up = 5, side = 5, rare = 2, shaft = { rpm = 600, torque = 200, min_rpm = 200 },
        pattern = { { "FFSFF", "FHHHF", "FHHHF", "FHHHF", "FFFFF" }, { "FFCFF", "FRRRF", "FRRRF", "FRRRF", "FFFFF" },
            LEGS3, LEGS3, LEGS3, TOP3 } },
}

local rigs = {}  -- controller position -> { speed, credit, idle, reason, field, left }: what need not be saved
local holds = {} -- controller position -> true while it holds the chunk it digs in
local function key(p) return p.x .. "," .. p.y .. "," .. p.z end
local function rig_at(k)
    rigs[k] = rigs[k] or { speed = 0, credit = 0, idle = 0 }
    return rigs[k]
end

local function release(k)
    if holds[k] then
        holds[k] = nil
        tnx.chunks.release(HOLD .. k)
    end
end

-- The hole's columns, the output hatches and the stone hatches.
local function parts_of(tier, x, y, z)
    local s = tnx.multiblock.info(x, y, z)
    local heads, outs, stones = {}, {}, {}
    for _, b in ipairs(s and s.formed and s.blocks or {}) do
        local id = tnx.world.get_block(b)
        local list = id == tier.head and heads or id == base.OUTPUT_HATCH and outs or id == STONE_HATCH and stones
        if list then list[#list + 1] = b end
    end
    return heads, outs, #stones > 0 and stones or nil
end

-- What stops the rig from boring into layer y: nil = nothing, "bedrock" = the bottom is reached.
local function look_below(heads, y)
    if y < 1 then return "bedrock" end
    for _, h in ipairs(heads) do
        local block = tnx.world.get_block({ x = h.x, y = y, z = h.z })
        if not block then return "unloaded" end
        if block == BEDROCK then return "bedrock" end
    end
end

-- Where an ore (nil = stone) goes: metal to the output hatches, the rest to the stone hatches if there are any.
local function hatches_for(ore, outs, stones)
    return stones and not metal[ore or ""] and stones or outs
end

-- Digs what is left of layer y and lines it with pipe. True when the whole layer is pipe, else false and why.
local function clear_layer(heads, outs, stones, y, owner)
    local done, why = true, nil
    local as = owner > 0 and "player:" .. owner or nil
    for _, h in ipairs(heads) do
        local pos = { x = h.x, y = y, z = h.z }
        local block = tnx.world.get_block(pos)
        if block ~= PIPE then
            done = false
            if not block then return false, "unloaded" end
            if block == "air" or block == "base:air" or tnx.fluids.at(pos.x, pos.y, pos.z) then
                if not as or tnx.areas.can(as, "break", pos).allowed then tnx.world.set_block(pos, PIPE) else why = "protected" end
            else
                local into, r = hatches_for(block:match("^nordic_ores:(%a+)_ore_"), outs, stones), nil
                if #into == 0 then return false, "no_hatch" end
                for _, out in ipairs(into) do
                    r = tnx.world.dig(pos, { into = { x = out.x, y = out.y, z = out.z }, as = as, tag = TAG })
                    if r.ok or r.reason ~= "no_room" then break end
                end
                if not r.ok and r.reason ~= "busy" then
                    why = r.reason ~= "no_room" and r.reason or into == stones and "stone_full" or stones and "no_room" or "no_room_mixed"
                end
            end
        end
    end
    return done, why
end

tnx.on("dig_done", function(e)
    if e.tag == TAG and (e.frame or 0) == 0 then tnx.world.set_block({ x = e.x, y = e.y, z = e.z }, PIPE) end
end)

-- The richest field under the rig with ore left, or nil and why.
local function field_below(heads)
    local x, z = 0, 0
    for _, h in ipairs(heads) do x, z = x + h.x / #heads, z + h.z / #heads end
    local why = "no_field"
    for _, d in ipairs(tnx.deposits.at(math.floor(x + 0.5), 0, math.floor(z + 0.5))) do
        if fields.by_type[d.type] then
            if d.remaining >= 1 then return d end
            why = "empty"
        end
    end
    return nil, why
end

local function lift_ore(tier, d, outs, stones)
    local field = fields.by_type[d.type]
    local n = math.floor(d.remaining) % 20 -- counting down gives an even mix without a random number
    local ore = n < tier.rare and field.rare or n < tier.rare + tier.side and field.side or field.main
    local into = hatches_for(ore, outs, stones)
    if #into == 0 then return false, "no_hatch" end
    for _, out in ipairs(into) do
        if (tnx.transport.insert(out.x, out.y, out.z, raw[ore], 1) or 0) >= 1 then
            tnx.deposits.extract(d.id, 1)
            return true
        end
    end
    return false, into == stones and "stone_full" or "no_room"
end

-- One stroke from the machine. The rig spins up: at half speed every other stroke counts. True when there is work to do.
local function take_stroke(tier, rig, info, x, y, z)
    local ready = info.buffers[STROKE]
    if not ready or ready.amount < 1 then
        rig.idle = rig.idle + 0.5
        if rig.idle > tier.time * 4 then rig.speed, rig.credit = 0, 0 end -- stood still: it has to spin up again
        return false
    end
    if rig.credit < 1 then
        tnx.machines.extract(x, y, z, STROKE, 1)
        rig.idle = 0
        rig.speed = math.min(1, rig.speed + tier.time / tier.spin_up)
        rig.credit = rig.credit + rig.speed
    end
    return rig.credit >= 1
end

local function bore(tier, rig, info, state, heads, outs, stones, pos)
    local bottom = heads[1].y
    local y = state.y >= 0 and math.min(state.y, bottom) or bottom
    if y < bottom then
        local done, why = clear_layer(heads, outs, stones, y, state.owner)
        if not done then return why end
    end
    local below = look_below(heads, y - 1)
    if below == "bedrock" then
        tnx.components.set_block(pos, STATE, { arrived = true, y = y })
        return
    elseif below then
        return below
    end
    if not take_stroke(tier, rig, info, pos.x, pos.y, pos.z) then return end
    rig.credit = rig.credit - 1
    tnx.components.set_block(pos, STATE, { y = y - 1 })
    local _, why = clear_layer(heads, outs, stones, y - 1, state.owner)
    return why
end

local function work(def, x, y, z)
    local tier, pos = def.tier, { x = x, y = y, z = z }
    local k = key(pos)
    local rig = rig_at(k)
    local info = tnx.machines.info(x, y, z)
    local state = tnx.components.get_block(pos, STATE)
    if not info or not info.formed or not state then return end
    local heads, outs, stones = parts_of(tier, x, y, z)
    if #heads == 0 then return end
    if not state.arrived then
        rig.reason = bore(tier, rig, info, state, heads, outs, stones, pos)
        if rig.reason == "unloaded" then -- the hole goes deeper than what is loaded around a player
            local a, b = heads[1], heads[#heads]
            local depth = math.max(0, (state.y >= 0 and state.y or a.y) - 1)
            local r = tnx.chunks.hold(HOLD .. k, math.min(a.x, b.x) - 2, depth, math.min(a.z, b.z) - 2,
                math.max(a.x, b.x) + 2, depth, math.max(a.z, b.z) + 2)
            if r.ok then holds[k] = true end
        end
        return
    end
    release(k)
    local d, why = field_below(heads)
    rig.reason, rig.field, rig.left = why, d and fields.by_type[d.type].id, d and d.remaining
    if not d then return end
    if take_stroke(tier, rig, info, x, y, z) then
        local ok, stop = lift_ore(tier, d, outs, stones)
        rig.reason = stop
        if ok then rig.credit = rig.credit - 1 end
    end
end

local function step(def, x, y, z)
    work(def, x, y, z)
    local pos = { x = x, y = y, z = z }
    local state, stop = tnx.components.get_block(pos, STATE), rig_at(key(pos)).reason or ""
    if state and state.stop ~= stop then tnx.components.set_block(pos, STATE, { stop = stop }) end
end

local function state_of(s) return tnx.components.get_block({ x = s.x, y = s.y, z = s.z }, STATE) or {} end

local function signature(s)
    local rig, state = rig_at(key(s)), state_of(s)
    return table.concat({ rig.reason or "", rig.field or "", math.floor((rig.left or 0) / 10), state.y or "",
        tostring(state.arrived), math.floor(rig.speed * 100) }, ",")
end

local function formed_widgets(widgets, s, info)
    local rig, state = rig_at(key(s)), state_of(s)
    local function add(w) widgets[#widgets + 1] = w end
    local drive = info.drive or {}
    if rig.reason then add({ type = "label", id = "reason", text = TEXT .. "reason." .. rig.reason, color = "#ec957d" }) end
    if not state.arrived then
        add({ type = "label", id = "work", text = TEXT .. "depth", color = "#dbc6a9",
            args = { y = (state.y or -1) >= 0 and state.y or s.y - 1 } })
    elseif rig.field then
        add({ type = "label", id = "work", text = TEXT .. "field." .. rig.field, color = "#e7b36a",
            args = { count = math.floor(rig.left) } })
    end
    add(base.meter("rpm", math.floor((drive.rpm or 0) + 0.5), s.def.shaft.rpm, "RPM", "#e7b36a"))
    add(base.meter("speed", math.floor(rig.speed * 100 + 0.5), 100, "%", "#8fc27a"))
    add(base.meter("torque", math.floor((drive.torque or 0) + 0.5), s.def.shaft.torque, "Nm", "#e28755"))
end

for i, tier in ipairs(TIERS) do
    local controller = PREFIX .. "drill_controller_" .. i
    tier.head = PREFIX .. "drill_head_" .. i
    tnx.set_components(controller, { components = { [STATE] = {} } })
    tnx.register_io({ block = controller, functions = {
        { name = "depth", component = STATE, field = "y", text = "nordic_ores.io.depth" },
        { name = "arrived", component = STATE, field = "arrived", text = "nordic_ores.io.arrived" },
        { name = "stop", component = STATE, field = "stop", text = "nordic_ores.io.stop" },
    } })
    base.define({
        id = PREFIX .. "drill_" .. i,
        tier = tier,
        window = "drill",
        text = TEXT,
        controller = controller,
        shaft_inlet = INLET,
        pattern = tier.pattern,
        key = { C = controller, S = INLET, H = tier.head, R = FRAME, F = { FRAME, base.OUTPUT_HATCH, STONE_HATCH, base.CONTROL } },
        buffers = { [STROKE] = { capacity = 2, port = "none" } },
        recipes = { { id = PREFIX .. "drill_stroke_" .. i, time = tier.time, outputs = { [STROKE] = 1 } } },
        shaft = tier.shaft,
        step = step,
        signature = signature,
        formed_widgets = formed_widgets,
        drop_as = function() end, -- strokes are not a thing
        fx = { working = { effect = "dust", amount = 5, color = "#8a8078", lifetime = 0.6, offset = { y = -0.6 }, sound = PREFIX .. "drill", range = 32 } },
    })
end

-- Who placed the rig: it digs with that player's rights in protected areas.
tnx.on("block_changed", function(e)
    if (e.player or 0) > 0 and (e.frame or 0) == 0 and (e.new or ""):match("^nordic_ores:drill_controller_%d$") then
        tnx.components.set_block({ x = e.x, y = e.y, z = e.z }, STATE, { owner = e.player })
    end
end, { blocks = { "nordic_ores:*" } })

tnx.on("before_machine_remove", function(e)
    if not e.machine:match("^nordic_ores:drill_%d$") then return end
    release(key(e))
    rigs[key(e)] = nil
end)

-- A rig nobody is near is not loaded: let go of the chunk it held.
local waited = 0
tnx.on("tick", function(e)
    waited = waited + e.dt
    if waited < 10 then return end
    waited = 0
    if not next(holds) then return end
    for k in pairs(holds) do
        local x, y, z = k:match("^(-?%d+),(-?%d+),(-?%d+)$")
        if not tnx.world.get_block({ x = tonumber(x), y = tonumber(y), z = tonumber(z) }) then release(k) end
    end
end)
tnx.on("world_started", function() tnx.chunks.release_all() end) -- holds are saved, but the rigs ask again
tnx.on("world_stopping", function() rigs, holds, waited = {}, {}, 0 end)
