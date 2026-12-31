-- The buildings of a colony. The player sets down a building site where the door shall be and picks a building; the builder
-- (a citizen) takes the order from the job board of the game, fetches the materials from the chests of the colony and builds.
-- An upgrade is ordered from the town hall, and only what differs from the level that stands there is built.
local P = "nordic_colonies:"
local M = "mod.nordic_colonies."
local colony = require("colony")
local research = require("research")
local plans = require("plans") -- structure id -> { front (blocks from the anchor at the back wall out to the door), box, field, dig }
local B = {}
B.SITE = P .. "site"
B.BOARD = P .. "build" -- shortcut: one board for all colonies, and a builder takes the nearest order; a board for each colony when two colonies can lie close
B.KIND = P .. "build"
local EDGE, TOWER = 16, 24 -- the land reaches so far out from a building, and from a tower with 8 more for each level
local OWN = { "townhall", "residence", "builder", "warehouse", "forester", "farm", "kitchen", "mine", "watchtower", "smithy", "workshop", "barn", "fishery", "school", "university", "wall", "wall_corner", "wall_gate", "wall_tower" }

-- What can be built: ours, and what other addons put in the register nordic_colonies:building (`levels` are their structures,
-- lowest first, all with the same anchor; `front` is how many blocks the door lies in front of the anchor, 6 without it).
-- Read once: it is asked for every log and every chest of a town.
local kinds, by_id
function B.kinds()
  if kinds then return kinds end
  local out = {}
  for _, k in ipairs(OWN) do
    out[#out + 1] = { id = k, levels = { P .. k .. "_1", P .. k .. "_2", P .. k .. "_3" }, name_key = M .. "building." .. k }
  end
  for _, e in ipairs(tnx.extensions.list(P .. "building")) do
    out[#out + 1] = { id = e.id, levels = e.data.levels, name_key = e.data.name_key or e.id, front = e.data.front }
  end
  kinds, by_id = out, {}
  for _, k in ipairs(out) do by_id[k.id] = k end
  return out
end

function B.kind(id)
  if not by_id then B.kinds() end
  return by_id[id]
end

-- The pieces of the town wall fit each other: 7 blocks square round the anchor, set side by side.
B.PIECE = 7
function B.is_wall(kind) return kind:sub(1, 4) == "wall" end

-- What pack.py wrote of the level that stands (nil for a building of another addon or one not built yet).
function B.plan(b)
  local k = B.kind(b.kind)
  return k and plans[(k.levels[b.level] or ""):sub(#P + 1)]
end

-- A place given in blocks from the anchor (x to the right, z to the front), as the game turns structures.
function B.world(b, dx, dy, dz)
  local r = b.rot
  local x = r == 0 and dx or r == 1 and -dz or r == 2 and -dx or dz
  local z = r == 0 and dz or r == 1 and dx or r == 2 and -dz or -dx
  return b.x + x, b.y + dy, b.z + z
end

-- Two corners from the anchor as a box in the world: x0, y0, z0, x1, y1, z1 with the lowest first.
function B.span(b, s)
  local x0, y0, z0 = B.world(b, s[1], s[2], s[3])
  local x1, y1, z1 = B.world(b, s[4], s[5], s[6])
  return math.min(x0, x1), math.min(y0, y1), math.min(z0, z1), math.max(x0, x1), math.max(y0, y1), math.max(z0, z1)
end

-- The building that x, y, z lies in, or nil.
function B.at(c, x, y, z)
  for i, b in ipairs(c.buildings) do
    local p = B.plan(b)
    if p then
      local x0, y0, z0, x1, y1, z1 = B.span(b, p.box)
      if x >= x0 and x <= x1 and y >= y0 and y <= y1 and z >= z0 and z <= z1 then return b, i end
    end
  end
end

-- How many builders the colony keeps: one, and as many more as the level of each builder's hut.
function B.builders(c)
  local n = 1
  for _, b in ipairs(c.buildings) do
    if b.kind == "builder" then n = n + b.level end
  end
  return n
end

-- `again`: the level that stands is gone over once more (blocks the builder could not set are still lacking).
local function post(c, b, k, again)
  b.want, b.missing = again and b.level or b.level + 1, nil
  b.job = tnx.jobs.post({ board = B.BOARD, kind = B.KIND, x = b.x, y = b.y, z = b.z, build = k.levels[b.want], rotation = b.rot,
    reach = 10, -- the anchor lies in the back wall once a level stands, and the builder walks to each block: near is enough
    -- the floor of our buildings takes the place of the ground, so the site is cleared; an upgrade builds only what differs
    options = { clear = true, foundation = "base:stone", from = k.levels[b.want - 1] },
    data = { colony = c.id } })
  colony.save(c)
end

-- Whether there is water to fish in (or ice) near x, y, z.
function B.water(x, y, z)
  local n = 0
  for id, count in pairs((tnx.world.scan(x - 16, y - 6, z - 16, x + 16, y + 2, z + 16) or {}).counts or {}) do
    if id:find("^base:water") or id == "base:ice" then n = n + count end
  end
  return n >= 30
end

-- The quarter turn that points the front of a building (+z in its file) from its door at x, z to the player.
function B.facing(player, x, z)
  local dx, dz = 0, 1
  for _, p in ipairs(tnx.players.list()) do
    if p.id == player and p.x then dx, dz = p.x - (x + 0.5), p.z - (z + 0.5) end
  end
  if math.abs(dz) >= math.abs(dx) then return dz >= 0 and 0 or 2 end
  return dx < 0 and 1 or 3
end

-- A new building of this kind with its door at x, y, z and its front that way: not in the colony yet.
function B.new(kind, x, y, z, rot)
  local k = B.kind(kind)
  local d = k.front or (plans[k.levels[1]:sub(#P + 1)] or {}).front or 6
  local b = { kind = kind, level = 0, x = x, y = y, z = z, rot = rot }
  b.x, b.y, b.z = B.world(b, 0, 0, -d)
  return b
end

-- The cell one stands in on the ground at x, z, looked for a few blocks up and down from y, or nil.
-- shortcut: plants and trees are known by their names, until an addon can ask the game whether a block is solid.
local PLANTS = { "air", "water", "tall_grass", "flower", "fern", "bush", "leaves", "log", "needle", "mushroom", "reed" }
local function ground(x, y, z)
  for h = y + 4, y - 4, -1 do
    local b, open = tnx.world.get_block(x, h - 1, z) or "air", false
    for _, name in ipairs(PLANTS) do open = open or b:find(name, 1, true) ~= nil end
    if not open then return h < y + 4 and h or nil end -- nil: still inside the hill
  end
end

-- The next piece of a wall after `b`, which was set going the way `dx`, `dz`: where its anchor is, and the way it goes. A corner
-- comes from one of its arms (to the left and to the front in its file) and goes on along the other.
-- It stands on the ground there, so the wall goes up and down with the land.
function B.after(b, dx, dz)
  if b.kind == "wall_corner" then
    local arms = {}
    for i, a in ipairs({ { -1, 0 }, { 0, 1 } }) do
      local x, _, z = B.world({ x = 0, y = 0, z = 0, rot = b.rot }, a[1], 0, a[2])
      arms[i] = { x, z }
    end
    local out = arms[1][1] == -dx and arms[1][2] == -dz and arms[2] or arms[2][1] == -dx and arms[2][2] == -dz and arms[1]
    if out then dx, dz = out[1], out[2] end
  end
  local x, z = b.x + dx * B.PIECE, b.z + dz * B.PIECE
  return { x = x, y = ground(x, b.y, z) or b.y, z = z, dx = dx, dz = dz }
end

-- Why the building cannot stand there (the key of a text), or nil.
function B.refused(c, b, x, y, z)
  local topic = research.lock(c, b.kind, 1)
  if topic then return "locked_" .. topic end
  if colony.at(b.x, b.y, b.z) ~= c then return "site_outside" end
  if b.kind == "fishery" and not B.water(x, y, z) then return "site_no_water" end
  local p = plans[B.kind(b.kind).levels[1]:sub(#P + 1)]
  if not p then return end
  local x0, y0, z0, x1, y1, z1 = B.span(b, p.box)
  for _, o in ipairs(c.buildings) do -- the builder clears the site: that must not be another building
    local k = B.kind(o.kind)
    local q = k and plans[(k.levels[math.max(o.want or o.level, 1)] or ""):sub(#P + 1)]
    if q then
      local a0, b0, c0, a1, b1, c1 = B.span(o, q.box)
      if x0 <= a1 and x1 >= a0 and y0 <= b1 and y1 >= b0 and z0 <= c1 and z1 >= c0 then return "site_overlap" end
    end
  end
end

-- Orders `b` (from B.new).
function B.order(c, b, player)
  c.buildings[#c.buildings + 1] = b
  post(c, b, B.kind(b.kind))
  tnx.players.message(player, M .. "ordered")
end

-- The next level of building number i.
function B.upgrade(c, i, player)
  local b = c.buildings[i]
  local k = b and B.kind(b.kind)
  if not k or b.job or (b.level >= #k.levels and not b.lacks) then return end
  local topic = not b.lacks and research.lock(c, b.kind, b.level + 1)
  if topic then return tnx.players.message(player, M .. "locked_" .. topic) end
  post(c, b, k, b.lacks ~= nil)
  b.lacks = nil
  tnx.players.message(player, M .. "ordered")
end

-- The next level of every piece of the wall that can have it.
function B.upgrade_walls(c, player)
  local n = 0
  for _, b in ipairs(c.buildings) do
    local k = B.is_wall(b.kind) and not b.job and B.kind(b.kind)
    if k and (b.lacks or b.level < #k.levels and not research.lock(c, b.kind, b.level + 1)) then
      post(c, b, k, b.lacks ~= nil)
      b.lacks, n = nil, n + 1
    end
  end
  if n > 0 then tnx.players.message(player, M .. "ordered_walls", { count = n }) end
end

local function of_job(job)
  for _, c in pairs(colony.all()) do
    for i, b in ipairs(c.buildings) do
      if b.job == job then return c, b, i end
    end
  end
end

tnx.on("job_done", function(e)
  if e.kind ~= B.KIND then return end
  local c, b = of_job(e.job)
  if not c then return end
  -- blocks the builder gave up (somebody stood there, or it could not reach them yet): the same order once or twice more,
  -- and what stands is passed by
  b.level, b.job = b.want, nil
  if b.skipped and (b.again or 0) < 2 then
    b.again, b.last, b.skipped, b.fails = (b.again or 0) + 1, b.skipped, nil, nil -- `last`: what to show if the next round never gets going
    return post(c, b, B.kind(b.kind), true)
  end
  -- still lacking after that: the house counts as built, the town hall shows what it lacks, and a press there tries again
  local plan = B.plan(b)
  if plan and plan.water then
    local x, y, z = B.world(b, plan.water[1], plan.water[2], plan.water[3])
    tnx.world.set_block(x, y, z, "base:water")
  end
  b.want, b.missing, b.lacks, b.skipped, b.again, b.last, b.fails = nil, nil, b.skipped, nil, nil, nil, nil
  colony.save(c)
  if b.kind == "townhall" then colony.grow(c, b.level) end
  colony.reach(c, b.x, b.z, (b.kind == "watchtower" or b.kind == "wall_tower") and TOWER + 8 * b.level or EDGE)
  if b.lacks then return tnx.players.message(c.owner, M .. "built_lacking") end
  tnx.players.message(c.owner, M .. (b.kind:find(":") and "built" or "built_" .. b.kind), { level = b.level }) -- a text for each of ours: a name cannot be put into a text
end)

tnx.on("npc_build_started", function(e) -- they got there
  local job = tnx.jobs.of("npc:" .. e.id)
  local _, b = of_job(job and job.id)
  if b and not b.again then b.fails = nil end
end)

-- Going over a level again, the builder cannot get to work (no way there, time and again): it is given up, and the town hall
-- shows what the house lacks, so that it does not stand as "being built" for ever.
tnx.on("job_released", function(e)
  local c, b = of_job(e.job)
  if not c or (e.reason ~= "no_path" and e.reason ~= "timeout" and e.reason ~= "stuck") then return end
  b.fails = (b.fails or 0) + 1
  if b.fails % 3 ~= 0 then return end
  if not b.again then -- a new building: the builder may be shut in somewhere, so they start again from the town hall
    tnx.entities.teleport({ npc = e.worker:sub(5) }, c.x + 0.5, c.y + 1.6, c.z + 0.5)
    if b.fails == 6 then tnx.players.message(c.owner, M .. "builder_no_path") end -- that did not help: the owner must look
    return
  end
  b.job, b.want, b.missing, b.lacks, b.skipped, b.again, b.fails = nil, nil, nil, b.skipped or b.last or {}, nil, nil, nil
  colony.save(c)
  tnx.jobs.cancel(e.job)
  tnx.players.message(c.owner, M .. "built_lacking")
end)

tnx.on("job_cancelled", function(e)
  local c, b, i = of_job(e.job)
  if not c then return end
  b.job, b.want, b.missing = nil, nil, nil
  if b.level == 0 then table.remove(c.buildings, i) end
  colony.save(c)
end)

tnx.on("npc_step_failed", function(e)
  local job = tnx.jobs.of("npc:" .. e.id)
  local _, b = of_job(job and job.id)
  if not b or e.block == "" then return end -- a block that could not be taken away is not shown
  b.skipped = b.skipped or {}
  b.skipped[e.block] = (b.skipped[e.block] or 0) + 1
end)

-- The builder lacks something that no chest of the colony has: the town hall shows what, and the owner is told once.
tnx.on("npc_needs_material", function(e)
  local job = tnx.jobs.of("npc:" .. e.id)
  local c, b = of_job(job and job.id)
  if not c or e.full or not next(e.missing or {}) then return end -- a full sack lacks nothing
  local first = not b.missing
  b.missing, b.asked = e.missing, colony.seconds(tnx.calendar.get())
  if first then tnx.players.message(c.owner, M .. "needs_material") end
end)

function B.forget(c)
  for _, b in ipairs(c.buildings) do
    if b.job then tnx.jobs.cancel(b.job) end
  end
  for _, key in ipairs(c.chests) do colony.on_chest(c, key, false) end -- work.lua: the chests are stores of the boards
end

return B
