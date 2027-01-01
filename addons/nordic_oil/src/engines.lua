-- Petrol and diesel engines. They give shaft power only (a Nordic Power generator makes electricity of it) and burn fuel
-- by the load on the shaft: what the net drew in the last step, never less than the idle share.
local base = require("base")
local P = "nordic_oil:"
local CASING = P .. "engine_casing"
local TEXT = "nordic_oil.engine."
local IDLE = 0.05
-- What the engine gives now, for automation; written when it changes.
local OUTPUT = P .. "engine_output"
tnx.register_component_type({ id = OUTPUT, fields = {
    power = { type = "number", unit = "W", min = 0, default = 0 }, rpm = { type = "number", unit = "1/min", min = 0, default = 0 },
} })

local ENGINES = {
    -- joules per m3 of fuel; what a m3 lets out; the speeds the window switches between
    { id = "petrol_engine", fuel = P .. "petrol", watts = 25000, joules = 4e7, smoke = 160 / 3, sour = 160 / 3, tank = 4, speeds = { 600, 60 },
        pattern = { { "HCO" } } },
    { id = "diesel_engine", fuel = P .. "diesel", watts = 250000, joules = 6e7, smoke = 60, sour = 48, tank = 16, speeds = { 600 },
        pattern = { { "HFF", "FFF", "FFF" }, { "FCO", "FFF", "FFF" } } },
}

local function max_torque(watts, rpm) return math.floor(watts / (rpm * 2 * math.pi / 60)) end

local running = {} -- controller -> { out, flow, rpm }
local function key(x, y, z) return x .. "," .. y .. "," .. z end

local function show_output(e, x, y, z, power, rpm)
    power = math.floor(power / 100 + 0.5) * 100
    if e.power == power and e.shown_rpm == rpm then return end
    if tnx.components.set_block({ x = x, y = y, z = z }, OUTPUT, { power = power, rpm = rpm }) then e.power, e.shown_rpm = power, rpm end
end

local function step(def, x, y, z, dt)
    local k = key(x, y, z)
    local e = running[k] or {}
    running[k] = e
    local info = tnx.machines.info(x, y, z)
    local out = info and info.formed and (base.parts(x, y, z)[def.out] or {})[1]
    if not out then
        if e.out then tnx.grid.set(e.out, { enabled = false }) end
        if info then show_output(e, x, y, z, 0, 0) end
        running[k] = nil
        return
    end
    e.out = out
    local grid = tnx.grid.info(out.x, out.y, out.z) or {}
    local rpm = grid.values and grid.values.rpm or def.speeds[1]
    local tank = info.buffers[def.fuel]
    e.held = info.manual == "off" or tnx.io.read(x, y, z, "run") == false -- by hand, or by a control hatch
    local on = not e.held and tank.amount > 1e-6
    if e.on ~= on or e.rpm ~= rpm then -- also the first time after a restart
        tnx.grid.set(out, { enabled = on, max_torque = max_torque(def.watts, rpm) })
    end
    if e.on ~= on then tnx.machines.set_state(x, y, z, not on and "still" or nil) end -- `still` is silent
    e.flow, e.rpm, e.on = 0, rpm, on
    if on then
        e.flow = grid.enabled ~= false and math.abs(grid.flow or 0) or 0
        local burnt = math.min(tank.amount, math.max(e.flow, def.watts * IDLE) * dt / def.joules)
        tnx.machines.extract(x, y, z, def.fuel, burnt)
        tnx.pollution.emit("tnx:smoke", x, y, z, burnt * def.smoke)
        tnx.pollution.emit("tnx:sour_gas", x, y, z, burnt * def.sour)
    end
    show_output(e, x, y, z, e.flow, on and rpm or 0)
end

local function status(add, s, info)
    local e = running[key(s.x, s.y, s.z)] or {}
    add({ type = "label", id = "state", text = TEXT .. ((info.manual == "off" or e.held) and "off" or e.on and "running" or "no_fuel"), size = 18,
        color = e.on and "#8fc27a" or "#ec957d" })
    add({ type = "label", id = "load", text = TEXT .. "load", args = { kw = math.floor((e.flow or 0) / 100 + 0.5) / 10,
        max = s.def.watts / 1000, rpm = e.rpm or s.def.speeds[1] } })
    base.tank(add, info, s.def.fuel)
    if #s.def.speeds > 1 then add({ type = "button", id = "speed", text = TEXT .. "speed" }) end
end

local function on_action(s, event)
    local e = running[key(s.x, s.y, s.z)]
    if event.button ~= "speed" or not e or not e.out then return end
    local rpm = e.rpm == s.def.speeds[1] and s.def.speeds[2] or s.def.speeds[1]
    tnx.grid.set(e.out, { rpm = rpm, max_torque = max_torque(s.def.watts, rpm) })
    e.rpm = rpm
end

for _, def in ipairs(ENGINES) do
    local controller, out, hatch = P .. def.id .. "_controller", P .. def.id .. "_shaft", P .. def.id .. "_hatch"
    tnx.set_components(controller, { components = { [OUTPUT] = {} } })
    tnx.register_io({ block = controller, functions = {
        { name = "power", component = OUTPUT, field = "power", text = "nordic_oil.io.power" },
        { name = "rpm", component = OUTPUT, field = "rpm", text = "nordic_oil.io.rpm" },
    } })
    tnx.register_grid_node({ block = out, resource = "tnx:shaft", role = "source", rpm = def.speeds[1], max_torque = 1,
        ranges = { rpm = def.speeds, max_torque = { min = 1, max = max_torque(def.watts, def.speeds[#def.speeds]) } } })
    base.define({
        id = P .. def.id, controller = controller, out = out, fuel = def.fuel, watts = def.watts, joules = def.joules, smoke = def.smoke, sour = def.sour, speeds = def.speeds,
        pattern = def.pattern, key = { C = controller, H = hatch, O = out, F = { CASING, base.CONTROL } },
        buffers = { [def.fuel] = { capacity = def.tank, port = "in" } },
        hatches = { { block = hatch, buffers = { def.fuel }, mode = "in" } },
        step = step, status = status, on_action = on_action,
        states = { "still" }, fx = { idle = { sound = P .. def.id, range = 32 } },
    })
    -- a shaft block on its own gives nothing
    tnx.on("block_changed", function(e)
        if e.new == out and e.old ~= out then tnx.grid.set({ x = e.x, y = e.y, z = e.z, frame = e.frame }, { enabled = false }) end
    end, { blocks = { "nordic_oil:*" } })
end

tnx.on("multiblock_broken", function(e)
    local r = running[key(e.x, e.y, e.z)]
    if r and r.out then tnx.grid.set(r.out, { enabled = false }) end
    running[key(e.x, e.y, e.z)] = nil
end)
tnx.on("world_stopping", function() running = {} end)
