-- Kjøring: spilleren setter seg i førersetet (høyreklikk) og stiller pådraget med W og S. Kjernen flytter toget; her regnes bare
-- fart, bremselengde og hvor det må stoppe, to ganger i sekundet mens et tog kjører.
local Route = require("trains/route")
local R = require("trains/track")
local W = require("trains/plow")
local B = require("trains/blocks")
local C = require("trains/cars")
local K = require("trains/couple")
local E = require("trains/effects")
local P = require("trains/power")
local S = require("trains/signals")
local A = require("trains/auto")
local L = require("trains/electric")
local TICK = 0.5
local STEP, TOP, BACK = 4, 5, -2       -- 4 blokker/s per trinn: 72 km/t på trinn 5, rygging på høyst 29 km/t
local ROLL = 0.4                       -- blokker/s² når toget ruller uten pådrag
local SEE = 40                         -- så langt foran bremselengden ligger ruta minst
local trains = {}                      -- vogn med fører -> { player, notch, face, dir, brake, ... }; face = -1: setet vender mot bakenden, og fram er da den veien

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
  if t.auto and note then t.auto.note = note end
  if not t.player then return end
  local kmh = math.floor(v * 3.6 + 0.5)
  t.note = note or t.notch == 0 and t.note or nil -- grunnen til at toget står, blir til føreren gir pådrag igjen
  local key = "nordic_rails.hud." .. (t.note or (t.brake and "brake" or "drive"))
  if t.shown == key .. kmh .. "/" .. t.notch then return end
  t.shown = key .. kmh .. "/" .. t.notch
  tnx.hud.set(t.player, "speed", { type = "bar", anchor = "bottom_right", value = v, max = STEP * TOP, text = key,
    args = { notch = t.notch, top = TOP, speed = kmh } })
end

-- Vekta, og brenselet når føreren må bruke det (i kreativ går toget uten).
local function show_load(t)
  local p = t.player and C.player(t.player)
  if not p then return end
  local free = p.mode == "creative"
  local loc = t.load.electric and not free and Route.locate(t.id, tnx.subgrids.get(t.id))
  local percent = loc and L.percent(loc) or 0
  tnx.hud.set(t.player, "load", { anchor = "bottom_right", text = "nordic_rails.hud." .. (free and "weight" or t.load.electric and "electric" or "load"),
    args = { tons = math.floor(t.load.mass + 0.5), minutes = free and 0 or P.minutes(t.load, t.drives, TOP), percent = percent } })
end

-- Strøm fra skinnene om toget har elmotor, ellers brensel fra kassene.
local function feed(id, g, t, v, grade)
  local p = t.player and C.player(t.player)
  t.live = t.load.electric
  if t.auto and t.auto.free or p and p.mode == "creative" then return true end
  local loc = t.live and Route.locate(id, g)
  if loc and L.draw(loc, P.work(t.load, t.drives, v, v - (t.v or v), grade, TICK)) then return true end
  t.live = nil
  return P.burn(t.load, t.drives, math.abs(t.notch), TICK)
end

-- Ett steg med pådrag: bruker strøm eller brensel og gir farten toget klarer. 0 når det står fast, med grunnen.
local function engine(id, g, t, v, grade)
  local fed = feed(id, g, t, v, grade)
  t.v = v
  if not fed then
    t.notch = 0
    return 0, t.load.electric and "no_power" or "no_fuel"
  end
  local most, accel = P.pull(t.load, t.drives, v, grade)
  return most, most == 0 and "too_heavy" or nil, accel
end

-- Toget har stoppet: det kobler seg på vogna som står rett foran det.
local function meet(t, train)
  local last = train.last[t.dir > 0 and "front" or "rear"]
  t.moved = nil
  if not K.join(last.id, last.name) then return end
  t.note = nil
  if t.player then C.say(t.player, "couple.on") end
end

