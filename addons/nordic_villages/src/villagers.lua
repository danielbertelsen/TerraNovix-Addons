-- The people of the villages. A house says who lives in it with markers (tools/houses.py): `home` (the free cell beside the bed),
-- `bed` and `work`. The game holds 64 NPCs in a world, so people are only there while a player is near their home, and are made
-- again from the village the next time; only deaths are kept (tnx.data).
local P = "nordic_villages:"
local trade = require("trade")
local raid = require("raid")

local NEAR, FAR = 72, 104   -- blocks from a player: made within, taken away outside
local PER_VILLAGE, IN_WORLD = 24, 56
local LOOK = 160            -- how far villages are looked for
local BACK = 3              -- days before someone new moves in after a death
local QUIET = 60            -- ticks of 2 seconds between two greetings from the same one
local TALK = 20             -- seconds one who has spoken stands and looks at the player, so the bubble can be read

local NAMES = {
  m = { "Aksel", "Arne", "Bjørn", "Eirik", "Einar", "Gunnar", "Halvor", "Håkon", "Ivar", "Knut", "Leif", "Magnus", "Nils", "Odd", "Olav", "Per", "Ragnar", "Sigurd", "Sindre", "Steinar", "Torstein", "Trygve", "Ulf", "Vidar" },
  f = { "Alma", "Astrid", "Aud", "Bergljot", "Dagny", "Embla", "Eldrid", "Frida", "Gerd", "Gudrun", "Hedda", "Hilde", "Ingrid", "Kari", "Liv", "Magnhild", "Ragnhild", "Randi", "Sigrid", "Solveig", "Tora", "Turid", "Unni", "Ylva" },
}
local JOBS = { "chief", "priest", "trader", "farmer", "villager", "miller", "hunter", "weaver", "innkeeper", "smith", "carpenter", "baker", "guard" }

for _, job in ipairs(JOBS) do
  for _, sex in ipairs({ "m", "f" }) do
    tnx.register_mob({ id = P .. job .. "_" .. sex, type = "passive", health = 20, width = 0.6, height = 1.8, speed = 1.7, chase_speed = 4, habitat = { biomes = {} }, behaviors = {},
      opens_doors = true, -- every block with a door, also a gate in a fence and those of other addons
      drops = {},
      model = { id = P .. "villager", texture = P .. job .. "_" .. sex, walk_speed = 4, animations = { idle = "Idle", walk = "Walk", run = "Sprint", hurt = "Hit", death = "Death" }, clips = { lie = "Lie", wave = "Wave" } } })
  end
end

-- What they remember: `go` (a place to be at), `around` (a place to stroll round) and `still` (stand: they talk or sleep).
local GO, AROUND, STILL = P .. "go", P .. "around", P .. "still"
tnx.register_goal_set({ id = P .. "life", rules = {
  { goal = P .. "still", when = { { memory = STILL } }, act = { stay = true } },
  { goal = P .. "go", when = { { memory = GO } }, act = { go = { memory = GO }, reach = 0.7 } },
  { goal = P .. "stroll", when = { { memory = AROUND } }, act = { wander = 6, around = AROUND, pause = 6 } },
} })

local function hash(text)
  local h = 5381
  for i = 1, #text do h = (h * 33 + text:byte(i)) % 2147483647 end
  return h
end

