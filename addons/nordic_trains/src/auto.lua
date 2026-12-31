-- Kjørecomputeren: toget kjører mellom stasjonene i lista uten fører. Den finner veien, stiller sporvekslene og gir pådrag;
-- fart, bremser, signaler og brensel er de samme som når en spiller kjører (drive.lua).
local rails = require("rails")
local Route = require("route")
local B = require("blocks")
local C = require("cars")
local S = require("signals")
local T = require("stations")
local A = {}
local TICK = 0.5
local ARRIVED = 0.6    -- så nær skiltet er toget framme
local MAX_STOPS = 32
local AHEAD = 40       -- blokker foran toget som holdes lastet
local plans = {}       -- vogn med computer -> { stops = { nøkkel }, wait, on, free, at }: lagres
local open = {}        -- spiller -> vogna computeren i vinduet står på

function A.start() end     -- drive.lua: setter toget i drift
function A.stop() end      -- drive.lua: bremser og slipper toget
function A.busy() end      -- drive.lua: har toget alt en fører?
function A.whistle() end   -- drive.lua
function A.switched() end  -- drive.lua: rutene må legges på nytt

local function save(id) tnx.data.set("auto:" .. id, plans[id]) end

-- Stiller vekselen mellom to spor på ruta. False når noen står i den eller har holdt den av.
local function set_switch(step, id)
  if not step.want then return true end
  local name = rails.switch_name(step.p.x, step.p.y, step.p.z)
  if (tnx.data.get(name) or "straight") == step.want then return true end
  if C.near(step.p.x, step.p.y, step.p.z, Route.SWITCH_ROOM) or S.held(step.p, id) then return false end
  tnx.data.set(name, step.want)
  S.changed()
  A.switched()
  return true
end

-- Signalet `track` på ruta til toget: still vekslene på strekningen det vokter, før den holdes av.
function A.ready(id, way, track)
  for i = way.i, #way do
    if way[i].id == track.id and way[i].sign == track.sign then
      local from = track.s
      for j = i, #way - 1 do
        if S.between(way[j].id, way[j].sign, from) then return true end
        if not set_switch(way[j + 1], id) then return false end
        from = nil
      end
      return true
    end
  end
  return true
end

