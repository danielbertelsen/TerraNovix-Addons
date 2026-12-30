-- Tau: fra en båt til en blokk på land (fortøyning) eller til en annen båt (slep). Kjernen holder slepet (`chain`); her tegnes tauet, den
-- som slepes dreies etter, og en fortøyd båt slutter å være en kropp når den har falt til ro, så den ikke koster noe.
local B = require("blocks")
local S = require("boats")
local D = require("drive")
local M = "nordic_boats:"
local REACH, SLACK, FENDER = 12, 5, 1 -- lengste tau, korteste slep, og klaringen mellom båtene i et slep
local FOLLOW = 0.6         -- hvor fort den som slepes, dreier etter tauet (per sekund)
local ropes, last = {}, 0  -- { n, a, pa, b, pb } eller { n, a, pa, shore }, lagret i verdenen
local started = {}         -- spiller -> { id, p }: første klikk
local drawn = {}           -- n -> endene slik tauet er tegnet
local calm = {}            -- fortøyd båt -> ganger den har ligget i ro, eller true når den er låst

tnx.register_curve_profile({ id = M .. "rope", keep_up = false, shapes = { { circle = { radius = 0.07, sides = 6 }, color = "#c8b088", roughness = 1 } } })

local function save() tnx.data.set("ropes", { last = last, list = ropes }) end
local function world_point(id, p) return tnx.subgrids.to_world(id, p.x, p.y, p.z) end
local function ends(r)
  return world_point(r.a, r.pa), r.b and world_point(r.b, r.pb) or { x = r.shore.x + 0.5, y = r.shore.y + 1.07, z = r.shore.z + 0.5 }
end
local function apart(p, q) return math.sqrt((p.x - q.x) ^ 2 + (p.y - q.y) ^ 2 + (p.z - q.z) ^ 2) end

local function draw(r, p, q)
  local old = drawn[r.n]
  if old and apart(p, old[1]) < 0.03 and apart(q, old[2]) < 0.03 then return end
  drawn[r.n] = { p, q }
  local sag = 0.1 + math.max(0, r.length - apart(p, q)) * 0.4
  p.frame, q.frame = r.frame, r.frame
  tnx.curves.create(M .. "rope" .. r.n, { profile = M .. "rope", from = p, to = q, sag = sag, attach = r.shore and { r.shore } or nil })
end

-- Tar bort tauet. `player` får det igjen.
local function untie(r, player)
  for i, other in ipairs(ropes) do
    if other == r then table.remove(ropes, i) break end
  end
  drawn[r.n] = nil
  tnx.curves.remove(M .. "rope" .. r.n)
  if r.b then tnx.subgrids.decouple(r.a, "r" .. r.n) end
  for _, id in ipairs({ r.a, r.b }) do
    if r.b then tnx.subgrids.remove_coupler(id, "r" .. r.n) end
    if S.get(id) and not S.moored(id) then calm[id] = nil S.weigh(id) end -- en låst båt blir en kropp igjen
  end
  local p = player and S.player(player)
  if p and p.mode ~= "creative" then tnx.inventory.give(player, M .. "rope", 1) end
  save()
end

