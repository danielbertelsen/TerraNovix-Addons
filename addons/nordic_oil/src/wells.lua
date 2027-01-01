-- The pumpjack and the two drilling rigs, shaft-driven multiblocks. Each bores a hole under its heads and lines it with
-- pipe. The pumpjack stops at the first oil it meets and empties that pond or pocket block by block. A rig goes down to the
-- bedrock and draws from the field below (fields.lua). The core machine only makes "strokes": one per cycle while the shaft
-- turns; a stroke that cannot be used stays in the buffer, so a waiting well stops and draws no power.
local base = require("base")
local P = "nordic_oil:"
local FRAME, HATCH, INLET = P .. "derrick_frame", P .. "oil_hatch", P .. "shaft_inlet"
local PIPE, BEDROCK, CRUDE = P .. "well_pipe", "base:core_bedrock", P .. "crude"
local STROKE, STATE, OIL = P .. "stroke", P .. "well_state", "tnx:oil"
local TEXT, HOLD = "nordic_oil.well.", "well:"
local REACH, DEPTH = 10, 8 -- how far around the pipe's end a pumpjack draws

-- y is the lowest layer lined with pipe (-1 = not started), owner the player who placed the controller.
tnx.register_component_type({ id = STATE, fields = {
    y = { type = "integer", unit = "1", default = -1 }, arrived = { type = "boolean", default = false },
    owner = { type = "integer", unit = "1", default = 0 },
    stop = { type = "string", default = "" }, -- why it waits, for automation (a key under nordic_oil.well)
} })
tnx.register_grid_node({ block = INLET, resource = "tnx:shaft", role = "conductor", max_torque = 1000 })

local WELLS = {
    { id = "pumpjack", time = 4, barrel = 1, tank = 8, torque = 50,
        pattern = { { "FSF", "FHF", "FFF" }, { " C ", " F ", "   " } } },
    { id = "rig_small", time = 2, barrel = 1, tank = 16, torque = 100, field = true,
        pattern = { { "FSF", "FHF", "FFF" }, { "FCF", "FRF", "FFF" }, { "F F", " R ", "F F" }, { "F F", " R ", "F F" }, { "FFF", "FRF", "FFF" } } },
    { id = "rig_large", time = 1, barrel = 2, tank = 32, torque = 400, field = true,
        pattern = { { "FSFF", "FHHF", "FHHF", "FFFF" }, { "FCFF", "FRRF", "FRRF", "FFFF" }, { "F  F", " RR ", " RR ", "F  F" },
            { "F  F", " RR ", " RR ", "F  F" }, { "F  F", "    ", "    ", "F  F" }, { "FFFF", "FFFF", "FFFF", "FFFF" } } },
}

local wells = {}  -- controller -> { reason, field, left, pool, state }: what need not be saved, and a copy of the component
local holds = {}
local key = base.key
local function well_at(k) wells[k] = wells[k] or {} return wells[k] end
-- Reading a component costs about 0.2 ms, so it is read once and the copy follows what is written here.
local function state_of(well, pos)
    well.state = well.state or tnx.components.get_block(pos, STATE)
    return well.state
end
local function set_state(well, pos, values)
    if not state_of(well, pos) or not tnx.components.set_block(pos, STATE, values) then return end
    for name, v in pairs(values) do well.state[name] = v end
end
local function release(k)
    if holds[k] then
        holds[k] = nil
        tnx.chunks.release(HOLD .. k)
    end
end

-- What stops the well from lining layer y: nil = nothing.
local function look_below(def, heads, y)
    if y < 1 then return "bedrock" end
    for _, h in ipairs(heads) do
        local pos = { x = h.x, y = y, z = h.z }
        local block = tnx.world.get_block(pos)
        if not block then return "unloaded" end
        if block == BEDROCK then return "bedrock" end
        if not def.field and tnx.fluids.at(pos.x, pos.y, pos.z) and tnx.fluids.at(pos.x, pos.y, pos.z).fluid == OIL then return "oil" end
    end
end

-- Lines layer y with pipe (rock in the way is dug and thrown away). True when done, else false and why.
local function line(heads, y, owner)
    local done, why = true, nil
    for _, h in ipairs(heads) do
        local pos = { x = h.x, y = y, z = h.z }
        local block = tnx.world.get_block(pos)
        if block ~= PIPE then
            if not block then return false, "unloaded" end
            if owner == 0 or tnx.areas.can("player:" .. owner, "break", pos).allowed then tnx.world.set_block(pos, PIPE) else done, why = false, "protected" end
        end
    end
    return done, why
end

