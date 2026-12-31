-- Spent fuel: it radiates until it has cooled for a while under water. Racks on the bottom of a pool the player digs cool it, a lead cask keeps
-- what has cooled, and an ordinary chest with rods in it radiates like the rods do.
local slots = require("slots")
local P = "nordic_nuclear:"
local RACK, CASK, SPENT, COOLED = P .. "fuel_rack", P .. "waste_cask", P .. "spent_fuel_rod", P .. "cooled_fuel_rod"
local DEPTH = 2                      -- blocks of water over a rack before it cools
local MINUTES = 5                    -- per rod, one at a time in each rack
local ROOM = { [RACK] = 16, [CASK] = 64 }
local STRENGTH = { [SPENT] = 40, [COOLED] = 4 }  -- units per hour beside it, for each rod
local LAMPS = 32
local RANGE, NEAR, MOST = 16, 24, 40  -- the engine has room for 64 sources per addon, and the reactors need some

tnx.register_machine({ id = RACK, block = RACK, screen = false, states = { "dry" },
  buffers = { [SPENT] = { capacity = ROOM[RACK], port = "in" }, [COOLED] = { capacity = ROOM[RACK], port = "out" } },
  -- the model has a material that glows, so it shines up through the water
  fx = { working = { model = { id = P .. "rack_glow", offset = { y = 1 } } } } })
-- Water holds back far more than its weight says, so a deep pool is safe at the edge and a dry one is not.
tnx.modify_block("base:water", { shield = .6 })
tnx.register_machine_recipe({ id = P .. "cool_rod", machine = RACK, time = MINUTES * 60, inputs = { [SPENT] = 1 }, outputs = { [COOLED] = 1 } })
tnx.register_machine({ id = CASK, block = CASK, screen = false, buffers = { [COOLED] = { capacity = ROOM[CASK], port = "both" } } })

local function key(p) return ("%d,%d,%d"):format(p.x, p.y, p.z) end
local function strength(spent, cooled) return math.min(10000, math.floor(spent) * STRENGTH[SPENT] + math.floor(cooled) * STRENGTH[COOLED]) end

local function depth(p)
  for i = 1, DEPTH do
    local f = tnx.fluids.at(p.x, p.y + i, p.z)
    if not f or f.fluid ~= "tnx:water" then return i - 1 end
  end
  return DEPTH
end

-- key -> { x, y, z, block, strength } of the chests with rods in them, kept with the world
-- shortcut: only chests; a crate in a Nordic Logistics network holds rods without radiating, it says nothing when its contents change
local chests = {}
local active, lamps = {}, {}

