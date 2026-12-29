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
local driven = {}    -- spiller -> { id, dir (W/S nå), travel (dir ruta er laget for), speed, route, pos }

local rails = function() return require("rails") end
local Route = require("route")

local function sit(player, id)
  tnx.seats.sit("player:" .. player, { x = 0, y = 0, z = 0, frame = id }, { offset = { 0.5, 0.2, 0.5 }, tag = "minecart" })
  driven[player] = { id = id, dir = 0 }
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
      pending[r.id] = e.player
      tnx.inventory.take(e.player, M .. "minecart", 1)
      return
    end
  end
end)

tnx.on("subgrid_assembled", function(e)
  local player = pending[e.id]
  if not player then return end
  pending[e.id] = nil
  if e.ok then sit(player, e.id) end
end)

-- Første gang (ingen rute ennå): skinna vogna står på. W er den veien nesa peker.
local function locate(g, dir)
  local id = rails().nearest_rail(g.x, g.y, g.z, 3)
  if not id then return nil end
  local n = tnx.curves.nearest(id, g.x, g.y, g.z)
  local a = tnx.curves.at(id, n.distance)
  local yaw = math.rad(g.yaw)
  local nose = a.dx * math.cos(yaw) - a.dz * math.sin(yaw)
  return { id = id, s = n.distance, sign = (nose < -0.01 and -1 or 1) * dir }
end

-- Hvor på skinnene vogna er nå (eller der den sist stanset), eller nil.
local function position(d, g)
  local f, r = g.follow, d.route
  if f and r and f.path == r.path then return Route.where(r, f.at) end
  return d.pos
end

-- Lager ruta videre fra der vogna er og kjører på den. Kjernen beholder farten når banen har samme id.
local function go(d)
  local g = tnx.subgrids.get(d.id)
  if not g then return end
  local cur = position(d, g)
  if not (cur and tnx.curves.get(cur.id)) then
    cur = locate(g, d.dir)
    d.travel = d.dir
  end
  if not cur then tnx.subgrids.stop(d.id) return end
  if d.travel ~= d.dir then cur.sign, d.travel = -cur.sign, d.dir end
  d.pos = cur
  d.route = Route.build(M .. "r" .. d.id, cur)
  if not d.route then tnx.subgrids.stop(d.id) return end
  tnx.subgrids.follow(d.id, d.route.path, { at = d.route.at, speed = d.speed, accel = 3, decel = 5, keep_facing = true,
    axles = { front = 0.35, rear = -0.35 } })
end

local function halt(d)
  local g = tnx.subgrids.get(d.id)
  if g then d.pos = position(d, g) end
  tnx.subgrids.stop(d.id)
end

tnx.on("seat_input", function(e)
  local d = driven[e.player]
  if not d then return end
  local dir = (e.forward or 0) > 0 and 1 or ((e.forward or 0) < 0 and -1 or 0)
  if dir == d.dir then return end
  d.dir = dir
  if dir == 0 then halt(d) return end
  d.speed = e.sprint and FAST or SPEED
  go(d)
end)

local function cart(id)
  for _, d in pairs(driven) do
    if d.id == id then return d end
  end
end

tnx.on("subgrid_path_node", function(e)
  local d = cart(e.id)
  if d and d.dir ~= 0 and d.route and e.path == d.route.path and e.node == d.route.more then go(d) end
end)

-- Sporet tok slutt, eller noe står i veien.
local function stopped(e)
  local d = cart(e.id)
  if d and d.route and e.path == d.route.path then d.pos = Route.where(d.route, e.distance) end
end
tnx.on("subgrid_path_end", stopped)
tnx.on("subgrid_path_blocked", stopped)

-- Skinner eller veksler er endret: vognene som kjører får ny rute med en gang.
local function changed()
  for _, d in pairs(driven) do
    local g = d.dir ~= 0 and tnx.subgrids.get(d.id)
    if g and g.follow then go(d) end
  end
end
tnx.on("curve_placed", changed)
rails().changed = changed

-- Sporvekselnøkkel: høyreklikk nær en skinne som deler seg bytter hvilken gren vogna tar (rett fram eller avgrening).
tnx.on("item_used", function(e)
  if e.item ~= M .. "switch_key" or not e.has_target then return end
  local id = rails().nearest_rail(e.x + 0.5, e.y + 1, e.z + 0.5, 3)
  local cur = id and tnx.curves.get(id)
  if not (cur and cur.points) then return end
  local first, last = cur.points[1], cur.points[#cur.points]
  local bp, bd
  for _, p in ipairs({ first, last }) do
    local d = (p.x - e.x - 0.5) ^ 2 + (p.z - e.z - 0.5) ^ 2
    if #(tnx.curves.at_point(p.x, p.y, p.z) or {}) > 2 and (not bd or d < bd) then bp, bd = p, d end
  end
  if not bp then return end
  local key = Route.junction_key(bp.x, bp.y, bp.z)
  local to_branch = tnx.data.get(key) ~= "branch"
  tnx.data.set(key, to_branch and "branch" or "straight")
  tnx.players.message(e.player, to_branch and "nordic_minecarts.switch.branch" or "nordic_minecarts.switch.straight")
  changed()
end)

tnx.on("seat_left", function(e)
  local d = driven[e.rider]
  if not d then return end
  tnx.subgrids.stop(d.id)
  if d.route then tnx.paths.remove(d.route.path) end
  driven[e.rider] = nil
end)
