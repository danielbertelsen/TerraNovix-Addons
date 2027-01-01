-- Steam power: a boiler of any size burns fuel and turns water into steam, pipes carry it, an engine or a turbine makes shaft power of it
-- (as much steam as the load needs, `generates` in the engine) and gives the water back.
-- Other addons can make or use the same steam: tnx:steam in a tnx:gas network. 1 m3 of steam carries 500 kJ, and 100 m3 is 1 m3 of water.
local station = require("station")
local prefix = "nordic_power:"
local text = "nordic_power.steam."
local STEAM, WATER, COAL, LOGS, OIL = "tnx:steam", "tnx:water", "base:coal", "#base:logs", "#tnx:fuel"
local BOILER, WALL = prefix .. "boiler", prefix .. "boiler_wall"
local STEAM_PORT, WATER_PORT, FUEL_PORT = prefix .. "steam_port", prefix .. "water_port", prefix .. "fuel_port"
local HEAT, WATER_PER_STEAM = 5e5, .01      -- J and m3 of water in 1 m3 of steam
local CELL = 25000                          -- W of heat per block of room in the boiler
-- Burned per m3 of steam (coal 5 MJ, a log 1 MJ, oil 50 MJ/m3), and what 1 MJ of heat lets out: smoke and sour gas.
local FUEL = { { COAL, .1, 5 / 3, 1 / 3 }, { LOGS, .5, 5 / 6, 0 }, { OIL, .01, 2 / 3, .5 } }
local PERIOD, WARM_UP, COOL_DOWN, COLD = 2, 60, 300, .1  -- seconds; a cold boiler gives a tenth
local TANK = 8
local BATCH = .5  -- m3 of steam per cycle: the engine runs at most 8 cycles a second, and the biggest boiler makes 4 m3

local casing = prefix .. "turbine_casing"
local ENGINES = {
  { id = "steam_engine", watts = 12000, efficiency = .2, rpm = 60, socket = "gear_socket_slow",
    pattern = { { "PTW", "TCS" }, { "TTT", "TTT" } } },
  { id = "steam_turbine", watts = 100000, efficiency = 1 / 3, rpm = 600, socket = "gear_socket_fast",
    pattern = { { "PTTW", "TTTT", "TTCS" }, { "TTTT", "TTTT", "TTTT" } } },
  { id = "steam_turbine_large", watts = 250000, efficiency = 1 / 3, rpm = 600, socket = "gear_socket_fast",
    pattern = { { "PTTTW", "TTTTT", "TTTCS" }, { "TTTTT", "TTTTT", "TTTTT" }, { " TTT ", " TTT ", " TTT " } } },
  -- 1 MW is more than a shaft carries at 600 rpm (4000 N·m), so it turns at 3000. A gas pipe carries 1 MW of heat, so it has four steam ports.
  { id = "steam_turbine_huge", watts = 1e6, efficiency = 1 / 3, rpm = 3000, socket = "gear_socket_fast",
    pattern = { { "PTPTPTW", "TTTTTTT", "PTTTTTT", "TTTTTCS" }, { "TTTTTTT", "TTTTTTT", "TTTTTTT", "TTTTTTT" }, { "       ", " TTTTT ", " TTTTT ", "       " } } },
}

local function key(p) return p.x .. "," .. p.y .. "," .. p.z .. "," .. (p.frame or 0) end
local function pos_of(m) return { x = m.x, y = m.y, z = m.z, frame = m.frame } end
local function label(name, args, color) return { type = "label", text = text .. name, args = args, color = color } end
local function amount(b) return string.format("%.1f", b and b.amount or 0) end
local function state_label(kind, info)
  local good = info.state == "working" or info.reason == "no_load"
  local reason = info.state == "working" and "working" or info.reason
  if reason ~= "working" and reason ~= "no_load" and reason ~= "no_input" and reason ~= "output_full" then reason = "stopped" end
  return label(kind .. "." .. reason, nil, good and "#8fc27a" or "#ec957d")
end

