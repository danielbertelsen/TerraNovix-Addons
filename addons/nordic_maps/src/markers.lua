-- Nordic Maps: everything that is a mark on the maps. `snapshot` reads the world once per round, `list` picks what one player may see.
local R = require("rules")
local M = "nordic_maps:"
local K = {}
local COLOR = {}
for _, l in ipairs(R.layers) do COLOR[l.id] = l.color end
local BOAT = "#5ec8ff"
-- Where the villages of other addons have their middle. Looked up near the players and remembered with the world: a search is dear.
local VILLAGES = { "nordic_villages:well_square" }
local VILLAGE_REACH, VILLAGE_STEP = 384, 128 -- blocks: how far around a player, and how far the player walks between each time

local hostile -- [animal id] = true
local looked = {} -- [player] = where the player stood when the villages were looked up

local known -- ["<x>:<z>"] = { x, z }: the villages somebody has been near

local function is_hostile(id)
  if not hostile then
    hostile = {}
    for _, t in ipairs(tnx.mobs.types({ tag = "#hostile" })) do hostile[t.id] = true end
  end
  return hostile[id]
end

function K.snapshot()
  local s = { players = tnx.players.list(), things = {} }
  local function add(layer, id, e, color, shape, text)
    s.things[#s.things + 1] = { layer = layer, id = id, x = math.floor(e.x), z = math.floor(e.z), frame = e.frame or 0, color = color or COLOR[layer], shape = shape or "dot", text = text }
  end
  for _, m in ipairs(tnx.mobs.list()) do
    if m.npc then
      add("people", "mob:" .. m.uid, m)
    elseif not m.ent then
      add(is_hostile(m.id) and "enemies" or "animals", "mob:" .. m.uid, m)
    end
  end
  for _, g in ipairs(tnx.subgrids.list()) do
    local tag = g.tag or ""
    if not g.spin and not tag:find("bogie") then -- not the wheels under a train, nor a windmill
      add("vehicles", "grid:" .. g.id, g, (tag:find("boat") or g.mod:find("boat")) and BOAT or nil, "square")
    end
  end
  return s
end

local function find_villages(p)
  known = known or tnx.data.get("villages") or {}
  local at = looked[p.id]
  if (p.frame or 0) ~= 0 or at and math.abs(p.x - at.x) + math.abs(p.z - at.z) < VILLAGE_STEP then return known end
  looked[p.id] = { x = p.x, z = p.z }
  local new
  for _, id in ipairs(VILLAGES) do
    local ok, found = pcall(tnx.structures.find, p.x, p.z, VILLAGE_REACH, { id = id, pieces = false, limit = 16 })
    for _, s in ipairs(ok and found or {}) do -- (not ok: a world without a generator)
      local key = s.x .. ":" .. s.z
      if not known[key] then known[key], new = { x = s.x, z = s.z }, true end
    end
  end
  if new then tnx.data.set("villages", known) end
  return known
end

function K.forget(player) looked[player] = nil end

-- The player's waypoints and what other addons mark, in the player's world. Those in layers the player has turned off are not in it.
function K.waypoints(player, frame)
  local out = {}
  for _, m in ipairs(tnx.map.visible("player:" .. player)) do
    if (m.pos.frame or 0) == frame then out[#out + 1] = m end
  end
  return out
end

local function text_of(m) return m.label_key ~= "" and m.label_key or m.label end

-- The marks for the map of player `p` (a row of players.list), at most `most`. `reach`: only what is that near (the minimap; waypoints are
-- always with it, on its edge). `all`: also where the player has not been.
function K.list(s, p, most, reach, all)
  local ref, frame, out = "player:" .. p.id, p.frame or 0, {}
  local function near(e) return not reach or (math.abs(e.x - p.x) <= reach and math.abs(e.z - p.z) <= reach) end
  local function put(m) if #out < most then out[#out + 1] = m end end
  for _, m in ipairs(K.waypoints(p.id, frame)) do
    if #out < most // 2 then put({ id = tostring(m.id), x = m.pos.x, z = m.pos.z, text = not reach and text_of(m) or "", color = m.color ~= "" and m.color or COLOR.waypoints, shape = "square" }) end
  end
  if R.shown(p.id, "players") then
    for _, o in ipairs(s.players) do
      if o.id ~= p.id and (o.frame or 0) == frame and near(o) and not o.dead then
        put({ id = "player:" .. o.id, x = math.floor(o.x), z = math.floor(o.z), text = not reach and (o.name or "") or "", color = COLOR.players, shape = "player", yaw = math.deg(o.yaw or 0) })
      end
    end
  end
  if R.shown(p.id, "villages") and frame == 0 then
    for key, v in pairs(find_villages(p)) do
      if near(v) and (all or tnx.map.explored(ref, v.x, v.z)) then put({ id = "village:" .. key, x = v.x, z = v.z, text = not reach and "mod.nordic_maps.village" or "", color = COLOR.villages, shape = "square" }) end
    end
  end
  local shown = {}
  for _, l in ipairs(R.layers) do shown[l.id] = R.shown(p.id, l.id) end
  local first = { vehicles = -2, enemies = -1 }
  local found = {} -- when there is not room for all: vehicles first, then enemies, then the nearest
  for i, t in ipairs(s.things) do
    if shown[t.layer] and t.frame == frame and near(t) then
      found[#found + 1] = { t = t, i = i, far = (t.x - p.x) ^ 2 + (t.z - p.z) ^ 2, rank = first[t.layer] or 0 }
    end
  end
  table.sort(found, function(a, b)
    if a.rank ~= b.rank then return a.rank < b.rank end
    return a.far < b.far or a.far == b.far and a.i < b.i
  end)
  for _, f in ipairs(found) do
    local t = f.t
    if #out >= most then break end
    if (all or tnx.map.explored(ref, t.x, t.z, frame)) then
      out[#out + 1] = { id = t.id, x = t.x, z = t.z, color = t.color, shape = t.shape }
    end
  end
  return out
end

-- Rails are curves and not blocks: the maps draw them as lines.
function K.curves(player)
  local out = {}
  if R.shown(player, "rails") then
    for _, id in ipairs(tnx.curves.profiles()) do
      if id:find("rail") or id:find("track") then out[id] = COLOR.rails end
    end
  end
  return out
end

function K.add(player, x, y, z, frame, label, color)
  return tnx.map.add_marker("player:" .. player, { pos = { x = x, y = y, z = z, frame = frame }, layer = M .. "waypoints", label = label, color = color, world = true })
end

return K
