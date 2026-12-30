-- Raids: robbers attack a village early in the night, while a player is there. Which villages: the register nordic_enemies:raid
-- (Nordic Villages is in it). They gather in the dark outside (spawn.lua: never within 30 blocks of a torch, so torches all round
-- keep a village safe), wait while the people run home, and then go for whoever is outdoors. What the people do is up to the
-- addon of the village, which knows the robbers by the data field KEY = "<x>,<z>" of the structure in the middle.
local S = require("spawn")
local R = require("registry")
local P = "nordic_enemies:"
local KEY = "nordic_enemies_raid"
local V = {}

local CHANCE = { rare = 15, often = 50 } -- percent for each village and night, by the world option `robbers`
local FROM, TO = 18, 21                  -- hours; from 21 the people are in bed
local HERE = 48                          -- blocks from the square a player must be within
local GATHER = 5                         -- looks (4 seconds each) before they attack

local waits = {}  -- village key -> looks left
local coming = {} -- village key -> true: tonight, as soon as a dark spot is found

local function key_of(v) return string.format("%d,%d", v.x, v.z) end
local function far(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) end

-- The band at one spot 40 to 54 blocks from the player (past 64 the game lets them stand still). False: too light there.
local function gather(p, v, day, players, test)
  local a, d = math.random() * 2 * math.pi, 40 + math.random() * 14
  local at = S.ground(p.x + math.cos(a) * d, p.z + math.sin(a) * d, v.y)
  if not at or far(at, v) < 24 then return false end
  local key, n = key_of(v), math.min(7, 3 + math.floor(day / 6))
  for _, q in ipairs(players) do
    if q.id ~= p.id and far(q, v) < 96 then n = n + 1 end
  end
  for i = 1, n do
    local id = P .. (i == 2 and day >= 8 and "chief" or i % 3 == 0 and "archer" or "robber")
    local spot = i > 1 and S.ground(at.x + math.random(-3, 3), at.z + math.random(-3, 3), at.y) or at
    if not S.spawn(id, spot, { [KEY] = key, test = test }) and i == 1 then return false end
  end
  waits[key] = GATHER
  for _, q in ipairs(players) do
    if far(q, v) < 96 then tnx.players.message(q.id, "mod.nordic_enemies.raid") end
  end
  return true
end

-- A village within so many blocks of a player.
local function square(p, within)
  for _, e in ipairs(R.raid()) do
    local v = tnx.structures.find(p.x, p.z, within, { id = e.structure, limit = 1, pieces = false })[1]
    if v then return v end
  end
end

local function villager(id)
  for _, e in ipairs(R.raid()) do
    if id:sub(1, #e.people) == e.people then return true end
  end
  return false
end

-- After the wait: each goes for the nearest one outdoors, a villager or a player. Those who got inside are left alone.
local function attack(mobs, players)
  local out
  for _, m in ipairs(mobs) do
    local key = m.data and m.data[KEY]
    if key and not waits[key] then
      if not out then
        out = {}
        for _, p in ipairs(players) do
          if not p.dead then out[#out + 1] = { ref = "player:" .. p.id, x = p.x, z = p.z } end
        end
        for _, n in ipairs(tnx.npcs.list()) do
          local air = n.alive and n.uid >= 0 and villager(n.id) and tnx.climate.at(n.x, n.y + 1, n.z)
          if air and not air.sheltered then out[#out + 1] = { ref = "npc:" .. n.id, x = n.x, z = n.z } end
        end
      end
      local best, at = nil, 80
      for _, o in ipairs(out) do
        if far(o, m) < at then best, at = o, far(o, m) end
      end
      -- an archer near a player shoots instead (ranged.lua)
      if best and not (m.id == P .. "archer" and at < 14 and best.ref:find("^player:")) then
        tnx.mobs.attack(m.uid, best.ref, { damage = m.id == P .. "chief" and 5 or 3, range = 1.5, cooldown = 1.3, chase = 90, give_up = 30 })
      end
    end
  end
  for key, left in pairs(waits) do waits[key] = left > 1 and left - 1 or nil end
end

function V.look(c, players, mobs, how)
  attack(mobs, players)
  if not CHANCE[how] or not c.night or c.hour < FROM or c.hour >= TO then return end
  for _, p in ipairs(players) do
    local v = square(p, HERE)
    if v then
      local key = key_of(v)
      if tnx.data.get("raid:" .. key) ~= c.day then
        tnx.data.set("raid:" .. key, c.day)
        coming[key] = math.random(100) <= CHANCE[how] or nil
      end
      if coming[key] and gather(p, v, c.day, players) then coming[key] = nil end
    end
  end
end

-- For trying it out (/enemy raid): now, whatever the hour. False: no village, or light everywhere.
function V.test(p, day, players)
  local v = square(p, 96)
  for _ = 1, v and 8 or 0 do
    if gather(p, v, day, players, true) then return true end
  end
  return false
end

return V
