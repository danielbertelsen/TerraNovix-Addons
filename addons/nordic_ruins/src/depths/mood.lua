-- Mood under the ground: a sound and something in the air in the rooms round the players. Only effects and sound (fx), no blocks
-- change. Looked at every other second; the places are looked up again only when a player has walked a bit.
local G = require("depths.goals")
local EVERY, TIMER = 2, "nordic_ruins:mood"
local SEARCH, MOVED, NEAR, MOST, APART = 128, 16, 24, 6, 16

-- What hangs in the air and what is heard, per kind of place. y = blocks above the floor.
local LOOKS = {
  grave = { sound = "crypt", volume = 0.6, y = 0, air = { effect = "mist", color = "#9fb0ab", end_color = "#5f6b68", amount = 5, lifetime = 4, speed = 0.15, spread = 180, size = 1.1, gravity = 0, rate = 0.7 } },
  mine = { sound = "drips", volume = 0.7, y = 2, creak = true, air = { effect = "dust", color = "#9a8a72", amount = 4, lifetime = 2.5, speed = 0.1, spread = 180, size = 0.2, gravity = -2, rate = 0.5 } },
  troll = { sound = "fire", volume = 0.5, y = 1, air = { effect = "smoke_thin", color = "#6b625a", amount = 3, lifetime = 3.5, speed = 0.3, spread = 60, size = 0.8, gravity = 0.4, rate = 0.5 } },
}
local STEP = { n = { 0, 3 }, s = { 0, -3 }, e = { -3, 0 }, w = { 3, 0 } } -- from a door into its part

-- A free cell inside a part of a place, from its first door.
local function spot(piece)
  local m = piece.markers and piece.markers[1]
  if not m then return nil end
  local step = STEP[m.dir] or { 0, 0 }
  return math.floor(m.x) + step[1], math.floor(m.y), math.floor(m.z) + step[2]
end

local found = {} -- player id -> { x, z, list }
local on = {} -- fx id -> true

local function places(p)
  local f = found[p.id]
  if not f or (f.x - p.x) ^ 2 + (f.z - p.z) ^ 2 > MOVED * MOVED then
    local list = {}
    for _, s in ipairs(tnx.structures.find(p.x, p.z, SEARCH, { mod = "nordic_ruins", limit = 64 })) do
      if s.kind == "place" then list[#list + 1] = s end
    end
    f = { x = p.x, z = p.z, list = list }
    found[p.id] = f
  end
  return f.list
end

-- The parts nearest the player.
local function around(p)
  local out = {}
  for _, s in ipairs(places(p)) do
    local kind = s.id:match(":(%a+)_")
    for _, piece in ipairs(LOOKS[kind] and s.pieces or {}) do
      local x, y, z = spot(piece)
      if x then
        local d = math.sqrt((x - p.x) ^ 2 + (y - p.y) ^ 2 + (z - p.z) ^ 2)
        if d < NEAR then out[#out + 1] = { x = x, y = y, z = z, d = d, kind = kind, place = s.x .. ":" .. s.z, great = G.is_great(piece) } end
      end
    end
  end
  table.sort(out, function(a, b) return a.d < b.d end)
  for i = #out, MOST + 1, -1 do out[i] = nil end
  return out
end

-- One id per cell: letters, digits and _ only, so a minus becomes m.
local function id_of(a) return (("p%d_%d_%d"):format(a.x, a.y, a.z):gsub("-", "m")) end

local function look()
  local wanted, heard = {}, {}
  for _, p in ipairs(tnx.players.list()) do
    G.look(p)
    local c = (p.frame or 0) == 0 and tnx.climate.at(p.x, p.y, p.z)
    if c and c.underground then
      if #places(p) > 0 then G.below(p) end
      local parts = around(p)
      G.near(p, parts)
      for _, a in ipairs(parts) do
        wanted[id_of(a)] = a
        if a.d < 8 and LOOKS[a.kind].creak and math.random() < 0.06 then tnx.play_sound("nordic_ruins:creak", a.x, a.y + 2, a.z, 0.8) end
      end
    end
  end

  -- A loop only in parts some way from each other, always picked in the same order, so they do not pile up or start over.
  local ids = {}
  for id in pairs(wanted) do ids[#ids + 1] = id end
  table.sort(ids)
  for _, id in ipairs(ids) do
    local a, k = wanted[id], LOOKS[wanted[id].kind]
    local def = {}
    for key, v in pairs(k.air) do def[key] = v end
    local quiet = false
    for _, h in ipairs(heard) do quiet = quiet or (h.x - a.x) ^ 2 + (h.z - a.z) ^ 2 < APART * APART end
    if not quiet then
      heard[#heard + 1] = a
      def.sound, def.volume = "nordic_ruins:" .. k.sound, k.volume
    end
    def.range = 32
    tnx.fx.set(id, a.x, a.y + k.y, a.z, def)
    on[id] = true
  end
  for id in pairs(on) do
    if not wanted[id] then
      tnx.fx.remove(id)
      on[id] = nil
    end
  end
end

tnx.on("world_started", function()
  found, on = {}, {}
  tnx.timers.every(EVERY, TIMER)
end)
tnx.on("player_left", function(e) found[e.id] = nil end)
tnx.on("timer", function(e)
  if e.name == TIMER then look() end
end)
