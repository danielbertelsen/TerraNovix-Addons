-- Tunnelboren: en ferdig vogn med eget styreskap. Fra enden av et spor graver den tunnelen foran seg, legger skinnene etter seg og
-- fyller lastelukene i toget. Kjernen flytter toget og graver; her velges ett steg (1 blokk) om gangen, to ganger i sekundet.
-- D.start, stop, set, turn og status er det vinduet bruker, og det en styringsluke (punkt 877) kan bruke.
local rails = require("trains/track")
local tracks = require("tracks")
local B = require("trains/blocks")
local C = require("trains/cars")
local Route = require("trains/route")
local A = require("trains/auto")
local K = require("trains/couple")
local E = require("trains/electric")
local P = require("trains/power")
local L = require("trains/layer")
local M = "nordic_rails:"
local D = {}
local TICK = 0.5
local SPEEDS = { 0.25, 0.5, 1 }  -- blokker i sekundet
local FUEL, KW = 2, 100          -- per farttrinn: brensel som så mange drivboggier i togene, eller kW fra skinnene
local RADIUS, CORNER = 32, math.pi / 4
local LEAD = 8                   -- så mange blokker før og etter en sving er tunnelen 7 bred: lange vogner skjærer hjørnet
local SLOPE = 0.1
local LAY = 2                    -- blokker spor per gang, og per skinne
local LONGEST = 64               -- blokker i ett spor, så legges et nytt
local OPEN = 24                  -- stopper etter så mange blokker uten noe å grave
local SEE = 40                   -- så langt unna kan enden av sporet være
local DISCS = 8                  -- effektene togene lar være igjen (effects.lua)
local TAG = "nordic_rails:bore"
local bores = {}                 -- vogn -> det som lagres: { on, speed, grade, turn, lead, tail, owner, free, reason, dug }
local live = {}                  -- vogn -> det som finnes på nytt: { plan, cut, parts, ... }
local held = {}                  -- blokk -> kan den ha noe i seg (kiste eller maskin)?
local AWAY = 240                 -- så mange steg (2 minutter) uten noen om bord før den slår seg av
local LOOT, REACH = 6, 7         -- så mange steg leter den etter innholdet av det den grov bort, og så langt unna

function D.is(id) return tnx.world.get_block({ x = 6, y = 2, z = 2, frame = id }) == B.CONTROL end

local function state(id)
  bores[id] = bores[id] or { on = false, speed = 2, grade = 0, lead = 0, tail = 0, dug = 0 }
  return bores[id]
end
local function save(id) tnx.data.set("bore:" .. id, bores[id]) end
function D.changed() end -- bore_window.lua

local function tell(id, b, reason)
  if b.reason == reason then return end
  b.reason = reason
  if reason and C.player(b.owner) then C.say(b.owner, "bore." .. reason) end
end

local function disc(id)
  local b = bores[id]
  local n = 0
  for other in pairs(C.all()) do
    if other < id and D.is(other) then n = n + 1 end
  end
  if n >= DISCS then return end
  local turning = b and b.on and not b.reason
  local def = { range = 96,
    model = { id = M .. "bore_disc", texture = M .. "bore_disc", offset = { x = 0.5, y = -0.5 }, spin = { axis = "x", rpm = turning and 4 + 4 * b.speed or 0 } },
    sound = turning and M .. "engine" or nil, volume = turning and 0.9 or nil,
    effect = turning and "dust" or nil, amount = turning and 6 or nil, color = turning and "#8a8078" or nil }
  if turning then def.pitch = 0.6 end
  tnx.fx.set("bore" .. id, { x = 10, y = 3, z = 2, frame = id }, def)
end

-- Stopper boringen. `reason`: hvorfor den ikke kan gå videre av seg selv.
function D.stop(id, reason)
  local b = bores[id]
  if not b or not b.on then return end
  b.on = false
  tell(id, b, reason)
  C.working[id], live[id] = nil, nil
  tnx.timers.after(2 * TICK, "bore_empty", { id = id }) -- det siste som ble gravd, er ennå på vei til binga
  local g = tnx.subgrids.get(id)
  if g and g.follow then tnx.subgrids.stop(id) end
  tnx.chunks.release("bore" .. id)
  save(id)
  K.changed() -- togene og signalene får med seg sporet som er lagt
  if g then disc(id) end
  D.changed(id)
