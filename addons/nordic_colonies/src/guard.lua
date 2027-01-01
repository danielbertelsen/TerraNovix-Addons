-- Guards and enemies. A watchtower gives the colony guards (as many as its level). They go after wolves and bears that come
-- near a tower, after anything that has hurt a citizen, and after the raiders: robbers, archers and trolls that come at night,
-- and what other addons put in the register nordic_colonies:enemy. The world option `raids` says how often (off, rare, often).
local P = "nordic_colonies:"
local M = "mod.nordic_colonies."
local colony = require("colony")
local G = {}
local NEAR = 20      -- blocks from a watchtower where wolves and bears are not let be
local REACH = 48     -- blocks a guard goes after something
local ANGRY = 30     -- ticks a guard remembers who hurt a citizen
local EVERY = { rare = 6, often = 2 } -- days between two raids
local WILD = { ["nordic_animals:wolf"] = true, ["base:wolf"] = true, ["base:bear"] = true }

tnx.register_extension_point({ id = P .. "enemy", description = "A mob that comes with the raids on the colonies: how hard and how far it hits",
  fields = { mob = "string", damage = "number?", range = "number?", cooldown = "number?", min_people = "number?" } })

-- Ours. The figure of the villagers, with our own textures (textures/<name>.png).
local OURS = {
  { mob = P .. "robber", damage = 3, range = 1.4, cooldown = 1.2, health = 20, speed = 1.9 },
  { mob = P .. "archer", damage = 2, range = 10, cooldown = 2.5, health = 14, speed = 1.7, min_people = 10 }, -- hits from afar; no arrow is drawn
  { mob = P .. "troll", damage = 8, range = 2.2, cooldown = 2.0, health = 60, speed = 1.3, scale = 1.6, min_people = 20 },
}
for _, e in ipairs(OURS) do
  local s = e.scale or 1
  tnx.register_mob({ id = e.mob, type = "hostile", health = e.health, width = 0.6 * s, height = 1.8 * s, speed = e.speed, chase_speed = e.speed * 2,
    habitat = { biomes = {} }, drops = {}, pass_through = { "nordic_building_blocks:door_*" },
    behaviors = { { ["do"] = "attack_melee", when = "always", damage = e.damage, range = math.min(e.range, 2.5), cooldown = e.cooldown, chase_range = 16, give_up = 20 }, { ["do"] = "wander" } },
    model = { id = "nordic_villages:villager", texture = e.mob, scale = s, walk_speed = 4,
      animations = { idle = "Idle", walk = "Walk", run = "Sprint", hurt = "Hit", death = "Death" } } })
end

