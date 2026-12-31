-- Kjøringen: en tur (run) er en vogn, eller flere koblede, som er i fart. Den første vogna følger ruta, og kjernen drar de andre
-- etter på samme bane. Turen har fører (en tast holdes) eller ruller av seg selv etter en drivskinne. Lua kjører bare ved hendelser.
local P = require("carts/plates")
local Route = require("carts/route")
local rails = require("carts/rails")
local links = require("tracks").links
local M = "nordic_rails:"
local T = { TAG = M .. "cart" }
local SPEED, FAST = 8, 14
local ROLL = 64     -- så langt en drivskinne sender vogna
local ON_PLATE = 0.6 -- nærmere enn dette står vogna alt på bremsen, og kan kjøre fra den

local runs = {} -- første vogn -> { lead, nose, cars, path, route, speed, key, roll }
local last = {} -- første vogn -> { nose, curve } da den stanset, så den kan fortsette samme vei

function T.get(id)
  local g = id and tnx.subgrids.get(id)
  return g and g.tag == T.TAG and g or nil
end

-- Vogna nærmest punktet, høyst `range` blokker unna: id, avstand.
function T.near(x, y, z, range)
  local best, bd
  for _, g in ipairs(tnx.subgrids.list()) do
    if g.tag == T.TAG then
      local d = math.sqrt((g.x - x) ^ 2 + (g.y - y) ^ 2 + (g.z - z) ^ 2)
      if d <= range and (not bd or d < bd) then best, bd = g.id, d end
    end
  end
  return best, bd
end

