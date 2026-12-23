-- Kjøring: spilleren setter seg i førersetet (tast) og stiller pådraget med W og S. Kjernen flytter toget; her regnes bare
-- fart, bremselengde og hvor det må stoppe, to ganger i sekundet mens et tog kjører.
local Route = require("route")
local B = require("blocks")
local C = require("cars")
local K = require("couple")
local TICK = 0.5
local STEP, TOP, BACK = 4, 5, -2       -- 4 blokker/s per trinn: 72 km/t på trinn 5, rygging på høyst 29 km/t
local BRAKE, ROLL = 2.5, 0.4           -- blokker/s² med brems, og når toget ruller uten pådrag
local SEE = 40                         -- så langt foran bremselengden ligger ruta minst
local trains = {}                      -- vogn med fører -> { player, notch, dir, brake, ... }
tnx.register_key({ id = "board", key = "J", text = "nordic_trains.key.board" })

local function halt(id)
  local g = tnx.subgrids.get(id)
  if g and g.follow then tnx.subgrids.stop(id) end
end

-- Avstanden fra enden av toget til nærmeste vogn foran på ruta, eller nil.
local function clear_ahead(id, t, train, at)
  local g = tnx.subgrids.get(id)
  local best
  for other, o in pairs(C.all()) do
    if not train.has[other] and (o.x - g.x) ^ 2 + (o.z - g.z) ^ 2 < 400 * 400 then
      for _, p in ipairs(Route.points(other, o)) do
        local n = tnx.paths.nearest(t.route.path, p.x, p.y, p.z)
        local d = n and n.off < 2.5 and t.dir * (n.distance - at) or -1
        if d > 0 and (not best or d < best) then best = d end
      end
    end
  end
  return best and best - t.ahead or nil
end

local function show(t, v, note)
  if not t.player then return end
  local kmh = math.floor(v * 3.6 + 0.5)
  local key = "nordic_trains.hud." .. (note or (t.brake and "brake" or "drive"))
  if t.shown == key .. kmh .. "/" .. t.notch then return end
  t.shown = key .. kmh .. "/" .. t.notch
  tnx.hud.set(t.player, "speed", { type = "bar", anchor = "bottom_right", value = v, max = STEP * TOP, text = key,
    args = { notch = t.notch, top = TOP, speed = kmh } })
end