-- The oil within reach of the pipe's end, highest last.
local function survey(h, y)
    local found = tnx.world.scan({ x = h.x - REACH, y = math.max(1, y - DEPTH), z = h.z - REACH },
        { x = h.x + REACH, y = y - 1, z = h.z + REACH }, { blocks = { CRUDE } })
    local list = found.positions or {}
    table.sort(list, function(a, b) return a.y < b.y end)
    return list
end

local function draw_pool(well, heads, y)
    for _ = 1, 2 do
        well.pool = well.pool or survey(heads[1], y)
        while #well.pool > 0 do
            local b = table.remove(well.pool)
            if tnx.world.get_block(b) == CRUDE then
                local got = tnx.fluids.take(b.x, b.y, b.z, 1) -- the top of what hangs together, so the pool sinks
                if got.amount >= 1 then return got.amount end
            end
        end
        well.pool = nil
    end
    well.wait = 60 -- look again after half a minute: someone may have poured oil back
    return 0, "dry"
end

-- The field under the rig: its id and what is left, or nil and why. Not deposits.at: that works out every kind of deposit
-- of every addon within 1024 blocks (45 ms the first time), while this looks at the oil next to the hole.
local function field_below(heads)
    local x, z = 0, 0
    for _, h in ipairs(heads) do x, z = x + h.x / #heads, z + h.z / #heads end
    local why = "no_field"
    for _, d in ipairs(tnx.deposits.near(math.floor(x + 0.5), 0, math.floor(z + 0.5), 256, { kind = "oil", depleted = true })) do
        if d.distance < d.radius then
            if d.remaining >= 1 then return d.id, math.floor(d.remaining) end
            why = "empty"
        end
    end
    return nil, why
end

