-- The colonies: where the town hall stands, the land around it (an area that only the owner builds in) and the beds on that land.
local P = "nordic_colonies:"
local M = "mod.nordic_colonies."
local C = { TOWNHALL = P .. "townhall" }
local RADIUS, DOWN, UP = 32, 16, 48 -- the land: blocks from the town hall to each side, below and above

local all = {} -- id -> { id, owner, name, x, y, z, area, beds = { "x,y,z", ... }, people = { { n, name, sex } }, serial }

function C.save(c) tnx.data.set("colony:" .. c.id, c) end

function C.load()
  all = {}
  for _, k in ipairs(tnx.data.keys()) do
    local c = k:sub(1, 7) == "colony:" and tnx.data.get(k)
    if c then
      c.beds, c.people = c.beds or {}, c.people or {}
      all[c.id] = c
    end
  end
end

function C.all() return all end

local function inside(c, x, y, z, grow)
  local r = RADIUS + (grow or 0)
  return math.abs(x - c.x) <= r and math.abs(z - c.z) <= r and (grow or (y >= c.y - DOWN and y <= c.y + UP))
end

-- The colony whose land the cell is on.
function C.at(x, y, z)
  for _, c in pairs(all) do
    if inside(c, x, y, z) then return c end
  end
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
    if inside(c, e.x, e.y, e.z, RADIUS) then return M .. "too_close" end -- the lands would overlap
  end
end

local function found(e)
  local id = (tnx.data.get("next") or 0) + 1
  tnx.data.set("next", id)
  local c = { id = id, owner = e.player, name = "", x = e.x, y = e.y, z = e.z, beds = {}, people = {}, serial = 0 }
  c.area = tnx.areas.create("player:" .. e.player, { name_key = M .. "area", protect = { "build", "break", "open" },
    from = { x = e.x - RADIUS, y = e.y - DOWN, z = e.z - RADIUS }, to = { x = e.x + RADIUS, y = e.y + UP, z = e.z + RADIUS } })
  all[id] = c
  C.save(c)
  tnx.players.message(e.player, M .. "founded", { size = RADIUS * 2 + 1 })
end

-- The hooks citizens.lua sets: the colony is gone, a bed is gone.
C.on_removed = function() end

local function remove(c)
  C.on_removed(c)
  if c.area then tnx.areas.remove(c.area) end
  all[c.id] = nil
  tnx.data.remove("colony:" .. c.id)
  tnx.players.message(c.owner, M .. "removed")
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

tnx.on("block_changed", function(e)
  if (e.frame or 0) ~= 0 then return end
  if e.new == C.TOWNHALL and e.player ~= 0 then return found(e) end
  local c = C.at(e.x, e.y, e.z)
  if not c then return end
  if e.old == C.TOWNHALL and e.x == c.x and e.y == c.y and e.z == c.z then return remove(c) end
  local key = e.x .. "," .. e.y .. "," .. e.z
  if bed_foot(e.new) and not bed_foot(e.old) then
    c.beds[#c.beds + 1] = key
    C.save(c)
  elseif bed_foot(e.old) and not bed_foot(e.new) then
    for i, b in ipairs(c.beds) do
      if b == key then table.remove(c.beds, i) break end
    end
    C.save(c)
  end
end)

return C
