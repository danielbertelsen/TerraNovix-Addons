-- The trades. A building that stands gives work to as many citizens as its level: the forester's hut a forester, the farm a
-- farmer, the mine a miner and the warehouse a courier. Here we only say WHAT is to be done, as jobs on the boards of the game;
-- the game makes the citizens walk, chop, dig, sow, carry and put away (C++), also in and out of machines of other addons.
local P = "nordic_colonies:"
local colony = require("colony")
local buildings = require("buildings")
local W = {}
W.TRADES = { forester = "forester", farm = "farmer", mine = "miner", warehouse = "courier", watchtower = "guard" } -- building -> trade
W.BOARDS = { builder = buildings.BOARD, forester = P .. "forest", farmer = P .. "farm", miner = P .. "mine", courier = P .. "haul" }
local REACH = 16      -- blocks from a forester's hut to the trees it fells
local TUNNEL = 8      -- blocks of tunnel in one job of a miner
local SOW = 6         -- sowing jobs a farm has out at a time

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

local function xyz(key)
  local at = colony.place(key)
  return math.floor(at.x), at.y, math.floor(at.z)
end

local function cell(p) return p.x or p[1], p.y or p[2], p.z or p[3], p.block or p[5] end

-- The nearest tree: a trunk with leaves or needles on top (so houses of logs are left alone), felled from the top down.
local function forester(c, b)
  if open(b) > 0 then return end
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
  post(c, b, { board = W.BOARDS.forester, x = x + 0, y = low[best], z = z + 0, dig = { x = x + 0, y = top[best], z = z + 0 }, only = kind[best] })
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
    if not grows[s.x .. "," .. s.z] and #bare < SOW then bare[#bare + 1] = s end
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

-- The courier empties the chests of the working huts into the warehouse, and serves the machines other addons have told us of
-- (the register nordic_colonies:workplace): what they take in is carried to them from the chests, what they make is carried back.
local function courier(c, b)
  if open(b) > 0 then return end
  local store
  for _, key in ipairs(c.chests) do
    local x, y, z = xyz(key)
    if buildings.at(c, x, y, z) == b then store = store or { x = x, y = y, z = z } end
  end
  if not store then return end
  for _, key in ipairs(c.chests) do
    local x, y, z = xyz(key)
    local home = buildings.at(c, x, y, z)
    local got = home and home ~= b and W.TRADES[home.kind] and home.kind ~= "warehouse" and tnx.containers.list(x, y, z)
    for item, n in pairs(got and got.items or {}) do
      return post(c, b, { board = W.BOARDS.courier, carry = item, amount = math.min(n, 64), from = { x = x, y = y, z = z }, to = store })
    end
  end
  -- one machine and one ware at a time, in turn; a job that cannot be done (nothing made yet, the machine is full) runs out by itself
  b.turn = (b.turn or 0) + 1
  local key = c.machines[b.turn % math.max(#c.machines, 1) + 1]
  local w = key and W.workplace(tnx.world.get_block(xyz(key)))
  if not w then return end
  local x, y, z = xyz(key)
  local outs = type(w.output) == "table" and w.output or { w.output }
  local round = math.floor(b.turn / #c.machines)
  if round % 2 == 0 and #outs > 0 then
    return post(c, b, { board = W.BOARDS.courier, carry = outs[round / 2 % #outs + 1], amount = 64, from = { x = x, y = y, z = z }, to = store, expires = 120 })
  end
  local ins = w.input or {}
  local item = ins[(round - 1) / 2 % math.max(#ins, 1) + 1]
  for _, ck in ipairs(item and c.chests or {}) do
    local cx, cy, cz = xyz(ck)
    if (tnx.containers.count(cx, cy, cz, item).count or 0) > 0 then
      return post(c, b, { board = W.BOARDS.courier, carry = item, amount = 16, from = { x = cx, y = cy, z = cz }, to = { x = x, y = y, z = z }, expires = 120 })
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

local DO = { forester = forester, farm = farmer, mine = miner, warehouse = courier }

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
