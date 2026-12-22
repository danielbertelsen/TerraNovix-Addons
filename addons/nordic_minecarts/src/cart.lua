-- Vogna er ett kjøretøy (subgrid) på én blokk som følger banen (`path = true`) til skinnene. Spilleren sitter i den og
-- styrer med W/S (Shift = fortere). Tastene leses bare når de endres (seat_input), ingenting kjører hvert bilde i Lua.
local M = "nordic_minecarts:"
local CART = M .. "cart"
local TAG = M .. "cart"

-- Kasse med hjul: gulv, fire vegger, fire hjul.
tnx.register_block({ id = CART, shape = "boxes", hardness = 1.5, sound = "metal", category = M .. "rails", color = "#6c7078",
  textures = { all = M .. "cart" },
  boxes = {
    { 0.08, 0.1, 0.1, 0.92, 0.2, 0.9 },
    { 0.06, 0.2, 0.08, 0.16, 0.65, 0.92 }, { 0.84, 0.2, 0.08, 0.94, 0.65, 0.92 },
    { 0.16, 0.2, 0.06, 0.84, 0.65, 0.14 }, { 0.16, 0.2, 0.86, 0.84, 0.65, 0.94 },
    { 0.1, 0, 0.02, 0.3, 0.2, 0.1 }, { 0.7, 0, 0.02, 0.9, 0.2, 0.1 },
    { 0.1, 0, 0.9, 0.3, 0.2, 0.98 }, { 0.7, 0, 0.9, 0.9, 0.2, 0.98 },
  } })
tnx.register_item({ id = M .. "minecart", stack = 8, category = M .. "rails", color = "#6c7078", texture = M .. "minecart" })
tnx.register_structure({ id = M .. "cart", palette = { c = CART }, layers = { { "c" } }, anchor = { 0, 0, 0 } })

local SPEED, FAST = 8, 14
local pending = {}   -- subgrid-id -> spiller som skal sette seg når kjøretøyet står
local driven = {}    -- spiller -> { id, path, dir }

local rails = function() return require("rails") end

local function sit(player, id)
  tnx.seats.sit("player:" .. player, { x = 0, y = 0, z = 0, frame = id }, { offset = { 0.5, 0.2, 0.5 }, tag = "minecart" })
  driven[player] = { id = id, path = nil, dir = 0 }
end

local function cart_near(x, y, z)
  for _, s in ipairs(tnx.subgrids.list()) do
    local id = type(s) == "table" and s.id or s
    local g = tnx.subgrids.get(id)
    if g and g.mod == "nordic_minecarts" and g.tag == TAG then
      local dx, dy, dz = g.x - x, g.y - y, g.z - z
      if dx * dx + dy * dy + dz * dz <= 6.25 then return id end
    end
  end
end

tnx.on("item_used", function(e)
  if e.item ~= M .. "minecart" or not e.has_target then return end
  local px, py, pz = e.x + 0.5, e.y + 1, e.z + 0.5
  local near = cart_near(px, py, pz)
  if near then sit(e.player, near) return end
  local curve = rails().nearest_rail(px, py, pz, 2.5)
  if not curve then return end
  local n = tnx.curves.nearest(curve, px, py, pz)
  for dy = 0, 1 do
    local r = tnx.subgrids.spawn("nordic_minecarts:cart", math.floor(n.x), math.floor(n.y) + dy, math.floor(n.z), 0, TAG)
    if r.ok then
      pending[r.id] = { player = e.player, path = curve }
      tnx.inventory.take(e.player, M .. "minecart", 1)
      return
    end
  end
end)

tnx.on("subgrid_assembled", function(e)
  local p = pending[e.id]
  if not p then return end
  pending[e.id] = nil
  if e.ok then sit(p.player, e.id); driven[p.player].path = p.path end
end)

local function drive(player, e)
  local d = driven[player]
  if not d then return end
  if not d.path then
    local g = tnx.subgrids.get(d.id)
    if g then d.path = rails().nearest_rail(g.x, g.y, g.z, 3) end
  end
  if not d.path then return end
  local dir = (e.forward or 0) > 0 and 1 or ((e.forward or 0) < 0 and -1 or 0)
  if dir == d.dir then return end
  d.dir = dir
  d.speed = e.sprint and FAST or SPEED
  if dir == 0 then tnx.subgrids.stop(d.id) return end
  tnx.subgrids.follow(d.id, d.path, { speed = e.sprint and FAST or SPEED, accel = 3, decel = 5, reverse = dir < 0,
    axles = { front = 0.35, rear = -0.35 } })
