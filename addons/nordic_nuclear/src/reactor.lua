-- The reactor: a frame of any size with the core inside. Once a second Lua works out the heat (rules.lua) from the layout, the rods and the
-- water, boils water into steam for the turbines, makes the shell glow and reports measurements. Nothing here ever stops it by itself.
-- There are two kinds. The graphite reactor burns natural uranium and boils the water itself. The water reactor needs enriched uranium and
-- sends hot water under pressure in a closed ring to a steam generator (steam_generator.lua).
local rules = require("rules")
local builder = require("builder")
local M = {}
local P, L = "nordic_nuclear:", "nordic_nuclear.reactor."
local WALL, GLASS = P .. "reactor_wall", P .. "reactor_glass"
local STEAM_PORT, WATER_PORT, FUEL_PORT = P .. "steam_port", P .. "water_port", P .. "fuel_port"
local PUMP, SCRAM, VALVE, GAUGE = P .. "coolant_pump", P .. "scram_button", P .. "relief_valve", P .. "gauge"
local HOT_PORT, RETURN_PORT = P .. "hot_port", P .. "return_port"
local WATER, STEAM, SPENT, COOLED = "tnx:water", "tnx:steam", P .. "spent_fuel_rod", P .. "cooled_water"
local STATE = P .. "reactor"
local WALLS = { [0] = WALL, WALL .. "_hot1", WALL .. "_hot2", WALL .. "_hot3" }
local HEATED = { [0] = 0, rules.RED, rules.GLOW, rules.LEAK }  -- degrees where each of them begins
local KINDS = { [P .. "fuel_column"] = "fuel", [P .. "graphite_moderator"] = "graphite", [P .. "control_rod"] = "rod", [P .. "water_channel"] = "channel" }
local NEAR, ALONE = 96, 700  -- without a player this close it gets no hotter, so whoever comes back has a minute to save it
local TANK, VENT = 8, 4  -- m3 of room in the smallest tank, m3/s through a relief valve
local PUMP_WATTS = 2000
local RADIATION = 3000   -- units per hour in the middle of a core that gives 1 MW
-- out: what carries the heat away. tank: m3 of room for it, and more per block inside.
local TYPES = {
  [P .. "reactor_control"] = { fresh = P .. "fuel_rod", rod_heat = 2e9, out = STEAM, tank = TANK, per_block = 1, per_m3 = rules.STEAM_HEAT, water_per_m3 = rules.WATER_PER_STEAM,
    ports = { STEAM_PORT, WATER_PORT, FUEL_PORT } },
  [P .. "water_reactor_control"] = { light_water = true, fresh = P .. "enriched_fuel_rod", rod_heat = 6e9, out = P .. "hot_water", tank = 2, per_block = .02, per_m3 = rules.HOT_HEAT, water_per_m3 = 1,
    ports = { HOT_PORT, RETURN_PORT, WATER_PORT, FUEL_PORT } },
}
local ORDER = { P .. "reactor_control", P .. "water_reactor_control" }
M.TYPES, M.STATE, M.KINDS, M.WALLS = TYPES, STATE, KINDS, WALLS

-- Water under pressure is not something to pour out: the two have no block of their own.
tnx.register_fluid({ id = P .. "hot_water", density = 700, color = "#e8785a", temperature = 320 })
tnx.register_fluid({ id = COOLED, density = 750, color = "#5a8ce8", temperature = 290 })

