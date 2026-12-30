-- Who comes out, where and when. Every few seconds, for every player in the main world:
--   * at night, once: a roll for a troll, a draug (near water) and a band of robbers (world options `trolls`, `robbers`)
--   * the ruins of Nordic Ruins nearby may hold a camp of robbers (or a troll in a mine mouth, the draug in a mound)
--   * with the day the trolls turn to stone, the draug is gone, and the roaming bands move on
local P = "nordic_enemies:"
local M = "mod.nordic_enemies."
local EVERY = 4
local ROAM = { rare = 25, often = 70 } -- percent chance of a band each night
local TROLLS = { [P .. "forest_troll"] = true, [P .. "mountain_troll"] = true }
local NIGHT_ONLY = { [P .. "forest_troll"] = true, [P .. "mountain_troll"] = true, [P .. "draug"] = true }

local function flat(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) end

local AIR = { ["base:air"] = true, [""] = true }
-- A free place on the ground at (x, z), looked for round height y, or nil (not loaded, water, leaves, a roof).
local function ground(x, z, y)
  x, z, y = math.floor(x), math.floor(z), math.floor(y)
  for at = y + 16, y - 16, -1 do
    local b = tnx.world.get_block(x, at, z)
    if b and not AIR[b] then
      if b:find("water") or b:find("lava") or b:find("leaves") then return nil end
      for up = 1, 3 do
        if not AIR[tnx.world.get_block(x, at + up, z) or "?"] then return nil end
      end
      return { x = x + 0.5, y = at + 1, z = z + 0.5 }
    end
  end
end

local function around(p, near, far)
  for _ = 1, 6 do
    local a, d = math.random() * 2 * math.pi, near + math.random() * (far - near)
    local at = ground(p.x + math.cos(a) * d, p.z + math.sin(a) * d, p.y)
    if at then return at end
  end
end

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