end
tnx.on("seat_input", function(e) drive(e.player, e) end)

-- Skjøter og sporveksler: hver skinne er sin egen bane. Når vogna når enden, spør vi core hvilke skinner som har en ende i
-- samme blokk (curves.at_point) og fortsetter på den som peker videre i kjøreretningen. Går flere grener videre
-- (sporveksel), bestemmer veksel-tilstanden i blokka: rett fram (standard) eller avgrening. Skjer bare i enden av en bane.
local function dist(a, b)
  local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
  return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function ends_of(c)
  return c.points[1], c.points[#c.points]
end

local function unit(x, y, z)
  local l = math.sqrt(x * x + y * y + z * z)
  if l < 1e-6 then return 0, 0, 0 end
  return x / l, y / l, z / l
end

local function junction_key(x, y, z) return string.format("sw:%d:%d:%d", math.floor(x), math.floor(y), math.floor(z)) end

-- Alle skinner som går videre fra punktet, sortert etter hvor rett fram de peker (størst først).
local function branches(x, y, z, from_id, tx, ty, tz)
  local list = {}
  for _, b in ipairs(tnx.curves.at_point(x, y, z) or {}) do
    if b.id ~= from_id and b.profile == M .. "rail" then
      local dx, dy, dz = unit(b.dx, b.dy, b.dz)
      local dot = dx * tx + dy * ty + dz * tz
      if dot > 0.2 then list[#list + 1] = { id = b.id, reverse = b["end"] == "to", dot = dot } end
    end
  end
  table.sort(list, function(p, q) return p.dot > q.dot end)
  return list
end

local function pick(list, key)
  if #list <= 1 then return list[1] end
  if tnx.data.get(key) == "branch" then return list[2] end
  return list[1]
end

-- Sporvekselnøkkel: høyreklikk nær en skinne som deler seg bytter hvilken gren vogna tar (rett fram eller avgrening).
tnx.on("item_used", function(e)
  if e.item ~= M .. "switch_key" or not e.has_target then return end
  local id = rails().nearest_rail(e.x + 0.5, e.y + 1, e.z + 0.5, 3)
  local cur = id and tnx.curves.get(id)
  if not (cur and cur.points) then return end
  local first, last = ends_of(cur)
  local bp, bd
  for _, p in ipairs({ first, last }) do
    local d = (p.x - e.x - 0.5) ^ 2 + (p.z - e.z - 0.5) ^ 2
    if #(tnx.curves.at_point(p.x, p.y, p.z) or {}) > 2 and (not bd or d < bd) then bp, bd = p, d end
  end
  if not bp then return end
  local key = junction_key(bp.x, bp.y, bp.z)
  local to_branch = tnx.data.get(key) ~= "branch"
  tnx.data.set(key, to_branch and "branch" or "straight")
  tnx.players.message(e.player, to_branch and "nordic_minecarts.switch.branch" or "nordic_minecarts.switch.straight")
end)

tnx.on("subgrid_path_end", function(e)
  if e.ok == false then return end
  for _, d in pairs(driven) do
    if d.id == e.id and d.dir ~= 0 and d.path then
      local g = tnx.subgrids.get(d.id)
      local cur = tnx.curves.get(d.path)
      if not (g and cur and cur.points and #cur.points >= 2) then return end
      local first, last = ends_of(cur)
      local p = dist(g, last) < dist(g, first) and last or first
      -- kjøreretningen ut av enden: motsatt av retningen inn i kurven fra den enden
      local tx, ty, tz
      for _, b in ipairs(tnx.curves.at_point(p.x, p.y, p.z) or {}) do
        if b.id == d.path then tx, ty, tz = unit(-b.dx, -b.dy, -b.dz) end
      end
      if not tx then return end
      local nxt = pick(branches(p.x, p.y, p.z, d.path, tx, ty, tz), junction_key(p.x, p.y, p.z))
      if nxt then
        d.path = nxt.id
        tnx.subgrids.follow(d.id, nxt.id, { speed = d.speed or SPEED, accel = 3, decel = 5, reverse = nxt.reverse,
          axles = { front = 0.35, rear = -0.35 } })
      end
      return
    end
  end
end)

tnx.on("seat_left", function(e)
  local d = driven[e.rider]
  if d then tnx.subgrids.stop(d.id) driven[e.rider] = nil end
end)