-- Boilers: the speed of the machine is its room times how warm it is, so the stored speed also remembers the warmth.
local boilers = {}  -- key -> { volume, heat, speed }
local function boiler_at(pos)
  local b = boilers[key(pos)]
  if b then return b end
  local shape = tnx.multiblock.info(pos)
  if not (shape and shape.formed) then return nil end
  local speed = tnx.machines.info(pos).speed
  b = { volume = shape.volume, heat = math.max(COLD, math.min(1, speed / shape.volume)) }
  tnx.machines.configure(pos, { capacity = { [WATER] = TANK + shape.volume / 4, [STEAM] = TANK + shape.volume } })
  boilers[key(pos)] = b
  return b
end

local function heat_boilers()
  for _, m in ipairs(tnx.machines.list(BOILER)) do
    local pos = pos_of(m)
    local b = m.state ~= "unformed" and boiler_at(pos)
    if b then
      -- A boiler that waits because it is full of steam stays hot.
      local hot = m.state == "working" or (m.state == "blocked" and tnx.machines.info(pos).reason == "output_full")
      b.heat = math.max(COLD, math.min(1, b.heat + (hot and PERIOD / WARM_UP or -PERIOD / COOL_DOWN)))
      local speed = b.volume * b.heat
      if speed ~= b.speed then
        b.speed = speed
        tnx.machines.configure(pos, { speed = speed })
      end
    end
  end
end

-- With little steam left a turbine offers less, so a boiler that is too small gives steady power instead of on and off.
local offered = {}
local function throttle_turbines()
  for _, e in ipairs(ENGINES) do
    for _, m in ipairs(tnx.machines.list(prefix .. e.id)) do
      if m.state ~= "unformed" then
        local pos = pos_of(m)
        local tank = tnx.machines.info(pos).buffers[STEAM]
        local speed = math.max(.1, math.min(1, math.ceil(tank.amount / tank.capacity * 100) / 50))
        if offered[key(pos)] ~= speed then
          offered[key(pos)] = speed
          tnx.machines.configure(pos, { speed = speed })
        end
      end
    end
  end
end