tnx.register_component_type({ id = STATE, fields = {
  temperature = { type = "number", unit = "C", min = 0, max = 5000, default = 20 },
  heat = { type = "number", unit = "W", min = 0, default = 0 },
  water = { type = "number", unit = "m3", min = 0, default = 0 },
  steam = { type = "number", unit = "m3", min = 0, default = 0 },
  rods = { type = "integer", unit = "1", min = 0, max = 100, default = 100 },
  scram = { type = "boolean", default = false },
  vent = { type = "boolean", default = false },
  position = { type = "number", unit = "1", min = 0, max = 100, default = 100 },
  decay = { type = "number", unit = "W", min = 0, default = 0 },
  burned = { type = "number", unit = "J", min = 0, default = 0 },
} })
local io = {}
for _, f in ipairs({ "temperature", "heat", "water", "steam", "rods", "scram", "vent" }) do
  io[#io + 1] = { name = f, component = STATE, field = f, write = f == "rods" or f == "scram" or f == "vent" or nil, text = "nordic_nuclear.io." .. f }
end

local walls = { WALL, WALLS[1], WALLS[2], WALLS[3], GLASS, STEAM_PORT, HOT_PORT, RETURN_PORT, WATER_PORT, FUEL_PORT, PUMP, SCRAM, VALVE, GAUGE }
local inside = { "base:air" }
for id in pairs(KINDS) do inside[#inside + 1] = id end
table.sort(inside)
for _, control in ipairs(ORDER) do
  local t = TYPES[control]
  tnx.set_components(control, { components = { [STATE] = {} } })
  tnx.register_io({ block = control, functions = io })
  local own = { WALL, WALLS[1], WALLS[2], WALLS[3], GLASS, PUMP, SCRAM, VALVE, GAUGE }
  for _, port in ipairs(t.ports) do own[#own + 1] = port end
  own[#own + 1] = "#tnx:control_hatch"  -- the control hatches of Nordic Circuits, when it is there
  local hatches = { { block = t.ports[1], buffers = { t.out }, mode = "out" }, { block = WATER_PORT, buffers = { WATER }, mode = "in" },
    { block = FUEL_PORT, buffers = { t.fresh, SPENT }, mode = "both" } }
  local buffers = { [WATER] = { capacity = TANK, port = "in" }, [t.out] = { capacity = t.tank, port = "out" },
    [t.fresh] = { capacity = 1, port = "in" }, [SPENT] = { capacity = 1, port = "out" } }
  if t.light_water then
    hatches[#hatches + 1] = { block = RETURN_PORT, buffers = { COOLED }, mode = "in" }
    buffers[COOLED] = { capacity = 2, port = "in" }
  end
  tnx.register_multiblock({ id = control, controller = control, hatches = hatches,
    frame = { walls = own, inside = inside, min = { x = 3, y = 2, z = 3 }, max = { x = 7, y = 6, z = 7 } } })
  tnx.register_machine({ id = control, block = control, multiblock = control, screen = false, buffers = buffers })
end
tnx.register_grid_node({ block = PUMP, resource = "tnx:power", role = "consumer", current = PUMP_WATTS / 230, accepts = { min = 200, max = 260 } })
tnx.register_signal_node({ block = SCRAM, role = "receiver", channel = "*", max = 15 })
tnx.register_signal_node({ block = VALVE, role = "receiver", channel = "*", max = 15 })
tnx.register_signal_node({ block = GAUGE, role = "emitter", channel = "*", max = 15 })

-- key -> { pos, min, max, formed, layout, volume, walls, pumps, valves, gauges, buttons, fresh, spent, ... } of every reactor in use
local reactors = {}
M.reactors = reactors

local function key(p) return rules.key(p.x, p.y, p.z) end
local function source(r, name) return name .. "_" .. key(r.pos):gsub(",", "_"):gsub("-", "m") end

local function read_blocks(r)
  local a, b = r.min, r.max
  local ids = {}
  for _, id in ipairs(walls) do ids[#ids + 1] = id end
  for id in pairs(KINDS) do ids[#ids + 1] = id end
  local kinds, by = {}, { [PUMP] = {}, [VALVE] = {}, [GAUGE] = {}, [SCRAM] = {}, [STEAM_PORT] = {}, [HOT_PORT] = {}, [RETURN_PORT] = {}, [WATER_PORT] = {}, [FUEL_PORT] = {} }
  r.walls, r.warmth = {}, 0
  for _, c in ipairs(tnx.world.scan(a.x - 1, a.y - 1, a.z - 1, b.x + 1, b.y + 1, b.z + 1, { blocks = ids, positions = true, max = 1024 }).positions) do
    if KINDS[c.block] then kinds[key(c)] = KINDS[c.block]
    elseif by[c.block] then table.insert(by[c.block], { x = c.x, y = c.y, z = c.z })
    elseif c.block ~= GLASS then
      r.walls[#r.walls + 1] = { x = c.x, y = c.y, z = c.z }
      for i, id in ipairs(WALLS) do if c.block == id then r.warmth = math.max(r.warmth, i) end end
    end
  end
  r.layout, r.by, r.dirty = rules.layout(kinds, r.type.light_water), by, false
end

local function reactor_at(pos)
  local r = reactors[key(pos)]
  if r and r.formed and not r.dirty then return r end
  local shape = tnx.multiblock.info(pos)
  if not (shape and shape.formed) then return r end
  r = r or { pos = { x = pos.x, y = pos.y, z = pos.z }, type = TYPES[tnx.world.get_block(pos)] }
  r.min, r.max, r.volume, r.formed = shape.min, shape.max, shape.volume, true
  read_blocks(r)
  r.water_room, r.steam_room = TANK + shape.volume / 4, r.type.tank + shape.volume * r.type.per_block
  r.fuel_room = nil
  reactors[key(pos)] = r
  return r
end
M.at = reactor_at

function M.containing(p)
  for _, r in pairs(reactors) do
    if p.x >= r.min.x - 1 and p.x <= r.max.x + 1 and p.y >= r.min.y - 1 and p.y <= r.max.y + 1 and p.z >= r.min.z - 1 and p.z <= r.max.z + 1 then return r end
  end
end

-- The state on the control block is the truth: a PLC, the window and the scram button all write there.
function M.state(pos) return tnx.components.get_block(pos, STATE) end
function M.change(pos, values)
  local s = M.state(pos)
  if not s then return end
  for k, v in pairs(values) do s[k] = v end
  tnx.components.set_block(pos, STATE, s)
end

function M.amounts(r)
  local b = tnx.machines.info(r.pos).buffers
  return b[WATER].amount, b[r.type.out].amount, b[r.type.fresh].amount, b[SPENT].amount
end

local function glow(r, temperature)
  local want = r.warmth
  while want < 3 and temperature >= HEATED[want + 1] do want = want + 1 end
  while want > 0 and temperature < HEATED[want] - 25 do want = want - 1 end  -- 25 degrees, so it does not flicker on the edge
  if want == r.warmth then return end
  r.warmth = want
  for _, p in ipairs(r.walls) do
    if tnx.world.get_block(p) ~= WALLS[want] then tnx.world.set_block(p, WALLS[want]) end
  end
end

-- What a player near it gets: weakened by the shell and by whatever is built around it. Above 600 degrees the shell lets it out.
local function radiate(r, heat, temperature)
  local n = math.min(10000, RADIATION * heat / 1e6)
  local step = n < 10 and 0 or math.min(10000, math.floor(2 ^ (math.ceil(math.log(n, 2) * 4) / 4) + .5))  -- in steps of a fifth
  if step ~= r.radiation then
    r.radiation = step
    if step == 0 then tnx.climate.remove_source(source(r, "core"))
    else tnx.climate.add_source(source(r, "core"), r.middle.x, r.middle.y, r.middle.z, { radiation = step, radius = 24 }) end
  end
  local leak = temperature >= rules.LEAK
  if leak ~= (r.leak or false) then
    r.leak = leak
    if leak then
      tnx.climate.add_source(source(r, "leak"), r.middle.x, r.middle.y, r.middle.z, { radiation = 400, radius = 14, flat = true })
      M.tell(r, "leak")
      M.sound(r, "alarm")
    else tnx.climate.remove_source(source(r, "leak")) end
  end
end

function M.sound(r, name) tnx.play_sound(P .. name, r.pos.x + .5, r.pos.y + .5, r.pos.z + .5) end

-- Summingen går så lenge kjernen gir varme.
local function hum(r, on)
  if on == (r.humming or false) then return end
  r.humming = on
  if on then tnx.fx.set(source(r, "hum"), r.pos.x, r.pos.y, r.pos.z, { sound = P .. "reactor_hum", range = 32 })
  else tnx.fx.remove(source(r, "hum")) end
end

function M.tell(r, text)
  for _, p in ipairs(tnx.players.list()) do
    if (p.x - r.pos.x) ^ 2 + (p.y - r.pos.y) ^ 2 + (p.z - r.pos.z) ^ 2 < 64 ^ 2 then tnx.players.message(p.id, L .. text) end
  end
end

function M.forget(r)
  hum(r, false)
  tnx.climate.remove_source(source(r, "core"))
  tnx.climate.remove_source(source(r, "leak"))
  reactors[key(r.pos)] = nil
end

local function watched(r)
  for _, p in ipairs(tnx.players.list()) do
    if (p.frame or 0) == 0 and (p.x - r.pos.x) ^ 2 + (p.y - r.pos.y) ^ 2 + (p.z - r.pos.z) ^ 2 < NEAR ^ 2 then return true end
  end
  return false
end

local function vent(r, s, steam)
  local open = 0
  for _, p in ipairs(r.by[VALVE]) do
    if s.vent or ((tnx.signal.info(p) or {}).input or 0) > 0 then
      open = open + 1
      if steam > .1 then
        tnx.fx.play(p, { effect = "smoke_thin", amount = 24, color = "#ffffff", end_color = "#dfe6ea", speed = 5, gravity = 3, size = .5, offset = { y = 1 } })
      end
    end
  end
  if open > 0 and steam > .1 and not r.venting then M.sound(r, "vent") end
  r.venting = open > 0
  return open * VENT * rules.STEAM_HEAT / r.type.per_m3
end

local function tick(r)
  local s, t = M.state(r.pos), r.type
  if not s then return M.forget(r) end  -- the control is gone, or its chunk is not loaded
  r.middle = r.middle or { x = (r.min.x + r.max.x) / 2 + .5, y = (r.min.y + r.max.y) / 2 + .5, z = (r.min.z + r.max.z) / 2 + .5 }
  local water, steam, spent = 0, 0, 0
  r.pumps = 0
  if r.formed then
    if t.light_water then  -- what comes back is water again; what there is no room for is let out, so the ring never stops
      local back = tnx.machines.extract(r.pos, COOLED, 2)
      if back > 0 then tnx.machines.insert(r.pos, WATER, back) end
    end
    water, steam, r.fresh, spent = M.amounts(r)
    if r.fuel_room ~= r.layout.fuel - spent then
      r.fuel_room = r.layout.fuel - spent
      tnx.machines.configure(r.pos, { capacity = { [WATER] = r.water_room, [t.out] = r.steam_room,
        [t.fresh] = math.max(r.fuel_room, r.fresh, 1), [SPENT] = math.max(r.layout.fuel, 1) } })
    end
    for _, p in ipairs(r.by[PUMP]) do r.pumps = r.pumps + math.min(1, math.abs((tnx.grid.info(p) or {}).flow or 0) / PUMP_WATTS) end
    local out = math.min(steam, vent(r, s, steam))
    if out > 0 then steam = steam - tnx.machines.extract(r.pos, t.out, out) end
  end
  r.cooling = r.formed and rules.cooling(r.layout, r.pumps) or 0
  local now = { temperature = s.temperature, decay = s.decay, position = s.position / 100 }
  local fuel = math.floor(math.min(r.fresh or 0, r.layout.fuel - spent) + .001)
  local heat, boiled = rules.step(now, { layout = r.layout, volume = r.volume, fuel = fuel, rods = s.rods / 100, scram = s.scram,
    cooling = r.cooling, water = water, room = r.steam_room - steam }, 1)
  if boiled > 0 then
    tnx.machines.extract(r.pos, WATER, boiled * t.water_per_m3)
    tnx.machines.insert(r.pos, t.out, boiled)
  end
  r.cooled = boiled * t.per_m3
  local burned = s.burned + heat
  if r.formed and burned >= t.rod_heat and fuel > 0 then
    burned = burned - t.rod_heat
    tnx.machines.extract(r.pos, t.fresh, 1)
    tnx.machines.insert(r.pos, SPENT, 1)
  end
  if now.temperature > ALONE and now.temperature > s.temperature and not watched(r) then now.temperature = math.max(ALONE, s.temperature) end
  s.temperature, s.heat, s.water, s.steam = now.temperature, heat, water, steam
  s.position, s.decay, s.burned = now.position * 100, now.decay, burned
  if heat > 0 or math.abs(now.temperature - (r.saved or 0)) > .2 or r.water ~= water or r.steam ~= steam then
    r.saved, r.water, r.steam = now.temperature, water, steam
    tnx.components.set_block(r.pos, STATE, s)
  end
  if now.temperature >= rules.MELT then return M.on_melt(r, s) end
  glow(r, now.temperature)
  radiate(r, heat, now.temperature)
  hum(r, r.formed and heat > 0)
  local level = math.min(15, math.floor(now.temperature / 100))
  if level ~= r.level then
    r.level = level
    for _, p in ipairs(r.by[GAUGE]) do tnx.signal.set(p, level) end
  end
  local full = math.floor(water / r.water_room * 10 + .5) / 10
  if r.formed and full ~= r.shown then
    r.shown = full
    tnx.multiblock.set_fill(r.pos, full > 0 and { item = WATER, level = full } or nil)
  end
  if not r.formed and heat == 0 and now.temperature < 100 then M.forget(r) end
end

function M.scram(r, player)
  local s = M.state(r.pos)
  if not s or s.scram then return end
  M.change(r.pos, { scram = true })
  M.sound(r, "alarm")
  if player and player > 0 then tnx.players.message(player, L .. "pressed") end
end

tnx.on("world_started", function()
  for k in pairs(reactors) do reactors[k] = nil end
  tnx.timers.every(1, "reactors")
end)
tnx.on("timer", function(e)
  if e.name ~= "reactors" then return end
  -- shortcut: a reactor on a vehicle stands still, radiation sources and the room it melts in have no place there
  for _, control in ipairs(ORDER) do
    for _, m in ipairs(tnx.machines.list(control)) do
      if m.state ~= "unformed" and (m.frame or 0) == 0 then reactor_at(m) end
    end
  end
  local all = {}
  for _, r in pairs(reactors) do all[#all + 1] = r end
  for _, r in ipairs(all) do tick(r) end
  builder.refresh()
end)

local function again(e)
  local r = reactors[key(e)]
  if not TYPES[e.multiblock] or (e.frame or 0) ~= 0 or not r then return end
  r.formed, r.dirty, r.middle, r.shown, r.level = e.reason == nil and r.formed, true, nil, nil, nil
end
tnx.on("multiblock_broken", again)   -- a hot core with a hole in it goes on heating, without water
tnx.on("multiblock_resized", again)
tnx.on("multiblock_formed", again)

local ours = {}
for _, id in ipairs(walls) do ours[#ours + 1] = id end
for id in pairs(KINDS) do ours[#ours + 1] = id end
local is_wall = { [WALL] = true, [WALLS[1]] = true, [WALLS[2]] = true, [WALLS[3]] = true }
tnx.on("block_changed", function(e)
  if (e.frame or 0) ~= 0 or (is_wall[e.old] and is_wall[e.new]) then return end
  local r = M.containing(e)
  if r then r.dirty, r.level = true, nil end
end, { blocks = ours })

tnx.on("signal_changed", function(e)
  if e.to > 0 and (e.frame or 0) == 0 and tnx.world.get_block(e.x, e.y, e.z) == SCRAM then
    local r = M.containing(e)
    if r then M.scram(r) end
  end
end)

tnx.on("before_machine_remove", function(e)
  if not TYPES[e.machine] then return end
  local s = M.state(e)
  if e.player > 0 and s and s.temperature >= rules.RED then
    tnx.players.message(e.player, L .. "too_hot")
    return false
  end
  for item, n in pairs(tnx.machines.drain(e.x, e.y, e.z).items) do
    if n >= 1 and not tnx.fluids.exists(item) then tnx.items.drop(item, math.floor(n), e.x + .5, e.y + .5, e.z + .5) end
  end
end)

return M
