-- The trades of the hand: smith, carpenter, herder and fisher. They stand at their building and make things out of what lies in the
-- chests of the colony, a round at a time (the cook in work.lua does the same with food). The smith and the carpenter make what the
-- builder lacks, also through several steps (logs -> planks -> stairs); the smith melts ore and keeps a set of tools besides.
local P = "nordic_colonies:"
local colony = require("colony")
local buildings = require("buildings")
local H = {}
local ROUND = { smith = 8, carpenter = 8, herder = 45, fisher = 45 } -- seconds of work in a round
local BATCH = 4       -- times a recipe is made in a round
local LOOK = 12       -- chests looked into in a round: a big colony knows the rest from earlier rounds
local DEEP = 5        -- steps from the raw ware to what is lacking
local STUCK = 25      -- seconds the word of a builder that stands still counts (it asks again every ten)
local KEEP = { ["base:iron_pickaxe"] = 1, ["base:iron_axe"] = 1, ["base:iron_shovel"] = 1, ["base:iron_sword"] = 1, ["base:shears"] = 1, ["base:bucket"] = 2 }
local STATIONS = { hand = true, ["base:workbench"] = true }

-- The barn: its herd, what an animal gives in a round for a sheaf of wheat, and how long until a new one is born for one that died.
local HERD = { "base:cow", "base:sheep", "base:chicken" }
local GIVES = {
  ["base:cow"] = { { "base:raw_meat", 2 }, { "base:milk_bucket", 1 }, { "base:leather", 1 } },
  ["base:sheep"] = { { "base:wool", 2 }, { "base:raw_meat", 1 } },
  ["base:chicken"] = { { "base:egg", 2 }, { "base:feather", 2 }, { "base:raw_meat", 1 } },
}
local FEED = "base:wheat"
local BORN = 300
local FISH = { ["nordic_farming:herring"] = 30, ["nordic_farming:cod"] = 25, ["nordic_farming:trout"] = 15, ["nordic_farming:salmon"] = 12, ["nordic_farming:perch"] = 10, ["nordic_farming:pike"] = 8 }

local function as(c) return { as = "player:" .. c.owner, all = true } end

-- What lies in the chests, as far as we know: item -> count, and the same for each chest. A few chests are read anew each time.
local known = {} -- colony id -> { at, chests = { key -> items } }
local function look_in(c, k, key)
  local got = tnx.containers.list(colony.cell(key))
  k.chests[key] = got and got.items or {}
