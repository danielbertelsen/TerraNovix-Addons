-- Who comes out, where and when. Every few seconds, for every player in the main world:
--   * at night, once: a roll for a troll, a draug (near the sea), the nøkk (in a lake), a werewolf (in the woods, full moon) and a band of
--     robbers (world options `trolls`, `robbers`)
--   * places nearby may be lived in (camps.lua), wild ones from other addons may turn up, and hordes come (horde.lua)
--   * robbers raid a village (raid.lua)
--   * with the day the trolls turn to stone, the draug is gone, and the roaming bands move on
local S = require("spawn")
local R = require("registry")
local camps = require("camps")
local horde = require("horde")
local raid = require("raid")
local ground, around, spawn = S.ground, S.around, S.spawn
local P = "nordic_enemies:"
local M = "mod.nordic_enemies."
local EVERY = 4
local ROAM = { rare = 25, often = 70 } -- percent chance of a band each night
local TROLLS = { [P .. "forest_troll"] = true, [P .. "mountain_troll"] = true }
local NIGHT_ONLY = { [P .. "forest_troll"] = true, [P .. "mountain_troll"] = true, [P .. "draug"] = true,
  [P .. "werewolf"] = true, [P .. "nokken"] = true }
local UNDER = 1.38 -- how much of the nøkk is under water when it waits

local function flat(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) end

local function biome(at)
  local c = tnx.climate.at(at.x, at.y, at.z)
  return c and c.biome or ""
end

local function troll_for(at)
  local b = biome(at)
  local high = b:find("peak") or b:find("mountain") or b:find("tundra") or b:find("fjell")
  return P .. (high and "mountain_troll" or "forest_troll")
end

local WATER = { "ocean", "coast", "beach", "fjord", "shore" }
local function by_water(at)
  local b = biome(at)
  for _, w in ipairs(WATER) do
    if b:find(w) then return true end
  end
  return false
end

local function wooded(at) return tnx.world.has_tag(biome(at), "#forest") or biome(at):find("forest") ~= nil or biome(at):find("taiga") ~= nil end

local function count(mobs, p, ids, within)
  local n = 0
  for _, m in ipairs(mobs) do
    if ids[m.id] and flat(m, p) < within then n = n + 1 end
  end
  return n
end