-- Hvor langt det er fra midten av vogna til stasjonen langs ruta, eller nil når toget ikke er på den. Flytter way.i.
local function left_on(way, loc, dir)
  for i = way.i, #way do
    if way[i].id == loc.id and way[i].sign == loc.sign * dir then
      way.i = i
      local d, s = 0, loc.s
      for j = i, #way - 1 do
        local stop = way[j].sign > 0 and tnx.curves.get(way[j].id).length or 0
        d, s = d + math.abs(stop - s), way[j + 1].s
      end
      return d + (way.goal - s) * way[#way].sign
    end
  end
end

local function find(id, loc, train, only)
  local plan = plans[id]
  local goal = T.track(plan.stops[plan.at])
  local best
  for _, dir in ipairs(goal and { 1, -1 } or {}) do
    local ahead, behind = train.front, train.rear
    if dir < 0 then ahead, behind = behind, ahead end
    local way = (not only or only == dir) and Route.plan(loc.id, loc.s, loc.sign * dir, goal.id, goal.distance, ahead - ARRIVED,
      { ahead = ahead, behind = behind, points = train.points })
    if way and (not best or way.length < best.length) then best, way.dir, way.i = way, dir, 1 end
  end
  return best
end

local function hold(id, t, g, train, way)
  if t.held and t.ticks < t.held then return end
  t.held = t.ticks + 4
  local x1, x2, z1, z2, y = g.x, g.x, g.z, g.z, g.y
  local function add(p) x1, x2, z1, z2 = math.min(x1, p.x), math.max(x2, p.x), math.min(z1, p.z), math.max(z2, p.z) end
  for _, p in ipairs(train.points) do add(p) end
  if way and t.route then
    local at = tnx.paths.nearest(t.route.path, g.x, g.y, g.z)
    if at then add(tnx.paths.at(t.route.path, math.max(0, math.min(t.route.length, at.distance + way.dir * (AHEAD + train.front))))) end
  end
  tnx.chunks.hold("train" .. id, math.floor(x1) - 4, math.floor(y) - 4, math.floor(z1) - 4, math.floor(x2) + 4, math.floor(y) + 8, math.floor(z2) + 4)
end

-- Kalles hvert halve sekund. Gir pådraget; setter t.goal (så langt det er igjen) og grunnen når det står (plan.note).
function A.steer(id, t, train, g, v)
  local plan, way = plans[id], t.trip
  t.goal, plan.note = nil, nil
  hold(id, t, g, train, way)
  if #plan.stops == 0 then plan.note = "no_stops" return 0 end
  if t.wait then
    t.wait = t.wait - TICK
    plan.note = "station"
    if t.wait > 0 then return 0 end
    A.whistle(id, t) -- avgang
    t.wait, t.trip, way = nil, nil, nil
    plan.at = plan.at % #plan.stops + 1
    save(id)
  end
  local loc = Route.locate(id, g)
  if not loc then plan.note = "no_track" return 0 end
  local moving = v > 0.05 and t.dir or nil
  local left = way and left_on(way, loc, way.dir)
  if left and way.turn and v < 0.05 and left - (way.dir > 0 and train.front or train.rear) < ARRIVED then
    way, left, t.lost = nil, nil, 0 -- hele toget er forbi vekselen: finn veien videre, den andre veien
  end
  if not left then
    -- I en veksel kan midten av vogna se ut til å stå på nabosporet et øyeblikk.
    t.lost = (t.lost or 0) + 1
    if way and t.lost < 6 then return moving and t.notch or 0 end
    if t.lost % 6 ~= 0 and t.lost > 1 then return 0 end
    way = find(id, loc, train, moving)
    t.trip = way
    left = way and left_on(way, loc, way.dir)
    if not left then
      plan.note = "no_way"
      if t.lost > 60 then -- stasjonen er borte eller kan ikke nås: prøv den neste
        t.lost, plan.at = 0, plan.at % #plan.stops + 1
        save(id)
      end
      return 0
    end
  end
  t.lost = 0
  local ahead = way.dir > 0 and train.front or train.rear
  left = left - ahead
  if v < 0.05 and left < ARRIVED then
    t.wait, plan.note = plan.wait, "station"
    return 0
  end
  t.goal = math.max(0, left)
  -- Vekslene før det første signalet. Resten stilles når signalet foran dem passeres (A.ready).
  local need = v * v / (2 * t.load.brake) + 2 * v + 12
  local d, s = -ahead, loc.s
  for j = way.i, #way - 1 do
    local stop = way[j].sign > 0 and tnx.curves.get(way[j].id).length or 0
    if S.between(way[j].id, way[j].sign, j == way.i and s + way[j].sign * ahead or nil) then break end
    d, s = d + math.abs(stop - s), way[j + 1].s
    if d > need then break end
    if d > 0 and not set_switch(way[j + 1], id) then
      t.goal, plan.note = math.max(0, math.min(t.goal, d - 6)), "switch"
      break
    end
  end
  return way.dir * 5
end

local function window(player, id)
  open[player] = id
  local plan = plans[id]
  local rows, options = {}, {}
  for i, k in ipairs(plan.stops) do
    rows[i] = { id = "r" .. i, text = T.all[k] and T.all[k].name or "nordic_trains.auto.gone", color = plan.on and i == plan.at and "#ffd060" or nil }
  end
  for i, k in ipairs(T.sorted()) do
    if i <= 200 then options[i] = { id = k, text = T.all[k].name } end -- 200: en liste tar ikke flere rader
  end
  local w = {
    { type = "label", text = plan.on and plan.note and "nordic_trains.hud." .. plan.note or "nordic_trains.auto." .. (plan.on and "on" or "off") },
    { type = "list", id = "stops", rows = rows, height = 180, press = true },
  }
  if #options > 0 then
    w[#w + 1] = { type = "label", text = "nordic_trains.auto.add" }
    w[#w + 1] = { type = "list", id = "add", rows = options, height = 160, search = true, press = true }
  else
    w[#w + 1] = { type = "label", text = "nordic_trains.auto.none" }
  end
  w[#w + 1] = { type = "slider", id = "wait", text = "nordic_trains.auto.wait", min = 5, max = 120, step = 5, value = plan.wait }
  w[#w + 1] = { type = "button", id = "go", text = "nordic_trains.auto." .. (plan.on and "stop" or "start"), enabled = plan.on or #plan.stops > 1 }
  w[#w + 1] = { type = "button", id = "close", text = "nordic_trains.auto.close", close = true, inline = true }
  tnx.ui.open(player, "auto", { title = "nordic_trains.auto.title", widgets = w })
end

local function off(id)
  if not plans[id] or not plans[id].on then return end
  plans[id].on = false
  save(id)
  tnx.chunks.release("train" .. id)
  A.stop(id)
end

tnx.on("block_used", function(e)
  if e.block ~= B.COMPUTER or not C.clicked(e) then return end
  plans[e.frame] = plans[e.frame] or { stops = {}, wait = 20, on = false, at = 1 }
  window(e.player, e.frame)
end)

tnx.on("ui_action", function(e)
  local id = e.window == "auto" and open[e.player]
  local plan = id and plans[id]
  if not plan or not tnx.subgrids.get(id) then return end
  plan.wait = math.max(5, math.min(120, tonumber(e.values.wait) or plan.wait))
  if e.button == "add" and T.all[e.row or ""] and #plan.stops < MAX_STOPS then
    plan.stops[#plan.stops + 1] = e.row
  elseif e.button == "stops" then
    local i = tonumber((e.row or ""):sub(2))
    if i and plan.stops[i] then table.remove(plan.stops, i) end
    plan.at = math.max(1, math.min(plan.at, #plan.stops))
  elseif e.button == "go" and plan.on then
    off(id)
  elseif e.button == "go" and #plan.stops > 1 then
    if A.busy(id) then return C.say(e.player, "seat.taken") end
    plan.on, plan.free = true, C.player(e.player).mode == "creative"
    A.start(id, plan)
  end
  save(id)
  if e.button ~= "close" then window(e.player, id) end
end)

-- Computeren er brutt, eller vogna er tatt opp.
tnx.on("block_changed", function(e)
  if e.old == B.COMPUTER and e.new ~= B.COMPUTER and plans[e.frame or 0] then
    off(e.frame)
    plans[e.frame] = nil
    tnx.data.remove("auto:" .. e.frame)
  end
end, { blocks = { "nordic_trains:*" } })

-- Etter at drive.lua har stoppet togene som rullet da verden ble lukket.
function A.resume()
  for _, k in ipairs(tnx.data.keys()) do
    local id = tonumber(k:match("^auto:(%d+)$"))
    if id and tnx.subgrids.get(id) then
      plans[id] = tnx.data.get(k)
      if plans[id].on then A.start(id, plans[id]) end
    elseif id then
      tnx.data.remove(k)
    end
  end
end

return A