end

local function clock()
  tnx.timers.cancel("bore")
  tnx.timers.every(TICK, "bore")
end

local function run(id)
  live[id] = { plan = {}, cut = 0, ticks = 0, open = 0, hits = 0 }
  C.working[id] = true
  clock()
end

function D.start(id, player)
  if A.busy(id) then return "seat.taken" end
  if C.speed(id) > 0.05 then return "car.moving" end
  local b, p = state(id), C.player(player)
  b.on, b.owner, b.free, b.reason = true, player, p ~= nil and p.mode == "creative", nil
  save(id)
  run(id)
  disc(id)
  D.changed(id)
end

-- `speed` 1 til 3, `grade` -1 (ned), 0 eller 1 (opp).
function D.set(id, values)
  local b = state(id)
  if values.speed then b.speed = math.max(1, math.min(#SPEEDS, math.floor(values.speed))) end
  if values.grade then b.grade = math.max(-1, math.min(1, math.floor(values.grade))) end
  save(id)
  disc(id)
end

-- 45 grader til høyre (1) eller venstre (-1), på toppen av den svingen som alt er bestilt.
function D.turn(id, way)
  local b = state(id)
  b.turn = math.max(-4, math.min(4, (b.turn or 0) + way))
  if b.turn == 0 then b.turn = nil end
  save(id)
end

function D.status(id)
  local b = state(id)
  return { on = b.on, reason = b.reason, working = b.on and not b.reason, full = b.reason == "full" or b.reason == "no_hatch",
    speed = b.speed, grade = b.grade, turn = b.turn or 0, dug = b.dug }
end

-- Enden av sporet boren skal ut fra: punktet, og retningen ut av det (radianer, 0 = +x, økende mot høyre).
local function end_of(path, length)
  local a = tnx.paths.at(path, length)
  for _, c in ipairs(tnx.curves.at_point(a.x, a.y - rails.RIDE, a.z)) do
    if c.profile == rails.PROFILE then
      local p = tnx.curves.at(c.id, c["end"] == "from" and 0 or tnx.curves.get(c.id).length)
      local h = math.atan(-c.dz, -c.dx)
      local whole = math.floor(h / CORNER + 0.5) * CORNER
      if math.abs(h - whole) < 0.02 then h = whole end
      return { x = p.x, y = p.y, z = p.z, h = h, up = c.dy < -0.03 and 1 or c.dy > 0.03 and -1 or 0, curve = c["end"] == "to" and c.id or nil }
    end
  end
end

-- Neste punkt på sporet etter `p`. Svinger går til et helt antall 45 grader, og en bakke slutter på en hel blokk.
local function onward(b, p)
  local h, wide, up = p.h, true, 0
  if b.turn and b.lead < LEAD then
    b.lead = b.lead + 1
  elseif b.turn then
    local way = b.turn > 0 and 1 or -1
    local steps = h * way / CORNER
    local corner = (math.floor(steps + 1e-6) + 1) * CORNER * way
    h = h + way / RADIUS
    if (corner - h) * way < 0.5 / RADIUS then
      h, b.turn = corner, b.turn - way
      if b.turn == 0 then b.turn, b.lead, b.tail = nil, 0, LEAD end
    end
  elseif b.tail > 0 then
    b.tail = b.tail - 1
  else
    wide = false
  end
  if b.grade ~= 0 then up = b.grade elseif math.abs(p.y - math.floor(p.y + 0.5)) > 0.06 then up = p.up end
  return { x = p.x + math.cos(h), y = p.y + SLOPE * up, z = p.z + math.sin(h), h = h, up = up, wide = wide }
end

-- Lastelukene, brenselkassene, skinnekassene og elmotoren i toget.
local function parts(train)
  local out = { cars = #train.cars, hatches = {}, boxes = {}, tracks = {} }
  for _, id in ipairs(train.cars) do
    local g = tnx.subgrids.get(id)
    local s = tnx.world.scan({ x = 0, y = 0, z = 0, frame = id }, { x = g.size.x - 1, y = g.size.y + 3, z = g.size.z - 1, frame = id },
      { blocks = { B.HATCH, B.FUEL, B.BORE_TRACKS, B.ELECTRIC }, max = 1024 })
    for _, p in ipairs(s.positions) do
      local list = p.block == B.HATCH and out.hatches or p.block == B.FUEL and out.boxes or p.block == B.BORE_TRACKS and out.tracks
      if list then list[#list + 1] = { x = p.x, y = p.y, z = p.z, frame = id } else out.electric = true end
    end
  end
  return out
end

-- Tømmer binga i boren over i lastelukene. Gir grunnen når det ikke er plass til et steg til.
local function unload(id, t)
  local bin = { x = 6, y = 3, z = 2, frame = id }
  local c = tnx.transport.contents(bin)
  local left = 0
  for item, n in pairs(c and c.items or {}) do
    n = math.floor(n)
    for _, hatch in ipairs(t.parts.hatches) do
      if n <= 0 then break end
      local moved = tnx.containers.insert(hatch, item, n).moved or 0
      if moved > 0 then n = n - tnx.transport.extract(bin, item, moved) end
    end
    left = left + n
  end
  if #t.parts.hatches == 0 then return "no_hatch" end
  return left > 0 and "full" or nil
end

local function take_track(b, t)
  if b.free then return true end
  for _, box in ipairs(t.parts.tracks) do
    if (tnx.containers.extract(box, M .. "track", 1).moved or 0) > 0 then return true end
  end
  return false
end

local function has_track(b, t)
  if b.free then return true end
  for _, box in ipairs(t.parts.tracks) do
    if (tnx.containers.count(box, M .. "track").count or 0) > 0 then return true end
  end
  return false
end

local function feed(id, g, b, t)
  if b.free then return true end
  local loc = t.parts.electric and Route.locate(id, g)
  return loc and E.draw(loc, KW * b.speed * TICK) or P.burn(t.parts, FUEL, b.speed, TICK)
end

-- Legger sporet over de to første punktene i planen: lenger ut fra borens eget spor, eller et nytt når det er langt nok.
local function lay(t)
  local from, to = t.last, t.plan[LAY]
  local own = from.curve and from.curve:sub(1, #TAG) == TAG and tnx.curves.get(from.curve)
  local id, points = from.curve, own and own.length < LONGEST and own.points
  if not points then
    local n = (tnx.data.get("bore_tracks") or 0) + 1
    tnx.data.set("bore_tracks", n)
    id, points = TAG .. n, { { x = from.x, y = from.y, z = from.z } }
  end
  for i = 1, LAY do points[#points + 1] = { x = t.plan[i].x, y = t.plan[i].y, z = t.plan[i].z } end
  local r = tnx.curves.create(id, { profile = rails.PROFILE, points = points })
  if not r.ok then return false end
  tracks.forget(id)
  if id ~= from.curve then K.changed() else E.changed() end -- et spor som bare ble lengre: strømmen må nå det nye stykket også
  to.curve = id
  t.last, t.cut = to, t.cut - LAY
  for _ = 1, LAY do table.remove(t.plan, 1) end
  return true
end

-- Kan blokka ha noe i seg? Da faller innholdet på bakken når den er borte (spillet slipper det, og maskinens egen addon gjør det samme).
local function holds(c)
  if held[c.block] == nil then held[c.block] = tnx.containers.list(c.x, c.y, c.z).ok or tnx.machines.info(c.x, c.y, c.z) ~= nil end
  return held[c.block]
end

-- Flytter det som ligger på bakken der boren nettopp grov bort en kiste eller maskin, over i lastelukene. Resten blir liggende.
local function pick_up(t)
  local loot = t.loot
  if not loot then return end
  loot.left = loot.left - 1
  if loot.left <= 0 then t.loot = nil end
  for _, d in ipairs(tnx.drops.list({ near = loot, radius = REACH, max = 512 })) do
    local n = d.count
    for _, hatch in ipairs(t.parts.hatches) do
      if n <= 0 then break end
      local moved = tnx.containers.insert(hatch, d.item, n, { data = d.data }).moved or 0
      if moved > 0 then
        tnx.drops.remove(d.uid, moved)
        n = n - moved
      end
    end
  end
end

local WHY = { unbreakable = "bedrock", protected = "protected", no_room = "full", unloaded = "unloaded" }

-- Graver blokkene. Gir grunnen når noe ikke lar seg grave.
local function dig(id, b, cells)
  for _, c in ipairs(cells) do
    local r = tnx.world.dig(c.x, c.y, c.z, { into = { x = 6, y = 3, z = 2, frame = id }, as = "player:" .. b.owner, tag = TAG })
    if r.ok then
      b.dug = b.dug + 1
      if holds(c) then live[id].loot = { x = c.x + 0.5, y = c.y + 0.5, z = c.z + 0.5, left = LOOT } end
    elseif r.reason ~= "busy" and r.reason ~= "air" then return WHY[r.reason] or "blocked" end
  end
end

-- Arbeider på steget etter det siste ferdige. Gir true når det er ferdig, ellers false og grunnen når det står.
local function work(id, b, t, train)
  local p = t.cut > 0 and t.plan[t.cut] or t.last
  local q = t.plan[t.cut + 1]
  if not q then
    q = onward(b, p)
    t.plan[t.cut + 1] = q
    if L.track_ahead(p, q) then return false, "track_ahead" end
  end
  local other = C.near(q.x, q.y + 2, q.z, 2)
  if other and not train.has[other] then return false, "occupied" end
  local l = L.look(p, q)
  if not l then return false, "unloaded" end
  for _, c in ipairs(l.set) do
    if not tnx.areas.can("player:" .. b.owner, "break", c).allowed then return false, "protected" end
  end
  for _, c in ipairs(l.set) do tnx.world.set_block(c.x, c.y, c.z, c.block) end
  if #l.dig > 0 then
    q.solid = true
    return false, dig(id, b, l.dig)
  end
  t.open = q.solid and 0 or t.open + 1
  if t.open > OPEN then return false, "open" end
  t.cut = t.cut + 1
  return true
end

local function hold(id, t, train)
  if t.ticks % 4 ~= 1 then return end
  local x1, x2, z1, z2, y = math.huge, -math.huge, math.huge, -math.huge, train.points[1].y
  for _, p in ipairs(train.points) do x1, x2, z1, z2 = math.min(x1, p.x), math.max(x2, p.x), math.min(z1, p.z), math.max(z2, p.z) end
  tnx.chunks.hold("bore" .. id, math.floor(x1) - 12, math.floor(y) - 4, math.floor(z1) - 12, math.floor(x2) + 12, math.floor(y) + 9, math.floor(z2) + 12)
end

-- Står noen på boren (eller sitter i et sete på den)?
local function pilot(g)
  for _, p in ipairs(tnx.players.list()) do
    local frame = p.frame or 0
    local l = frame == g.id and p or frame == (g.frame or 0) and tnx.subgrids.to_local(g.id, p.x, p.y, p.z)
    if l and l.x >= 0 and l.x <= g.size.x and l.z >= 0 and l.z <= g.size.z and l.y > 0.5 and l.y < g.size.y + 3 then return true end
  end
  return false
end

local function show(id, b, t, why)
  tell(id, b, why)
  if t.shown ~= (why or "") then
    t.shown = why or ""
    disc(id)
  end
  D.changed(id)
end

local WAITS = { full = true, no_hatch = true, no_fuel = true, no_tracks = true, unloaded = true } -- går videre av seg selv når det er ordnet

local function step(id, b, t)
  local g = tnx.subgrids.get(id)
  if not g then
    C.working[id], live[id], bores[id] = nil, nil, nil
    return tnx.data.remove("bore:" .. id)
  end
  t.alone = pilot(g) and 0 or (t.alone or 0) + 1
  if t.alone > AWAY then return "no_pilot" end
  if t.alone > 0 then
    if g.follow then tnx.subgrids.stop(id) end
    return show(id, b, t, "no_pilot")
  end
  local train = C.train(id)
  t.ticks = t.ticks + 1
  hold(id, t, train)
  if not t.parts or t.parts.cars ~= #train.cars or t.ticks % 10 == 0 then t.parts = parts(train) end
  local why = unload(id, t)
  pick_up(t)

  local function route()
    local extra = {}
    for i = 1, t.cut do extra[i] = t.plan[i] end
    local r = Route.build(id, g, 1, { ahead = train.front, behind = train.rear }, train.points, SEE, extra)
    -- Over en skjøt måler Route.build fra enden av sporet bak; så sakte som boren går, ville den blitt satt tilbake dit hver gang.
    if r then r.at = tnx.paths.nearest(r.path, g.x, g.y, g.z).distance end
    return r
  end
  local r = route()
  if not r then return "no_track" end
  if not r.dead then return "no_end" end
  t.last = t.last or end_of(r.path, r.length)
  if not t.last then return "no_track" end
  local nose = r.at + train.front
  local speed = SPEEDS[b.speed]
  local ahead = 1 + 2 * speed -- så langt foran nesa er det ferdig gravd
  local cut = t.cut
  if not why and nose + ahead > r.length then
    if not has_track(b, t) then why = "no_tracks" elseif not feed(id, g, b, t) then why = "no_fuel" end
    for _ = 1, why and 0 or 2 do
      local done, stop = work(id, b, t, train)
      why = stop
      if not done then break end
    end
  end
  if t.cut >= LAY and nose - (r.length - cut) >= LAY + 0.2 then
    if take_track(b, t) then
      if not lay(t) then return "too_many" end
      cut = -1
    else
      why = "no_tracks"
    end
  end
  if t.cut ~= cut then r = route() end
  if why and not WAITS[why] then return why end
  local free = r.length - r.at - train.front - 0.3
  if free > 0.05 then
    tnx.subgrids.follow(id, r.path, { at = r.at, stop_at = r.at + free, keep_facing = true, speed = speed, accel = 1, decel = 2,
      axles = { front = B.AXLE[g.size.x], rear = -B.AXLE[g.size.x] } })
  end
  show(id, b, t, why)
end

tnx.on("timer", function(e)
  if e.name == "hang" and tnx.subgrids.get(e.data.id) and D.is(e.data.id) then disc(e.data.id) end
  if e.name == "bore_empty" and not live[e.data.id] and tnx.subgrids.get(e.data.id) then
    unload(e.data.id, { parts = parts(C.train(e.data.id)) })
  end
  if e.name ~= "bore" then return end
  for _, id in ipairs((function() local ids = {} for id in pairs(live) do ids[#ids + 1] = id end return ids end)()) do
    local why = step(id, bores[id], live[id])
    if why then D.stop(id, why) end
  end
  if not next(live) then tnx.timers.cancel("bore") end
end)

-- Noe har havnet foran boren etter at det var gravd (sand, eller en blokk noen satte): den graver det bort, men gir seg til slutt.
tnx.on("subgrid_path_blocked", function(e)
  local t, b = live[e.id], bores[e.id]
  if not t then return end
  t.hits = t.hits + 1
  local c = e.at and tnx.world.get_block(e.at.x, e.at.y, e.at.z)
  local why = t.hits > 20 and "blocked" or not c and "blocked" or dig(e.id, b, { { x = e.at.x, y = e.at.y, z = e.at.z, block = c } })
  if why and why ~= "full" then D.stop(e.id, why) end
end)

-- En annen addon holder på blokka, for eksempel en tank som ikke er tom.
tnx.on("dig_failed", function(e)
  if e.tag == TAG and e.reason == "cancelled" then D.stop(e.into.frame, "kept") end
end)

tnx.on("world_started", function()
  for _, k in ipairs(tnx.data.keys()) do
    local id = tonumber(k:match("^bore:(%d+)$"))
    if id and tnx.subgrids.get(id) then
      bores[id] = tnx.data.get(k)
      if bores[id].on then run(id) end
    elseif id then
      tnx.data.remove(k)
    end
  end
  for id in pairs(C.all()) do
    if D.is(id) then disc(id) end
  end
end)
tnx.on("world_stopping", function()
  for id in pairs(live) do save(id) end
end)

local gone = C.gone
function C.gone(id)
  gone(id)
  if bores[id] then tnx.data.remove("bore:" .. id) end
  bores[id] = nil
  tnx.fx.remove("bore" .. id)
end

return D
