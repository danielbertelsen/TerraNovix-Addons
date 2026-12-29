-- Lasting ved kai: når en båt ligger stille med en lasteluke nær en kaiblokk, flyttes varene av seg selv. Luka og kistene som står
-- inntil den, er last; alle andre kister om bord er i fred. Med Nordic Logistics finnes det samme for væske, der tankene om bord henger
-- på luka med rør. Kaiblokkene er vanlige kister og tanker, så Logistics (og spilleren) fyller og tømmer dem.
local B = require("blocks")
local S = require("boats")
local M = "nordic_boats:"
local REACH = 4.5             -- blokker fra midten av kaiblokka til midten av luka: skroget og litt vann mellom
local STILL = 0.3             -- blokker/s: saktere enn dette ligger båten til kai
local ITEMS, LITRES = 16, 2   -- per sekund: gjenstander, og m³ væske
local CHESTS = 64             -- så mange kister kan henge på én luke
local F = "tnx:grid_node"
local HATCH, TANK = M .. "cargo_hatch", M .. "fluid_hatch"
local SIDES = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }

local KINDS = {}              -- kaiblokk -> { hatch, load, fluid }
for _, id in ipairs({ "dock_loader", "dock_unloader" }) do
  B.block(id, id, nil, { sound = "metal", color = "#5c6068", storage = { slots = 54 } })
  KINDS[M .. id] = { hatch = HATCH, load = id == "dock_loader" }
end
B.block("cargo_hatch", "cargo_hatch", nil, { storage = { slots = 54 } })

-- Den som skal tømmes, har lav prioritet i væskenettet, så rør og tanker trekker fra den.
if tnx.mods.is_loaded("nordic_logistics") then
  for _, t in ipairs({ { "dock_fluid_loader", 50 }, { "dock_fluid_unloader", -50 }, { "fluid_hatch", 0 } }) do
    B.block(t[1], t[1], nil, { sound = "metal", color = "#5c6068" })
    tnx.register_grid_node({ block = M .. t[1], resource = "tnx:fluid", role = "storage", rate = 4, capacity = 16, priority = t[2] })
  end
  KINDS[M .. "dock_fluid_loader"] = { hatch = TANK, load = true, fluid = true }
  KINDS[M .. "dock_fluid_unloader"] = { hatch = TANK, load = false, fluid = true }
end

local docks = {}              -- nøkkel -> { x, y, z, frame, block, boat }, lagret i verdenen

