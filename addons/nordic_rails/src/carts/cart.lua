-- Vognene: ett kjøretøy (subgrid) på én blokk. Her settes de ut, tas opp og kobles, og her sitter spilleren og styrer med W/S
-- (Shift = fortere). Selve kjøringen er i run.lua.
local M = "nordic_rails:"
local CART, CHEST = M .. "cart", M .. "cart_chest"
local rails = require("carts/rails")
local T = require("carts/run")
local links = require("tracks").links
local RIDE = 0.16  -- samme som `ride` i profilen
local APART = 1.02 -- fra midt til midt på to vogner som står inntil hverandre

-- Kasse med hjul: gulv, fire vegger, fire hjul.
local BOXES = {
  { 0.08, 0.1, 0.1, 0.92, 0.2, 0.9 },
  { 0.06, 0.2, 0.08, 0.16, 0.65, 0.92 }, { 0.84, 0.2, 0.08, 0.94, 0.65, 0.92 },
  { 0.16, 0.2, 0.06, 0.84, 0.65, 0.14 }, { 0.16, 0.2, 0.86, 0.84, 0.65, 0.94 },
  { 0.1, 0, 0.02, 0.3, 0.2, 0.1 }, { 0.7, 0, 0.02, 0.9, 0.2, 0.1 },
  { 0.1, 0, 0.9, 0.3, 0.2, 0.98 }, { 0.7, 0, 0.9, 0.9, 0.2, 0.98 },
}
local function cart(block, item, extra)
  local d = { id = block, shape = "boxes", boxes = BOXES, hardness = 1.5, sound = "metal", color = "#6c7078", inventory = "none",
    textures = { all = M .. "cart" }, drops = { { item = item } } }
  for k, v in pairs(extra or {}) do d[k] = v end
  tnx.register_block(d)
  tnx.register_item({ id = item, stack = 8, category = M .. "carts", color = "#6c7078", texture = item })
  tnx.register_structure({ id = block, palette = { c = block }, layers = { { "c" } }, anchor = { 0, 0, 0 } })
