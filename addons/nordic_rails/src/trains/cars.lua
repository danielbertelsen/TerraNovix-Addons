-- Vognene: ett subgrid for vogna og ett for hver boggi. Boggiene er koblet til vogna på samme bane, så de dreier for seg selv.
local rails = require("trains/track")
local W = require("trains/plow")
local B = require("trains/blocks")
local Route = require("trains/route")
local tracks = require("tracks")
local M = "nordic_rails:"
local CAR, BOGIE = M .. "car", M .. "bogie"
local GAP = 1 -- blokker mellom to koblede vogner
local C = { GAP = GAP, links = tracks.links, working = {} } -- links: front, rear, b1, b2. working: borene i arbeid (bore.lua)

local setups = {}  -- vogn-id -> { length, bogies, waiting, x, y, z, yaw }
local part_of = {} -- subgrid-id -> vogn-id mens vogna settes ut

local function say(player, key, args) tnx.players.message(player, "nordic_rails." .. key, args) end
C.say = say

-- Alle vognene: { [id] = info fra subgrids.get }.
function C.all()
  local out = {}
  for _, g in ipairs(tnx.subgrids.list()) do
    if g.tag == CAR and not setups[g.id] then out[g.id] = g end
  end
  return out
end

-- Vogna et klikk om bord gjelder, eller nil når klikket er et annet sted.
function C.clicked(e)
  local g = tnx.subgrids.get(e.frame or 0)
  return g and g.tag == CAR and not setups[e.frame] and g or nil
end

-- Vogna som er nærmest punktet, målt fra kanten av kassen, høyst `range` blokker unna.
function C.near(x, y, z, range)
  local best, bd
  for id, g in pairs(C.all()) do
    local p = tnx.subgrids.to_local(id, x, y, z)
    local dx = math.max(-p.x, p.x - g.size.x, 0)
    local dy = math.max(-p.y, p.y - g.size.y, 0)
    local dz = math.max(-p.z, p.z - g.size.z, 0)
    local d = math.sqrt(dx * dx + dy * dy + dz * dz)
    if d <= range and (not bd or d < bd) then best, bd = id, d end
  end
  return best
end