-- Setter farten etter pådraget, og stoppunktet etter det som står i veien.
local function run(id, t)
  local g = tnx.subgrids.get(id)
  local train = g and C.train(id)
  S.release(id, train)
  if not train then trains[id] = nil return end
  t.cars, t.drives = train.cars, train.drives
  local f = g.follow
  local v = f and f.speed or 0
  if t.auto then
    t.ticks = t.ticks + 1
    t.load = t.load or P.weigh(train)
    t.notch = A.steer(id, t, train, g, v)
  end
  if v < 0.05 then
    if t.notch == 0 then
      halt(id)
      t.brake = false
      if t.moved and not t.auto then meet(t, train) end -- også når det rullet eller bremset det siste stykket
      show(t, 0)
      if not t.player and not t.auto then
        trains[id] = nil
        S.release(id)
      end
      return
    end
    t.dir = t.notch > 0 and t.face or -t.face
  end
  -- Lasten endres bare mens toget står. Et tog uten fører som venter på rødt, veies hvert femte sekund.
  if not t.load or t.load.cars ~= #train.cars or v < 0.05 and not (t.auto and t.ticks < (t.weighed or 0) + 10) then
    t.load, t.weighed = P.weigh(train), t.ticks
  end
  if train.drives == 0 then
    t.notch = 0
    halt(id)
    return show(t, 0, "no_drive")
  end
  t.ahead, t.behind = train.front, train.rear
  if t.dir < 0 then t.ahead, t.behind = t.behind, t.ahead end
  local brake_way = v * v / (2 * t.load.brake)
  local r = t.route
  local at = f and r and f.path == r.path and f.at
  if not at or t.stale or r.dir ~= t.dir or (not r.dead and (t.dir > 0 and r.length - at or at) - t.ahead < brake_way + SEE) then
    r = Route.build(id, g, t.dir, { ahead = t.ahead, behind = t.behind }, train.points, brake_way + SEE + 60)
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
  local red = S.limit(id, train, r.path, t.dir, at + t.dir * t.ahead, brake_way + 2 * v + 8,
    t.trip and function(track) return A.ready(id, t.trip, track) end)
  local signal = red and red < free
  if signal then free = red end
  if t.goal then free = math.min(free, t.goal) end
  if free < 0.05 then
    halt(id)
    t.notch = 0
    show(t, 0, signal and "red" or gap and "occupied" or t.auto and t.auto.note or "end")
    if gap and not signal and not t.auto then meet(t, train) end
    return
  end
  local up = tnx.paths.at(r.path, at + t.dir * t.ahead).y - tnx.paths.at(r.path, at - t.dir * t.behind).y
  local most, why, accel = 0, nil, nil
  if t.notch ~= 0 then most, why, accel = engine(id, g, t, v, up / (t.ahead + t.behind)) end
  if t.ticks % 10 == 0 or t.told ~= why then show_load(t) end
  t.ticks, t.told = t.ticks + 1, why
  if why and v < 0.05 then
    t.notch = 0
    halt(id)
    return show(t, 0, why)
  end
  local want = math.min(math.abs(t.notch) * STEP, most)
  local limit = math.sqrt(2 * t.load.brake * free)
  local decel = t.load.brake
  if not t.brake and v <= limit and free > v * v / (2 * ROLL) + v then decel = t.notch == 0 and ROLL or most < v and accel or decel end
  -- Punkt 676: toget brøyter to sekunder foran seg. Bare det nye siden forrige runde leses; fra start og ny rute hele stykket.
  local nose = at + t.dir * (t.ahead - 1)
  local stop = math.max(0, math.min(r.length, nose + t.dir * (want * 2 + 7)))
  local function at_route(d) return tnx.paths.at(r.path, d) end
  -- Rett foran nesa leses hver runde: snø som har falt eller blitt lagt der siden sist, skal ikke stoppe toget.
  W.plow(at_route, math.max(0, math.min(r.length, nose)), math.max(0, math.min(r.length, nose + t.dir * (v + 5))), R.RIDE, math.huge)
  local from = v > 0.05 and t.plowed == r and t.plowed_to or math.max(0, math.min(r.length, nose))
  if t.dir * (stop - from) > 0 then
    W.plow(at_route, from, stop, R.RIDE, v + 4 - t.dir * (from - nose))
    t.plowed, t.plowed_to = r, stop
  end
  tnx.subgrids.follow(id, r.path, { at = at, stop_at = at + t.dir * free, reverse = t.dir < 0, keep_facing = true,
    speed = math.max(0.01, math.min(want, limit)), accel = accel, decel = decel, axles = { front = B.AXLE[g.size.x], rear = -B.AXLE[g.size.x] } })
  t.moved = true
  show(t, v, why)
