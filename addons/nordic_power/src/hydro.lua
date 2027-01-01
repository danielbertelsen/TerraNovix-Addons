-- Hydro power: an intake in a lake or river, a penstock down the hill, and a turbine that turns a 600 rpm shaft. The water is not used up.
-- power = flow x drop x 9.81 x efficiency, where the flow comes from how much water stands in front of the intake.
local station = require("station")
local prefix = "nordic_power:"
local text = "nordic_power.hydro."
local INTAKE, TURBINE = prefix .. "water_intake", prefix .. "water_turbine"
local PIPE, PORT, SHAFT = prefix .. "penstock", prefix .. "penstock_port", prefix .. "turbine_shaft"
local RPM, MAX_TORQUE = 600, 4000
local RAD = RPM * 2 * math.pi / 60
local EFFICIENCY, GRAVITY = .8, 9.81
local FULL_FLOW, FULL_WATER, LEAST_WATER = .64, 300, 60  -- m3/s, and blocks of water in front of the grate
local MAX_PIPES = 400
local sides = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }

local function key(p) return p.x .. "," .. p.y .. "," .. p.z .. "," .. (p.frame or 0) end
-- A cell of the pattern (x, y, z from the controller) in the world; one quarter turn takes (x, z) to (-z, x).
local function cell(pos, orientation, x, y, z)
  for _ = 1, orientation do x, z = -z, x end
  return { x = pos.x + x, y = pos.y + y, z = pos.z + z, frame = pos.frame }
end
local function is_water(id) return id == "base:water" or (id and id:find("^base:water_current_") ~= nil) end

-- Water within 8 blocks to each side of the grate, 12 in front and 5 deep. Returns nil while the land is not loaded.
local function intake_water(pos, orientation)
  local wet = 0
  for x = -1, 1 do
    for y = -1, 0 do
      if is_water(tnx.world.get_block(cell(pos, orientation, x, y, -2))) then wet = wet + 1 end
    end
  end
  local a, b = cell(pos, orientation, -8, -3, -13), cell(pos, orientation, 8, 1, -2)
  local found = tnx.world.scan({ x = math.min(a.x, b.x), y = a.y, z = math.min(a.z, b.z), frame = pos.frame },
    { x = math.max(a.x, b.x), y = b.y, z = math.max(a.z, b.z), frame = pos.frame })
  if found.unloaded > 0 then return nil end
  local count = 0
  for id, n in pairs(found.counts) do if is_water(id) then count = count + n end end
  return wet >= 3 and count or 0
end
local function flow_of(water) return water < LEAST_WATER and 0 or math.min(1, water / FULL_WATER) * FULL_FLOW end