-- Hele toget sett fra én vogn: vognene, antall drivboggier og hvor langt toget rekker foran og bak midten av vogna.
function C.train(id)
  local g = tnx.subgrids.get(id)
  if not g then return nil end
  local t = { cars = { id }, has = { [id] = true }, drives = 0, points = {}, front = g.size.x / 2, rear = g.size.x / 2, last = { front = { id = id, name = "front" }, rear = { id = id, name = "rear" } } }
  for _, way in ipairs({ "front", "rear" }) do
    local at = C.links(id)[way]
    while at and at.other and not t.has[at.other] do
      local n = at.other
      local out = at.other_coupler == "front" and "rear" or "front" -- vogna kan stå snudd
      t.cars[#t.cars + 1], t.has[n] = n, true
      t[way] = t[way] + GAP + tnx.subgrids.get(n).size.x
      t.last[way] = { id = n, name = out }
      at = C.links(n)[out]
    end
  end
  for _, c in ipairs(t.cars) do
    for _, p in ipairs(Route.points(c, tnx.subgrids.get(c))) do t.points[#t.points + 1] = p end
    for _, b in ipairs(C.bogies(c)) do
      if C.driven(b) then t.drives = t.drives + 1 end
    end
  end
  return t
end

function C.bogies(id)
  local l, out = C.links(id), {}
  for _, n in ipairs({ "b1", "b2" }) do
    if l[n] and l[n].other then out[#out + 1] = l[n].other end
  end
  return out
end

function C.driven(bogie) return tnx.world.get_block({ x = 1, y = 0, z = 1, frame = bogie }) == B.DRIVEN end

function C.speed(id)
  local g = tnx.subgrids.get(id)
  return g and math.sqrt(g.velocity.x ^ 2 + g.velocity.z ^ 2) or 0
end

local function player_of(id)
  for _, p in ipairs(tnx.players.list()) do
    if p.id == id then return p end
  end
end
C.player = player_of

-- Nesa på en ny vogn peker dit spilleren ser.
local function nose_sign(e, curve)
  local p, a = player_of(e.player), tnx.curves.at(curve.id, curve.distance)
  return p and p.look and p.look.x * a.dx + p.look.z * a.dz < 0 and -1 or 1
end

-- Punkt 693: er noe i veien, sier spillet fra, og et nytt klikk på samme sted innen FORCE_WAIT sekunder graver det bort.
local FORCE_WAIT = 10
local pending, asked = {}, 0 -- per spiller: stedet det sist var for trangt

local function no_room(e, key, hits)
  asked = asked + 1
  pending[e.player] = { key = key, n = asked }
  tnx.timers.after(FORCE_WAIT, "force_forget", { player = e.player, n = asked })
  say(e.player, "car.blocked_force", { count = #hits, x = hits[1].x, y = hits[1].y, z = hits[1].z })
end

-- Graver bort det som står i veien (tingene faller på bakken). Ingenting røres om én av blokkene ikke kan tas: en kiste med
-- innhold, et vernet område eller en blokk som ikke kan graves.
local function clear_way(e, hits)
  local how = { into = "drop", as = "player:" .. e.player }
  for _, h in ipairs(hits) do
    local box = tnx.containers.list(h.x, h.y, h.z)
    if box.ok and next(box.items or {}) then return false, "car.force_container", h end
    if not tnx.world.can_dig(h.x, h.y, h.z, how).ok then return false, "car.force_protected", h end
  end
  for _, h in ipairs(hits) do tnx.world.dig(h.x, h.y, h.z, how) end
  return true
end

local function place_car(e, length)
  local px, py, pz = e.x + 0.5, e.y + 1, e.z + 0.5
  local curve = rails.near(px, py, pz, 2.5)[1]
  if not curve then return say(e.player, "car.no_track") end
  local len = tnx.curves.get(curve.id).length
  if len < length then return say(e.player, "car.short_track") end
  local s = math.max(length / 2, math.min(len - length / 2, curve.distance))
  local a = tnx.curves.at(curve.id, s)
  for _, g in pairs(C.all()) do
    if (g.x - a.x) ^ 2 + (g.z - a.z) ^ 2 < ((g.size.x + length) / 2 + 0.5) ^ 2 and math.abs(g.y - a.y) < 6 then
      return say(e.player, "car.occupied")
    end
  end
  local sign = nose_sign(e, curve)
  local dx, dz = a.dx * sign, a.dz * sign
  W.plow(function(d) return tnx.curves.at(curve.id, d) end, math.max(0, s - length / 2), math.min(len, s + length / 2), 0, 0)
  local hits = rails.blocking(curve.id, s - length / 2, s + length / 2, 2)
  if #hits > 0 then
    local key, was = curve.id .. ":" .. math.floor(s) .. ":" .. length, pending[e.player]
    if not (was and was.key == key) then return no_room(e, key, hits) end
    pending[e.player] = nil
    local ok, why, at = clear_way(e, hits)
    if not ok then return say(e.player, why, at) end
    -- Blokkene forsvinner i neste tikk: vogna settes ut rett etter.
    return tnx.timers.after(0.2, "force_place", { player = e.player, item = e.item, x = e.x, y = e.y, z = e.z, length = length })
  end
  -- `spawn` dreier blokkene i malen, ikke kjøretøyet, og nesa må være lokal +x. Derfor lages vogna alltid med nesa mot +x og
  -- flyttes rett på skinnene i neste steg (finish). Der den lages, trenger den ikke ha plass (`overlap`): i en tunnel eller en
  -- bratt skråning har den det bare langs sporet, og det er alt sjekket over.
  local x, y, z = math.floor(a.x), math.floor(a.y + rails.RIDE), math.floor(a.z)
  local r = tnx.subgrids.spawn(e.item, x, y, z, 0, CAR, true)
  if not r.ok then return say(e.player, "car.blocked") end
  local axle = B.AXLE[length]
  local set = { length = length, waiting = 3, bogies = {}, x = a.x, y = a.y + rails.RIDE, z = a.z, yaw = math.deg(math.atan(-dz, dx)) }
  setups[r.id], part_of[r.id] = set, r.id
  for i, d in ipairs({ axle, -axle }) do
    local b = tnx.subgrids.spawn(BOGIE, x + d, y, z, 0, BOGIE, true)
    if b.ok then set.bogies[i], part_of[b.id] = b.id, r.id else set.waiting = set.waiting - 1 end
  end
  tnx.inventory.take(e.player, e.item, 1)
end

-- Vogna og boggiene er på plass: sett dem på skinnene og heng dem sammen.
local function finish(id, set)
  local g = tnx.subgrids.get(id)
  local axle, mid = B.AXLE[set.length], g.size.z / 2
  tnx.subgrids.add_coupler(id, "front", { x = g.size.x, y = 1, z = mid, kind = "car" })
  tnx.subgrids.add_coupler(id, "rear", { x = 0, y = 1, z = mid, kind = "car" })
  -- Uten kollisjon til alt henger sammen (timeren under): vogna ligger først vannrett også i en bakke, og boggiene må forbi den.
  tnx.subgrids.set_collide(id, false)
  tnx.subgrids.teleport(id, { x = set.x, y = set.y, z = set.z, yaw = set.yaw, pitch = 0, roll = 0 })
  local half = set.length / 2
  local r = Route.build(id, tnx.subgrids.get(id), 1, { ahead = half, behind = half }, nil, 4)
  local function snap(what, d, ax)
    if r then tnx.subgrids.follow(what, r.path, { at = r.at + d, stop_at = r.at + d, speed = 1, axles = { front = ax, rear = -ax } }) end
  end
  snap(id, 0, axle)
  for i, b in pairs(set.bogies) do
    local d = i == 1 and axle or -axle
    tnx.subgrids.set_collide(b, false)
    tnx.subgrids.add_coupler(b, "top", { x = 1.5, y = 1, z = 1.5, kind = "bogie" })
    tnx.subgrids.add_coupler(id, "b" .. i, { x = half + d, y = 1, z = mid, kind = "bogie" })
    snap(b, d, 1)
  end
  tnx.timers.after(0.2, "hang", { id = id })
end

tnx.on("subgrid_assembled", function(e)
  local id = part_of[e.id]
  local set = id and setups[id]
  part_of[e.id] = nil
  if not set then return end
  set.waiting = set.waiting - 1
  if set.waiting == 0 and tnx.subgrids.get(id) then finish(id, set) end
end)

tnx.on("timer", function(e)
  if e.name ~= "hang" then return end
  local id = e.data.id
  local set = setups[id]
  setups[id] = nil
  for i, b in pairs(set and set.bogies or {}) do
    tnx.subgrids.couple(id, "b" .. i, b, "top", { joint = "chain", range = 4 })
    tnx.subgrids.set_collide(b, true)
  end
  tnx.subgrids.set_collide(id, true, rails.CLEARANCE)
end)

tnx.on("timer", function(e)
  if e.name ~= "force_place" then return end
  local d = e.data
  if tnx.inventory.count(d.player, d.item) > 0 then place_car(d, d.length) end
end)

tnx.on("timer", function(e)
  if e.name ~= "force_forget" then return end
  local was = pending[e.data.player]
  if was and was.n == e.data.n then pending[e.data.player] = nil end
end)

-- Vogner satt ut før punkt 692 får klaringen når verdenen åpnes.
tnx.on("world_started", function()
  for id in pairs(C.all()) do tnx.subgrids.set_collide(id, true, rails.CLEARANCE) end
end)

-- Drivboggi: bytter ut den nærmeste løpeboggien.
local function fit_drive(e)
  local p = player_of(e.player)
  local best, bd
  for id in pairs(C.all()) do
    for _, b in ipairs(C.bogies(id)) do
      local g = tnx.subgrids.get(b)
      local d = (g.x - e.x - 0.5) ^ 2 + (g.y - e.y - 1) ^ 2 + (g.z - e.z - 0.5) ^ 2
      if d < 16 and not C.driven(b) and (not bd or d < bd) then best, bd = b, d end
    end
  end
  if not (best and p) then return say(e.player, "bogie.none") end
  tnx.world.set_block({ x = 1, y = 0, z = 1, frame = best }, B.DRIVEN)
  tnx.inventory.take(e.player, e.item, 1)
end

function C.gone() end -- settes av effects.lua

-- Et subgrid har ingen egen «slett»: tomt for blokker og rett i lodd kan det settes tilbake i verden uten å etterlate noe.
-- Blokkene er borte først i neste steg, så resten gjøres av timeren «scrap»; settes det tilbake med en gang, blir vogna stående som blokker.
local function remove_grid(id)
  local g = tnx.subgrids.get(id)
  if not g then return end
  for x = 0, g.size.x - 1 do
    for y = 0, g.size.y - 1 do
      for z = 0, g.size.z - 1 do
        local at = { x = x, y = y, z = z, frame = id }
        if tnx.world.get_block(at) ~= "base:air" then tnx.world.set_block(at, "base:air") end
      end
    end
  end
  C.gone(id)
  setups[id] = {} -- ikke lenger en vogn
  tnx.timers.after(0.2, "scrap", { id = id })
end

tnx.on("timer", function(e)
  if e.name ~= "scrap" then return end
  local id = e.data.id
  local g = tnx.subgrids.get(id)
  setups[id] = nil
  if not g then return end
  tnx.subgrids.teleport(id, { x = g.x, y = g.y, z = g.z, yaw = 0, pitch = 0, roll = 0 })
  tnx.subgrids.disassemble(id)
end)

-- Skiftenøkkel på en vogn: ta den opp, når spilleren ikke har bygd noe på den.
local function pick_up(player, id)
  local g = tnx.subgrids.get(id)
  if C.speed(id) > 0.05 or C.working[id] then return say(player, "car.moving") end
  local links = C.links(id)
  if links.front.other or links.rear.other then return say(player, "car.coupled") end
  local s = tnx.world.scan({ x = 0, y = 0, z = 0, frame = id }, { x = g.size.x - 1, y = g.size.y - 1, z = g.size.z - 1, frame = id }, { positions = true, max = 4096 })
  local bore = s.counts[B.CONTROL]
  for _, p in ipairs(s.positions) do
    if not (B.FRAME_BLOCKS[p.block] or bore and B.BORE_BLOCKS[p.block]) then return say(player, "car.not_empty") end
    local at = { x = p.x, y = p.y, z = p.z, frame = id }
    if B.BORE_BLOCKS[p.block] == "holds" and next(tnx.containers.list(at).items or {}) then
      return say(player, "bore.not_empty")
    end
  end
  -- Steinen som er igjen i boren når lukene er fulle.
  for item, n in pairs(bore and (tnx.transport.contents({ x = 6, y = 3, z = 2, frame = id }) or {}).items or {}) do tnx.inventory.give(player, item, n) end
  local drives = 0
  for _, b in ipairs(C.bogies(id)) do
    if C.driven(b) then drives = drives + 1 end
    remove_grid(b)
  end
  remove_grid(id)
  tnx.paths.remove("nordic_rails:r" .. id)
  tnx.inventory.give(player, bore and B.BORE or M .. "frame_" .. g.size.x, 1)
  if drives > 0 then tnx.inventory.give(player, M .. "drive_bogie", drives) end
end

function C.track_gone() end -- drive.lua: ruter, signaler og strømsoner må regnes på nytt

local function lift_track(player, x, y, z)
  local c = rails.near(x, y, z, 2.5)[1]
  if not c then return end
  for _, g in pairs(C.all()) do
    local n = tnx.curves.nearest(c.id, g.x, g.y, g.z)
    if n and n.off < g.size.x / 2 + 1 then return say(player, "track.busy") end
  end
  if tracks.lift(player, c.id, M .. "track") then C.track_gone() end
end

local LENGTH_OF = {}
for _, n in ipairs(B.LENGTHS) do LENGTH_OF[M .. "frame_" .. n] = n end
LENGTH_OF[B.BORE] = 11

tnx.on("item_used", function(e)
  if not e.has_target then return end
  -- Skinnetanga tar opp: fra bakken kommer item_used bare ved snik + høyreklikk (`sneak_use` i track.lua), om bord ved hvert klikk.
  local lift = e.item == M .. "track_layer"
  local g = tnx.subgrids.get(e.frame or 0)
  if g then -- et klikk om bord har kjøretøyets egne celler: regn om til blokka under vogna i verdenen
    if g.tag ~= CAR and g.tag ~= BOGIE then return end
    if g.tag == BOGIE and lift and not C.links(e.frame).top.other then return remove_grid(e.frame) end -- en løs boggi
    local p = tnx.subgrids.to_world(e.frame, e.x + 0.5, e.y, e.z + 0.5)
    e.x, e.y, e.z = p.x - 0.5, p.y - 1, p.z - 0.5
  end
  if LENGTH_OF[e.item] then return place_car(e, LENGTH_OF[e.item]) end
  if e.item == M .. "drive_bogie" then return fit_drive(e) end
  if lift then
    local x, y, z = e.x + 0.5, e.y + 1, e.z + 0.5
    local car = C.near(x, y, z, 1.5)
    if car then return pick_up(e.player, car) end
    lift_track(e.player, x, y, z)
  end
end)

return C