-- Båtene som henger i denne med slep.
function S.towed(id)
  local out = {}
  for _, r in ipairs(ropes) do
    if r.b and (r.a == id or r.b == id) then out[#out + 1] = r.a == id and r.b or r.a end
  end
  return out
end

function S.roped(id)
  for _, r in ipairs(ropes) do
    if r.a == id or r.b == id then return true end
  end
  return false
end

local function tie(player, r)
  local p, q = ends(r)
  if apart(p, q) > REACH then return S.say(player, "rope.far", { max = REACH }) end
  last = last + 1
  r.n, r.length = last, math.max(r.b and SLACK or 0, apart(p, q))
  if r.b then
    for _, e in ipairs({ { r.a, r.pa }, { r.b, r.pb } }) do tnx.subgrids.add_coupler(e[1], "r" .. r.n, { x = e[2].x, y = e[2].y, z = e[2].z, kind = "rope" }) end
    local c = tnx.subgrids.couple(r.a, "r" .. r.n, r.b, "r" .. r.n, { joint = "chain", range = REACH + 1, length = r.length })
    if not c.ok then
      for _, id in ipairs({ r.a, r.b }) do tnx.subgrids.remove_coupler(id, "r" .. r.n) end
      return S.say(player, "rope.ring")
    end
  end
  ropes[#ropes + 1] = r
  draw(r, p, q)
  save()
  if r.shore then S.weigh(r.a) end -- strømmen slipper taket
  if S.player(player).mode ~= "creative" then tnx.inventory.take(player, M .. "rope", 1) end
  S.say(player, r.b and "rope.tow" or "rope.moored")
end

-- Første klikk på en båt starter. Så: land = fortøy, en annen båt = slep, samme båt = løs alt.
function S.rope(e, g)
  local first = started[e.player]
  if first and not S.get(first.id) then first = nil end
  started[e.player] = nil
  if not g then
    if not first then return S.say(e.player, "rope.first") end
    if (e.frame or 0) ~= (tnx.subgrids.get(first.id).frame or 0) then return S.say(e.player, "rope.first") end
    if D.driven[first.id] then return S.say(e.player, "rope.driven") end
    return tie(e.player, { a = first.id, pa = first.p, shore = { x = e.x, y = e.y, z = e.z, frame = e.frame }, frame = e.frame or 0 })
  end
  local _, kind = S.get(g.id)
  local p = { x = e.x + 0.5, y = (kind.own and e.y + 1 or kind.rim) + 0.07, z = e.z + 0.5 }
  if not first then
    started[e.player] = { id = g.id, p = p }
    return S.say(e.player, "rope.start")
  end
  if first.id ~= g.id then return tie(e.player, { a = first.id, pa = first.p, b = g.id, pb = p, frame = g.frame or 0 }) end
  local n = 0
  for i = #ropes, 1, -1 do
    local r = ropes[i]
    if r and (r.a == g.id or r.b == g.id) then untie(r, e.player) n = n + 1 end
  end
  S.say(e.player, n > 0 and "rope.loose" or "rope.none")
end

-- Fra boats.lua to ganger i sekundet for hver båt (med `g`). En fortøyd båt holdes i ro, men får synke og stige til den ligger stille.
function S.moored(id, g)
  local shore, tow = S.docked[id] or false, false -- eller ved kai med styrecomputeren
  for _, r in ipairs(ropes) do
    shore = shore or r.shore and r.a == id
    if r.b and (r.a == id or r.b == id) then
      tow, shore = true, shore or S.docked[r.a] or S.docked[r.b] or false -- slepet ligger stille sammen med båten
    end
  end
  if not (shore and g) then return shore end
  if not g.body then return true end
  local v = g.velocity
  tnx.subgrids.set_velocity(id, { x = 0, y = v.y, z = 0, yaw = 0, pitch = v.pitch, roll = v.roll })
  local still = math.abs(v.y) < 0.02 and math.abs(v.pitch) + math.abs(v.roll) < 0.5
  calm[id] = still and (calm[id] or 0) + 1 or 0
  if calm[id] >= 6 and not tow then
    calm[id] = 0
    tnx.subgrids.body(id, false)
  end
  return true
end

-- Den som slepes, legger seg etter tauet: enden tauet sitter i, peker mot den andre båten.
local function follow(g, kind, hitch, p, q)
  local id = g.id
  if not g.body or D.driven[id] or S.moored(id) then return end
  local want = math.deg(math.atan(-(q.z - p.z), q.x - p.x))
  local bow = math.rad(kind.heading or 0)
  if (hitch.x - g.pivot.x) * math.cos(bow) < (hitch.z - g.pivot.z) * math.sin(bow) then want = want + 180 end
  local off = (want - math.deg(S.bow(g)) + 180) % 360 - 180
  local v = g.velocity
  local speed = math.sqrt(v.x ^ 2 + v.z ^ 2)
  local rate = math.max(-25, math.min(25, off * FOLLOW)) * math.min(1, speed)
  tnx.subgrids.set_velocity(id, { x = v.x, y = v.y, z = v.z, yaw = v.yaw + (rate - v.yaw) * 0.25, pitch = v.pitch, roll = v.roll })
end

-- Koblede båter kolliderer ikke med hverandre i kjernen, så den som slepes, holdes unna her: hver båt er tre sirkler etter hverandre,
-- og de to som er nærmest, avgjør.
local function circles(g)
  local out, reach, yaw = {}, math.abs(g.size.x - g.size.z) / 2, math.rad(g.yaw + (g.size.z > g.size.x and 90 or 0))
  for i = -1, 1 do out[i + 2] = { x = g.x + math.cos(yaw) * reach * i, z = g.z - math.sin(yaw) * reach * i } end
  return out
end
local function fend(g, o)
  local id = g.id
  if not g.body or S.moored(id) then return end
  local mine, theirs, best, ux, uz = circles(g), circles(o), math.huge, 0, 0
  for _, p in ipairs(mine) do
    for _, q in ipairs(theirs) do
      local d = math.max(0.1, math.sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2))
      if d < best then best, ux, uz = d, (p.x - q.x) / d, (p.z - q.z) / d end
    end
  end
  local inside = (math.min(g.size.x, g.size.z) + math.min(o.size.x, o.size.z)) / 2 + FENDER - best
  local v = g.velocity
  local add = math.min(1, inside) - ((v.x - o.velocity.x) * ux + (v.z - o.velocity.z) * uz)
  if inside > 0 and add > 0 then tnx.subgrids.set_velocity(id, { x = v.x + ux * add, y = v.y, z = v.z + uz * add, yaw = v.yaw, pitch = v.pitch, roll = v.roll }) end
end

tnx.on("tick", function()
  for i = #ropes, 1, -1 do
    local r = ropes[i]
    local a, kind_a = S.get(r.a)
    local b, kind_b
    if r.b then b, kind_b = S.get(r.b) end
    if not a or r.b and not b then
      untie(r)
    else
      local p, q = ends(r)
      if r.b then
        if S.load(r.a).under or S.load(r.b).under then
          untie(r)
        else
          local gap, lead = apart(p, q), D.driven[r.a] or not D.driven[r.b]
          if gap > r.length - 0.3 then
            if lead then follow(b, kind_b, r.pb, q, p) else follow(a, kind_a, r.pa, p, q) end
          elseif lead then
            fend(b, a)
          else
            fend(a, b)
          end
          draw(r, p, q)
        end
      elseif not drawn[r.n] or a.body then
        draw(r, p, q)
      end
    end
  end
end)

tnx.on("curve_broken", function(e)
  for _, r in ipairs(ropes) do
    if e.id == M .. "rope" .. r.n then return untie(r) end
  end
end)

tnx.on("world_started", function()
  local d = tnx.data.get("ropes")
  if d then ropes, last = d.list, d.last end
end)