local function boiler_status(pos, shape)
  local info = tnx.machines.info(pos)
  local b = boiler_at(pos) or { volume = shape.volume, heat = COLD }
  local buffers, logs, oil = info.buffers, info.groups[LOGS], info.groups[OIL]
  local widgets = { state_label("boiler", info),
    label("heat", { percent = string.format("%.0f", b.heat * 100), kw = string.format("%.0f", b.volume * b.heat * CELL / 1000),
      full = string.format("%.0f", b.volume * CELL / 1000) }),
    label("water", { amount = amount(buffers[WATER]), capacity = amount({ amount = buffers[WATER].capacity }) }),
    label("steam", { amount = amount(buffers[STEAM]), capacity = amount({ amount = buffers[STEAM].capacity }) }),
    label("fuel", { coal = amount(buffers[COAL]), logs = amount(logs), oil = amount(oil) }) }
  local ports = {}
  for _, h in ipairs(shape.hatches or {}) do ports[h.block] = true end
  for _, port in ipairs({ "fuel_port", "water_port", "steam_port" }) do
    if not ports[prefix .. port] then widgets[#widgets + 1] = label("no_" .. port, nil, "#ec957d") end
  end
  return widgets
end

local function engine_status(e)
  return function(pos)
    local info = tnx.machines.info(pos)
    local steam, water = info.buffers[STEAM], info.buffers[WATER]
    return { state_label("turbine", info),
      { type = "label", text = "nordic_power.drive.rpm", args = { value = string.format("%.0f", (tnx.grid.info(pos) or {}).rpm or 0) } },
      { type = "label", text = "nordic_power.hydro.power", args = { used = string.format("%.1f", math.abs(info.generates.flow) / 1000),
        kw = string.format("%.1f", info.generates.rate / 1000) } },
      label("steam", { amount = amount(steam), capacity = amount({ amount = steam.capacity }) }),
      label("water", { amount = amount(water), capacity = amount({ amount = water.capacity }) }) }
  end
end

-- The build plan has only walls: fuel goes in on the left of the control, water on the right, steam out through the roof.
local function with_ports(plan, pos)
  local side = pos.z < plan.min.z and { 1, 0 } or pos.z > plan.max.z and { 1, 0 } or { 0, 1 }
  local wanted = {
    [key({ x = pos.x - side[1], y = pos.y, z = pos.z - side[2] })] = FUEL_PORT,
    [key({ x = pos.x + side[1], y = pos.y, z = pos.z + side[2] })] = WATER_PORT,
    [key({ x = (plan.min.x + plan.max.x) // 2, y = plan.max.y + 1, z = (plan.min.z + plan.max.z) // 2 })] = STEAM_PORT,
  }
  for _, c in ipairs(plan.cells) do
    local port = wanted[key({ x = c.x, y = c.y, z = c.z })]
    if port and c.state == "missing" then c.block = port end
  end
end

-- Coal and logs by hand into a fuel port, a bucket into a water or fuel port.
local function fill_by_hand(e)
  local pos = { x = e.x, y = e.y, z = e.z, frame = e.frame or 0 }
  if not station.may_use(e.player, pos) then return end
  local held = tnx.inventory.held(e.player)
  local item = held and held.item or ""
  local fluid = item ~= "" and tnx.items.fluid(item)
  for _, m in ipairs(tnx.multiblock.list(BOILER)) do
    local at = pos_of(m)
    for _, h in ipairs((tnx.multiblock.info(at) or {}).hatches or {}) do
      if h.x == pos.x and h.y == pos.y and h.z == pos.z and (m.frame or 0) == pos.frame then
        local buffers = tnx.machines.info(at).buffers
        local into = fluid and fluid.fluid or item
        local buffer = buffers[into]
        if not buffer or into == STEAM or (into == WATER) ~= (e.block == WATER_PORT) then
          return tnx.players.message(e.player, text .. (e.block == WATER_PORT and "need_water" or "need_fuel"))
        end
        if fluid then
          if buffer.capacity - buffer.amount < fluid.amount then return tnx.players.message(e.player, text .. "full") end
          local got = tnx.inventory.empty_held(e.player, into)
          if got then tnx.machines.insert(at, into, got.amount) end
          return
        end
        local put = math.floor(tnx.machines.insert(at, item, held.count))
        if put < 1 then return tnx.players.message(e.player, text .. "full") end
        tnx.inventory.take(e.player, item, put)
        return
      end
    end
  end
  tnx.players.message(e.player, text .. "not_built")
end

return function(blocks, block)
  block(BOILER, { texture = "boiler", visible = true })
  block(WALL, { texture = "boiler_wall", visible = true })
  block(FUEL_PORT, { texture = "fuel_port", visible = true, interact = "mod" })
  block(WATER_PORT, { texture = "water_port", visible = true, interact = "mod" })
  block(STEAM_PORT, { texture = "steam_port", visible = true })

  tnx.register_multiblock({ id = BOILER, controller = BOILER,
    frame = { walls = { WALL, FUEL_PORT, WATER_PORT, STEAM_PORT, station.CONTROL }, min = { x = 1, y = 2, z = 1 }, max = { x = 4, y = 5, z = 4 } },
    hatches = { { block = FUEL_PORT, buffers = { COAL, LOGS, OIL }, mode = "in" }, { block = WATER_PORT, buffers = { WATER }, mode = "in" },
      { block = STEAM_PORT, buffers = { STEAM }, mode = "out" } } })
  tnx.register_machine({ id = BOILER, block = BOILER, multiblock = BOILER, screen = false,
    buffers = { [WATER] = { capacity = TANK, port = "in" }, [STEAM] = { capacity = TANK, port = "out" },
      [COAL] = { capacity = 64, port = "in" }, [LOGS] = { capacity = 64, port = "in" }, [OIL] = { capacity = 4, port = "in" } },
    fx = { working = { light = { color = "#ff9a4a", energy = 1.2, range = 6, flicker = .3 }, sound = "nordic_power:boiler_fire" } } })
  for _, f in ipairs(FUEL) do
    tnx.register_machine_recipe({ id = BOILER .. "_" .. f[1]:match("(%w+)$"), machine = BOILER, time = HEAT / CELL * BATCH,
      inputs = { [WATER] = WATER_PER_STEAM * BATCH, [f[1]] = f[2] * BATCH }, outputs = { [STEAM] = BATCH },
      pollution = { ["tnx:smoke"] = f[3] * HEAT * BATCH / 1e6, ["tnx:sour_gas"] = f[4] * HEAT * BATCH / 1e6 } })
  end
  station.add(BOILER, { title = "block.nordic_power.boiler", plans = { { id = BOILER } }, status = boiler_status, prepare = with_ports,
    size = { { "x", 1, 4, 2 }, { "y", 2, 5, 3 }, { "z", 1, 4, 2 } },
    size_text = text .. "size" })

  for _, e in ipairs(ENGINES) do
    local id, socket = prefix .. e.id, prefix .. e.socket
    block(id, { texture = e.id == "steam_engine" and "steam_engine" or "steam_turbine", visible = true })
    blocks[id] = { mechanical = true }
    tnx.register_grid_node({ block = id, resource = "tnx:shaft", role = "source", rpm = e.rpm, max_torque = e.watts / (e.rpm * 2 * math.pi / 60) })
    tnx.register_multiblock({ id = id, controller = id, mirror = false, pattern = e.pattern,
      key = { C = id, T = { casing, station.CONTROL }, P = STEAM_PORT, W = WATER_PORT, S = socket },
      hatches = { { block = STEAM_PORT, buffers = { STEAM }, mode = "in" }, { block = WATER_PORT, buffers = { WATER }, mode = "out" } },
      formed_model = { id = id, texture = prefix .. "machinery", hide = { "C", "T", "S" }, clips = { working = "ccw", unloaded = "ccw" } } })
    local per_second = e.watts / e.efficiency / HEAT
    local loop = { sound = prefix .. (e.id == "steam_engine" and "steam_engine" or "steam_turbine"), range = 32 }
    tnx.register_machine({ id = id, block = id, multiblock = id, screen = false, generates = { resource = "tnx:shaft" },
      fx = { working = loop, unloaded = loop },
      buffers = { [STEAM] = { capacity = math.max(4, math.ceil(per_second * 12)), port = "in" }, [WATER] = { capacity = 1, port = "out" } } })
    tnx.register_machine_recipe({ id = id .. "_run", machine = id, time = 1,
      inputs = { [STEAM] = per_second }, outputs = { [WATER] = per_second * WATER_PER_STEAM } })
    station.add(id, { title = "block.nordic_power." .. e.id, plans = { { id = id } }, status = engine_status(e) })
  end

  local ours = {}
  for _, e in ipairs(ENGINES) do ours[prefix .. e.id] = true end
  local function forget(e)
    if e.multiblock == BOILER then boilers[key(e)] = nil elseif ours[e.multiblock] then offered[key(e)] = nil end
  end
  tnx.on("multiblock_broken", forget)
  tnx.on("multiblock_resized", forget)
  tnx.on("before_machine_remove", function(e)
    if e.machine ~= BOILER then return end
    for item, n in pairs(tnx.machines.drain(e.x, e.y, e.z).items) do
      if n >= 1 and not tnx.fluids.exists(item) then tnx.items.drop(item, math.floor(n), e.x + .5, e.y + .5, e.z + .5) end
    end
  end)
  tnx.on("block_used", function(e) if e.block == FUEL_PORT or e.block == WATER_PORT then fill_by_hand(e) end end)
  tnx.on("world_started", function()
    boilers, offered = {}, {}
    tnx.timers.every(PERIOD, "steam")
  end)
  tnx.on("timer", function(e)
    if e.name ~= "steam" then return end
    heat_boilers()
    throttle_turbines()
  end)
end