-- Vognene fra `id` og ut til den siste på siden `side`, uten `id` selv, og siden av den siste som er fri.
local function walk(id, side)
  local out, c = {}, links(id)[side]
  while c and c.other and #out < 64 do
    out[#out + 1] = c.other
    side = c.other_coupler == "front" and "rear" or "front" -- vogna kan stå snudd
    c = links(c.other)[side]
  end
  return out, side
end

-- Toget når `id` kjører dit nesa peker (`dir` = 1) eller bakover (-1): { første vogn, ..., siste }, og om den første kjører med
-- nesa fram (1) eller bakover (-1).
local function order(id, dir)
  local front, side = walk(id, dir > 0 and "front" or "rear")
  local cars = {}
  for i = #front, 1, -1 do cars[#cars + 1] = front[i] end
  cars[#cars + 1] = id
  for _, c in ipairs((walk(id, dir > 0 and "rear" or "front"))) do cars[#cars + 1] = c end
  return cars, side == "front" and 1 or -1
end

function T.run_of(id)
  for _, r in pairs(runs) do
    for _, c in ipairs(r.cars) do
      if c == id then return r end
    end
  end
end

-- Skinna vogna står på, i kjøreretningen. Der flere møtes, den vogna ligger best langs (`prefer`: den den sist sto på).
local function locate(id, nose, prefer)
  local g = T.get(id)
  if not g then return nil end
  local a, m, b = tnx.subgrids.to_world(id, 0, 0, 0.5), tnx.subgrids.to_world(id, 0.5, 0, 0.5), tnx.subgrids.to_world(id, 1, 0, 0.5)
  local best, score
  for _, c in ipairs(rails.near(m.x, m.y, m.z, 1.5)) do
    local d = tnx.curves.at(c.id, c.distance)
    local dot = d.dx * (b.x - a.x) + d.dz * (b.z - a.z)
    local s = c.off * 3 + tnx.curves.nearest(c.id, a.x, a.y, a.z).off + tnx.curves.nearest(c.id, b.x, b.y, b.z).off - (c.id == prefer and 0.05 or 0)
    if not score or s < score then best, score = { id = c.id, s = c.distance, sign = (dot < 0 and -1 or 1) * nose }, s end
  end
  return best
end

-- Skinnelyden følger den første vogna så lenge turen varer. `pcall`: er effektkvoten full, ruller den bare stille.
local function quiet(lead) pcall(tnx.fx.remove, "c" .. lead) end

local function stop(r)
  quiet(r.lead)
  local g = T.get(r.lead)
  if g and g.follow then
    last[r.lead] = { nose = r.nose, curve = (Route.where(r.route, g.follow.at) or {}).id }
    tnx.subgrids.stop(r.lead)
  end
  runs[r.lead] = nil
end
T.stop = stop

-- Legger ruta videre fra der toget er, og kjører på den. Kjernen beholder farten når banen har samme id. `fresh`: skinnene er
-- endret, så plassen på dem må finnes på nytt. Gir false når toget ikke kommer noen vei.
local function go(r, fresh)
  local g = T.get(r.lead)
  if not g then runs[r.lead] = nil return false end
  local f, cur = g.follow
  if f and r.route and f.path == r.path then
    r.roll = math.max(0, r.roll - (f.at - r.route.at))
    cur = Route.where(r.route, f.at)
    if fresh or not cur then cur = locate(r.lead, r.nose, cur and cur.id) end
  else
    cur = locate(r.lead, r.nose, last[r.lead] and last[r.lead].curve)
  end
  local members, tail = nil, 1
  if #r.cars > 1 then
    members = {}
    local p = g
    for i = 2, #r.cars do
      local c = T.get(r.cars[i])
      if not c then break end
      tail = tail + 1.2 * math.sqrt((c.x - p.x) ^ 2 + (c.y - p.y) ^ 2 + (c.z - p.z) ^ 2)
      members[#members + 1], p = c, c
    end
  end
  local route = cur and Route.build(r.path, cur, tail, members)
  if not route then stop(r) return false end
  r.route = route
  if not r.heard then
    r.heard = true
    pcall(tnx.fx.set, "c" .. r.lead, { x = 0, y = 0, z = 0, frame = r.lead }, { sound = "nordic_rails:rolling", volume = 0.5, range = 48 })
  end
  -- Stans ved den første bremsen, eller der farten fra drivskinna tar slutt når ingen kjører.
  local halt = not r.key and r.roll or nil
  for _, p in ipairs(route.plates) do
    local d = p.d - route.at
    if p.kind == "brake" and d > ON_PLATE and (not halt or d < halt) then halt = d break end
  end
  if halt and halt < 0.05 or route.dead and route.ahead < ON_PLATE then stop(r) return false end
  tnx.subgrids.follow(r.lead, route.path, { at = route.at, stop_at = halt and route.at + halt or nil,
    speed = r.roll > 0 and FAST or r.speed, accel = r.roll > 0 and 8 or 3, decel = 5, keep_facing = true, axles = { front = 0.35, rear = -0.35 } })
  return true
end

local function start(cars, nose, key, speed, roll)
  local r = { lead = cars[1], nose = nose, cars = cars, path = M .. "r" .. cars[1], speed = speed, key = key, roll = roll }
  runs[r.lead] = r
  return go(r)
end

-- Føreren i vogna `id` trykker fram (1), bakover (-1) eller slipper (0).
function T.drive(id, dir, sprint)
  local r = T.run_of(id)
  if dir == 0 then
    if not r or not r.key then return end
    r.key = false
    if r.roll > 0 then go(r) end -- drivskinna sender den videre
    if r.roll <= 0 then stop(r) end
    return
  end
  local cars, nose = order(id, dir)
  local speed = sprint and FAST or SPEED
  if r and r.lead == cars[1] and r.nose == nose then
    r.key, r.speed = true, speed
    go(r)
    return
  end
  if r then
    local rolled = not r.key
    stop(r)
    if rolled then return end -- motsatt vei bremser en vogn som ruller; neste trykk snur
  end
  start(cars, nose, true, speed, 0)
end

-- Vogna på en skinne som ble sluppet, kjører videre samme vei. Er sporet slutt der, snur den.
function P.released(x, y, z)
  local id = T.near(x + 0.5, y + 0.2, z + 0.5, 1.3)
  if not id or T.run_of(id) then return end
  local dir = 1
  for d = -1, 1, 2 do
    local cars, nose = order(id, d)
    if last[cars[1]] and last[cars[1]].nose == nose and (cars[#cars] == cars[1] or not last[cars[#cars]]) then dir = d end
  end
  for _, d in ipairs({ dir, -dir }) do
    local cars, nose = order(id, d)
    if start(cars, nose, false, SPEED, ROLL) then return end
  end
end

tnx.on("subgrid_path_node", function(e)
  local r = runs[e.id]
  if not r or not r.route or e.path ~= r.path then return end
  local power
  for _, p in ipairs(r.route.plates) do power = power or p.node == e.node end
  if power then
    local f = T.get(e.id).follow
    r.roll = ROLL + (f and f.at - r.route.at or 0) -- go trekker fra det den alt har kjørt på denne ruta
  end
  if power or e.node == r.route.more then go(r) end
end)

-- Sporet tok slutt, en bremseskinne, farten tok slutt, eller noe står i veien.
local function stopped(e)
  local r = runs[e.id]
  if not r or not r.route or e.path ~= r.path then return end
  last[e.id] = { nose = r.nose, curve = (Route.where(r.route, e.distance) or {}).id }
  runs[e.id] = nil
  quiet(e.id)
end
for _, name in ipairs({ "subgrid_path_end", "subgrid_path_blocked", "subgrid_path_stop" }) do tnx.on(name, stopped) end

-- Skinner, veksler eller plater er endret: vognene som kjører, får ny rute med en gang.
function T.changed()
  local list = {}
  for _, r in pairs(runs) do list[#list + 1] = r end
  for _, r in ipairs(list) do go(r, true) end
end
tnx.on("curve_placed", function(e)
  if e.profile == M .. "rail" then T.changed() end
end)
P.changed, rails.changed = T.changed, T.changed

-- Koblet fra eller til, eller borte: turene som er i gang, gjelder ikke lenger.
function T.forget(id)
  local r = T.run_of(id)
  if r then stop(r) end
  last[id] = nil
end

-- En vogn som var i fart da verdenen ble lukket, følger banen sin ennå: den ruller videre som fra en drivskinne.
tnx.on("world_started", function()
  for _, s in ipairs(tnx.subgrids.list()) do
    local g = T.get(s.id)
    local f = g and g.follow
    local p = f and tnx.paths.at(f.path, f.at)
    if p then
      local yaw = math.rad(g.yaw)
      local cars, nose = order(s.id, p.dx * math.cos(yaw) - p.dz * math.sin(yaw) < 0 and -1 or 1)
      start(cars, nose, false, SPEED, ROLL)
    end
  end
end)

return T