end
local function stock(c)
  local k = known[c.id] or { at = 0, chests = {} }
  known[c.id] = k
  for _ = 1, math.min(LOOK, #c.chests) do
    k.at = k.at % #c.chests + 1
    look_in(c, k, c.chests[k.at])
  end
  local have, there = {}, {}
  for _, key in ipairs(c.chests) do
    there[key] = true
    for item, n in pairs(k.chests[key] or {}) do have[item] = (have[item] or 0) + n end
  end
  for key in pairs(k.chests) do
    if not there[key] then k.chests[key] = nil end
  end
  return have, k
end

-- `n` of an item into one chest: one in the building `b` first, then any other. False when none has room.
local function put(c, b, item, n)
  local mine, rest = {}, {}
  local x0, y0, z0, x1, y1, z1 = buildings.span(b, buildings.plan(b).box)
  for _, key in ipairs(c.chests) do
    local x, y, z = colony.cell(key)
    local list = x >= x0 and x <= x1 and y >= y0 and y <= y1 and z >= z0 and z <= z1 and mine or rest
    list[#list + 1] = key
  end
  for _, list in ipairs({ mine, rest }) do
    for _, key in ipairs(list) do
      local x, y, z = colony.cell(key)
      if tnx.containers.insert(x, y, z, item, n, as(c)).ok then return true end
    end
  end
  return false
end

-- Takes all of `ware` (item -> count) out of the chests, or nothing at all.
local function take(c, k, ware)
  local got = {}
  for item, n in pairs(ware) do
    for key, items in pairs(k.chests) do
      local m = math.min(n, items[item] or 0)
      if m > 0 then
        local x, y, z = colony.cell(key)
        if tnx.containers.extract(x, y, z, item, m, as(c)).ok then
          n = n - m
          got[#got + 1] = { key = key, item = item, n = m }
        end
        look_in(c, k, key)
      end
      if n == 0 then break end
    end
    if n > 0 then -- somebody was there first
      for _, g in ipairs(got) do
        local x, y, z = colony.cell(g.key)
        tnx.containers.insert(x, y, z, g.item, g.n, { as = as(c).as })
      end
      return false
    end
  end
  return true
end

-- May the colony make this? It follows what its owner has unlocked, also while the owner is away. Ages that are shared (the world
-- option tech) are everybody's, so there the world is asked.
local ages -- id -> true, asked for once
function H.allowed(c, r)
  if r.locked then return false end
  local lacks
  for _, u in ipairs(r.requires_unlock or {}) do
    if not tnx.skills.has("player:" .. c.owner, u) then
      lacks = lacks or {}
      lacks[#lacks + 1] = u
    end
  end
  if not lacks then return true end
  if not ages then
    ages = {}
    for _, a in ipairs(tnx.tech.ages()) do ages[a.id] = true end
  end
  for _, u in ipairs(lacks) do
    if not ages[u] and u:sub(1, 4) ~= "had:" then return false end
  end
  local who = "world"
  if tnx.rules.get("tech") == "each" then
    who = nil
    for _, p in ipairs(tnx.players.list()) do
      if p.id == c.owner then who = p.id end -- may be in creative, where all is open
    end
  end
  return who ~= nil and tnx.tech.missing(who, r.result.item) == nil
end

-- Who makes a recipe, or nil when neither can.
local function maker(r)
  if r.type == "smelting" then return "smith" end
  if r.station and not STATIONS[r.station] then return end
  for _, need in ipairs(r.needs or {}) do
    if need == "smithing" then return "smith" end
  end
  return "carpenter"
end

local book = {} -- item -> the recipes for it: asked for once
local function recipes(item)
  book[item] = book[item] or tnx.recipes.for_item(item)
  return book[item]
end

-- The next thing to make on the way to `n` of an item: { by, item, count (each time), times, ware (item -> count each time) }, or
-- nil when what lies in the chests does not reach. `trail`: the items we came through, so that a ring of recipes ends;
-- `dead`: what we found no way to, so that it is not gone through again.
function H.step(c, item, n, have, trail, dead)
  trail, dead = trail or {}, dead or {}
  if #trail >= DEEP or dead[item] then return end
  for _, before in ipairs(trail) do
    if before == item then return end
  end
  local on = { table.unpack(trail) }
  on[#on + 1] = item
  for _, r in ipairs(recipes(item)) do
    local by = H.allowed(c, r) and maker(r) or nil
    local count = r.result.count or 1
    local times = math.min(math.ceil(n / count), BATCH)
    local ware, first, able = {}, nil, by ~= nil
    for _, i in ipairs(able and r.ingredients or {}) do
      local need, best = i.count or 1, nil
      local options = i.items or { i.item }
      for _, o in ipairs(options) do -- of a tag: what there is most of
        local left = (have[o] or 0) - (ware[o] or 0)
        if left >= need and (not best or left > (have[best] or 0) - (ware[best] or 0)) then best = o end
      end
      if best then
        ware[best] = (ware[best] or 0) + need
      else
        local sub
        for _, o in ipairs(options) do -- not there: is it to be made?
          sub = sub or H.step(c, o, need * times - (have[o] or 0), have, on, dead)
        end
        if not sub then able = false break end
        first = first or sub
      end
    end
    if able and first then return first end
    if able and next(ware) then
      for o, need in pairs(ware) do times = math.min(times, math.floor(have[o] / need)) end
      return { by = by, item = item, count = count, times = times, ware = ware }
    end
  end
  dead[item] = true
end

-- What the builders that stand still lack, beyond what lies in the chests: { { item, n } }.
local function wanted(c, have)
  local out, now = {}, colony.seconds(tnx.calendar.get())
  for _, b in ipairs(c.buildings) do
    if b.missing and b.job and now - (b.asked or 0) < STUCK then
      for item, n in pairs(b.missing) do
        if n > (have[item] or 0) then out[#out + 1] = { item, n - (have[item] or 0) } end
      end
    end
  end
  table.sort(out, function(p, q) return p[1] < q[1] end)
  return out
end

local function make(c, b, k, s)
  local ware = {}
  for item, n in pairs(s.ware) do ware[item] = n * s.times end
  if not take(c, k, ware) then return false end
  if put(c, b, s.item, s.count * s.times) then return true end
  for item, n in pairs(ware) do put(c, b, item, n) end -- every chest is full
  return false
end

-- What a carpenter or a smith has to do now, or nil.
function H.next_for(trade, c, have)
  local dead = {}
  for _, w in ipairs(wanted(c, have)) do
    local s = H.step(c, w[1], w[2], have, nil, dead)
    if s and s.by == trade then return s end
  end
end

local function carpenter(c, b)
  local have, k = stock(c)
  local s = H.next_for("carpenter", c, have)
  return s and make(c, b, k, s)
end

-- Every recipe that makes a bar of metal of something in a furnace.
local bars
local function smelting()
  if bars then return bars end
  bars = {}
  for _, r in ipairs(tnx.recipes.list({ type = "smelting" })) do
    if maker(r) and (tnx.world.has_tag(r.result.item, "#base:ingots") or r.result.item:find("_ingot$")) then bars[#bars + 1] = r end
  end
  return bars
end

local function smith(c, b)
  local have, k = stock(c)
  local s = H.next_for("smith", c, have)
  if not s then -- the bar there is least of
    for _, r in ipairs(smelting()) do
      local n = have[r.input] or 0
      if n > 0 and H.allowed(c, r) and (not s or (have[r.result.item] or 0) < (have[s.item] or 0)) then
        s = { item = r.result.item, count = r.result.count or 1, times = math.min(n, BATCH), ware = { [r.input] = 1 } }
      end
    end
  end
  if not s then
    for item, n in pairs(KEEP) do
      s = s or (have[item] or 0) < n and H.step(c, item, 1, have) or nil
    end
  end
  return s and make(c, b, k, s)
end

local function place_of(c, b) return c.id .. "/" .. b.x .. "," .. b.y .. "," .. b.z end

local function herder(c, b)
  local kinds = {}
  for _, id in ipairs(HERD) do
    for _ = 1, b.herd and b.herd[id] or 0 do kinds[#kinds + 1] = id end
  end
  if #kinds == 0 then return end
  local have, k = stock(c)
  local gives = GIVES[kinds[math.random(#kinds)]]
  local g = gives[math.random(#gives)]
  local ware = { [FEED] = 1 }
  if g[1] == "base:milk_bucket" then
    if (have["base:bucket"] or 0) > 0 then ware["base:bucket"] = 1 else g = gives[1] end
  end
  return make(c, b, k, { item = g[1], count = g[2], times = 1, ware = ware })
end

-- What bites: the fish of Nordic Farming, or ours without it.
function H.fish()
  local all, sum = {}, 0
  for id, weight in pairs(FISH) do
    if tnx.items.exists(id) then all[#all + 1], sum = { id, weight }, sum + weight end
  end
  local r = math.random() * sum
  for _, f in ipairs(all) do
    r = r - f[2]
    if r <= 0 then return f[1] end
  end
  return P .. "raw_fish"
end

local function fisher(c, b) return put(c, b, H.fish(), 1) end

local DO = { smith = smith, carpenter = carpenter, herder = herder, fisher = fisher }
H.ROUND = ROUND

-- Someone at work for `dt` seconds at building `b` (`l`: what is known of the figure). True when something was made.
function H.work(c, b, trade, l, dt)
  if not DO[trade] or not b then return end
  l.toil = math.min((l.toil or 0) + dt, 2 * ROUND[trade])
  if l.toil < ROUND[trade] or #c.chests == 0 then return end
  l.toil = l.toil - ROUND[trade]
  return DO[trade](c, b)
end

-- What the herders and the fishers made in `dt` seconds of work nobody saw: goes into `made`, and the wheat out of it.
-- shortcut: only meat, wool and one kind of fish; the smith and the carpenter wait, as the builder does
function H.unseen(c, at_work, dt, have, made)
  local fish = math.floor((at_work.fisher or 0) * dt / ROUND.fisher)
  if fish > 0 then
    local item = H.fish()
    made[item] = (made[item] or 0) + fish
  end
  local n = math.min(math.floor((at_work.herder or 0) * dt / ROUND.herder), have[FEED] or 0)
  if n > 0 then
    made[FEED] = (made[FEED] or 0) - n
    made["base:raw_meat"] = (made["base:raw_meat"] or 0) + n
    made["base:wool"] = (made["base:wool"] or 0) + math.floor(n / 3)
  end
end

-- The animals in the pen of a barn: one more now and then until it is full, and back into the pen with one that got out.
-- They are owned by the player, so the game keeps them when nobody is near.
function H.barn(c, b)
  local plan = buildings.plan(b)
  if not plan or not plan.field or tnx.rules.get("mobs_passive") == false then return end
  local x0, y0, z0, x1, _, z1 = buildings.span(b, plan.field)
  local x, z = (x0 + x1 + 1) / 2, (z0 + z1 + 1) / 2
  for _, m in ipairs(tnx.mobs.list()) do
    if m.data and m.data.nc_barn == place_of(c, b) and (m.x < x0 or m.x > x1 + 1 or m.z < z0 or m.z > z1 + 1) then tnx.mobs.teleport(m.uid, x, y0 + 0.1, z) end
  end
  local now = colony.seconds(tnx.calendar.get())
  if now < (b.born or 0) or not tnx.world.get_block(math.floor(x), y0 - 1, math.floor(z)) then return end
  b.herd = b.herd or {}
  for i = 1, 2 * b.level + 1 do
    local id = HERD[(i - 1) % #HERD + 1]
    if (b.herd[id] or 0) < math.ceil(i / #HERD) then
      tnx.mobs.spawn(id, x, y0 + 0.1, z, { data = { nc_barn = place_of(c, b) } })
      return
    end
  end
end

local function herd(e, by)
  for _, c in pairs(e.data and e.data.nc_barn and colony.all() or {}) do
    for _, b in ipairs(c.buildings) do
      if place_of(c, b) == e.data.nc_barn then
        b.herd = b.herd or {}
        b.herd[e.id] = math.max((b.herd[e.id] or 0) + by, 0)
        if by < 0 then b.born = colony.seconds(tnx.calendar.get()) + BORN end
        colony.save(c)
        return c
      end
    end
  end
end
tnx.on("mob_spawned", function(e)
  if e.mod ~= "nordic_colonies" then return end
  local c = herd(e, 1)
  if c then tnx.entities.set_owner("mob:" .. e.uid, "player:" .. c.owner) end
end)
tnx.on("mob_killed", function(e) herd(e, -1) end)
tnx.on("mob_removed", function(e) herd(e, -1) end)

return H
