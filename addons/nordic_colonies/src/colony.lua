-- The colonies: where the town hall stands, the land around it (an area that only the owner builds in) and the beds and chests on that land.
local P = "nordic_colonies:"
local M = "mod.nordic_colonies."
local C = { TOWNHALL = P .. "townhall" }
local DOWN, UP = 16, 48 -- the land: blocks below and above the town hall
local LAND = { [0] = 32, 40, 48, 64 } -- and to each side: when it is founded, and with the town hall built to level 1, 2 and 3
local WIDEST = LAND[#LAND]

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

local function radius(c) return c.r or LAND[0] end
C.radius = radius

local function inside(c, x, y, z)
  local r = radius(c)
  return math.abs(x - c.x) <= r and math.abs(z - c.z) <= r and y >= c.y - DOWN and y <= c.y + UP
end

-- How far from the edge of the land x, z is (0 on the land).
function C.away(c, x, z)
  local r = radius(c)
  return (math.max(math.abs(x - c.x) - r, 0) ^ 2 + math.max(math.abs(z - c.z) - r, 0) ^ 2) ^ 0.5
end

local function corners(c)
  local r = radius(c)
  return { x = c.x - r, y = c.y - DOWN, z = c.z - r }, { x = c.x + r, y = c.y + UP, z = c.z + r }
end

-- The town hall is built to `level`: the land grows (never shrinks). Beds and chests are kept in the colony when they are set
-- down, so those that stood on the new land before do not count, as when the colony was founded.
function C.grow(c, level)
  local r = LAND[math.min(level, #LAND)]
  if r <= radius(c) then return end
  c.r = r
  local from, to = corners(c)
  tnx.areas.update(c.area, { from = from, to = to })
  C.save(c)
  tnx.players.message(c.owner, M .. "land_grown", { size = r * 2 + 1 })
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
  for _, c in pairs(all) do
    if math.max(math.abs(e.x - c.x), math.abs(e.z - c.z)) <= 2 * WIDEST then return M .. "too_close" end -- the lands would overlap when both are full grown
  end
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

local function chest(block) return type(block) == "string" and block:sub(1, 10) == "base:chest" end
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
  for _, e in ipairs(tnx.extensions.list("nordic_colonies:workplace")) do ids[#ids + 1] = e.data.block end
  tnx.on("block_changed", block_changed, { blocks = ids })
end

return C