-- A band is put out one by one (STEP seconds apart), so the game does not have to make them all in the same frame.
local STEP = 0.25
local queue, wait = {}, 0
local function spawn(id, at, data)
  if not at then return false end
  queue[#queue + 1] = { id = id, at = at, data = data }
  return true
end
tnx.on("tick", function(e)
  wait = wait - e.dt
  local q = wait <= 0 and table.remove(queue, 1)
  if q then
    wait = STEP
    tnx.mobs.spawn(q.id, q.at.x, q.at.y, q.at.z, { data = q.data })
  end
end)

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
  if ROAM[robbers] and math.random(100) <= ROAM[robbers] then
    local at = around(p, 34, 48)
    if at and band(at, { nordic_enemies_band = p.id }, 0.1) > 0 then
      tnx.players.message(p.id, M .. "band")
    end
  end
end

-- Camps in the ruins: what may live in which kind of building (the id is <kind>_<variant>).
local LAIRS = { camp = "robbers", fort = "robbers", tower = "robbers", burned = "robbers", farm = "robbers", inn = "robbers",
  kiln = "robbers", stand = "robbers", smithy = "robbers", castle = "robbers", mansion = "robbers",
  minemouth = "troll", stones = "troll", mound = "draug", boathouse = "draug" }
local BACK = 6 -- days before a cleared place is taken again
local found = {} -- player id -> { x, z, list }: the ruins round where the player stood when we last looked

local function ruins(p)
  local f = found[p.id]
  if not f or flat(f, p) > 32 then
    f = { x = p.x, z = p.z, list = tnx.structures.find(p.x, p.z, 128, { mod = "nordic_ruins" }) }
    found[p.id] = f
  end
  return f.list
end

local function camps(p, c, mobs, robbers, trolls, taken) -- taken: the camps another player just woke
  if not tnx.mods.is_loaded("nordic_ruins") then return end
  for _, s in ipairs(ruins(p)) do
    local who = LAIRS[s.id:match(":(%a+)_") or ""]
    local lair
    for _, m in ipairs(s.markers or {}) do
      if m.type == "lair" then lair = m break end
    end
    -- the same places are lived in every time: two in five
    if who and lair and (math.floor(lair.x) * 31 + math.floor(lair.z) * 17) % 5 < 2 then
      local d = flat(lair, p)
      local key = math.floor(lair.x) .. ":" .. math.floor(lair.z)
      local cleared = tnx.data.get("cleared:" .. key)
      local lives = taken[key]
      for _, m in ipairs(mobs) do
        lives = lives or (m.data and m.data.nordic_enemies_camp == key)
      end
      local block = d > 24 and d < 72 and tnx.world.get_block(math.floor(lair.x), math.floor(lair.y), math.floor(lair.z))
      if block and AIR[block] and not lives and not (cleared and c.day - cleared < BACK) then
        local at = { x = math.floor(lair.x) + 0.5, y = lair.y, z = math.floor(lair.z) + 0.5 }
        local data = { nordic_enemies_camp = key }
        taken[key] = true
        if who == "robbers" and robbers ~= "off" then
          band(at, data, (s.id:find(":castle_") or s.id:find(":fort_")) and 1 or 0.15)
        elseif who == "troll" and trolls and c.night then
          spawn(troll_for(at), at, data)
        elseif who == "draug" and trolls and c.night then
          spawn(P .. "draug", at, data)
        end
      end
    end
  end
end

-- A camp is cleared when the last of them is killed; it stays empty for some days.
tnx.on("mob_killed", function(e)
  local key = e.data and e.data.nordic_enemies_camp
  if not key then return end
  for _, m in ipairs(tnx.mobs.list()) do
    if m.uid ~= e.uid and m.data and m.data.nordic_enemies_camp == key then return end
  end
  local c = tnx.calendar.get()
  if c then tnx.data.set("cleared:" .. key, c.day) end
end)

-- Daylight.
local function dawn(players, mobs)
  for _, m in ipairs(mobs) do
    if NIGHT_ONLY[m.id] then
      local air = tnx.climate.at(m.x, m.y + 1, m.z)
      if air and not air.sheltered then
        tnx.fx.play({ x = m.x, y = m.y + 1.5, z = m.z }, { effect = "dust", amount = 30, size = 0.3, color = "#8a8a84" })
        if TROLLS[m.id] then tnx.items.drop("base:pebble", math.random(3, 6), m.x, m.y + 0.5, m.z) end
        tnx.mobs.remove(m.uid)
      end
    elseif m.data and m.data.nordic_enemies_band then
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
  for _, p in ipairs(players) do
    if c.night then night_roll(p, c, mobs, robbers, trolls) end
    camps(p, c, mobs, robbers, trolls, taken)
    -- the roaming bands come for their player
    for _, m in ipairs(mobs) do
      if m.data and m.data.nordic_enemies_band == p.id and m.id ~= P .. "archer" and flat(m, p) > 12 then
        tnx.mobs.attack(m.uid, "player:" .. p.id, { damage = m.id == P .. "chief" and 5 or 3, range = 1.5, cooldown = 1.3, chase = 80, give_up = 30 })
      end
    end
  end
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
tnx.register_command({ name = "enemy", usage = "<boar|wolverine|lynx|muskox|viper|forest_troll|mountain_troll|draug|robber|archer|chief|band>",
  description = M .. "command" })
local NAMES = { boar = true, wolverine = true, lynx = true, muskox = true, viper = true, forest_troll = true, mountain_troll = true,
  draug = true, robber = true, archer = true, chief = true, band = true }
tnx.on("command", function(e)
  if e.name ~= "enemy" then return end
  local what = e.args[1]
  if not NAMES[what] then return tnx.players.message(e.player, M .. "usage") end
  for _, p in ipairs(tnx.players.list()) do
    if p.id == e.player then
      local lx, lz = p.look and p.look.x or 1, p.look and p.look.z or 0
      local len = math.max(0.1, math.sqrt(lx * lx + lz * lz))
      local at = ground(p.x + lx / len * 12, p.z + lz / len * 12, p.y) or { x = p.x + lx / len * 8, y = p.y, z = p.z + lz / len * 8 }
      if what == "band" then band(at, { nordic_enemies_band = p.id }, 1) else spawn(P .. what, at, {}) end
    end
  end
end)
