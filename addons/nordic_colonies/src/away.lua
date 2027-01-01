-- The time a colony was alone. No figures and no jobs run while nobody is near: when a player comes back, what the time was
-- worth is worked out in one go, as averages. The fields are cut, the foresters bring wood, the fishers fish, the cooks cook and everyone eats,
-- all in the chests of the colony. Nobody dies or leaves while the owner is away, and building and mining wait.
local colony = require("colony")
local needs = require("needs")
local work = require("work")
local hands = require("hands")
local skills = require("skills")
local research = require("research")
local M = "mod.nordic_colonies."
local A = {}
local LEAST = 120       -- seconds alone that are not worth working out
local MOST = 10         -- days: a longer time counts as this
local AWAKE = 15 / 24   -- the part of the day the citizens work
local CYCLE, YIELD = 600, 1.5 -- seconds from one harvest of a plant to the next (growing, cutting, sowing), and what it gives beyond the seed
local LOGS = 5 / 120    -- logs a second from a forester's hut with trees near it
local HUNGER = 0.06     -- as the need falls in needs.lua, points a second
local PATIENCE = 15     -- rounds we wait for the last of the land to be loaded (it may lie out of sight)
local FED, SCANT = 75, 35 -- how full they are when there was food enough, and when there was not (hungry soon, but not starving)

local asked = {} -- colony id -> rounds waited

A.now = colony.seconds

-- What `have` (item -> count) is after the time: `made` (item -> count) comes in, the cooks make at most `cooked` dishes, and
-- the citizens eat `points` of hunger. `kept`: item -> how many are never touched (seeds). Returns the points nobody got, and
-- the number of meals.
function A.settle(have, made, dishes, cooked, food, points, kept)
  for item, n in pairs(made) do have[item] = (have[item] or 0) + n end
  local function free(item) return math.max((have[item] or 0) - (kept[item] or 0), 0) end
  for _, d in ipairs(dishes) do
    local n = cooked
    for item, count in pairs(d.needs) do n = math.min(n, math.floor(free(item) / count)) end
    if n > 0 then
      for item, count in pairs(d.needs) do have[item] = have[item] - n * count end
      have[d.item] = (have[d.item] or 0) + n * d.count
      cooked = cooked - n
    end
  end
  local best, meals = {}, 0
  for item in pairs(have) do
    if food[item] then best[#best + 1] = item end
  end
  table.sort(best, function(a, b)
    if food[a].food ~= food[b].food then return food[a].food > food[b].food end
    return a < b
  end)
  for _, item in ipairs(best) do
    local n = math.min(free(item), math.ceil(points / food[item].food))
    if n > 0 then
      have[item], points, meals = have[item] - n, points - n * food[item].food, meals + n
      local left = food[item].leftover
      if left then have[left] = (have[left] or 0) + n end
    end
  end
  return math.max(points, 0), meals
end

-- The chests as they are: { { x, y, z, items } }, the ones of the warehouses first, or nil while some of the land is not
-- loaded (`anyway`: without those).
local function read(c, anyway)
  local first, rest = {}, {}
  for _, key in ipairs(c.chests) do
    local x, y, z = colony.cell(key)
    local got = tnx.containers.list(x, y, z)
    if got and got.reason == "unloaded" and not anyway then return nil end
    if got and got.items then
      local b = work.building_at(c, x, y, z)
      local list = b and b.kind == "warehouse" and first or rest
      list[#list + 1] = { x = x, y = y, z = z, items = got.items }
    end
  end
  for _, s in ipairs(rest) do first[#first + 1] = s end
  return first
end

-- Puts the difference between `was` and `is` into the chests, or takes it out.
local function store(c, chests, was, is)
  local as = { as = "player:" .. c.owner }
  for item, n in pairs(is) do
    local d = n - (was[item] or 0)
    for _, s in ipairs(chests) do
      if d == 0 then break end
      if d > 0 then
        local got = tnx.containers.insert(s.x, s.y, s.z, item, math.min(d, 9999), as)
        d = d - (got and got.ok and got.moved or 0) -- what no chest has room for is lost
      elseif s.items[item] then
        local got = tnx.containers.extract(s.x, s.y, s.z, item, math.min(-d, s.items[item]), as)
        d = d + (got and got.ok and got.moved or 0)
      end
    end
  end
end

-- A player is back at the colony, which was left at c.left. False while its land is still being loaded (ask again).
function A.back(c, now)
  local dt = A.now(now) - c.left
  if dt >= LEAST and #c.people > 0 then
    asked[c.id] = (asked[c.id] or 0) + 1
    local chests = read(c, asked[c.id] > PATIENCE)
    if not chests then return false end
    asked[c.id] = nil
    dt = math.min(dt, MOST * now.day_length)
    local at_work = {}
    for _, who in ipairs(c.people) do
      if who.job then at_work[who.job] = (at_work[who.job] or 0) + skills.pace(who, who.job) * research.tools(c) end
    end
    local made = {}
    local function add(item, n) made[item] = (made[item] or 0) + n end
    for _, b in ipairs(c.buildings) do
      if b.level > 0 and b.kind == "farm" and at_work.farmer and now.season ~= "winter" then
        for item, n in pairs(work.growing(b)) do add(item, n * YIELD * math.max(dt - CYCLE, 0) / CYCLE) end -- the first harvest stands ripe in the field
      elseif b.level > 0 and b.kind == "forester" and at_work.forester then
        local tree = work.tree(c, b)
        if tree then add(tree.block, LOGS * AWAKE * dt) end
      end
    end
    for item, n in pairs(made) do made[item] = math.floor(n) end
    local was, is, kept = {}, {}, {}
    for _, s in ipairs(chests) do
      for item, n in pairs(s.items) do was[item] = (was[item] or 0) + n end
    end
    for trade in pairs(research.PLACE) do research.work(c, trade, (at_work[trade] or 0) * AWAKE * dt) end
    hands.unseen(c, at_work, AWAKE * dt, was, made)
    for item, n in pairs(was) do is[item] = n end
    for item in pairs(work.seeds(c)) do kept[item] = work.SEED_KEPT end
    local lack, meals = A.settle(is, made, work.dishes(), math.floor((at_work.cook or 0) * AWAKE * dt / work.COOKING), needs.food(), #c.people * HUNGER * dt, kept)
    store(c, chests, was, is)
    for _, who in ipairs(c.people) do
      who.starved, who.needs = nil, {}
      for _, id in ipairs(needs.ALL) do who.needs[id] = 100 end
      who.needs[needs.HUNGER] = lack > 0 and SCANT or FED
    end
    tnx.players.message(c.owner, M .. (lack > 0 and "back_hungry" or "back"), { minutes = math.floor(dt / 60), meals = meals })
  end
  c.left, c.sad = nil, nil
  if c.raid_day then c.raid_day = math.max(c.raid_day, now.day + 1) end -- not on the very night they come home
  colony.save(c)
  return true
end

return A
