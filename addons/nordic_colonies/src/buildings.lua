-- The buildings of a colony. The player sets down a building site where the door shall be and picks a building; the builder
-- (a citizen) takes the order from the job board of the game, fetches the materials from the chests of the colony and builds.
-- An upgrade is ordered from the town hall, and only what differs from the level that stands there is built.
local P = "nordic_colonies:"
local M = "mod.nordic_colonies."
local colony = require("colony")
local front = require("plans") -- structure id -> blocks from the anchor (the back wall) out to the door
local B = {}
B.SITE = P .. "site"
B.BOARD = P .. "build" -- shortcut: one board for all colonies, and a builder takes the nearest order; a board for each colony when two colonies can lie close
B.KIND = P .. "build"
local OWN = { "townhall", "residence", "builder", "warehouse", "forester", "farm", "mine" }

-- What can be built: ours, and what other addons put in the register nordic_colonies:building (`levels` are their structures,
-- lowest first, all with the same anchor; `front` is how many blocks the door lies in front of the anchor, 6 without it).
function B.kinds()
  local out = {}
  for _, k in ipairs(OWN) do
    out[#out + 1] = { id = k, levels = { P .. k .. "_1", P .. k .. "_2", P .. k .. "_3" }, name_key = M .. "building." .. k }
  end
  for _, e in ipairs(tnx.extensions.list(P .. "building")) do
    out[#out + 1] = { id = e.id, levels = e.data.levels, name_key = e.data.name_key or e.id, front = e.data.front }
  end
  return out
end

function B.kind(id)
  for _, k in ipairs(B.kinds()) do
    if k.id == id then return k end
  end
end

-- How many builders the colony keeps: one, and one more for each builder's hut that stands.
function B.builders(c)
  local n = 1
  for _, b in ipairs(c.buildings) do
    if b.kind == "builder" and b.level > 0 then n = n + 1 end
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

-- A new building with its door at x, y, z (the building site), its back away from the player.
function B.order(c, kind, x, y, z, player)
  local k = B.kind(kind)
  if not k then return end
  local dx, dz = 0, 1
  for _, p in ipairs(tnx.players.list()) do
    if p.id == player and p.x then dx, dz = p.x - (x + 0.5), p.z - (z + 0.5) end
  end
  -- the quarter turn that points the front of the structure (+z) at the player, as the game turns structures
  local rot, fx, fz
  if math.abs(dz) >= math.abs(dx) then
    rot, fx, fz = dz >= 0 and 0 or 2, 0, dz >= 0 and 1 or -1
  else
    rot, fx, fz = dx < 0 and 1 or 3, dx < 0 and -1 or 1, 0
  end
  local d = k.front or front[k.levels[1]] or 6
  local b = { kind = kind, level = 0, x = x - fx * d, y = y, z = z - fz * d, rot = rot }
  if colony.at(b.x, b.y, b.z) ~= c then return tnx.players.message(player, M .. "site_outside") end
  c.buildings[#c.buildings + 1] = b
  post(c, b, k)
  tnx.players.message(player, M .. "ordered")
end

-- The next level of building number i.
function B.upgrade(c, i, player)
  local b = c.buildings[i]
  local k = b and B.kind(b.kind)
  if not k or b.job or (b.level >= #k.levels and not b.lacks) then return end
  post(c, b, k, b.lacks ~= nil)
  b.lacks = nil
  tnx.players.message(player, M .. "ordered")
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
  b.want, b.missing, b.lacks, b.skipped, b.again, b.last, b.fails = nil, nil, b.skipped, nil, nil, nil, nil
  colony.save(c)
  if b.lacks then return tnx.players.message(c.owner, M .. "built_lacking") end
  tnx.players.message(c.owner, M .. (b.kind:find(":") and "built" or "built_" .. b.kind), { level = b.level }) -- a text for each of ours: a name cannot be put into a text
end)

-- Going over a level again, the builder cannot get to work (no way there, time and again): it is given up, and the town hall
-- shows what the house lacks, so that it does not stand as "being built" for ever.
tnx.on("job_released", function(e)
  local c, b = of_job(e.job)
  if not c or not b.again or (e.reason ~= "no_path" and e.reason ~= "timeout" and e.reason ~= "stuck") then return end
  b.fails = (b.fails or 0) + 1
  if b.fails < 3 then return end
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
  b.missing = e.missing
  if first then tnx.players.message(c.owner, M .. "needs_material") end
end)

-- The chests of the colony are the stores the builder fetches from.
colony.on_chest = function(c, key, there)
  local at = colony.place(key)
  local pos = { x = math.floor(at.x), y = at.y, z = math.floor(at.z) }
  if there then tnx.jobs.add_store(B.BOARD, pos) else tnx.jobs.remove_store(B.BOARD, pos) end
end

function B.forget(c)
  for _, b in ipairs(c.buildings) do
    if b.job then tnx.jobs.cancel(b.job) end
  end
  for _, key in ipairs(c.chests) do colony.on_chest(c, key, false) end
end

return B