-- One light for up to 2 x 2 racks: lights cost frame time and shine through stone, so it is low and short enough to stay in the pool.
local function shine(cooling)
  table.sort(cooling, function(a, b) return a.y < b.y or (a.y == b.y and (a.x < b.x or (a.x == b.x and a.z < b.z))) end)
  local groups, wanted = {}, {}
  for _, m in ipairs(cooling) do
    local into
    for _, g in ipairs(groups) do
      if g.y == m.y and m.x - g.x < 2 and m.z - g.z < 2 and m.z >= g.z then into = g break end
    end
    if not into then
      into = { x = m.x, y = m.y, z = m.z, sx = 0, sz = 0, n = 0 }
      groups[#groups + 1] = into
    end
    into.sx, into.sz, into.n = into.sx + m.x - into.x, into.sz + m.z - into.z, into.n + 1
  end
  for i = 1, math.min(LAMPS, #groups) do
    local g = groups[i]
    wanted[key(g)] = { g = g, at = ("%.2f %.2f"):format(g.sx / g.n, g.sz / g.n) }
  end
  for k in pairs(lamps) do
    if not wanted[k] then
      lamps[k] = nil
      tnx.fx.remove("pool_" .. k:gsub(",", "_"):gsub("-", "m"))
    end
  end
  for k, w in pairs(wanted) do
    if lamps[k] ~= w.at then
      lamps[k] = w.at
      tnx.fx.set("pool_" .. k:gsub(",", "_"):gsub("-", "m"), w.g.x, w.g.y, w.g.z,
        { light = { color = "#2f86ff", energy = 4, range = 4.5 }, offset = { x = w.g.sx / w.g.n, y = 1, z = w.g.sz / w.g.n } })
    end
  end
end

local function racks()
  local found, cooling = {}, {}
  for _, m in ipairs(tnx.machines.list(RACK)) do
    if (m.frame or 0) == 0 then
      local wet = depth(m) == DEPTH
      if wet == (m.state == "dry") then tnx.machines.set_state(m.x, m.y, m.z, not wet and "dry" or nil) end
      if wet and m.state == "working" then cooling[#cooling + 1] = m end
      local b = tnx.machines.info(m.x, m.y, m.z).buffers
      -- the rod that is cooling now lies in neither buffer
      local n = strength(b[SPENT].amount + (m.state == "working" and 1 or 0), b[COOLED].amount)
      if n > 0 then found[key(m)] = { x = m.x, y = m.y, z = m.z, strength = n } end
    end
  end
  shine(cooling)
  return found
end

local function radiate()
  local spots, players = racks(), tnx.players.list()
  for k, c in pairs(chests) do spots[k] = c end
  local near = {}
  for k, s in pairs(spots) do
    local best
    for _, p in ipairs(players) do
      local d = (p.x - s.x) ^ 2 + (p.y - s.y) ^ 2 + (p.z - s.z) ^ 2
      if (p.frame or 0) == 0 and d < NEAR ^ 2 and d < (best or 1e9) then best = d end
    end
    if best then near[#near + 1] = { k = k, d = best, s = s } end
  end
  table.sort(near, function(a, b) return a.d < b.d or (a.d == b.d and a.k < b.k) end)
  local wanted = {}
  for i = 1, math.min(MOST, #near) do
    local n = near[i]
    local chest = chests[n.k]
    if chest and (tnx.world.get_block(chest) or chest.block) ~= chest.block then  -- the chest is gone; nil is land that loads
      chests[n.k] = nil
      tnx.data.set("chests", chests)
    else wanted[n.k] = n.s end
  end
  for k in pairs(active) do
    if not wanted[k] then
      active[k] = nil
      tnx.climate.remove_source("waste_" .. k:gsub(",", "_"):gsub("-", "m"))
    end
  end
  for k, s in pairs(wanted) do
    if active[k] ~= s.strength then
      active[k] = s.strength
      tnx.climate.add_source("waste_" .. k:gsub(",", "_"):gsub("-", "m"), s.x + .5, s.y + .5, s.z + .5, { radiation = s.strength, radius = RANGE })
    end
  end
end

tnx.on("container_changed", function(e)
  if (e.frame or 0) ~= 0 then return end
  local n = strength(e.items[SPENT] or 0, e.items[COOLED] or 0)
  local k = key(e)
  if n == (chests[k] and chests[k].strength or 0) then return end
  chests[k] = n > 0 and { x = e.x, y = e.y, z = e.z, block = tnx.world.get_block(e.x, e.y, e.z), strength = n } or nil
  tnx.data.set("chests", chests)
end)

slots.add(RACK, { accepts = { SPENT, COOLED }, view = function(pos, info, label, slot)
  local dry = depth(pos) < DEPTH
  local working = not dry and info.state == "working"
  local state = dry and "dry" or working and "cooling" or info.state == "blocked" and "full" or "empty"
  return { label("waste.rack." .. state, { n = DEPTH, minutes = MINUTES }, (dry or state == "full") and "#ec957d" or working and "#7fb4ff" or nil),
    label("waste.rack.spent"), slot("spent", SPENT), label("waste.rack.cooled"), slot("cooled", COOLED, false) }, state
end })
slots.add(CASK, { accepts = { COOLED }, view = function(_, info, label, slot)
  local n = math.floor(info.buffers[COOLED].amount)
  return { label("waste.cask.holds", { n = n, max = ROOM[CASK] }), slot("cooled", COOLED) }, n
end })

tnx.on("world_started", function()
  chests, active, lamps = tnx.data.get("chests") or {}, {}, {}
  tnx.timers.every(2, "waste")
end)
tnx.on("timer", function(e) if e.name == "waste" then radiate() end end)