end

local function run_all()
  S.look()
  for id, t in pairs(trains) do run(id, t) end
  S.show()
  E.show(trains)
end

function A.switched()
  for _, t in pairs(trains) do t.stale = true end
end

function K.changed()
  L.changed()
  S.changed()
  A.switched()
  for _, t in pairs(trains) do t.trip = nil end
  run_all()
end
tnx.on("curve_placed", function(e)
  if e.profile == R.PROFILE then K.changed() end
end)
C.track_gone = K.changed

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
  if e.block and W.snow(e.block) and e.at then -- snø stopper aldri toget for godt: blokka tas bort, og pådraget står
    tnx.world.set_block(e.at.x, e.at.y, e.at.z, "base:air")
    t.plowed = nil
    return
  end
  t.notch = 0
  show(t, 0, "blocked")
  if t.player and e.block and e.at then C.say(t.player, "train.hit", { x = e.at.x, y = e.at.y, z = e.at.z }) end
end)

-- Når verden åpnes igjen: seter lagres ikke, så bare tog med kjørecomputer kjører videre.
tnx.on("world_started", function()
  for id, g in pairs(C.all()) do
    if g.follow then halt(id) end
  end
  A.resume()
end)

function A.busy(id)
  for _, other in ipairs(C.train(id).cars) do
    if trains[other] or C.working[other] then return true end
  end
  return false
end

function A.start(id, plan)
  trains[id] = { id = id, auto = plan, notch = 0, face = 1, dir = 1, brake = false, ticks = 0 }
  start_clock()
end

function A.stop(id)
  local t = trains[id]
  if t then t.auto, t.trip, t.goal, t.notch, t.brake = nil, nil, nil, 0, true end
end

tnx.on("block_used", function(e)
  local way = B.SEAT_FACING[e.block]
  if not way or not C.clicked(e) or tnx.seats.get("player:" .. e.player) then return end -- den som alt sitter, må reise seg først
  if C.speed(e.frame) > 0.05 then return C.say(e.player, "car.moving") end
  if A.busy(e.frame) then return C.say(e.player, "seat.taken") end
  local r = tnx.seats.sit("player:" .. e.player, { x = e.x, y = e.y, z = e.z, frame = e.frame },
    { offset = { 0.5 - 0.15 * way[1], 0.4, 0.5 - 0.15 * way[2] }, tag = "driver" })
  if not r.ok then return C.say(e.player, "seat.taken") end
  trains[e.frame] = { id = e.frame, player = e.player, notch = 0, face = way[1] < 0 and -1 or 1, dir = 1, brake = false, ticks = 0 }
  local t, train = trains[e.frame], C.train(e.frame)
  t.load, t.drives = P.weigh(train), train.drives
  show(t, 0)
  show_load(t)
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
        if v > 0.05 and t.notch * t.dir * t.face < 0 then t.notch = 0 end -- må stå stille for å bytte retning
      end
      t.way = way
      S.look()
      return run(id, t)
    end
  end
end)

-- Fløyta sitter i fronten den veien toget kjører.
function A.whistle(id, t)
  local g = tnx.subgrids.get(id)
  if not g then return end
  tnx.fx.play({ x = t.dir > 0 and g.size.x - 1 or 0, y = 3, z = 2, frame = id }, { sound = "nordic_rails:whistle", volume = 1.5, range = 96 })
end

tnx.register_key({ id = "whistle", key = "J", text = "nordic_rails.key.whistle" })
tnx.on("key_pressed", function(e)
  if e.key ~= "whistle" then return end
  for id, t in pairs(trains) do
    if t.player == e.player then A.whistle(id, t) end
  end
end)

tnx.on("seat_left", function(e)
  for id, t in pairs(trains) do
    if t.player and "player:" .. t.player == e.rider then
      if e.reason ~= "gone" then -- den som har logget ut, har ingen skjerm
        tnx.hud.remove(t.player, "speed")
        tnx.hud.remove(t.player, "load")
      end
      t.player, t.notch, t.brake = nil, 0, true
      S.look()
      return run(id, t)
    end
  end
end)