local function middle(m) return { x = m.x + 0.5, y = m.y, z = m.z + 0.5 } end
local function far2(a, b) return (a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2 end

local villages = {} -- key -> list of people: { id, job, home, bed, dir, work, square }
local live = {}     -- npc id -> { who, state, ready, name }

-- The people of a village, from the markers of its houses.
local function people(v, key)
  local by, out = {}, {}
  for pi, piece in ipairs(v.pieces) do
    for _, m in ipairs(piece.markers or {}) do
      local job, n = m.name:match("^(%a+)_(%d+)$")
      if job then
        local id = key .. "_" .. pi .. "_" .. m.name
        local w = by[id]
        if not w then
          w = { id = P .. id, key = id, job = job, village = string.format("%d,%d", v.x, v.z), square = { x = v.x + 0.5, y = v.y, z = v.z + 0.5 } }
          by[id], out[#out + 1] = w, w
        end
        w[m.type] = middle(m)
        if m.type == "bed" then w.dir = m.dir end
      end
    end
  end
  for i = #out, 1, -1 do
    if i > PER_VILLAGE or not out[i].home then table.remove(out, i) end
  end
  return out
end

-- Where they should be now: a state, and a place to be at or to stroll round.
local function plan(w, hour, day)
  if raid.on(w.village) then
    if w.job == "guard" then return "stroll", nil, w.square end
    return "hide", w.home
  end
  local slot = hash(w.key .. day .. math.floor(hour * 2)) % 6 -- another choice every half hour of the game
  if w.job == "guard" then -- awake at night
    if hour >= 7 and hour < 14 then return "sleep" end
    if hour >= 14 and hour < 20 and slot < 3 then return "work", w.work end
    return "stroll", nil, w.square
  end
  local early = w.job == "baker" and 4 or 6
  local late = w.job == "innkeeper" and 23 or 21
  if hour < early or hour >= late then return "sleep" end
  if w.job == "innkeeper" then return "work", w.work end
  if hour >= 17 or (hour >= 12 and hour < 13) then -- the evening and the midday rest
    if slot == 0 then return "stroll", nil, w.home end
    return "stroll", nil, w.square
  end
  if w.work and slot < 4 then return "work", w.work end
  return "stroll", nil, w.work and slot == 4 and w.work or slot % 2 == 0 and w.square or w.home
end

local HEAD = { n = { 0, -1 }, s = { 0, 1 }, e = { 1, 0 }, w = { -1, 0 } }
local SHIFT = 0.45 -- from the middle of the foot block towards the head: the head lands on the pillow

-- Where the head of their bed points now ("n" "e" "s" "w"), or nil when the bed is gone. The foot of any bed counts, also one a
-- player has set there or turned. nil from get_block is a chunk that is not loaded: then the house says.
local function bed_dir(w)
  local b = tnx.world.get_block(math.floor(w.bed.x), w.bed.y, math.floor(w.bed.z))
  if not b then return w.dir or "n" end
  if not (b:match(":bed$") or b:match(":bed_")) or b:match("_h[nesw]$") then return nil end
  return b:match("_f([nesw])$") or "n"
end

local function remember(ref, key, value, seconds)
  if value then tnx.memory.remember(ref, key, value, seconds) else tnx.memory.forget(ref, key) end
end

-- A line in a bubble over the head; in the chat on a game without bubbles.
local function say(id, key, name, player)
  if tnx.mobs.say then
    tnx.mobs.say("npc:" .. id, key, { name = name })
  elseif player then
    tnx.players.message(player, key, { name = name })
  end
end

local function greeting(id, w)
  local job, today = w.job, tnx.calendar.get().day
  if raid.on(w.village) then return "mod.nordic_villages.raid.talk" end
  if raid.thanks(w.village, today) then return "mod.nordic_villages.raid.thanks" end
  if trade.has(job) then return "mod.nordic_villages.talk." .. job end
  return "mod.nordic_villages.talk." .. job .. "_" .. hash(id .. today) % 3
end

local function asleep(l) return l.state == "asleep" or l.state == "in_bed" end

-- Turned towards a player (yaw 0 is north, growing towards the west).
local function face(id, n, p) tnx.npcs.set_yaw(id, math.atan(n.x - p.x, n.z - p.z)) end

-- Stop and look at whoever was spoken to. Not in a raid: then they run home.
local function attend(id, l, n, p)
  if raid.on(l.who.village) then return end
  remember("npc:" .. id, STILL, true, TALK)
  face(id, n, p)
  l.talk, l.talk_left = p.id, TALK // 2 -- ticks of 2 seconds
end

-- While they stand talking they turn with the player.
local function follow(id, l, n, players)
  if (l.talk_left or 0) <= 0 or asleep(l) then return end
  l.talk_left = l.talk_left - 1
  for _, p in ipairs(players) do
    if p.id == l.talk then face(id, n, p) end
  end
end

-- A greeting when a player comes close to one who is up, at most every other minute.
local function greet(id, l, n, players)
  local near
  for _, p in ipairs(players) do
    if (p.x - n.x) ^ 2 + (p.z - n.z) ^ 2 < 16 and math.abs(p.y - n.y) < 3 then near = p end
  end
  l.quiet = math.max((l.quiet or 0) - 1, 0)
  if near and not l.near and l.quiet == 0 and not asleep(l) then
    l.quiet = QUIET
    say(id, greeting(id, l.who), l.name)
    tnx.play_sound(P .. "greet_" .. l.sex, n.x, n.y + 1.6, n.z)
    attend(id, l, n, near)
  end
  l.near = near ~= nil
end

-- One who is there: sent where the hour says.
local function step(id, l, hour, day, players)
  local w, ref = l.who, "npc:" .. id
  local n = tnx.npcs.get(id)
  if not n or not n.alive or n.uid < 0 then return end
  if not l.ready then
    l.ready = true
    tnx.goals.assign(ref, P .. "life")
    if tnx.mobs.set_label then tnx.mobs.set_label(ref, { name = l.name, status = "mod.nordic_villages.job." .. l.who.job }) end
  end
  greet(id, l, n, players)
  follow(id, l, n, players)
  local state, at, around = plan(w, hour, day)
  if state == "hide" and asleep(l) then return end -- in bed is indoors
  if w.job == "guard" and raid.on(w.village) then raid.fight(id, w.village, n) end
  local dir = state == "sleep" and w.bed and bed_dir(w)
  if state == "sleep" and not dir then state, at = "rest", w.home end -- no bed: they stay at home, on their feet
  if state ~= "sleep" and (l.state == "asleep" or l.state == "in_bed") then
    tnx.mobs.stop_clip(n.uid)
    tnx.entities.teleport(ref, w.home.x, w.home.y, w.home.z)
    remember(ref, STILL)
  end
  if state == "sleep" then
    if l.state == "asleep" then return end
    if l.state == "in_bed" then
      tnx.mobs.play_clip(n.uid, "lie", { loop = true })
      l.state = "asleep"
      return
    end
    if l.state == "home" and (far2(n, w.home) < 2.6 or l.tries > 20) then -- at the bed, or lost on the way for 40 seconds
      local h = HEAD[dir]
      tnx.entities.teleport(ref, w.bed.x + h[1] * SHIFT, w.bed.y + 0.6, w.bed.z + h[2] * SHIFT)
      tnx.npcs.set_yaw(id, math.atan(h[1], h[2])) -- the figure lies with its head behind it
      remember(ref, STILL, true)
      remember(ref, GO)
      l.state = "in_bed"
      return
    end
    l.tries = l.state == "home" and l.tries + 1 or 0
    if l.state ~= "home" then
      remember(ref, GO, w.home)
      remember(ref, AROUND)
    end
    l.state = "home"
    return
  end
  if l.state == state and l.at == at and l.around == around then return end
  l.state, l.at, l.around = state, at, around
  remember(ref, GO, at)
  remember(ref, AROUND, around)
end

local function dead_since(key) return tnx.data.get("dead:" .. key) end

local function appear(w, hour, day)
  local gone = dead_since(w.key) -- { day, generation }
  local gen = gone and gone.gen or 0
  if gone and day < gone.day + BACK then return false end
  local h = hash(w.key .. "#" .. gen)
  local sex = h % 2 == 0 and "m" or "f"
  local name = NAMES[sex][math.floor(h / 2) % #NAMES[sex] + 1]
  local state, at, around = plan(w, hour, day)
  local p = state ~= "sleep" and (at or around) or w.home
  if p == w.square then p = w.home end -- the well stands in the middle of the square
  if not tnx.world.get_block(math.floor(p.x), math.floor(p.y), math.floor(p.z)) then return false end -- not loaded yet
  tnx.npcs.create(w.id, P .. w.job .. "_" .. sex, p.x, p.y, p.z, name)
  live[w.id] = { who = w, name = name, sex = sex, gen = gen, tries = 0 }
  return true
end

-- People left from the last time the world was open are made again from the village.
local function tidy()
  for _, n in ipairs(tnx.npcs.list()) do
    if n.id:sub(1, #P) == P and not live[n.id] then tnx.npcs.remove(n.id) end
  end
end

local function tick()
  tidy()
  local now = tnx.calendar.get()
  local players, count = {}, 0
  for _, p in ipairs(tnx.players.list()) do
    if (p.frame or 0) == 0 and p.x then players[#players + 1] = p end
  end
  local function nearest(at)
    local best = math.huge
    for _, p in ipairs(players) do best = math.min(best, (p.x - at.x) ^ 2 + (p.z - at.z) ^ 2) end
    return best ^ 0.5
  end
  raid.look(now.day)
  for id, l in pairs(live) do
    if nearest(l.who.home) > FAR then
      tnx.npcs.remove(id)
      live[id] = nil
    else
      count = count + 1
      step(id, l, now.hour + (now.minute or 0) / 60, now.day, players)
    end
  end
  for _, p in ipairs(players) do
    for _, v in ipairs(tnx.structures.find(p.x, p.z, LOOK, { id = P .. "well_square", limit = 4 })) do
      local key = (string.format("%d_%d", v.x, v.z):gsub("-", "m"))
      villages[key] = villages[key] or people(v, key)
      for _, w in ipairs(villages[key]) do
        if count < IN_WORLD and not live[w.id] and nearest(w.home) < NEAR and appear(w, now.hour, now.day) then count = count + 1 end
      end
    end
  end
end

tnx.on("world_started", function()
  villages, live = {}, {}
  tnx.timers.every(2, P .. "tick")
end)
tnx.on("timer", function(e) if e.name == P .. "tick" then tick() end end)

tnx.on("npc_died", function(e)
  local l = live[e.id]
  if not l then return end
  tnx.data.set("dead:" .. l.who.key, { day = tnx.calendar.get().day, gen = l.gen + 1 })
  tnx.npcs.remove(e.id)
  live[e.id] = nil
end)

tnx.on("npc_used", function(e)
  local l = live[e.id]
  if not l then return end
  if asleep(l) then
    tnx.players.message(e.player, "mod.nordic_villages.talk.sleeping", { name = l.name })
    return
  end
  local n = tnx.npcs.get(e.id)
  for _, p in ipairs(tnx.players.list()) do
    if n and p.id == e.player and p.x then attend(e.id, l, n, p) end
  end
  tnx.mobs.play_clip(e.uid, "wave")
  local job = l.who.job
  local key = greeting(e.id, l.who)
  l.quiet = QUIET
  say(e.id, key, l.name, not trade.has(job) and e.player or nil)
  if trade.has(job) then trade.open(e.player, e.id, l.name, job, key) end
end)