-- Luka og kistene inntil den, og kistene inntil dem igjen.
local function boxes(hatch)
  local list, seen = { hatch }, { [hatch.x .. "/" .. hatch.y .. "/" .. hatch.z] = true }
  local i = 1
  while list[i] and #list < CHESTS do
    for _, d in ipairs(SIDES) do
      local at = { x = list[i].x + d[1], y = list[i].y + d[2], z = list[i].z + d[3], frame = hatch.frame }
      local key = at.x .. "/" .. at.y .. "/" .. at.z
      if not seen[key] and #list < CHESTS then
        seen[key] = true
        local id = tnx.world.get_block(at)
        if id == "base:chest" or id == HATCH then list[#list + 1] = at end
      end
    end
    i = i + 1
  end
  return list
end

local function move_items(froms, tos)
  local left = ITEMS
  for _, from in ipairs(froms) do
    for item, n in pairs(tnx.containers.list(from).items or {}) do
      for _, to in ipairs(tos) do
        if left <= 0 then return ITEMS end
        if n <= 0 then break end
        local moved = tnx.containers.move(from, to, item, math.min(n, left)).moved or 0
        left, n = left - moved, n - moved
      end
    end
  end
  return ITEMS - left
end

local function move_fluid(from, to, hatch, load)
  local priority = load and -50 or 50 -- under lasting trekker tankene om bord fra luka, under lossing trekker luka fra dem
  if (tnx.components.get_block(hatch, F) or {}).priority ~= priority then tnx.components.set_block(hatch, F, { priority = priority }) end
  local c = tnx.transport.contents(from)
  local id = c and next(c.items)
  if not id then return 0 end
  local got = tnx.transport.extract(from, id, LITRES)
  local put = got > 0 and tnx.transport.insert(to, id, got) or 0
  if got > put then tnx.transport.insert(from, id, got - put) end
  return put
end

-- Den nærmeste luka av riktig slag på en båt som ligger stille ved kaiblokka.
local function hatch_at(dock, want, boats)
  local best, bd
  for _, g in ipairs(boats) do
    local reach = math.sqrt(g.size.x ^ 2 + g.size.z ^ 2) / 2 + REACH
    if (g.frame or 0) == dock.frame and (g.x - dock.x - 0.5) ^ 2 + (g.z - dock.z - 0.5) ^ 2 < reach ^ 2 then
      local p = tnx.subgrids.to_local(g.id, dock.x + 0.5, dock.y + 0.5, dock.z + 0.5)
      for _, at in ipairs(S.scan(g, { blocks = { want } }).positions or {}) do
        local d = (at.x + 0.5 - p.x) ^ 2 + (at.y + 0.5 - p.y) ^ 2 + (at.z + 0.5 - p.z) ^ 2
        if d <= REACH ^ 2 and (not bd or d < bd) then best, bd = { x = at.x, y = at.y, z = at.z, frame = g.id }, d end
      end
    end
  end
  return best
end

local function work()
  local boats = {}
  for _, h in ipairs(tnx.subgrids.list()) do
    local g = h.mod == "nordic_boats" and S.get(h.id)
    if g and math.sqrt(g.velocity.x ^ 2 + g.velocity.z ^ 2) < STILL then boats[#boats + 1] = g end
  end
  for _, dock in pairs(docks) do
    local kind = KINDS[dock.block]
    local here = { x = dock.x, y = dock.y, z = dock.z, frame = dock.frame }
    local hatch = #boats > 0 and tnx.world.get_block(here) == dock.block and hatch_at(dock, kind.hatch, boats)
    if hatch then
      local moved
      if kind.fluid then
        moved = move_fluid(kind.load and here or hatch, kind.load and hatch or here, hatch, kind.load)
      else
        local aboard = boxes(hatch)
        moved = move_items(kind.load and { here } or aboard, kind.load and aboard or { here })
      end
      if moved > 0 and dock.boat ~= hatch.frame then
        dock.boat = hatch.frame
        S.tell(tnx.subgrids.get(hatch.frame), kind.load and "dock.loading" or "dock.unloading")
      end
    else
      dock.boat = nil
    end
  end
end

local function start()
  tnx.timers.cancel("cargo")
  if next(docks) then tnx.timers.every(1, "cargo") end
end

tnx.on("timer", function(e)
  if e.name == "cargo" then work() end
end)

tnx.on("block_changed", function(e)
  if (e.frame or 0) >= 1000000 or not (KINDS[e.new] or KINDS[e.old]) then return end
  local k = string.format("dock:%d:%d:%d:%d", e.frame or 0, e.x, e.y, e.z)
  docks[k] = KINDS[e.new] and { x = e.x, y = e.y, z = e.z, frame = e.frame or 0, block = e.new } or nil
  tnx.data.set(k, docks[k] and e.new or nil)
  start()
end, { blocks = { "nordic_boats:*" } })

tnx.on("world_started", function()
  for _, k in ipairs(tnx.data.keys()) do
    local f, x, y, z = k:match("^dock:(%d+):(-?%d+):(-?%d+):(-?%d+)$")
    local b = f and tnx.data.get(k)
    if b and KINDS[b] then docks[k] = { x = tonumber(x), y = tonumber(y), z = tonumber(z), frame = tonumber(f), block = b } end
  end
  start()
end)