end
cart(CART, M .. "minecart")
local boxes, looks = {}, {}
for i, b in ipairs(BOXES) do boxes[i], looks[i] = b, {} end
boxes[#BOXES + 1] = { 0.18, 0.2, 0.16, 0.82, 0.86, 0.84 }
looks[#BOXES + 1] = { textures = { all = M .. "cart_chest" } }
cart(CHEST, M .. "chest_minecart", { storage = { slots = 27 }, boxes = boxes, box_looks = looks })
local ITEMS = { [M .. "minecart"] = CART, [M .. "chest_minecart"] = CHEST }
local ITEM_OF = { [CART] = M .. "minecart", [CHEST] = M .. "chest_minecart" }

-- Vognkrok: høyreklikk på en vogn kobler den til vogna inntil, eller fra.
tnx.register_item({ id = M .. "cart_hook", stack = 1, category = M .. "carts", color = "#8a8f96", texture = M .. "cart_hook" })

local pending = {} -- vogn som settes ut -> { player, x, y, z, yaw, pitch, sit }
local riders = {}  -- "player:<id>" -> { id, dir (W/S nå) }

local function say(player, key) tnx.players.message(player, "nordic_rails." .. key) end
local ORIGIN = function(id) return { x = 0, y = 0, z = 0, frame = id } end

local function sit(player, id)
  if #(tnx.seats.riders(ORIGIN(id)) or {}) > 0 then return say(player, "cart.taken") end
  tnx.seats.sit("player:" .. player, ORIGIN(id), { offset = { 0.5, 0.2, 0.5 }, tag = "minecart" })
  riders["player:" .. player] = { id = id, dir = 0 }
end

-- Der vogna får plass på skinna nær `s`: der, eller inntil vogna som står der alt.
local function free_spot(curve, s)
  local len = tnx.curves.get(curve).length
  local function free(d)
    if d < 0.35 or d > len - 0.35 then return false end
    local p = tnx.curves.at(curve, d)
    return not T.near(p.x, p.y + RIDE, p.z, 0.98)
  end
  s = math.max(0.35, math.min(len - 0.35, s))
  if free(s) then return s end
  local p = tnx.curves.at(curve, s)
  local other = tnx.subgrids.get(T.near(p.x, p.y + RIDE, p.z, 0.98))
  local mid = other and tnx.curves.nearest(curve, other.x, other.y - RIDE, other.z).distance or s
  local way = s < mid and -1 or 1
  for _, w in ipairs({ way, -way }) do
    if free(mid + w * APART) then return mid + w * APART end
  end
end

local function place(e)
  local px, py, pz = e.x + 0.5, e.y + 1, e.z + 0.5
  local curve = rails.nearest_rail(px, py, pz, 2.5)
  if not curve then return say(e.player, "cart.no_rail") end
  local s = free_spot(curve, tnx.curves.nearest(curve, px, py, pz).distance)
  if not s then return say(e.player, "cart.occupied") end
  local a, look = tnx.curves.at(curve, s), nil
  for _, p in ipairs(tnx.players.list()) do
    if p.id == e.player then look = p.look end
  end
  local way = look and look.x * a.dx + look.z * a.dz < 0 and -1 or 1 -- nesa dit spilleren ser
  -- `spawn` dreier blokkene, ikke kjøretøyet: den lages rett fram og settes på skinna når den er klar.
  local r = tnx.subgrids.spawn(ITEMS[e.item], math.floor(a.x), math.floor(a.y), math.floor(a.z), 0, T.TAG, true)
  if not r.ok then return say(e.player, "cart.no_rail") end
  pending[r.id] = { player = e.player, sit = e.item == M .. "minecart", x = a.x, y = a.y + RIDE, z = a.z,
    yaw = math.deg(math.atan(-a.dz * way, a.dx * way)), pitch = math.deg(math.asin(math.max(-1, math.min(1, a.dy * way)))) }
  tnx.inventory.take(e.player, e.item, 1)
end

tnx.on("subgrid_assembled", function(e)
  local p = pending[e.id]
  if not p then return end
  pending[e.id] = nil
  if not e.ok then return end
  tnx.subgrids.teleport(e.id, { x = p.x, y = p.y, z = p.z, yaw = p.yaw, pitch = p.pitch, roll = 0 })
  tnx.subgrids.add_coupler(e.id, "front", { x = 1, y = 0.3, z = 0.5, kind = "cart" })
  tnx.subgrids.add_coupler(e.id, "rear", { x = 0, y = 0.3, z = 0.5, kind = "cart" })
  if p.sit then sit(p.player, e.id) end
end)

local function hook(player, id)
  if T.run_of(id) then return say(player, "cart.moving") end
  local ends, joined = links(id), false
  for _, name in ipairs({ "front", "rear" }) do
    local n = ends[name] and not ends[name].other and tnx.subgrids.couplers_near(id, name, 0.6)[1]
    if n and not T.run_of(n.id) and tnx.subgrids.couple(id, name, n.id, n.coupler, { joint = "chain", range = 0.6 }).ok then joined = true end
  end
  if joined then return say(player, "hook.on") end
  local linked = false
  for _, name in ipairs({ "front", "rear" }) do
    if ends[name] and ends[name].other then linked = tnx.subgrids.decouple(id, name) and true end
  end
  say(player, linked and "hook.off" or "hook.none")
end

-- Tar opp en vogn. Når blokka er borte, ryddes kjøretøyet i block_changed under.
local function pick_up(player, id)
  if T.run_of(id) then return say(player, "cart.moving") end
  if #(tnx.seats.riders(ORIGIN(id)) or {}) > 0 then return say(player, "cart.taken") end
  local block = tnx.world.get_block(ORIGIN(id))
  if block == CHEST and next(tnx.containers.list(ORIGIN(id)).items or {}) then return say(player, "cart.not_empty") end
  if not ITEM_OF[block] then return end
  tnx.world.set_block(ORIGIN(id), "base:air")
  tnx.inventory.give(player, ITEM_OF[block], 1)
end

tnx.on("item_used", function(e)
  if not e.has_target then return end
  local on = T.get(e.frame) and e.frame -- klikket var på en vogn
  if (e.frame or 0) ~= 0 then
    if not on then return end
    local g = tnx.subgrids.get(on)
    e.x, e.y, e.z = math.floor(g.x), math.floor(g.y) - 1, math.floor(g.z)
  end
  local x, y, z = e.x + 0.5, e.y + 1, e.z + 0.5
  if ITEMS[e.item] then place(e)
  elseif e.item == M .. "cart_hook" then
    local id = on or T.near(x, y, z, 1.2)
    if id then hook(e.player, id) else say(e.player, "hook.none") end
  elseif e.item == M .. "rail_tool" then -- fra bakken bare ved snik + høyreklikk (`sneak_use`), på en vogn ved hvert klikk
    local id = on or T.near(x, y, z, 0.9)
    if id then pick_up(e.player, id) else rails.lift(e.player, x, y, z) end
  end
end)

-- Høyreklikk med tom hånd: sett deg. (Kista i en vogn med kiste åpner spillet selv.)
tnx.on("block_used", function(e)
  if e.block == CART and e.item == "" and T.get(e.frame) then sit(e.player, e.frame) end
end)

-- Vognblokka er borte (tatt opp eller hogd i stykker): det tomme kjøretøyet settes ned, og det etterlater ingenting.
tnx.on("block_changed", function(e)
  if not ITEM_OF[e.old] or not T.get(e.frame) then return end
  T.forget(e.frame)
  tnx.timers.after(0.2, "cart_scrap", { id = e.frame })
end, { blocks = { M .. "*" } })
tnx.on("timer", function(e)
  local g = e.name == "cart_scrap" and T.get(e.data.id)
  if not g then return end
  tnx.paths.remove(M .. "r" .. g.id)
  tnx.subgrids.teleport(g.id, { x = g.x, y = g.y, z = g.z, yaw = 0, pitch = 0, roll = 0 })
  tnx.subgrids.disassemble(g.id)
end)

tnx.on("seat_input", function(e)
  local r = riders["player:" .. e.player]
  if not r then return end
  local f = e.forward or 0
  local dir = f > 0 and 1 or f < 0 and -1 or 0
  if dir == r.dir then return end
  r.dir = dir
  T.drive(r.id, dir, e.sprint)
end)

tnx.on("seat_left", function(e)
  local r = riders[e.rider]
  if not r then return end
  riders[e.rider] = nil
  if r.dir ~= 0 then T.drive(r.id, 0) end
end)