-- A band of robbers: two or three, sometimes an archer among them, now and then the chief.
local function band(at, data, chief)
  local n = 0
  local kinds = { P .. "robber", math.random() < 0.6 and P .. "archer" or P .. "robber" }
  if math.random() < 0.5 then kinds[#kinds + 1] = P .. "robber" end
  if math.random() < chief then kinds[#kinds + 1] = P .. "chief" end
  for _, id in ipairs(kinds) do
    local spot = ground(at.x + math.random(-2, 2), at.z + math.random(-2, 2), at.y) or at
    if spawn(id, spot, data) then n = n + 1 end
  end
  return n
end

-- The roll of the night, once for each player. Kept in the world, so loading a save does not roll again.
local function night_roll(p, c, mobs, robbers, trolls)
  local night = c.hour < 12 and c.day - 1 or c.day
  local key = "night:" .. p.id
  if tnx.data.get(key) == night then return end
  tnx.data.set(key, night)
  if trolls and count(mobs, p, TROLLS, 96) == 0 and math.random(100) <= 50 then
    local at = around(p, 30, 46)
    if at then spawn(troll_for(at), at, {}) end
  end
  if trolls and count(mobs, p, { [P .. "draug"] = true }, 96) == 0 and math.random(100) <= 60 then
    local at = around(p, 24, 40)
    if at and by_water(at) then spawn(P .. "draug", at, {}) end
  end
  if trolls and count(mobs, p, { [P .. "nokken"] = true }, 96) == 0 and math.random(100) <= 60 then
    local at = S.in_water(p, 16, 44, UNDER)
    if at and not by_water(at) then spawn(P .. "nokken", at, {}) end
  end
  if trolls and c.moon == "full" and count(mobs, p, { [P .. "werewolf"] = true }, 96) == 0 then
    local at = around(p, 30, 46)
    if at and wooded(at) and spawn(P .. "werewolf", at, {}) then tnx.players.message(p.id, M .. "werewolf") end
  end
  if ROAM[robbers] and math.random(100) <= ROAM[robbers] then
    local at = around(p, 34, 48)
    if at and band(at, { nordic_enemies_band = p.id }, 0.1) > 0 then
      tnx.players.message(p.id, M .. "band")
    end
  end
end

-- The wild ones other addons added (nordic_enemies:wild): now and then one near a player, at most three of each at a time.
local function wild(p, c, mobs)
  if math.random(100) > 3 then return end
  local weather, season = tnx.weather.get(), c.season
  local here, pool, total = tnx.climate.at(p.x, p.y + 1, p.z), {}, 0
  for _, e in ipairs(R.wild()) do
    local ok = (not e.time or e.time == "any" or (e.time == "night") == c.night)
      and (not e.min_distance or math.sqrt(p.x * p.x + p.z * p.z) >= e.min_distance)
      and (not e.weather or (weather and weather.type == e.weather)) and (not e.season or e.season == season)
      and (not e.underground or (here and here.underground))
      and count(mobs, p, { [e.mob] = true }, 96) < 3
    if ok and e.biomes then
      local b, fits = here and here.biome or "", false
      for _, want in ipairs(e.biomes) do fits = fits or b == want end
      ok = fits
    end
    if ok then
      pool[#pool + 1] = e
      total = total + (e.weight or 1)
    end
  end
  if #pool == 0 then return end
  local r = math.random() * total
  for _, e in ipairs(pool) do
    r = r - (e.weight or 1)
    if r <= 0 then
      local at
      if e.underground then -- on a floor near the player's own height
        at = S.ground(p.x + math.random(-20, 20), p.z + math.random(-20, 20), p.y, 3)
      else
        at = S.around(p, 28, 44)
      end
      spawn(e.mob, at, {})
      return
    end
  end
end

-- Daylight.
local function dawn(players, mobs)
  for _, m in ipairs(mobs) do
    if NIGHT_ONLY[m.id] then
      local air = tnx.climate.at(m.x, m.y + 1, m.z)
      if air and not air.sheltered and not air.underground then
        tnx.fx.play({ x = m.x, y = m.y + 1.5, z = m.z }, { effect = "dust", amount = 30, size = 0.3, color = "#8a8a84" })
        if TROLLS[m.id] then tnx.items.drop("base:pebble", math.random(3, 6), m.x, m.y + 0.5, m.z) end
        tnx.mobs.remove(m.uid)
      end
    elseif m.data and (m.data.nordic_enemies_band or m.data.nordic_enemies_raid) and not m.data.test then
      local near = false
      for _, p in ipairs(players) do near = near or flat(m, p) < 24 end
      if not near then tnx.mobs.remove(m.uid) end
    end
  end
end

local function look()
  local c = tnx.calendar.get()
  if not c or tnx.rules.get("mobs_hostile") == false then return end
  local players = {}
  for _, p in ipairs(tnx.players.list()) do
    if (p.frame or 0) == 0 then players[#players + 1] = p end
  end
  local mobs = tnx.mobs.list()
  if not c.night then dawn(players, mobs) end
  local taken = {}
  local robbers = tnx.settings.get("robbers") or "rare"
  local trolls = tnx.settings.get("trolls") ~= false
  local ctx = { c = c, robbers = robbers, trolls = trolls, troll_for = troll_for, band = band }
  for _, p in ipairs(players) do
    if c.night then night_roll(p, c, mobs, robbers, trolls) end
    camps.look(p, mobs, ctx, taken)
    wild(p, c, mobs)
    -- the roaming bands come for their player
    for _, m in ipairs(mobs) do
      if m.data and m.data.nordic_enemies_band == p.id and m.id ~= P .. "archer" and flat(m, p) > 12 then
        tnx.mobs.attack(m.uid, "player:" .. p.id, { damage = m.id == P .. "chief" and 5 or 3, range = 1.5, cooldown = 1.3, chase = 80, give_up = 30 })
      end
    end
  end
  raid.look(c, players, mobs, robbers)
  horde.look(c, players, mobs)
end

local started = false
tnx.on("tick", function()
  if not started then
    started = true
    tnx.timers.every(EVERY, P .. "look")
  end
end)
tnx.on("timer", function(e)
  if e.name == P .. "look" then look() end
end)

-- For trying it out (a world with cheats): /enemy <name> puts one in front of you, /enemy band a band of robbers.
tnx.register_command({ name = "enemy", usage = "<raid|horde|boar|wolverine|lynx|muskox|viper|forest_troll|mountain_troll|draug|werewolf|barrow_dweller|nokken|robber|archer|chief|band>",
  description = M .. "command" })
local NAMES = { boar = true, wolverine = true, lynx = true, muskox = true, viper = true, forest_troll = true, mountain_troll = true,
  draug = true, werewolf = true, barrow_dweller = true, nokken = true, robber = true, archer = true, chief = true, band = true, horde = true, raid = true }
tnx.on("command", function(e)
  if e.name ~= "enemy" then return end
  local what = e.args[1]
  if not NAMES[what] then return tnx.players.message(e.player, M .. "usage") end
  for _, p in ipairs(tnx.players.list()) do
    if p.id == e.player then
      local lx, lz = p.look and p.look.x or 1, p.look and p.look.z or 0
      local len = math.max(0.1, math.sqrt(lx * lx + lz * lz))
      local at = ground(p.x + lx / len * 12, p.z + lz / len * 12, p.y) or { x = p.x + lx / len * 8, y = p.y, z = p.z + lz / len * 8 }
      if what == "nokken" then at = S.in_water(p, 3, 24, UNDER) or at end
      if what == "band" then
        band(at, { nordic_enemies_band = p.id }, 1)
      elseif what == "horde" then
        local c = tnx.calendar.get()
        horde.test(p, c and c.day or 1, tnx.mobs.list())
      elseif what == "raid" then
        local c = tnx.calendar.get()
        if not raid.test(p, c and c.day or 1, tnx.players.list()) then tnx.players.message(p.id, M .. "no_raid") end
      else
        spawn(P .. what, at, {}, true)
      end
    end
  end
end)
