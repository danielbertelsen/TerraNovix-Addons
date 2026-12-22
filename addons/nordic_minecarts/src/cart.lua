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

-- Skjøter: hver skinne er sin egen bane. Når vogna når enden, hopper den over på en annen skinne som starter eller slutter
-- like ved (innen 2 blokker) og fortsetter videre bort fra skjøten. Skjer bare i enden av en bane, ikke hvert bilde.
local JOIN = 2.0
local function dist(a, b)
  local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
  return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function next_rail(from_id, pos)
  local best, bd, rev
  for _, id in ipairs(tnx.curves.list()) do
    local c = id ~= from_id and tnx.curves.get(id)
    if c and c.profile == M .. "rail" and c.points and #c.points >= 2 then
      local ds, de = dist(pos, c.points[1]), dist(pos, c.points[#c.points])
      local d, r = ds, false
      if de < ds then d, r = de, true end
      if d <= JOIN and (not bd or d < bd) then best, bd, rev = id, d, r end
    end
  end
  return best, rev
end

tnx.on("subgrid_path_end", function(e)
  if e.ok == false then return end
  for _, d in pairs(driven) do
    if d.id == e.id and d.dir ~= 0 then
      local g = tnx.subgrids.get(d.id)
      if not g then return end
      local id, rev = next_rail(d.path, g)
      if id then
        d.path = id
        tnx.subgrids.follow(d.id, id, { speed = d.speed or SPEED, accel = 3, decel = 5, reverse = rev,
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