-- Setter farten etter pådraget, og stoppunktet etter det som står i veien.
local function run(id, t)
  local g = tnx.subgrids.get(id)
  local train = g and C.train(id)
  if not train then trains[id] = nil return end
  local f = g.follow
  local v = f and f.speed or 0
  if v < 0.05 then
    if t.notch == 0 then
      halt(id)
      t.brake = false
      show(t, 0)
      if not t.player then trains[id] = nil end
      return
    end
    t.dir = t.notch > 0 and 1 or -1
  end
  if train.drives == 0 then
    t.notch = 0
    halt(id)
    return show(t, 0, "no_drive")
  end
  t.ahead = t.dir > 0 and train.front or train.rear
  local brake_way = v * v / (2 * BRAKE)
  local r = t.route
  local at = f and r and f.path == r.path and f.at
  if not at or t.stale or r.dir ~= t.dir or (not r.dead and (t.dir > 0 and r.length - at or at) - t.ahead < brake_way + SEE) then
    r = Route.build(id, g, t.dir, { ahead = t.ahead, behind = t.dir > 0 and train.rear or train.front }, train.points, brake_way + SEE + 60)
    t.route, t.stale = r, nil
    if not r then
      t.notch = 0
      halt(id)
      return show(t, 0, "no_track")
    end
    r.dir, at = t.dir, r.at
  end
  local free = (t.dir > 0 and r.length - at or at) - t.ahead - 0.3
  local gap = clear_ahead(id, t, train, at)
  if gap then free = math.min(free, gap - C.GAP) end
  if free < 0.05 then
    halt(id)
    t.notch = 0
    show(t, 0, gap and "occupied" or "end")
    local last = train.last[t.dir > 0 and "front" or "rear"]
    if gap and K.join(last.id, last.name) and t.player then C.say(t.player, "couple.on") end
    return
  end
  local rolling = t.notch == 0 and not t.brake and free > v * v / (2 * ROLL) + v
  local pull = math.max(0.2, math.min(2, train.drives / #train.cars))
  tnx.subgrids.follow(id, r.path, { at = at, stop_at = at + t.dir * free, reverse = t.dir < 0, keep_facing = true,
    speed = math.max(0.01, math.min(math.abs(t.notch) * STEP, math.sqrt(2 * BRAKE * free))),
    accel = pull, decel = rolling and ROLL or BRAKE, axles = { front = B.AXLE[g.size.x], rear = -B.AXLE[g.size.x] } })
  show(t, v)
end

local function run_all()
  for id, t in pairs(trains) do run(id, t) end
end

function K.changed()
  for _, t in pairs(trains) do t.stale = true end
  run_all()
end
tnx.on("curve_placed", K.changed)

local function start_clock()
  tnx.timers.cancel("trains")
  tnx.timers.every(TICK, "trains")
end
tnx.on("timer", function(e)
  if e.name ~= "trains" then return end
  run_all()
  if not next(trains) then tnx.timers.cancel("trains") end
end)

-- Noe står i veien for toget (terreng, bygg eller et kjøretøy).
tnx.on("subgrid_path_blocked", function(e)
  local t = trains[e.id]
  if not t then return end
  t.notch = 0
  show(t, 0, "blocked")
end)

-- Et tog uten fører skal ikke kjøre videre når verden åpnes igjen (setene lagres ikke).
tnx.on("world_started", function()
  for id, g in pairs(C.all()) do
    if g.follow then halt(id) end
  end
end)

local function seat_near(p)
  local best, bd
  for id, g in pairs(C.all()) do
    local l = tnx.subgrids.to_local(id, p.x, p.y, p.z)
    if l.x > -4 and l.x < g.size.x + 4 and l.y > -4 and l.y < g.size.y + 4 and l.z > -4 and l.z < g.size.z + 4 then
      local s = tnx.world.scan({ x = 0, y = 0, z = 0, frame = id }, { x = g.size.x - 1, y = g.size.y + 3, z = g.size.z - 1, frame = id }, { blocks = { B.SEAT } })
      for _, c in ipairs(s.positions) do
        local d = (c.x + 0.5 - l.x) ^ 2 + (c.y - l.y) ^ 2 + (c.z + 0.5 - l.z) ^ 2
        if d < 16 and (not bd or d < bd) then best, bd = { id = id, x = c.x, y = c.y, z = c.z }, d end
      end
    end
  end
  return best
end

tnx.on("key_pressed", function(e)
  if e.key ~= "board" then return end
  local p = C.player(e.player)
  local s = p and seat_near(p)
  if not s then return C.say(e.player, "seat.none") end
  if C.speed(s.id) > 0.05 then return C.say(e.player, "car.moving") end
  for _, other in ipairs(C.train(s.id).cars) do
    if trains[other] then return C.say(e.player, "seat.taken") end
  end
  local r = tnx.seats.sit("player:" .. e.player, { x = s.x, y = s.y, z = s.z, frame = s.id }, { offset = { 0.35, 0.4, 0.5 }, tag = "driver" })
  if not r.ok then return C.say(e.player, "seat.taken") end
  trains[s.id] = { player = e.player, notch = 0, dir = 1, brake = false }
  show(trains[s.id], 0)
  start_clock()
end)

tnx.on("seat_input", function(e)
  for id, t in pairs(trains) do
    if t.player == e.player then
      local way = (e.forward or 0) > 0 and 1 or (e.forward or 0) < 0 and -1 or 0
      local g = tnx.subgrids.get(id)
      local v = g and g.follow and g.follow.speed or 0
      if e.jump then
        t.notch, t.brake = 0, true
      elseif way ~= 0 and way ~= t.way then
        t.notch, t.brake = math.max(BACK, math.min(TOP, t.notch + way)), false
        if v > 0.05 and t.notch * t.dir < 0 then t.notch = 0 end -- må stå stille for å bytte retning
      end
      t.way = way
      return run(id, t)
    end
  end
end)

tnx.on("seat_left", function(e)
  for id, t in pairs(trains) do
    if t.player and "player:" .. t.player == e.rider then
      tnx.hud.remove(t.player, "speed")
      t.player, t.notch, t.brake = nil, 0, true
      return run(id, t)
    end
  end
end)
