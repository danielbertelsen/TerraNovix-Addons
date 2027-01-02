-- The trades. A building that stands gives work to as many citizens as its level: the forester's hut a forester, the farm a
-- farmer, the mine a miner, the kitchen a cook and the warehouse a courier (smith, carpenter, herder and fisher: hands.lua, teacher and scholar: research.lua). Here we only say WHAT is to be done, as jobs on the boards of the game;
-- the game makes the citizens walk, chop, dig, sow, carry and put away (C++), also in and out of machines of other addons.
local P = "nordic_colonies:"
local colony = require("colony")
local buildings = require("buildings")
local needs = require("needs")
local hands = require("hands")
local W = {}
W.TRADES = { forester = "forester", farm = "farmer", mine = "miner", warehouse = "courier", kitchen = "cook", watchtower = "guard",
  smithy = "smith", workshop = "carpenter", barn = "herder", fishery = "fisher", school = "teacher", university = "scholar" } -- building -> trade
W.BOARDS = { builder = buildings.BOARD, forester = P .. "forest", farmer = P .. "farm", miner = P .. "mine", courier = P .. "haul" }
local REACH = 16      -- blocks from a forester's hut to the trees it fells
local TUNNEL = 8      -- blocks of tunnel in one job of a miner
local SOW = 6         -- sowing jobs a farm has out at a time for each of its farmers
local LOOK = 12       -- chests a cook looks in at a time
W.COOKING = 8         -- seconds a cook takes for a dish (as a furnace takes for a bread)
W.SEED_KEPT = 8       -- so many potatoes and the like are left in a chest for the farmer to sow

-- How many of each trade the colony wants now.
function W.wanted(c)
  local want, orders = { builder = 0 }, false
  for _, b in ipairs(c.buildings) do
    orders = orders or b.job ~= nil
    local t = W.TRADES[b.kind]
    if t and b.level > 0 then want[t] = (want[t] or 0) + b.level end
  end
  if orders then want.builder = buildings.builders(c) end
  return want
end

