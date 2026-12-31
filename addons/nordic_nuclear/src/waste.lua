-- Spent fuel: it radiates until it has cooled for a while under water. Racks on the bottom of a pool the player digs cool it, a lead cask keeps
-- what has cooled, and an ordinary chest with rods in it radiates like the rods do.
local P, L, WINDOW = "nordic_nuclear:", "nordic_nuclear.waste.", "waste"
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
local active, sessions, lamps = {}, {}, {}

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

local function may_use(player, pos)
  for _, p in ipairs(tnx.players.list()) do
    if p.id == player and not p.dead and (p.frame or 0) == 0 then
      return (p.x - pos.x - .5) ^ 2 + (p.y - pos.y - .5) ^ 2 + (p.z - pos.z - .5) ^ 2 <= 64 and tnx.areas.can("player:" .. player, "use", pos).allowed
    end
  end
  return false
end

-- `again`: only when what it says has changed, so nothing is taken out of the hand of a player who is moving rods.
local function show(player, s, again)
  local pos, rack = s.pos, s.block == RACK
  local info = tnx.machines.info(pos.x, pos.y, pos.z)
  local function label(name, args, color) return { type = "label", text = L .. name, args = args, color = color } end
  local function slots(id, size, buffer, put) return { type = "slots", id = id, size = size, can_put = put, machine = { x = pos.x, y = pos.y, z = pos.z, buffers = { buffer } } } end
  local widgets, says
  if rack then
    local dry = depth(pos) < DEPTH
    local working = not dry and info.state == "working"
    local state = dry and "dry" or working and "cooling" or info.state == "blocked" and "full" or "empty"
    says = state
    widgets = { label("rack." .. state, { n = DEPTH, minutes = MINUTES },
        (dry or state == "full") and "#ec957d" or working and "#7fb4ff" or nil),
      label("rack.spent"), slots("spent", 1, SPENT), label("rack.cooled"), slots("cooled", 1, COOLED, false) }
  else
    says = math.floor(info.buffers[COOLED].amount)
    widgets = { label("cask.holds", { n = says, max = ROOM[CASK] }), slots("cooled", 1, COOLED) }
  end
  if again and says == s.says then return end
  s.says = says
  widgets[#widgets + 1] = { type = "slots", id = "bag", size = 9, inventory = true, accepts = rack and { SPENT, COOLED } or { COOLED } }
  tnx.ui.open(player, WINDOW, { title = "block." .. s.block:gsub(":", "."), width = 420, widgets = widgets })
  sessions[player] = s
end

tnx.on("block_used", function(e)
  if (e.frame or 0) ~= 0 or not ROOM[e.block] then return end
  local pos = { x = e.x, y = e.y, z = e.z }
  if may_use(e.player, pos) then show(e.player, { pos = pos, block = e.block }) end
end)
tnx.on("ui_action", function(e) if e.window == WINDOW and e.closed then sessions[e.player] = nil end end)
tnx.on("ui_closed", function(e) if e.window == WINDOW then sessions[e.player] = nil end end)
tnx.on("player_left", function(e) sessions[e.id] = nil end)

tnx.on("before_machine_remove", function(e)
  if not ROOM[e.machine] then return end
  for item, n in pairs(tnx.machines.drain(e.x, e.y, e.z).items) do
    if n >= 1 then tnx.items.drop(item, math.floor(n), e.x + .5, e.y + .5, e.z + .5) end
  end
end)

tnx.on("world_started", function()
  chests, active, sessions, lamps = tnx.data.get("chests") or {}, {}, {}, {}
  tnx.timers.every(2, "waste")
end)
tnx.on("timer", function(e)
  if e.name ~= "waste" then return end
  radiate()
  for player, s in pairs(sessions) do
    if tnx.world.get_block(s.pos) == s.block and may_use(player, s.pos) then show(player, s, true)
    else
      sessions[player] = nil
      tnx.ui.close(player, WINDOW)
    end
  end
end)
