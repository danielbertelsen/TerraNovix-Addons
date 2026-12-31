-- The colonies: where the town hall stands, the land around it (an area that only the owner builds in) and the beds and chests on that land.
local P = "nordic_colonies:"
local M = "mod.nordic_colonies."
local C = { TOWNHALL = P .. "townhall" }
local DOWN, UP = 16, 48 -- the land: blocks below and above the town hall
local LAND = { [0] = 32, 40, 48, 64 } -- and to each side: when it is founded, and with the town hall built to level 1, 2 and 3
local WIDEST = LAND[#LAND]
local MOST = 128 -- the farthest the buildings at the edge can push it, from the town hall

local all = {} -- id -> { id, owner, name, x, y, z, area, beds = { "x,y,z", ... }, chests = { "x,y,z", ... }, people = { { n, name, sex, needs } }, serial }

-- One saved value holds 32 KiB, and 200 citizens are more than that: the colony is saved without its people, and the people in
-- parts of PART under their own keys.
local PART = 16
local told = {} -- colony id -> the reason the owner was last told of

local function set(c, key, value)
  local r = tnx.data.set(key, value)
  if not r or r.ok ~= false then return true end
  print("nordic_colonies: ERROR colony " .. c.id .. " was not saved (" .. key .. "): " .. tostring(r.reason))
  if told[c.id] ~= r.reason then -- or it is lost in the next load without a word
    told[c.id] = r.reason
    tnx.players.message(c.owner, M .. "save_failed", { reason = tostring(r.reason) })
  end
  return false
end

-- `i`: only the part with citizen number `i` in the list (their sack or needs changed); without it everything.
function C.save(c, i)
  local parts = math.ceil(#c.people / PART)
  for p = i and math.ceil(i / PART) or 1, i and math.ceil(i / PART) or parts do
    local part = {}
    for n = (p - 1) * PART + 1, math.min(p * PART, #c.people) do part[#part + 1] = c.people[n] end
    set(c, "people:" .. c.id .. ":" .. p, part)
  end
  if i then return end
  for p = parts + 1, c.parts or 0 do tnx.data.remove("people:" .. c.id .. ":" .. p) end -- fewer people than last time
  local head = {}
  for k, v in pairs(c) do
    if k ~= "people" then head[k] = v end
  end
  head.parts = parts
  if set(c, "colony:" .. c.id, head) then c.parts, told[c.id] = parts, nil end
end

function C.load()
  all = {}
  for _, k in ipairs(tnx.data.keys()) do
    local c = k:sub(1, 7) == "colony:" and tnx.data.get(k)
    if c then
      c.beds, c.chests, c.people, c.buildings, c.machines = c.beds or {}, c.chests or {}, c.people or {}, c.buildings or {}, c.machines or {}
      for p = 1, c.parts or 0 do
        for _, who in ipairs(tnx.data.get("people:" .. c.id .. ":" .. p) or {}) do c.people[#c.people + 1] = who end
      end
      all[c.id] = c
    end
  end
end

function C.all() return all end

-- Seconds since the world was made, by its own clock (`t`: calendar.get()).
function C.seconds(t) return (t.day + t.time) * t.day_length end

-- The land: x0, z0, x1, z1. A square round the town hall, and what the buildings at its edge have added (`c.wide`).
local function land(c)
  local r, w = c.r or LAND[0], c.wide
  if not w then return c.x - r, c.z - r, c.x + r, c.z + r end
  return math.min(c.x - r, w[1]), math.min(c.z - r, w[2]), math.max(c.x + r, w[3]), math.max(c.z + r, w[4])
end
C.land = land

local function inside(c, x, y, z)
  local x0, z0, x1, z1 = land(c)
  return x >= x0 and x <= x1 and z >= z0 and z <= z1 and y >= c.y - DOWN and y <= c.y + UP
end

-- How far from the edge of the land x, z is (0 on the land).
function C.away(c, x, z)
  local x0, z0, x1, z1 = land(c)
  return (math.max(x0 - x, x - x1, 0) ^ 2 + math.max(z0 - z, z - z1, 0) ^ 2) ^ 0.5
end

local function corners(c)
  local x0, z0, x1, z1 = land(c)
  return { x = x0, y = c.y - DOWN, z = z0 }, { x = x1, y = c.y + UP, z = z1 }
end

-- How far it is from the town hall to the edge of the land the way dx, dz (of length 1).
function C.edge(c, dx, dz)
  local x0, z0, x1, z1 = land(c)
  local x = dx > 0 and (x1 - c.x) / dx or dx < 0 and (x0 - c.x) / dx or math.huge
  local z = dz > 0 and (z1 - c.z) / dz or dz < 0 and (z0 - c.z) / dz or math.huge
  return math.min(x, z)
end

-- Whether another colony than `c` has land in x0, z0, x1, z1, or will have with its town hall full grown.
local function taken(c, x0, z0, x1, z1)
  for _, o in pairs(all) do
    local a0, b0, a1, b1 = land(o)
    a0, b0, a1, b1 = math.min(a0, o.x - WIDEST), math.min(b0, o.z - WIDEST), math.max(a1, o.x + WIDEST), math.max(b1, o.z + WIDEST)
    if o ~= c and x0 <= a1 and x1 >= a0 and z0 <= b1 and z1 >= b0 then return true end
  end
end

-- The new land is guarded too. Beds and chests are kept in the colony when they are set down, so those that stood on it before
-- do not count, as when the colony was founded.
local function grown(c)
  local from, to = corners(c)
  tnx.areas.update(c.area, { from = from, to = to })
  C.save(c)
  tnx.players.message(c.owner, M .. "land_grown", { width = to.x - from.x + 1, depth = to.z - from.z + 1 })
end

-- The town hall is built to `level`: the land grows (never shrinks).
function C.grow(c, level)
  local r = LAND[math.min(level, #LAND)]
  if r <= (c.r or LAND[0]) then return end
  c.r = r
  grown(c)
end

-- A building stands at x, z: the land reaches `n` blocks out from it, but no more than MOST from the town hall and not into the
-- land of another colony.
function C.reach(c, x, z, n)
  local x0, z0, x1, z1 = land(c)
  local w = { math.max(math.min(x0, x - n), c.x - MOST), math.max(math.min(z0, z - n), c.z - MOST),
    math.min(math.max(x1, x + n), c.x + MOST), math.min(math.max(z1, z + n), c.z + MOST) }
  if w[1] == x0 and w[2] == z0 and w[3] == x1 and w[4] == z1 or taken(c, w[1], w[2], w[3], w[4]) then return end
  c.wide = w
  grown(c)
end

-- The colony whose land the cell is on.
function C.at(x, y, z)
  for _, c in pairs(all) do
    if inside(c, x, y, z) then return c end
  end
end

-- "x,y,z" of a bed or a chest as a place (the middle of the cell).
function C.place(key)
  local x, y, z = (key or ""):match("^(-?%d+),(-?%d+),(-?%d+)$")
  return x and { x = x + 0.5, y = y + 0, z = z + 0.5 }
end

-- The same as the whole numbers x, y, z of the cell.
function C.cell(key)
  local at = C.place(key)
  return math.floor(at.x), at.y, math.floor(at.z)
end

function C.of(player)
  for _, c in pairs(all) do
    if c.owner == player then return c end
  end
end

-- Why a town hall cannot stand here (a language key), or nil.
local function refused(e)
  if C.of(e.player) then return M .. "has_colony" end
  if taken(nil, e.x - WIDEST, e.z - WIDEST, e.x + WIDEST, e.z + WIDEST) then return M .. "too_close" end
end

local function found(e)
  local id = (tnx.data.get("next") or 0) + 1
  tnx.data.set("next", id)
  local c = { id = id, owner = e.player, name = "", x = e.x, y = e.y, z = e.z, beds = {}, chests = {}, people = {}, buildings = {}, machines = {}, serial = 0 }
  local from, to = corners(c)
  c.area = tnx.areas.create("player:" .. e.player, { name_key = M .. "area", protect = { "build", "break", "open" }, from = from, to = to })
  all[id] = c
  C.save(c)
  tnx.players.message(e.player, M .. "founded", { size = LAND[0] * 2 + 1 })
end

-- The hooks citizens.lua sets: the colony is gone, a bed is gone.
C.on_removed = function() end
C.is_machine = function() return false end -- work.lua: a block another addon has named as a workplace

local function remove(c)
  C.on_removed(c)
  if c.area then tnx.areas.remove(c.area) end
  all[c.id] = nil
  tnx.data.remove("colony:" .. c.id)
  for p = 1, c.parts or 0 do tnx.data.remove("people:" .. c.id .. ":" .. p) end
  tnx.players.message(c.owner, M .. "removed")
end

local stores = {} -- block -> true: what other addons say is a chest too (the tag tnx:chest: drawers, large storage)
local function chest(block)
  return type(block) == "string" and (block:sub(1, 10) == "base:chest" or stores[(block:gsub("_r[nesw]$", ""))] == true)
end
local function bed_foot(block) return block == "base:bed" or (type(block) == "string" and block:sub(1, 10) == "base:bed_f") end

tnx.on("before_block_change", function(e)
  if e.new ~= C.TOWNHALL or e.player == 0 or (e.frame or 0) ~= 0 then return end
  local why = refused(e)
  if why then
    tnx.players.message(e.player, why)
    return { cancel = true, reason = why }
  end
end)

local function block_changed(e)
  if (e.frame or 0) ~= 0 then return end
  if e.new == C.TOWNHALL and e.player ~= 0 then return found(e) end
  local c = C.at(e.x, e.y, e.z)
  if not c then return end
  if e.old == C.TOWNHALL and e.x == c.x and e.y == c.y and e.z == c.z then return remove(c) end
  local key = e.x .. "," .. e.y .. "," .. e.z
  for list, is in pairs({ beds = bed_foot, chests = chest, machines = C.is_machine }) do -- the beds and the chests on the land are kept in the colony
    if is(e.new) and not is(e.old) then
      c[list][#c[list] + 1] = key
      C.save(c)
      if list == "chests" and C.on_chest then C.on_chest(c, key, true) end
    elseif is(e.old) and not is(e.new) then
      for i, b in ipairs(c[list]) do
        if b == key then table.remove(c[list], i) break end
      end
      C.save(c)
      if list == "chests" and C.on_chest then C.on_chest(c, key, false) end
    end
  end
end

-- Called at world_started: only then have all the addons named their workplaces. The game leaves every other block out before Lua,
-- which counts when an explosion takes hundreds of thousands.
function C.listen()
  local ids = { C.TOWNHALL, "base:bed*", "base:chest*" }
  for _, b in ipairs(tnx.blocks.list({ tag = "tnx:chest" })) do
    stores[(b.id:gsub("_r[nesw]$", ""))] = true
    ids[#ids + 1] = b.id .. "*"
  end
  for _, e in ipairs(tnx.extensions.list("nordic_colonies:workplace")) do ids[#ids + 1] = e.data.block end
  tnx.on("block_changed", block_changed, { blocks = ids })
end

return C
