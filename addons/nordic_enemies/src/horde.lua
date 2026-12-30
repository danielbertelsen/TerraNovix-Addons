-- Hordes: every Nth day. A warning at dusk, three waves in the night from the same side, 40 to 55 blocks away, going for the
-- players; gone at daybreak. They walk round walls (no breaking). No horde while a colony or a village is raided.
local S = require("spawn")
local R = require("registry")
local P = "nordic_enemies:"
local M = "mod.nordic_enemies."
local KEY = "nordic_enemies_horde"
local H = {}

local FIRST, MORE, PER_PLAYER = 6, 2, 3 -- the size of the first horde, more each time, more for each extra player
local EACH, ALL = 20, 40                -- alive per horde and on the whole server
local DUSK = 18

local BASE = { { mob = P .. "robber", weight = 3 }, { mob = P .. "wolverine", weight = 2 },
  { mob = P .. "archer", weight = 2, from_day = 8 }, { mob = P .. "chief", weight = 0.4, from_day = 16, damage = 5 },
  { mob = P .. "forest_troll", weight = 0.6, from_day = 16, damage = 8, range = 2.0, cooldown = 2.2 } }

-- Players close together share a horde.
local function groups(players)
  local out = {}
  for _, p in ipairs(players) do
    local into
    for _, g in ipairs(out) do
      if (g[1].x - p.x) ^ 2 + (g[1].z - p.z) ^ 2 < 64 * 64 then into = g end
    end
    if into then into[#into + 1] = p else out[#out + 1] = { p } end
  end
  return out
end

local function raided(g, mobs)
  for _, m in ipairs(mobs) do
    if m.data and (m.data.raid or m.data.nordic_enemies_raid) and (m.x - g[1].x) ^ 2 + (m.z - g[1].z) ^ 2 < 128 * 128 then return true end
  end
  return false
end

local function who(day)
  local pool, total = {}, 0
  local all = {}
  for _, e in ipairs(BASE) do all[#all + 1] = e end
  for _, e in ipairs(R.horde()) do all[#all + 1] = e end
  for _, e in ipairs(all) do
    if math.max(day, 1) >= (e.from_day or 1) and (e.weight or 1) > 0 then
      pool[#pool + 1] = e
      total = total + (e.weight or 1)
    end
  end
  return pool, total
end

local function pick(pool, total)
  local r = math.random() * total
  for _, e in ipairs(pool) do
    r = r - (e.weight or 1)
    if r <= 0 then return e end
  end
  return pool[#pool]
end

local function wave(g, n, angle, day, mobs, data)
  local pool, total = who(day)
  local alive, mine = 0, 0
  for _, m in ipairs(mobs) do
    if m.data and m.data[KEY] then
      alive = alive + 1
      if m.data.nordic_enemies_player == g[1].id then mine = mine + 1 end
    end
  end
  n = math.min(n, EACH - mine, ALL - alive - S.queued(KEY, data[KEY]))
  local made = 0
  for _ = 1, n * 3 do
    if made >= n then break end
    local a, d = angle + (math.random() - 0.5) * 0.6, 40 + math.random() * 15
    local at = S.ground(g[1].x + math.cos(a) * d, g[1].z + math.sin(a) * d, g[1].y)
    local e = pick(pool, total)
    local own = { [KEY] = data[KEY], nordic_enemies_player = g[1].id, damage = e.damage, range = e.range, cooldown = e.cooldown }
    if S.spawn(e.mob, at, own) then made = made + 1 end
  end
  return made
end

local function send_at(mobs, players)
  for _, m in ipairs(mobs) do
    local d = m.data
    if d and d[KEY] then
      local goal, best = nil, math.huge
      for _, p in ipairs(players) do
        local far = (p.x - m.x) ^ 2 + (p.z - m.z) ^ 2
        if not p.dead and far < best then goal, best = p, far end
      end
      if goal and best > 12 * 12 and m.id ~= P .. "archer" then
        tnx.mobs.attack(m.uid, "player:" .. goal.id,
          { damage = d.damage or 3, range = d.range or 1.5, cooldown = d.cooldown or 1.3, chase = 120, give_up = 60 })
      end
    end
  end
end

-- A wave is due at nightfall, at 23 and at 01.
local function due(hour)
  local since = (hour - DUSK) % 24
  if since >= 7 then return 3 end
  if since >= 5 then return 2 end
  return 1
end

local function warn(g, key)
  for _, p in ipairs(g) do tnx.players.message(p.id, M .. key) end
end

function H.look(c, players, mobs)
  if not c.night then -- daybreak: whoever is left goes
    for _, m in ipairs(mobs) do
      if m.data and m.data[KEY] and m.data[KEY] ~= "test" then tnx.mobs.remove(m.uid) end
    end
  else
    send_at(mobs, players)
  end
  local every = R.every()
  if not every or #players == 0 then return end
  local night = c.hour < 12 and c.day - 1 or c.day
  local next_day = tnx.data.get("horde_next")
  if not next_day or next_day < night or next_day - night > every then -- first time, slept past it, or the option changed
    next_day = night + every - 1
    tnx.data.set("horde_next", next_day)
  end
  if next_day ~= night then return end
  if tnx.data.get("horde_warned") ~= night and (c.night or c.hour >= DUSK - 1) and c.hour >= 12 then
    tnx.data.set("horde_warned", night)
    for _, g in ipairs(groups(players)) do
      if not raided(g, mobs) then warn(g, "horde_warning") end
    end
  end
  if not c.night then return end
  local waves = due(c.hour)
  local done = tnx.data.get("horde_night") == night and tnx.data.get("horde_waves") or 0
  if done >= waves then return end
  local count = tnx.data.get("horde_count") or 0
  local angle = tnx.data.get("horde_angle")
  if done == 0 then
    angle = math.random() * 2 * math.pi
    tnx.data.set("horde_angle", angle)
    tnx.data.set("horde_count", count + 1)
  else
    count = count - 1
  end
  tnx.data.set("horde_night", night)
  tnx.data.set("horde_waves", waves)
  for _, g in ipairs(groups(players)) do
    if not raided(g, mobs) then
      local size = math.min(EACH, FIRST + MORE * count + PER_PLAYER * (#g - 1))
      if wave(g, math.ceil(size / 3), angle, c.day, mobs, { [KEY] = night }) > 0 then warn(g, "horde_wave") end
    end
  end
  if waves == 3 then tnx.data.set("horde_next", night + every) end
end

-- For trying it out: one wave now, whatever the hour (/enemy horde).
function H.test(p, day, mobs)
  wave({ p }, FIRST, math.random() * 2 * math.pi, day, mobs, { [KEY] = "test" })
end

return H
