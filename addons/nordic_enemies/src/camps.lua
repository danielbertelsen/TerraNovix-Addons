-- Who lives in the places: the ruins of Nordic Ruins, the troll halls of Nordic Depths, and the lair markers of any addon that
-- added a nordic_enemies:place. A place is cleared when the last of them is killed, and stays empty for some days.
local S = require("spawn")
local R = require("registry")
local P = "nordic_enemies:"
local C = {}

-- Ruins: the lair marker is in every building; what may live there goes by the kind of building (the id is <kind>_<variant>).
local RUINS = { camp = "robbers", fort = "robbers", tower = "robbers", burned = "robbers", farm = "robbers", inn = "robbers",
  kiln = "robbers", stand = "robbers", smithy = "robbers", castle = "robbers", mansion = "robbers",
  minemouth = "troll", stones = "troll", mound = "draug", boathouse = "draug" }
-- Depths: the halls with fire (no lair marker: the spot is just inside one of the hall's doors).
local HALLS = { hearth = true, feast = true, pillars = true, throne = true }
-- and the graves of someone who mattered: he is still there.
local GRAVES = { king = true, ship = true, throne = true }
local BACK = 6 -- days before a cleared place is taken again

-- The same places are lived in every time (chance in percent, in fifths).
local function lived(at, chance)
  return (math.floor(at.x) * 31 + math.floor(at.z) * 17) % 5 * 20 < chance
end

local function inside(markers, name)
  for _, m in ipairs(markers or {}) do
    if m.type == "door" and m.name == name then
      local step = ({ n = { 0, 3 }, s = { 0, -3 }, e = { -3, 0 }, w = { 3, 0 } })[m.dir] or { 0, 0 }
      return { x = m.x + step[1], y = m.y, z = m.z + step[2] }
    end
  end
end

-- What may live in structure s: a list of { at, who, place }.
local function lairs(s, places)
  local out = {}
  if s.mod == "nordic_depths" and HALLS[s.id:match("_(%a+)$") or ""] then
    local at = inside(s.markers, "troll")
    if at then out[1] = { at = at, who = "hall", chance = 60 } end
  elseif s.mod == "nordic_depths" and s.id:find(":grave_") then
    for _, piece in ipairs(s.pieces or {}) do -- s is the way in, the grave itself is one of the rooms
      local at = GRAVES[piece.id:match("_(%a+)$") or ""] and inside(piece.markers)
      if at then out[#out + 1] = { at = at, who = "barrow", chance = 80 } end
    end
  end
  for _, m in ipairs(s.markers or {}) do
    if m.type == "lair" then
      local who = s.mod == "nordic_ruins" and RUINS[s.id:match(":(%a+)_") or ""]
      if who then out[#out + 1] = { at = m, who = who, chance = 40, keep = s.id } end
      for _, e in ipairs(places) do
        if m.name == e.marker and (not e.mod or e.mod == s.mod) then out[#out + 1] = { at = m, who = "place", place = e, chance = e.chance or 40 } end
      end
    end
  end
  return out
end

-- The structures round where the player stood when we last looked.
local found = {} -- player id -> { x, z, list }
local function near(p, places)
  local f = found[p.id]
  if f and (f.x - p.x) ^ 2 + (f.z - p.z) ^ 2 <= 32 * 32 then return f.list end
  local mods = {}
  for _, id in ipairs({ "nordic_ruins", "nordic_depths" }) do mods[id] = tnx.mods.is_loaded(id) or nil end
  local any = false
  for _, e in ipairs(places) do
    if e.mod then mods[e.mod] = true else any = true end
  end
  local filters = any and { false } or {} -- false: every mod
  if not any then
    for id in pairs(mods) do filters[#filters + 1] = { mod = id } end
  end
  local list = {}
  for _, filter in ipairs(filters) do
    local all = filter and tnx.structures.find(p.x, p.z, 128, filter) or tnx.structures.find(p.x, p.z, 128)
    for _, s in ipairs(all) do list[#list + 1] = s end
  end
  found[p.id] = { x = p.x, z = p.z, list = list }
  return list
end

-- Wake one lair. ctx: { c = calendar, robbers, trolls, troll_for(at), band(at, data, chief) }
local function wake(l, s, data, ctx)
  local at = { x = math.floor(l.at.x) + 0.5, y = l.at.y, z = math.floor(l.at.z) + 0.5 }
  if l.who == "robbers" and ctx.robbers ~= "off" then
    ctx.band(at, data, (s.id:find(":castle_") or s.id:find(":fort_")) and 1 or 0.15)
  elseif l.who == "troll" and ctx.trolls and ctx.c.night then
    S.spawn(ctx.troll_for(at), at, data)
  elseif l.who == "draug" and ctx.trolls and ctx.c.night then
    S.spawn(P .. "draug", at, data)
  elseif l.who == "hall" and ctx.trolls then -- under the ground: day and night
    S.spawn(ctx.troll_for(at), at, data)
  elseif l.who == "barrow" and ctx.trolls then
    S.spawn(P .. "barrow_dweller", at, data)
  elseif l.who == "place" and (not l.place.night or ctx.c.night) and #l.place.enemies > 0 then
    local lo, hi = (l.place.count or {})[1] or 2, (l.place.count or {})[2] or 3
    for n = 1, math.random(lo, math.max(lo, hi)) do
      local id = l.place.enemies[(n - 1) % #l.place.enemies + 1]
      S.spawn(id, n > 1 and S.ground(at.x + math.random(-2, 2), at.z + math.random(-2, 2), at.y, 1) or at, data)
    end
  end
end

function C.look(p, mobs, ctx, taken) -- taken: the places another player just woke
  local places = R.places()
  for _, s in ipairs(near(p, places)) do
    for _, l in ipairs(lairs(s, places)) do
      local d = math.sqrt((l.at.x - p.x) ^ 2 + (l.at.y - p.y) ^ 2 + (l.at.z - p.z) ^ 2) -- far off (also down) is taken away
      if d > 24 and d < 72 and lived(l.at, l.chance) then
        local key = math.floor(l.at.x) .. ":" .. math.floor(l.at.z)
        local cleared = tnx.data.get("cleared:" .. key)
        local lives = taken[key] or S.queued("nordic_enemies_camp", key) > 0
        for _, m in ipairs(mobs) do
          lives = lives or (m.data and m.data.nordic_enemies_camp == key)
        end
        local block = tnx.world.get_block(math.floor(l.at.x), math.floor(l.at.y), math.floor(l.at.z))
        local back = l.place and l.place.days or BACK
        if block and S.AIR[block] and not lives and not (cleared and ctx.c.day - cleared < back) then
          taken[key] = true
          wake(l, s, { nordic_enemies_camp = key }, ctx)
        end
      end
    end
  end
end

tnx.on("mob_killed", function(e)
  local key = e.data and e.data.nordic_enemies_camp
  if not key or S.queued("nordic_enemies_camp", key) > 0 then return end
  for _, m in ipairs(tnx.mobs.list()) do
    if m.uid ~= e.uid and m.data and m.data.nordic_enemies_camp == key then return end
  end
  local c = tnx.calendar.get()
  if c then tnx.data.set("cleared:" .. key, c.day) end
end)

return C