-- Follows the penstock from the turbine's port to every other port. Water does not climb, so a port counts only when no pipe on the
-- way stands higher than it. Returns { [port key] = drop }, or nil when a pipe runs into land that is not loaded.
local function trace(port)
  local ports, seen, queue, head = {}, { [key(port)] = true }, { { port, port.y } }, 1
  while queue[head] and head <= MAX_PIPES do
    local at, peak = queue[head][1], queue[head][2]
    head = head + 1
    for _, d in ipairs(sides) do
      local p = { x = at.x + d[1], y = at.y + d[2], z = at.z + d[3], frame = at.frame }
      local k = key(p)
      if not seen[k] then
        local id = tnx.world.get_block(p)
        if id == nil then return nil end
        seen[k] = true
        if id == PORT then
          if p.y > port.y and peak <= p.y then ports[k] = p.y - port.y end
        elseif id:sub(1, #PIPE) == PIPE then
          queue[#queue + 1] = { p, math.max(peak, p.y) }
        end
      end
    end
  end
  return ports
end

-- What an intake lets through and a turbine gives, for automation; written when it changes.
local OUTPUT = prefix .. "hydro_output"
tnx.register_component_type({ id = OUTPUT, fields = {
  water = { type = "number", unit = "m3/s", min = 0, default = 0 }, power = { type = "number", unit = "W", min = 0, default = 0 },
  rpm = { type = "number", unit = "1/min", min = 0, default = 0 },
} })
local function catalog(block, ...)
  local functions = {}
  for i, f in ipairs({ ... }) do functions[i] = { name = f, component = OUTPUT, field = f, text = "nordic_power.io." .. f } end
  tnx.set_components(block, { components = { [OUTPUT] = {} } })
  tnx.register_io({ block = block, functions = functions })
end
local function report(pos, values)
  local now = tnx.components.get_block(pos, OUTPUT)
  if not now then return end
  for name, v in pairs(values) do
    if now[name] ~= v then return tnx.components.set_block(pos, OUTPUT, values) end
  end
end

local intakes = {}   -- port key -> { water in front of it, owner = controller key }
local turbines = {}  -- controller key -> { pos, shaft, ports, wanted, torque, flow, drop }
local passes = 0

local function run(t, torque)
  if t.torque == torque then return end
  if not tnx.grid.set(t.shaft, torque >= 1 and { enabled = true, max_torque = torque } or { enabled = false }).ok then return end
  t.torque = torque
  tnx.machines.set_state(t.pos.x, t.pos.y, t.pos.z, torque < 1 and "still" or nil)
end

local function refresh()
  passes = passes + 1
  for _, m in ipairs(tnx.multiblock.list(INTAKE)) do
    local k = key(cell(m, m.orientation, 0, -1, 0))
    local water = station.held(m) and 0 or intake_water(m, m.orientation)  -- a control hatch closes the gate
    if water then report(m, { water = math.floor(flow_of(water) * 100 + .5) / 100 }) end
    if water then intakes[k] = { water = water, owner = key(m) } end
  end
  local users = {}
  for _, m in ipairs(tnx.multiblock.list(TURBINE)) do
    local pos = { x = m.x, y = m.y, z = m.z, frame = m.frame }
    local k = key(pos)
    local t = turbines[k] or { pos = pos, shaft = cell(pos, m.orientation, 2, 0, -1) }
    turbines[k] = t
    if not t.ports or passes % 15 == 0 then
      local ports = trace(cell(pos, m.orientation, 0, 0, -3))
      t.known = ports ~= nil
      t.ports = ports or t.ports
    end
    for port in pairs(t.ports or {}) do if intakes[port] then users[port] = (users[port] or 0) + 1 end end
  end
  for _, t in pairs(turbines) do
    if t.known then
      local watts, flow, drop = 0, 0, 0
      for port, height in pairs(t.ports) do
        local q = intakes[port] and flow_of(intakes[port].water) / users[port] or 0  -- turbines on one intake share its water
        if q > 0 then
          watts, flow, drop = watts + q * height * GRAVITY * EFFICIENCY * 1000, flow + q, math.max(drop, height)
        end
      end
      t.flow, t.drop = flow, drop
      t.wanted = math.min(MAX_TORQUE, math.floor(watts / RAD))
    end
  end
end

-- Every second: what the turbine gives now, and nothing while a control hatch holds it.
local function drive()
  for _, t in pairs(turbines) do
    if t.wanted then
      run(t, station.held(t.pos) and 0 or t.wanted)
      local grid = tnx.grid.info(t.shaft) or {}
      local on = (t.torque or 0) >= 1
      report(t.pos, { water = on and math.floor((t.flow or 0) * 100 + .5) / 100 or 0, rpm = on and RPM or 0,
        power = on and math.floor(math.abs(grid.flow or 0) / 100 + .5) * 100 or 0 })
    end
  end
end

local function label(name, args) return { type = "label", text = text .. name, args = args } end

local function intake_status(pos, info)
  local water = intake_water(pos, info.orientation) or 0
  local flow = flow_of(water)
  return { label("water", { blocks = math.min(water, FULL_WATER), full = FULL_WATER }), label("flow", { flow = string.format("%.2f", flow) }),
    flow == 0 and label("too_little", { least = LEAST_WATER }) or label("lay_pipe") }
end

local function turbine_status(pos)
  local t = turbines[key(pos)] or {}
  if (t.torque or 0) < 1 then return { label("no_water") } end
  local grid = tnx.grid.info(t.shaft) or {}
  return { label("drop", { blocks = t.drop or 0, flow = string.format("%.2f", t.flow or 0) }),
    { type = "label", text = "nordic_power.source.torque", args = { rpm = RPM, torque = t.torque } },
    label("power", { used = string.format("%.1f", math.abs(grid.flow or 0) / 1000), kw = string.format("%.1f", t.torque * RAD / 1000) }) }
end

return function(blocks, block)
  block(INTAKE, { texture = "water_intake", visible = true })
  block(prefix .. "intake_wall", { texture = "intake_wall", visible = true })
  block(prefix .. "intake_grate", { model = "intake_grate", visible = true })
  block(PORT, { model = "penstock_port", visible = true })
  block(TURBINE, { texture = "turbine_control", visible = true })
  block(prefix .. "turbine_casing", { texture = "turbine_casing", visible = true })
  block(SHAFT, { model = "gear_socket_fast", visible = true })
  tnx.register_block({ id = PIPE, name_key = "block.nordic_power.penstock", color = "#4d6660", hardness = 1.5, shape = "boxes",
    textures = { all = PIPE }, inventory = "creative", category = prefix .. "power",
    connects = { sides = 6, to = { "self", PORT }, post = { .2, .2, .2, .8, .8, .8 },
      arm = { { .22, .22, 0, .78, .78, .5 }, { .12, .12, 0, .88, .88, .08 } } } })

  blocks[SHAFT] = { mechanical = true }
  tnx.register_grid_node({ block = SHAFT, resource = "tnx:shaft", role = "source", rpm = RPM, max_torque = 1,
    ranges = { max_torque = { min = 1, max = MAX_TORQUE } } })

  -- Written with the lake to the north and the player on dry land to the south; the penstock leaves under the control.
  tnx.register_multiblock({ id = INTAKE, controller = INTAKE, mirror = false,
    pattern = { { "GGG", "WOW" }, { "GGG", "WCW" }, { "WWW", "WWW" } },
    key = { C = INTAKE, G = prefix .. "intake_grate", W = { prefix .. "intake_wall", station.CONTROL }, O = PORT } })
  tnx.register_multiblock({ id = TURBINE, controller = TURBINE, mirror = false,
    pattern = { { "TTPTT", "TTTTT", "TTTTS", "TTCTT" }, { " TTT ", "TTTTT", "TTTTT", " TTT " }, { "     ", " TTT ", " TTT ", "     " } },
    key = { C = TURBINE, T = { prefix .. "turbine_casing", station.CONTROL }, P = PORT, S = SHAFT },
    formed_model = { id = prefix .. "water_turbine", texture = prefix .. "machinery", clips = { idle = "ccw" } } })
  for _, id in ipairs({ INTAKE, TURBINE }) do
    tnx.register_machine({ id = id, block = id, screen = false, states = { "still" },
      fx = id == TURBINE and { idle = { sound = prefix .. "water_turbine", range = 32 } } or nil,
      buffers = { ["base:stone"] = { capacity = 1, port = "none" } } })
  end
  catalog(INTAKE, "water")
  catalog(TURBINE, "water", "power", "rpm")
  station.add(INTAKE, { title = "block.nordic_power.water_intake", plans = { { id = INTAKE } }, status = intake_status })
  station.add(TURBINE, { title = "block.nordic_power.water_turbine", plans = { { id = TURBINE } }, status = turbine_status })

  local function ours(id) return id and (id == PORT or id:sub(1, #PIPE) == PIPE) end
  tnx.on("block_changed", function(e)
    -- A pipe that only changes its shape (penstock_cn ...) is still the same pipe.
    if ours(e.new) ~= ours(e.old) then for _, t in pairs(turbines) do t.ports = nil end end
    if e.new == SHAFT and e.old ~= SHAFT then tnx.grid.set({ x = e.x, y = e.y, z = e.z, frame = e.frame }, { enabled = false }) end
  end, { blocks = { "nordic_power:*" } })
  tnx.on("multiblock_formed", function(e)
    if e.multiblock == TURBINE then tnx.machines.set_state(e.x, e.y, e.z, "still") end
  end)
  tnx.on("multiblock_broken", function(e)
    if e.multiblock == INTAKE then
      for port, intake in pairs(intakes) do if intake.owner == key(e) then intakes[port] = nil end end
    end
    if e.multiblock ~= TURBINE then return end
    local t = turbines[key(e)]
    turbines[key(e)] = nil
    if t and tnx.world.get_block(t.shaft) == SHAFT then tnx.grid.set(t.shaft, { enabled = false }) end
  end)
  tnx.on("world_started", function()
    intakes, turbines, passes = {}, {}, 0
    tnx.timers.every(4, "hydro")
    tnx.timers.every(1, "hydro_drive")
  end)
  tnx.on("timer", function(e)
    if e.name == "hydro" then refresh() elseif e.name == "hydro_drive" then drive() end
  end)
end