local function enemies()
  local out = {}
  for _, e in ipairs(OURS) do out[#out + 1] = e end
  for _, e in ipairs(tnx.extensions.list(P .. "enemy")) do out[#out + 1] = e.data end
  return out
end

local angry = {}  -- mob uid -> ticks left: it hurt a citizen
local bodies = {} -- mob uid of a citizen -> npc id (filled by citizens.lua each look)
function G.body(uid, id) bodies[uid] = id end

tnx.on("mob_hurt", function(e)
  if e.cause == "mob" and bodies[e.uid] and e.attacker_uid and not bodies[e.attacker_uid] then angry[e.attacker_uid] = ANGRY end
end)

local function far(a, b) return ((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) ^ 0.5 end

-- A place to stand `away` blocks from the town hall (without it: just inside the edge of the land): the ground there, looked for 12 blocks up and down.
local function ground(c, away)
  local a = math.random() * 2 * math.pi
  local dx, dz = math.cos(a), math.sin(a)
  away = away or colony.edge(c, dx, dz) - 2
  local x, z = math.floor(c.x + dx * away), math.floor(c.z + dz * away)
  for y = c.y + 12, c.y - 12, -1 do
    local b = tnx.world.get_block(x, y, z)
    if b and b ~= "base:air" and b ~= "" then
      return (tnx.world.get_block(x, y + 1, z) or "") == "base:air" and { x = x + 0.5, y = y + 1, z = z + 0.5 } or nil
    end
  end
end

-- A raid on the colony: one enemy for a small colony, one more per ten people and per two guards. The harder kinds (min_people)
-- wait until the colony is big enough to meet them.
function G.raid(c)
  local kinds, guards, n = {}, 0, 0
  for _, e in ipairs(enemies()) do
    if #c.people >= (e.min_people or 0) then kinds[#kinds + 1] = e end
  end
  for _, who in pairs(c.people) do
    if who.job == "guard" then guards = guards + 1 end
  end
  for _ = 1, #kinds > 0 and math.min(1 + math.floor(#c.people / 10) + math.floor(guards / 2), 12) or 0 do
    local at = ground(c) or ground(c, 26)
    if at then
      local e = kinds[math.random(#kinds)]
      tnx.mobs.spawn(e.mob, at.x, at.y, at.z, { data = { raid = c.id } })
      n = n + 1
      if n == 1 then tnx.play_sound("nordic_colonies:horn", at.x, at.y + 2, at.z) end
    end
  end
  if n > 0 then tnx.players.message(c.owner, M .. "raid", { count = n }) end
  return n
end

-- One look (every other second). `people`: the live citizens of the colony as { id, x, y, z, guard, l }.
function G.tick(c, people, now, pace) -- pace: the looks of two seconds since the last one
  local how = tnx.settings.get("raids") or "rare"
  if EVERY[how] and #c.people >= 4 and tnx.rules.get("mobs_hostile") ~= false then -- a world without enemies has no raids
    c.raid_day = c.raid_day or now.day + EVERY[how]
    if now.day >= c.raid_day and now.hour >= 22 then
      c.raid_day = now.day + EVERY[how]
      G.raid(c)
    end
  end
  local towers = {}
  for _, b in ipairs(c.buildings) do
    if (b.kind == "watchtower" or b.kind == "wall_tower") and b.level > 0 then towers[#towers + 1] = b end
  end
  local threats, raiders, kinds = {}, {}, nil
  for _, m in ipairs(tnx.mobs.list()) do
    if not bodies[m.uid] then
      local raid = m.data and m.data.raid == c.id
      local wild = false
      if WILD[m.id] then
        for _, b in ipairs(towers) do wild = wild or far(m, b) < NEAR end
      end
      if raid then raiders[#raiders + 1] = m end
      if raid or wild or angry[m.uid] then threats[#threats + 1] = m end
    end
  end
  for uid, left in pairs(angry) do angry[uid] = left > pace and left - pace or nil end
  -- the raiders go for the nearest citizen, or the owner when nobody is out; with the day they are gone
  for _, m in ipairs(raiders) do
    if now.hour >= 6 and now.hour < 21 then
      tnx.mobs.kill(m.uid)
    elseif (c.looks or 0) % 10 < pace then
      kinds = kinds or enemies()
      local best, at = nil, REACH
      for _, p in ipairs(people) do
        if far(m, p) < at then best, at = p, far(m, p) end
      end
      for _, e in ipairs(kinds) do
        if e.mob == m.id then
          tnx.mobs.attack(m.uid, best and "npc:" .. best.id or "player:" .. c.owner, { damage = e.damage, range = e.range, cooldown = e.cooldown, chase = 64, give_up = 40 })
        end
      end
    end
  end
  c.looks = (c.looks or 0) + pace
  -- each guard takes the threat nearest to them
  for _, p in ipairs(people) do
    if p.guard then
      local best, at = nil, REACH
      for _, m in ipairs(threats) do
        if far(m, p) < at then best, at = m, far(m, p) end
      end
      if best and (p.l.target ~= best.uid or c.looks % 10 < pace) then
        tnx.mobs.attack("npc:" .. p.id, "mob:" .. best.uid, { damage = 5 * p.guard, range = 1.6, cooldown = 1.0, chase = REACH, give_up = 40 })
      end
      p.l.target = best and best.uid or nil
    end
  end
  return #raiders
end

return G