-- Keeps the chunks around the hole's end loaded. Boring needs only the hole itself; a pumpjack at work needs its whole reach.
local function hold_deep(k, heads, state)
    local a, b = heads[1], heads[#heads]
    local depth = math.max(0, (state.y >= 0 and state.y or a.y) - 1)
    local wide = state.arrived and REACH or 0
    local r = tnx.chunks.hold(HOLD .. k, math.min(a.x, b.x) - wide, math.max(0, depth - (state.arrived and DEPTH or 0)), math.min(a.z, b.z) - wide,
        math.max(a.x, b.x) + wide, depth, math.max(a.z, b.z) + wide)
    if r.ok then holds[k] = true end
    return r.ok and "unloaded" or "no_hold"
end

local function work(def, x, y, z)
    local pos = { x = x, y = y, z = z }
    local k = key(pos)
    local well = well_at(k)
    local info = tnx.machines.info(x, y, z)
    local state = state_of(well, pos)
    if not info or not info.formed or not state then release(k) return end
    local heads = base.parts(x, y, z)[def.head] or {}
    if #heads == 0 then return end
    local tank, ready = info.buffers[OIL], info.buffers[STROKE]
    local stroke = ready and ready.amount >= 1
    local function spend() tnx.machines.extract(x, y, z, STROKE, 1) end
    local bottom = heads[1].y

    if not state.arrived then
        local at = state.y >= 0 and math.min(state.y, bottom) or bottom
        local below = look_below(def, heads, at - 1)
        if below == "bedrock" or below == "oil" then
            set_state(well, pos, { arrived = true, y = at })
            well.reason = nil
        elseif below == "unloaded" then
            well.reason = hold_deep(k, heads, state)
        elseif stroke then
            local ok, why = line(heads, at - 1, state.owner)
            well.reason = why
            if ok then
                spend()
                set_state(well, pos, { y = at - 1 })
            end
        end
        return
    end
    if def.field then release(k) end

    local room = tank and tank.capacity - tank.amount >= def.barrel
    if not room then well.reason = "tank_full" return end
    if def.field then
        if not well.field or well.left < 1 then -- look again every half minute when there is nothing
            well.retry = (well.retry or 1) - 1
            if well.retry > 0 then well.reason = well.none return end
            local id, left = field_below(heads)
            if not id then
                well.field, well.left, well.none, well.reason, well.retry = nil, nil, left, left, 60
                return
            end
            well.field, well.left, well.retry = id, left, nil
        end
        well.reason = nil
        if stroke then
            local r = tnx.deposits.extract(well.field, def.barrel)
            well.left = r.ok and math.floor(r.remaining) or 0
            if r.ok and r.taken > 0 then
                tnx.machines.insert(x, y, z, OIL, r.taken)
                spend()
            end
        end
    else
        -- a pool below ground level of the loaded area: hold it, then draw
        if not well.wait and state.y > 0 and not tnx.world.get_block({ x = heads[1].x, y = state.y - 1, z = heads[1].z }) then
            well.reason = hold_deep(k, heads, state)
            return
        end
        if well.wait then
            well.wait = well.wait > 1 and well.wait - 1 or nil
        elseif stroke then
            local n, why = draw_pool(well, heads, state.y)
            well.reason = why
            if n > 0 then
                tnx.machines.insert(x, y, z, OIL, n)
                spend()
            else
                release(k)
            end
        elseif well.reason == "tank_full" then
            well.reason = nil
        end
    end
end

local function step(def, x, y, z)
    work(def, x, y, z)
    local pos = { x = x, y = y, z = z }
    local well = well_at(key(pos))
    local state = state_of(well, pos)
    if state and state.stop ~= (well.reason or "") then set_state(well, pos, { stop = well.reason or "" }) end
end

local function status(add, s, info)
    local well = well_at(key(s))
    local state = state_of(well, { x = s.x, y = s.y, z = s.z }) or {}
    local drive = info.drive or {}
    local rpm = math.floor((drive.rpm or 0) + 0.5)
    local reason = well.reason
    if rpm < 20 then reason = "no_shaft" end
    add({ type = "label", id = "state", text = TEXT .. (reason or (state.arrived and "pumping" or "boring")), size = 18,
        color = reason and "#ec957d" or "#8fc27a" })
    add({ type = "label", id = "shaft", text = TEXT .. "shaft", args = { rpm = rpm, torque = s.def.torque } })
    if not state.arrived then
        add({ type = "label", id = "depth", text = TEXT .. "depth", args = { y = (state.y or -1) >= 0 and state.y or s.y - 1 } })
    elseif well.left then
        add({ type = "label", id = "field", text = TEXT .. "field", args = { count = well.left } })
    end
    base.tank(add, info, OIL)
end

for _, def in ipairs(WELLS) do
    local controller = P .. def.id .. "_controller"
    def.head = P .. (def.field and "drill_head" or "pump_head")
    tnx.set_components(controller, { components = { [STATE] = {} } })
    tnx.register_io({ block = controller, functions = {
        { name = "depth", component = STATE, field = "y", text = "nordic_oil.io.depth" },
        { name = "arrived", component = STATE, field = "arrived", text = "nordic_oil.io.arrived" },
        { name = "stop", component = STATE, field = "stop", text = "nordic_oil.io.stop" },
    } })
    tnx.register_grid_node({ block = controller, resource = "tnx:shaft", role = "consumer", torque = def.torque, ports = { down = "both" } })
    base.define({
        id = P .. def.id, controller = controller, head = def.head, field = def.field, barrel = def.barrel, torque = def.torque,
        pattern = def.pattern,
        key = { C = controller, S = INLET, H = def.head, R = FRAME, F = { FRAME, HATCH, base.CONTROL } },
        buffers = { [STROKE] = { capacity = 2, port = "none" }, [OIL] = { capacity = def.tank, port = "out" } },
        hatches = { { block = HATCH, buffers = { OIL }, mode = "out" } },
        drives = { { id = "shaft", kind = "shaft", rpm = 60, torque = def.torque, min_rpm = 20 } },
        recipes = { { id = P .. def.id .. "_stroke", time = def.time, outputs = { [STROKE] = 1 } } },
        step = step, status = status,
        fx = { working = { sound = P .. (def.field and "drill" or "pumpjack"), range = 32 } },
    })
end

-- Who placed the well: it digs with that player's rights in protected areas.
tnx.on("block_changed", function(e)
    if (e.player or 0) > 0 and (e.frame or 0) == 0 and (e.new or ""):match("^nordic_oil:[a-z_]+_controller$") and e.new ~= e.old then
        local pos = { x = e.x, y = e.y, z = e.z }
        wells[key(pos)] = nil
        set_state(well_at(key(pos)), pos, { owner = e.player })
    end
end, { blocks = { "nordic_oil:*" } })

tnx.on("before_machine_remove", function(e)
    if not e.machine:match("^nordic_oil:[a-z_]+$") then return end
    release(key(e))
    wells[key(e)] = nil
end)
-- A well nobody is near is not loaded: let go of the chunks it held.
local waited = 0
tnx.on("tick", function(e)
    waited = waited + e.dt
    if waited < 10 then return end
    waited = 0
    for k in pairs(holds) do
        local x, y, z = k:match("^(-?%d+),(-?%d+),(-?%d+)$")
        if not tnx.world.get_block({ x = tonumber(x), y = tonumber(y), z = tonumber(z) }) then release(k) end
    end
end)
tnx.on("world_started", function() tnx.chunks.release_all() end) -- holds are saved, but the wells ask again
tnx.on("world_stopping", function() wells, holds = {}, {} end)
