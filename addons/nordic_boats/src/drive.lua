-- Ro og styre. `subgrids.push` virker i én tick uansett bildefrekvens (`steady_push`), så kreftene gis på nytt hver tick.
local B = require("blocks")
local S = require("boats")
local E = require("effects")
local F = require("fuel")
local D = {}
local DT = 0.1
local NOTCHES, BACK = 4, -2
D.THRUST = 175000                      -- newton per motor på fullt pådrag
local BRAKE = 1.8                      -- blokker/s² når mellomrom slår full bakk
local ROW, ROW_BACK = 1.15, -0.7       -- blokker/s² med årene
local ROW_TURN, RUDDER_AT = 45, 4 -- grader/s; roret har full virkning fra 4 blokker/s
local HOLD = 0.25                      -- så fort dreiningen følger roret per steg
local KNOTS = 1.94
local driven = {}                      -- båt -> { player, tag, notch, way, engines, boxes, told }
D.driven = driven

function D.engines(id, t)
  local s = S.scan(tnx.subgrids.get(id), { blocks = { B.ENGINE, B.FUEL, B.COMPUTER, B.COMPUTER .. "_rw", B.COMPUTER .. "_rn", B.COMPUTER .. "_re" } })
  t.engines, t.boxes, t.computer = {}, {}, false
  for _, p in ipairs(s.positions or {}) do
    local list = p.block == B.ENGINE and t.engines or p.block == B.FUEL and t.boxes
    if list then list[#list + 1] = { x = p.x, y = p.y, z = p.z, frame = id } else t.computer = true end
  end
end

local function show(id, t, g, kind, v)
  local k = S.load(id)
  local knots = math.floor(math.abs(v) * KNOTS + 0.5)
  local free = math.max(0, (k and k.free or S.freeboard(id, kind)))
  local p = S.player(t.player)
  local minutes = t.motor and p and p.mode ~= "creative" and F.minutes(t.boxes, #t.engines) or nil
  local state = t.note or (free < kind.warn and "low") or (g.water > 0.05 and "water") or (minutes and "fuel") or "load"
  local args = { tons = string.format("%.1f", ((k and k.base or 0) + g.water * 1000) / 1000), free = string.format("%.1f", free), water = string.format("%.1f", g.water), minutes = minutes or 0 }
  local sum = table.concat({ knots, t.notch, state, args.tons, args.free, args.water, args.minutes }, "/")
  if sum == t.told then return end
  t.told = sum
  tnx.hud.set(t.player, "speed", { type = "bar", anchor = "bottom_right", order = 1, value = math.abs(v), max = t.motor and kind.top or 4,
    text = "nordic_boats.hud." .. (t.motor and "motor" or "row"), args = { notch = t.notch, top = NOTCHES, speed = knots } })
  tnx.hud.set(t.player, "state", { anchor = "bottom_right", text = "nordic_boats.hud." .. state, args = args, color = (state == "low" or state == "water") and "#ff8a5c" or nil })
end

function S.pilot() end -- auto.lua: styrecomputeren
function S.track() end -- harbors.lua: husker veien spilleren kjører

-- Akselerasjon i verdenens retninger, og farten båten skal dreie med. Dreiemomentet er etter kjernens treghet for en kasse.
function D.push(id, g, mass, ax, az, rate)
  local inertia = mass * (g.size.x ^ 2 + g.size.z ^ 2) / 12
  tnx.subgrids.push(id, { fx = ax * mass, fz = az * mass, yaw = math.rad((rate - g.velocity.yaw) * HOLD) / DT * inertia })
end

-- På land og under vann hjelper verken årer eller propell. En båt som ligger stille, spør kjernen bare hver femte tick.
local function afloat_now(id, t, g, kind)
  local v = g.velocity
  if not t.sub or t.ticks % 5 == 0 or v.x * v.x + v.z * v.z > 0.09 or math.abs(v.y) > 0.1 then t.sub = tnx.physics.submerged(id) or {} end
  return (t.sub.fraction or 0) > 0.02 and S.freeboard(id, kind, t.sub) > 0
end

local function step(id, t)
  if t.delay and t.delay > 0 then t.delay = t.delay - 1 return end -- autobåtene begynner ikke i samme tick
  local g, kind = S.get(id)
  if not g then driven[id] = nil return end
  local k = S.load(id)
  if t.auto then
    local afloat = afloat_now(id, t, g, kind)
    t.ticks = t.ticks + 1
    if t.ticks % 20 == 0 then D.engines(id, t) end
    S.pilot(id, t, g, kind, k, afloat)
    if t.ticks % 5 == 1 and D.driven[id] == t then E.show(id, t, S.speed(g), g, kind) end
    return
  end
  local keys = tnx.seats.input("player:" .. t.player) or {}
  local forward, side = keys.forward or 0, keys.strafe or 0
  local v = S.speed(g)
  local afloat = afloat_now(id, t, g, kind)
  local mass = k.base + g.water * 1000 * 3
  local push, want = 0, nil
  if t.motor then
    local way = forward > 0 and 1 or forward < 0 and -1 or 0
    if keys.jump then
      t.notch, t.brake, t.note = 0, true, nil
    elseif way ~= 0 and way ~= t.way then
      t.notch, t.brake, t.note = math.max(BACK, math.min(NOTCHES, t.notch + way)), false, nil
    end
    t.way = way
    if t.notch ~= 0 then
      local p = S.player(t.player)
      if #t.engines == 0 then t.note = "no_engine"
      elseif not (p and p.mode == "creative") and not F.burn(id, t.boxes, #t.engines * math.abs(t.notch) / NOTCHES * DT) then t.note = "no_fuel" end
      if t.note then t.notch = 0 end
    end
    push = #t.engines * D.THRUST * t.notch / NOTCHES / mass * math.max(0, 1 - (v / kind.top) ^ 4)
    if t.brake and #t.engines > 0 then push = -math.max(-BRAKE, math.min(BRAKE, v)) end
    want = -side * kind.turn * math.max(-1, math.min(1, v / RUDDER_AT))
  else
    t.notch = forward > 0 and 1 or forward < 0 and -1 or 0
    push = (forward > 0 and ROW or forward < 0 and ROW_BACK or 0) * math.min(1, k.base / mass)
    want = -side * ROW_TURN
    t.rowing = forward ~= 0 or side ~= 0
  end
  if not afloat then push = 0 end
  local rate = afloat and side ~= 0 and want or g.velocity.yaw -- uten ror dreier den som før
  if push ~= 0 or rate ~= g.velocity.yaw then
    local yaw = S.bow(g) -- vannrett også når båten krenger
    D.push(id, g, mass, math.cos(yaw) * push, -math.sin(yaw) * push, rate)
  end
  t.ticks = t.ticks + 1
  if t.ticks % 5 == 1 then
    if t.motor and t.ticks % 20 == 1 then D.engines(id, t) end
    if t.computer then S.track(id, t, g, t.ticks == 1) end
    show(id, t, g, kind, v)
    E.show(id, t, v, g, kind)
  end
end

tnx.on("tick", function()
  for id, t in pairs(driven) do step(id, t) end
end)

-- Klikk på et sete. Toftene i robåten: den midterste ror, akterenden er for en passasjer. I et eget skrog er alle tofter for passasjerer.
function S.sit(e, g, kind)
  local base = B.turned(e.block)
  local motor = base == B.HELM
  local seat = { x = e.x, y = e.y, z = e.z, frame = g.id }
  if base == B.THWART_SIDE then
    for _, dz in ipairs({ -1, 1 }) do
      if tnx.world.get_block({ x = e.x, y = e.y, z = e.z + dz, frame = g.id }) == B.THWART then seat.z = e.z + dz base = B.THWART end
    end
  end
  if not motor and base ~= B.THWART and base ~= B.STERN then return false end
  if tnx.seats.get("player:" .. e.player) then return true end
  local driver = motor or base == B.THWART and not kind.own
  local bow = math.rad(kind.heading or 0)
  if driver and driven[g.id] then S.say(e.player, "seat.taken") return true end
  if driver and S.moored(g.id) then S.say(e.player, "seat.moored") return true end
  local r = tnx.seats.sit("player:" .. e.player, seat, { offset = motor and { 0.5 - 0.2 * math.cos(bow), 0.02, 0.5 + 0.2 * math.sin(bow) } or { 0.5, 0.05, 0.5 }, tag = driver and "driver" or "passenger" })
  if not r.ok then S.say(e.player, "seat.taken") return true end
  if driver then
    local t = { player = e.player, motor = motor, notch = 0, ticks = 0, boxes = {}, engines = {}, seat = seat }
    if motor then D.engines(g.id, t) end
    driven[g.id] = t
  end
  return true
end

tnx.on("seat_left", function(e)
  for id, t in pairs(driven) do
    if e.rider == "player:" .. t.player then
      driven[id] = nil
      E.stop(id)
      if t.computer and S.get(id) then S.track(id, t, S.get(id), true) end
      tnx.hud.remove(t.player, "speed")
      tnx.hud.remove(t.player, "state")
      -- Den som reiser seg, havner oppå setet; sett hen ned på dørken i stedet.
      local g, kind = S.get(id)
      local p = g and S.player(t.player)
      if p and e.reason == "sneak" then S.board(t.player, g, kind) end
    end
  end
end)

return D
