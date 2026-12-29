-- Prime movers: water wheels and the windmill. They give mechanical power (tnx:shaft) and nothing else.
-- A source always turns its shaft at 60 rpm; water and wind decide the torque. Two sources with the same speed can share a shaft.
local station = require("station")
local prefix = "nordic_power:"
local text = "nordic_power.source."
local RPM = 60
local W_PER_NM = RPM * 2 * math.pi / 60
local SEA = 128

local HUB, MILL = prefix .. "water_wheel_hub", prefix .. "windmill_base"
-- radius of the wheel, torque at full flow, and how many cells of running water that takes
local wheels = {
  [prefix .. "water_wheel_large"] = { radius = 2, torque = 300, cells = 5 },
  [prefix .. "water_wheel_small"] = { radius = 1, torque = 100, cells = 3 },
}
local MILL_TORQUE, MILL_HUB = 400, 6

local function rows(...) return { ... } end

local function mill_pattern()
  local layers, none = {}, "         "
  for y = 0, 10 do
    local rotor = y == MILL_HUB and "SSSSHSSSS" or y >= 2 and "    S    " or none
    local wall = y <= 4 and "T" or "K"
    local full, ring = "   " .. wall:rep(3) .. "   ", "   " .. wall .. " " .. wall .. "   "
    if y == 0 then
      layers[#layers + 1] = rows(rotor, full, ring, "   TCT   ")
    elseif y <= 6 then
      layers[#layers + 1] = rows(rotor, full, ring, full)
    elseif y == 7 then
      layers[#layers + 1] = rows(rotor, full, full, full)
    elseif y == 8 then
      local ridge = "    K    "
      layers[#layers + 1] = rows(rotor, ridge, ridge, ridge)
    else
      layers[#layers + 1] = rows(rotor, none, none, none)
    end
  end
  return layers
end

-- One quarter turn of the pattern takes (x, z) to (-z, x).
local function turn(x, z, times)
  for _ = 1, times do x, z = -z, x end
  return x, z
end

local compass = {
  e = { 1, 0 }, se = { .7, .7 }, s = { 0, 1 }, sw = { -.7, .7 }, w = { -1, 0 }, nw = { -.7, -.7 }, n = { 0, -1 }, ne = { .7, -.7 },
}
local function level(id)
  if id == "base:water" or id == "base:water_fall" then return 15 end
  return id and tonumber(id:match("^base:water_flow_(%d+)$"))
end

-- How the water in a cell moves along the wheel (u) and upwards (v). Still water: nothing.
local function flow(x, y, z, ux, uz)
  local id = tnx.world.get_block(x, y, z)
  if id == "base:water_fall" then return 0, -1 end
  local dir = id and id:match("^base:water_current_(%a+)_")
  if dir then return compass[dir][1] * ux + compass[dir][2] * uz, 0 end
  if not id or not id:find("^base:water_flow_") then return 0, 0 end
  local own = level(id)
  local ahead = level(tnx.world.get_block(x + ux, y, z + uz)) or own
  local behind = level(tnx.world.get_block(x - ux, y, z - uz)) or own
  return ahead < behind and 1 or ahead > behind and -1 or 0, 0
end

-- The water that touches the wheel: the ring around it, and the cells in front of and behind the rim. Water that pushes the other
-- way counts against it. Returns -1 to 1; positive is counterclockwise seen from the pattern's south side.
local function water_push(pos, wheel, orientation)
  local ux, uz = turn(1, 0, orientation)
  local nx, nz = turn(0, 1, orientation)
  local r, push = wheel.radius, 0
  local function add(u, v, n)
    local fu, fv = flow(pos.x + u * ux + n * nx, pos.y + v, pos.z + u * uz + n * nz, ux, uz)
    local torque = u * fv - v * fu
    if torque ~= 0 then push = push + (torque > 0 and 1 or -1) * math.max(math.abs(fu), math.abs(fv)) end
  end
  for u = -r - 1, r + 1 do
    for v = -r - 1, r + 1 do
      local edge = math.max(math.abs(u), math.abs(v))
      if edge == r + 1 then add(u, v, 0) elseif edge == r then add(u, v, -1) add(u, v, 1) end
    end
  end
  return math.max(-1, math.min(1, push / wheel.cells))
end

-- Wind at the sails (0 to 1): stronger high up, weaker for everything solid just in front of the rotor.
local function wind_push(pos, orientation)
  local function at(u, v, n)
    local x, z = turn(u, n, orientation)
    return pos.x + x, pos.y + MILL_HUB + v, pos.z + z
  end
  local x, y, z = at(0, 0, -4)
  local wind = tnx.wind.at(x, y, z)
  if not wind then return 0 end
  local free, total = 0, 0
  for _, n in ipairs({ -4, -6, -9 }) do
    for _, o in ipairs({ { 0, 0 }, { 3, 0 }, { -3, 0 }, { 0, 3 }, { 0, -3 } }) do
      total = total + 1
      if (tnx.world.get_block(at(o[1], o[2], n)) or "base:air") == "base:air" then free = free + 1 end
    end
  end
  local height = math.max(1, math.min(1.6, 1 + (y - SEA) / 100))
  return math.min(1, wind.strength * height) * free / total
end

-- formed_model.clips only knows the engine's own machine states, so: idle turns ccw, off turns cw, and our own `still` has no clip.
local clips = { idle = "ccw", off = "cw" }
local function animate(pos, state)
  tnx.machines.set_state(pos.x, pos.y, pos.z, not state and "still" or nil)
  tnx.machines.configure(pos.x, pos.y, pos.z, { enabled = state ~= "cw" })
end

local set = {}  -- controller -> { torque, state } last written, so an unchanged source costs no write
local function key(pos) return pos.x .. "," .. pos.y .. "," .. pos.z .. "," .. (pos.frame or 0) end

local function update(pos, id, orientation)
  local wheel, push = wheels[id], nil
  local full = wheel and wheel.torque or MILL_TORQUE
  if tnx.world.get_block(pos) == nil then return end
  if wheel then push = water_push(pos, wheel, orientation) else push = wind_push(pos, orientation) end
  local torque = math.floor(math.abs(push) * 20 + .5) / 20 * full
  local state = torque > 0 and (push > 0 and "ccw" or "cw") or nil
  local old = set[key(pos)]
  if old and old.torque == torque and old.state == state then return end
  if tnx.grid.set(pos, torque > 0 and { enabled = true, max_torque = torque } or { enabled = false }).ok then
    animate(pos, state)
    set[key(pos)] = { torque = torque, state = state }
  end
end

local function status(pos, info)
  local full = wheels[info.multiblock] and wheels[info.multiblock].torque or MILL_TORQUE
  local known = set[key(pos)]
  local torque = known and known.torque or 0
  local grid = tnx.grid.info(pos) or {}
  local widgets = {
    { type = "label", text = text .. (wheels[info.multiblock] and "water" or "wind"), args = { percent = math.floor(torque / full * 100 + .5) } },
    { type = "label", text = text .. "torque", args = { torque = math.floor(torque + .5), rpm = RPM } },
    { type = "label", text = text .. "power", args = {
      used = math.floor(math.abs(grid.flow or 0) + .5), watts = math.floor(torque * W_PER_NM + .5) } },
  }
  if torque == 0 then
    widgets[#widgets + 1] = { type = "label", text = text .. (wheels[info.multiblock] and "no_water" or "no_wind") }
  end
  return widgets
end

return function(blocks, block)
  for _, id in ipairs({ HUB, MILL }) do
    block(id, { model = id == HUB and "water_wheel_hub" or nil, texture = id == MILL and "windmill_base" or nil, visible = true })
    blocks[id] = { mechanical = true }
    tnx.register_grid_node({ block = id, resource = "tnx:shaft", role = "source", rpm = RPM, max_torque = 1,
      ranges = { max_torque = { min = 1, max = MILL_TORQUE } } })
    -- The machine only carries the state that picks the animation, and keeps the click for our own window.
    tnx.register_machine({ id = id, block = id, screen = false, states = { "still" },
      buffers = { ["base:stone"] = { capacity = 1, port = "none" } } })
  end
  block(prefix .. "water_wheel_paddle", { texture = "wheel_paddle", visible = true })
  block(prefix .. "water_wheel_spoke", { model = "water_wheel_spoke", visible = true })
  block(prefix .. "windmill_wall", { texture = "windmill_wall", visible = true })
  block(prefix .. "windmill_cap", { texture = "windmill_cap", visible = true })
  block(prefix .. "windmill_sail", { model = "windmill_sail", visible = true })
  block(prefix .. "windmill_hub", { model = "windmill_hub", visible = true })

  local key_wheel = { P = prefix .. "water_wheel_paddle", S = prefix .. "water_wheel_spoke", C = HUB }
  tnx.register_multiblock({ id = prefix .. "water_wheel_large", controller = HUB, mirror = false, key = key_wheel,
    pattern = { { " PPP " }, { "PSSSP" }, { "PSCSP" }, { "PSSSP" }, { " PPP " } },
    formed_model = { id = prefix .. "water_wheel_large", texture = prefix .. "machinery", clips = clips } })
  tnx.register_multiblock({ id = prefix .. "water_wheel_small", controller = HUB, mirror = false,
    key = { P = key_wheel.P, C = HUB }, pattern = { { "PPP" }, { "PCP" }, { "PPP" } },
    formed_model = { id = prefix .. "water_wheel_small", texture = prefix .. "machinery", clips = clips } })
  tnx.register_multiblock({ id = prefix .. "windmill", controller = MILL, mirror = false, pattern = mill_pattern(),
    key = { C = MILL, T = prefix .. "windmill_wall", K = prefix .. "windmill_cap", S = prefix .. "windmill_sail", H = prefix .. "windmill_hub" },
    formed_model = { id = prefix .. "windmill_rotor", texture = prefix .. "machinery", hide = { "S", "H" }, clips = clips } })

  station.add(HUB, { title = "block.nordic_power.water_wheel_hub", status = status, plans = {
    { id = prefix .. "water_wheel_small", text = text .. "small" }, { id = prefix .. "water_wheel_large", text = text .. "large" } } })
  station.add(MILL, { title = "block.nordic_power.windmill_base", status = status, plans = { { id = prefix .. "windmill" } } })

  local ours = { [prefix .. "windmill"] = true }
  for id in pairs(wheels) do ours[id] = true end
  tnx.on("block_changed", function(e)
    -- A controller without its structure gives nothing.
    if (e.new == HUB or e.new == MILL) and e.old ~= e.new then
      set[key(e)] = nil
      tnx.grid.set({ x = e.x, y = e.y, z = e.z, frame = e.frame }, { enabled = false })
    end
  end, { blocks = { "nordic_power:*" } })
  tnx.on("multiblock_formed", function(e)
    if ours[e.multiblock] then update({ x = e.x, y = e.y, z = e.z, frame = e.frame }, e.multiblock, e.orientation) end
  end)
  tnx.on("multiblock_broken", function(e)
    if not ours[e.multiblock] then return end
    local pos = { x = e.x, y = e.y, z = e.z, frame = e.frame }
    set[key(pos)] = nil
    if e.reason == "changed" then
      tnx.grid.set(pos, { enabled = false })
      animate(pos, nil)
    end
  end)

  -- Rivers freeze over and the wind turns: look again every 4 s, at most 32 sources at a time.
  local cursor = 0
  tnx.on("world_started", function()
    set, cursor = {}, 0
    tnx.timers.every(4, "sources")
  end)
  tnx.on("timer", function(e)
    if e.name ~= "sources" then return end
    local all = {}
    for _, m in ipairs(tnx.multiblock.list()) do if ours[m.multiblock] then all[#all + 1] = m end end
    for _ = 1, math.min(32, #all) do
      cursor = cursor % #all + 1
      local m = all[cursor]
      update({ x = m.x, y = m.y, z = m.z, frame = m.frame }, m.multiblock, m.orientation)
    end
  end)
end