local function open(b) -- the jobs of the building that are still on the board
  local left = {}
  for _, id in ipairs(b.jobs or {}) do
    if tnx.jobs.get(id) then left[#left + 1] = id end
  end
  b.jobs = left
  return #left
end

local function post(c, b, job)
  job.kind, job.data = P .. "work", { colony = c.id }
  job.expires = job.expires or 900 -- a job nobody manages (a tree out of reach) goes away, and the next look gives a new one
  local id = tnx.jobs.post(job)
  if id then b.jobs[#b.jobs + 1] = id end
end

local xyz = colony.cell
W.building_at = buildings.at

local function cell(p) return p.x or p[1], p.y or p[2], p.z or p[3], p.block or p[5] end

-- The nearest tree to a hut: a trunk with leaves or needles on top (so houses of logs are left alone), { x, z, low, top, block }, or nil.
function W.tree(c, b)
  -- two looks: what stands there, then where the logs are (a scan for "#base:logs" itself finds nothing in the game as it is)
  local x0, y0, z0, x1, y1, z1 = b.x - REACH, b.y - 4, b.z - REACH, b.x + REACH, b.y + 24, b.z + REACH
  local logs = {}
  for id in pairs((tnx.world.scan(x0, y0, z0, x1, y1, z1) or {}).counts or {}) do
    if tnx.world.has_tag(id, "#base:logs") then logs[#logs + 1] = id end
  end
  if #logs == 0 then return end
  local r = tnx.world.scan(x0, y0, z0, x1, y1, z1, { blocks = logs, max = 4096 })
  local low, top, kind = {}, {}, {}
  for _, p in ipairs(r and r.positions or {}) do
    local x, y, z, block = cell(p)
    local k = x .. "," .. z
    if not buildings.at(c, x, y, z) then
      low[k], top[k], kind[k] = math.min(low[k] or y, y), math.max(top[k] or y, y), block
    end
  end
  local best, near
  for k in pairs(low) do
    local x, z = k:match("^(-?%d+),(-?%d+)$")
    local d = (x - b.x) ^ 2 + (z - b.z) ^ 2
    local above = tostring(tnx.world.get_block(x + 0, top[k] + 1, z + 0))
    if (not near or d < near) and (above:find("leaves") or above:find("needles")) then best, near = k, d end
  end
  if not best then return end
  local x, z = best:match("^(-?%d+),(-?%d+)$")
  return { x = x + 0, z = z + 0, low = low[best], top = top[best], block = kind[best] }
end

local function forester(c, b) -- felled from the top down
  local t = open(b) == 0 and W.tree(c, b)
  if t then post(c, b, { board = W.BOARDS.forester, x = t.x, y = t.low, z = t.z, dig = { x = t.x, y = t.top, z = t.z }, only = t.block }) end
end

-- What the farmer grows: wheat, and the crops of Nordic Farming (empty when it is off).
local function crops()
  local out = { { seed = "base:wheat_seeds", plant = "base:wheat_1", ripe = "base:wheat_3" } }
  for _, e in ipairs(tnx.extensions.list("nordic_farming:crop")) do out[#out + 1] = e.data end
  return out
end

-- The items a colony with a farm sows (potatoes are both food and seed): item -> true.
function W.seeds(c)
  local out = {}
  if W.wanted(c).farmer then
    for _, k in ipairs(crops()) do out[k.seed] = true end
  end
  return out
end

-- What stands in the field of a farm: the item it gives when it is cut -> how many plants (base:wheat_2 gives base:wheat).
function W.growing(b)
  local plan, out = buildings.plan(b), {}
  if not plan or not plan.field then return out end
  local known = {}
  for _, k in ipairs(crops()) do known[k.ripe:gsub("_%d+$", "")] = true end
  local x0, y0, z0, x1, y1, z1 = buildings.span(b, plan.field)
  for block, n in pairs((tnx.world.scan(x0, y0, z0, x1, y1, z1) or {}).counts or {}) do
    local item = block:gsub("_%d+$", "")
    if known[item] then out[item] = (out[item] or 0) + n end
  end
  return out
end

-- The field: what is ripe is cut (one job for the whole field), and bare farmland is sown, a few cells at a time, with a mix of
-- the seeds that lie in the chests.
local function farmer(c, b)
  local plan = buildings.plan(b)
  if not plan or not plan.field then return end
  if open(b) > 0 then return end -- one round at a time: cut, then sow
  local x0, y0, z0, x1, y1, z1 = buildings.span(b, plan.field)
  local r = tnx.world.scan(x0, y0 - 1, z0, x1, y1, z1, { positions = true, max = 1024 })
  local known, is_ripe = crops(), {}
  for _, k in ipairs(known) do is_ripe[k.ripe] = true end
  local ripe, grows, soil = {}, {}, {}
  for _, p in ipairs(r and r.positions or {}) do
    local x, y, z, block = cell(p)
    if y == y0 and is_ripe[block] and #ripe < 16 then -- a job takes 16 kinds: the rest is cut in the next round
      ripe[#ripe + 1], is_ripe[block] = block, nil
    end
    if y == y0 then grows[x .. "," .. z] = true end
    if y == y0 - 1 and block:find("farmland") then soil[#soil + 1] = { x = x, z = z } end
  end
  if #ripe > 0 then
    return post(c, b, { board = W.BOARDS.farmer, x = x0, y = y0, z = z0, dig = { x = x1, y = y0, z = z1 }, only = ripe })
  end
  local bare = {}
  for _, s in ipairs(soil) do
    if not grows[s.x .. "," .. s.z] and #bare < SOW * b.level then bare[#bare + 1] = s end
  end
  if #bare == 0 then return end
  local have, sow = {}, {}
  for _, key in ipairs(c.chests) do
    local got = tnx.containers.list(xyz(key))
    for item, n in pairs(got and got.items or {}) do have[item] = (have[item] or 0) + n end
  end
  for _, k in ipairs(known) do
    if have[k.seed] then sow[#sow + 1] = k end
  end
  for _, s in ipairs(bare) do
    if #sow == 0 then return end
    local i = math.random(#sow)
    local k = sow[i]
    -- given up soon: the seed may have been eaten on the way, and then another is to be sown
    post(c, b, { board = W.BOARDS.farmer, x = s.x, y = y0, z = s.z, place = k.plant, reach = 2, expires = 300 })
    have[k.seed] = have[k.seed] - 1
    if have[k.seed] < 1 then table.remove(sow, i) end
  end
end

-- The mine: a tunnel three wide and three high from the bottom of the shaft, in under the back wall, one length at a time.
-- It grows with the level of the mine and stops there; what is dug out goes to the chests.
local function miner(c, b)
  local plan = buildings.plan(b)
  if not plan or not plan.dig or open(b) > 0 or (b.mined or 0) >= 2 * b.level then return end
  local n = b.mined or 0
  local d = plan.dig
  local x0, y0, z0, x1, y1, z1 = buildings.span(b, { d[1] - 1, d[2], d[3] - 1 - TUNNEL * n, d[1] + 1, d[2] + 2, d[3] - TUNNEL * (n + 1) })
  post(c, b, { board = W.BOARDS.miner, x = x0, y = y0, z = z0, dig = { x = x1, y = y1, z = z1 } })
  b.mining = b.jobs[#b.jobs]
  colony.save(c)
end

tnx.on("job_done", function(e) -- a length counts when it is dug, so one that failed is given again
  for _, c in pairs(colony.all()) do
    for _, b in ipairs(c.buildings) do
      if b.mining and b.mining == e.job then
        b.mined, b.mining = (b.mined or 0) + 1, nil
        colony.save(c)
      end
    end
  end
end)

-- The courier empties the chests of the working huts into the warehouse, and serves the machines of the register
-- nordic_colonies:workplace: what they take in is carried to them from the chests, what they make is carried back.
local STOCK = 8 -- a buffer with this many or more is not filled up

local function empty_huts(c, b, store)
  for _, key in ipairs(c.chests) do
    local x, y, z = xyz(key)
    local home = buildings.at(c, x, y, z)
    local got = home and home ~= b and W.TRADES[home.kind] and home.kind ~= "warehouse" and tnx.containers.list(x, y, z)
    for item, n in pairs(got and got.items or {}) do
      post(c, b, { board = W.BOARDS.courier, carry = item, amount = math.min(n, 64), from = { x = x, y = y, z = z }, to = store })
      return true
    end
  end
end

-- The wares a machine of this kind on the land takes in (`after`: they go there first).
local function taken_first(c, block)
  for _, key in ipairs(block and c.machines or {}) do
    local x, y, z = xyz(key)
    if tnx.world.get_block(x, y, z) == block then
      local info = tnx.machines.info(x, y, z)
      return info and info.buffers
    end
  end
end

-- The buffers of a machine with this role ("input" or "output"), or the ones its entry names; sorted.
local function wares(info, named, role)
  if type(named) == "string" then return { named } end
  if named then return named end
  local out = {}
  for id, buf in pairs(info.buffers or {}) do
    if buf.role == role and not id:find("^metal:") then out[#out + 1] = id end
  end
  table.sort(out)
  return out
end

local function take(c, b, w, info, at, store)
  for _, item in ipairs(wares(info, w.output, "output")) do
    local buf = info.buffers[item]
    if buf and buf.amount >= 1 then
      post(c, b, { board = W.BOARDS.courier, carry = item, amount = math.min(math.floor(buf.amount), 64), from = at, to = store, expires = 120 })
      return true
    end
  end
end

-- Ingots and logs are left in the chests unless the entry names them: a smelter would melt the ingots again, and burn
-- the timber of the builder.
local function feed(c, b, w, info, at, have)
  local first = taken_first(c, w.after)
  for _, item in ipairs(wares(info, w.input, "input")) do
    local buf, from = info.buffers[item], have[item]
    if buf and from and buf.amount < STOCK and not (first and first[item] and first[item].role == "input")
      and (w.input or not (item:find("_ingot$") or tnx.world.has_tag(item, "#base:logs"))) then
      local room = buf.capacity - buf.amount
      local group = buf.group and info.groups and info.groups[buf.group]
      if group then room = math.min(room, group.capacity - group.amount) end
      if room >= 1 then
        post(c, b, { board = W.BOARDS.courier, carry = item, amount = math.min(math.floor(room), 16), from = from, to = at, expires = 120 })
        return true
      end
    end
  end
end

-- One job at one machine, each machine in turn, taking out and filling up by turns.
local function serve(c, b, store)
  local have
  for _ = 1, #c.machines do
    b.served = (b.served or 0) + 1
    local x, y, z = xyz(c.machines[b.served % #c.machines + 1])
    local w = W.workplace(tnx.world.get_block(x, y, z))
    local info = w and tnx.machines.info(x, y, z)
    if info and info.formed ~= false then
      if not have then -- item -> a chest that holds it
        have = {}
        for _, key in ipairs(c.chests) do
          local cx, cy, cz = xyz(key)
          local got = tnx.containers.list(cx, cy, cz)
          for item in pairs(got and got.items or {}) do have[item] = have[item] or { x = cx, y = cy, z = cz } end
        end
      end
      local at = { x = x, y = y, z = z }
      if math.floor(b.served / #c.machines) % 2 == 0 then
        if take(c, b, w, info, at, store) or feed(c, b, w, info, at, have) then return true end
      elseif feed(c, b, w, info, at, have) or take(c, b, w, info, at, store) then
        return true
      end
    end
  end
end

local function courier(c, b)
  if open(b) > 0 then return end
  local store
  for _, key in ipairs(c.chests) do
    local x, y, z = xyz(key)
    if buildings.at(c, x, y, z) == b then store = store or { x = x, y = y, z = z } end
  end
  if not store then return end
  b.turn = (b.turn or 0) + 1 -- every other time the machines come first, so full huts do not keep them waiting
  if b.turn % 2 == 0 and serve(c, b, store) then return end
  if not empty_huts(c, b, store) then serve(c, b, store) end
end

-- What the cooks can make, the most filling first: { needs = { item -> count }, item, count }. Read from the recipes of the game:
-- everything a furnace makes that citizens eat, straight from the raw ware, or from what its dough is made of.
local dishes
function W.dishes()
  if dishes then return dishes end
  dishes = {}
  local food = needs.food()
  local function add(ware, item, count, r)
    local raw = 0
    for w, n in pairs(ware) do raw = raw + (food[w] and food[w].food or 0) * n end
    if food[item].food * count > raw then dishes[#dishes + 1] = { needs = ware, item = item, count = count, recipe = r } end
  end
  for _, r in ipairs(tnx.recipes.list({ type = "smelting" })) do
    local out, count = r.result.item, r.result.count or 1
    if food[out] and r.input:sub(1, 1) ~= "#" then
      add({ [r.input] = 1 }, out, count, r)
      for _, d in ipairs(tnx.recipes.for_item(r.input)) do
        local ware, plain = {}, d.type ~= "smelting"
        for _, i in ipairs(d.ingredients or {}) do
          plain = plain and i.item:sub(1, 1) ~= "#"
          ware[i.item] = (ware[i.item] or 0) + (i.count or 1)
        end
        if plain and next(ware) then add(ware, out, count * (d.result.count or 1), r) end
      end
    end
  end
  table.sort(dishes, function(a, b)
    local x, y = food[a.item].food, food[b.item].food
    if x ~= y then return x > y end
    return a.item < b.item
  end)
  return dishes
end

-- A cook at work for `dt` seconds (`l`: what is known of the figure): makes food of what lies in a chest, into the same chest.
-- They look in a few chests at a time and stay with the one that has something to cook.
-- shortcut: needs no fuel, and the figure only walks about at the kitchen; carry jobs to a real furnace if it should be seen
function W.cook(c, l, dt, seeds)
  l.cooking = math.min((l.cooking or 0) + dt, 2 * W.COOKING)
  if l.cooking < W.COOKING or #c.chests == 0 then return end
  local as = { as = "player:" .. c.owner, all = true }
  for _ = 1, math.min(LOOK, #c.chests) do
    l.pot = (l.pot or 0) % #c.chests + 1
    local x, y, z = xyz(c.chests[l.pot])
    local got = tnx.containers.list(x, y, z)
    for _, d in ipairs(got and got.items and next(got.items) and W.dishes() or {}) do
      local able = hands.allowed(c, d.recipe)
      for item, n in pairs(d.needs) do able = able and (got.items[item] or 0) - (seeds[item] and W.SEED_KEPT or 0) >= n end
      if able then
        for item, n in pairs(d.needs) do tnx.containers.extract(x, y, z, item, n, as) end
        if tnx.containers.insert(x, y, z, d.item, d.count, as).ok then
          l.pot, l.cooking = l.pot - 1, l.cooking - W.COOKING -- the same chest next time
          return true
        end
        for item, n in pairs(d.needs) do tnx.containers.insert(x, y, z, item, n, { as = as.as }) end -- a full chest: put back
      end
    end
  end
end

-- What another addon said of this block in the register, or nil.
function W.workplace(block)
  for _, e in ipairs(tnx.extensions.list(P .. "workplace")) do
    if e.data.block == block then return e.data end
  end
end
colony.is_machine = function(block) return type(block) == "string" and W.workplace(block) ~= nil end

local DO = { forester = forester, farm = farmer, mine = miner, warehouse = courier, barn = hands.barn }

-- Looks over one building of a colony and gives out what is to be done. Called now and then, not every tick.
function W.building(c, b)
  if b.level > 0 and DO[b.kind] then
    b.jobs = b.jobs or {}
    DO[b.kind](c, b)
  end
end

-- The chests of the colony are the stores of every board: where workers fetch from and put away.
colony.on_chest = function(c, key, there)
  local x, y, z = xyz(key)
  for _, board in pairs(W.BOARDS) do
    -- a board holds so many stores and no more (64 in older games): the chests past that are still chests, only not stores
    if there then pcall(tnx.jobs.add_store, board, { x = x, y = y, z = z }) else tnx.jobs.remove_store(board, { x = x, y = y, z = z }) end
  end
end

function W.forget(c)
  for _, b in ipairs(c.buildings) do
    for _, id in ipairs(b.jobs or {}) do tnx.jobs.cancel(id) end
  end
end

return W
