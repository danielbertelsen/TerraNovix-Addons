-- The people of the colonies. One moves in for each free bed, a little at a time. They are kept in the colony (a name and a number);
-- the figure in the world is only there while a player is near, as in Nordic Villages, because the game holds few NPCs at a time.
local P = "nordic_colonies:"
local M = "mod.nordic_colonies."
local colony = require("colony")
local needs = require("needs")
local clothes = require("clothes")
local buildings = require("buildings")
local work = require("work")
local hands = require("hands")
local skills = require("skills")
local research = require("research")
local guard = require("guard")
local away_time = require("away")
local Z = {}

local NEAR, FAR = 40, 72      -- blocks from a player to the land of the colony: figures are made within, taken away outside
local ROOM = 230              -- NPCs in the world before we stop making figures (the game holds 256, and the villages want some)
local WAIT = 30               -- ticks of two seconds between two who move in
local TICK = 2                -- seconds between two looks at everyone, twice that when there are more than BIG
local BIG = 50                -- citizens in all the colonies together
local STEP = 2                -- ticks of the game (ten a second) between two parts of a round, the first one only round() itself
local STARVE = 300            -- ticks with nothing at all to eat before someone leaves the colony (ten minutes)
local STARVE_APART = 30      -- ticks between two who leave because they starve (one minute)
local SHOO = 60                -- looks someone who stood in the builder's way keeps away from the bed (two minutes)
local UNHAPPY = 150           -- ticks under 25 in happiness before someone leaves (five minutes)
local EAT_ANYWAY = 30         -- ticks on the way to a chest before they eat from where they stand
local QUIET = 60               -- looks between two lines from someone a player stands by (two minutes)
local LOST = 600              -- seconds stuck (in water, or never getting to the bed or the chest) before they are set in bed
local NAMES = {
  m = { "Aksel", "Arne", "Bjørn", "Eirik", "Einar", "Gunnar", "Halvor", "Håkon", "Ivar", "Knut", "Leif", "Magnus", "Nils", "Odd", "Olav", "Ragnar", "Sigurd", "Steinar", "Torstein", "Trygve" },
  f = { "Alma", "Astrid", "Aud", "Dagny", "Embla", "Frida", "Gerd", "Gudrun", "Hedda", "Hilde", "Ingrid", "Kari", "Liv", "Ragnhild", "Randi", "Sigrid", "Solveig", "Tora", "Turid", "Unni" },
}

local GO, AROUND, WORK = P .. "go", P .. "around", P .. "work_"
tnx.register_goal_set({ id = P .. "life", rules = {
  { goal = P .. "go", when = { { memory = GO } }, act = { go = { memory = GO }, reach = 1.5 } },
  { goal = P .. "builder", when = { { memory = WORK .. "builder" } }, act = { work = work.BOARDS.builder } },
  { goal = P .. "forester", when = { { memory = WORK .. "forester" } }, act = { work = work.BOARDS.forester } },
  { goal = P .. "farmer", when = { { memory = WORK .. "farmer" } }, act = { work = work.BOARDS.farmer } },
  { goal = P .. "miner", when = { { memory = WORK .. "miner" } }, act = { work = work.BOARDS.miner } },
  { goal = P .. "courier", when = { { memory = WORK .. "courier" } }, act = { work = work.BOARDS.courier } },
  { goal = P .. "guard", when = { { memory = WORK .. "guard" } }, act = { wander = 10, around = WORK .. "guard", pause = 4 } },
  { goal = P .. "smith", when = { { memory = WORK .. "smith" } }, act = { wander = 3, around = WORK .. "smith", pause = 5 } },
  { goal = P .. "carpenter", when = { { memory = WORK .. "carpenter" } }, act = { wander = 3, around = WORK .. "carpenter", pause = 5 } },
  { goal = P .. "herder", when = { { memory = WORK .. "herder" } }, act = { wander = 5, around = WORK .. "herder", pause = 5 } },
  { goal = P .. "fisher", when = { { memory = WORK .. "fisher" } }, act = { wander = 3, around = WORK .. "fisher", pause = 8 } },
  { goal = P .. "teacher", when = { { memory = WORK .. "teacher" } }, act = { wander = 3, around = WORK .. "teacher", pause = 8 } },
  { goal = P .. "scholar", when = { { memory = WORK .. "scholar" } }, act = { wander = 3, around = WORK .. "scholar", pause = 8 } },
  { goal = P .. "cook", when = { { memory = WORK .. "cook" } }, act = { wander = 3, around = WORK .. "cook", pause = 5 } },
  { goal = P .. "stroll", when = { { memory = AROUND } }, act = { wander = 8, around = AROUND, pause = 6 } },
} })

local TRADES = { "builder", "guard", "forester", "farmer", "cook", "teacher", "scholar", "fisher", "herder", "carpenter", "smith", "miner", "courier" }
local looks = {} -- colony id -> ticks, for what is done now and then
local told = {} -- colony id -> the look when the owner may be told again that someone is hungry
local steps, done, phase = nil, 0, 0 -- the round under way (nil until the world has started)
local pace = 1 -- the looks of two seconds one round stands for: every count of "ticks" below goes up by this
local fresh, old_figures -- the first round after the world started: the figures the game saved are taken over first
local shooed = {} -- npc id -> looks left away from the bed: it stood where the builder was to put a block
local live = {}  -- npc id -> { colony, n, state, ready, chest, hungry }
local waited = {} -- colony id -> ticks since someone moved in

local function same(a, b)
  for k, v in pairs(a) do if b[k] ~= v then return false end end
  for k in pairs(b) do if a[k] == nil then return false end end
  return true
end

-- How fast a citizen does a trade: their skill, and the tools of the colony.
local function speed(c, who, trade) return skills.pace(who, trade) * research.tools(c) end

local function npc_id(c, who) return P .. "c" .. c.id .. "_" .. who.n end

-- The building a citizen belongs to by day: any of the town, or with a trade one that has it. Nil: the town hall.
local function workplace(c, who, trade)
  local list = {}
  for _, b in ipairs(c.buildings) do
    if b.level > 0 and not buildings.is_wall(b.kind) and buildings.plan(b) and (not trade or work.TRADES[b.kind] == trade) then list[#list + 1] = b end
  end
  return list[trade and #list > 0 and who.n % #list + 1 or who.n % (#list + 1)]
end

-- Where a citizen spends the day: in front of one of the buildings, or at the town hall (they are spread over the town, for two
-- hundred in one place stand on top of each other). With a trade: in front of a building with that trade.
local function spot(c, who, trade)
  local b = workplace(c, who, trade)
  if not b then return { x = c.x + 0.5, y = c.y + 1, z = c.z + 0.5 } end
  local x, y, z = buildings.world(b, 0, 0, buildings.plan(b).front)
  return { x = x + 0.5, y = y, z = z + 0.5 }
end

local function bed_of(c, i) return colony.place(c.beds[i]) end

local function chests(c) -- where the chests of the colony stand, as whole blocks
  local out = {}
  for _, key in ipairs(c.chests) do
    local at = colony.place(key)
    out[#out + 1] = { x = math.floor(at.x), y = at.y, z = math.floor(at.z) }
  end
  return out
end

-- The first chest on the land with something to eat, and the most filling food in it: { at, x, y, z, item, food, leftover }, or nil.
local function larder(c)
  local food, seed = needs.food(), work.seeds(c)
  for _, key in ipairs(c.chests) do
    local at = colony.place(key)
    local x, y, z = math.floor(at.x), at.y, math.floor(at.z)
    local got = tnx.containers.list(x, y, z)
    local best
    for item, n in pairs(got and got.items or {}) do
      local f = food[item]
      if f and (not best or f.food > best.food) and not (seed[item] and n <= work.SEED_KEPT) then
        best = { at = at, x = x, y = y, z = z, item = item, food = f.food, leftover = f.leftover }
      end
    end
    if best then return best end
  end
end

local function leave(c, n, text, name)
  for i, who in ipairs(c.people) do
    if who.n == n then
      table.remove(c.people, i)
      tnx.players.message(c.owner, M .. text, { name = name or who.name })
      break
    end
  end
  colony.save(c)
end

function Z.asleep(hour) return hour < 6 or hour >= 21 end

-- How well the colony thrives, 0 to 100: half for those who are fed, half for those who lack nothing else (sleep, warmth, dry
-- clothes). It decides who comes: nobody moves to a colony under 50, they come twice as fast over 80, and under 25 people leave.
function Z.happiness(c)
  if #c.people == 0 then return 100 end
  local fed, well = 0, 0
  for _, who in ipairs(c.people) do
    local hungry, other = needs.lacks(who)
    if not hungry and not who.starved then fed = fed + 1 end
    if not other then well = well + 1 end
  end
  return math.floor(50 * (fed + well) / #c.people + 0.5)
end

local function move_in(c)
  local cap = math.min(#c.beds, tnx.settings.get("max_citizens") or 50)
  local happy = Z.happiness(c)
  waited[c.id] = (waited[c.id] or WAIT) + (happy >= 80 and 2 or 1) * pace
  c.sad = happy < 25 and not c.left and (c.sad or 0) + pace or nil -- nobody leaves while the colony is alone
  if c.sad and c.sad > UNHAPPY and #c.people > 0 then -- the one who came last goes first
    c.sad = nil
    local who = c.people[#c.people]
    local id = P .. "c" .. c.id .. "_" .. who.n
    if live[id] then tnx.npcs.remove(id) end
    live[id] = nil
    table.remove(c.people)
    colony.save(c)
    tnx.players.message(c.owner, M .. "left_unhappy", { name = who.name })
    return
  end
  if #c.people >= cap or waited[c.id] < WAIT or happy < 50 then return end
  waited[c.id] = 0
  c.serial = c.serial + 1
  local sex = (c.serial * 7 + c.id) % 2 == 0 and "m" or "f"
  local who = { n = c.serial, sex = sex, name = NAMES[sex][(c.serial * 13 + c.id * 5) % #NAMES[sex] + 1] }
  c.people[#c.people + 1] = who
  colony.save(c)
  tnx.players.message(c.owner, M .. "moved_in", { name = who.name, count = #c.people })
end

local function drop(id)
  local l = live[id]
  local c = l and colony.all()[l.colony]
  for _, who in ipairs(c and c.people or {}) do -- the needs wait in the colony until the figure is made again
    if who.n == l.n and l.ready then
      needs.keep("npc:" .. id, who)
      colony.save(c)
    end
  end
  tnx.npcs.remove(id)
  live[id] = nil
end

-- How many the colony has work for in each trade: the builders also when nothing is ordered.
function Z.places(c)
  local out = work.wanted(c)
  out.builder = buildings.builders(c)
  return out
end

-- The figure of a citizen, with the feet at x, y, z.
local function make(c, who, x, y, z, yaw)
  local id = npc_id(c, who)
  tnx.npcs.create(id, "nordic_villages:" .. (who.job == "guard" and "guard_" or "villager_") .. who.sex, x, y, z, who.name, "player:" .. c.owner, yaw)
  live[id] = { colony = c.id, n = who.n }
end

-- Another trade, or none: the figure is made anew at once where it stands, without the jobs and the things of the old trade.
local function change(c, who, trade)
  local id = npc_id(c, who)
  local n = live[id] and tnx.npcs.get(id)
  if live[id] then drop(id) end
  who.job = trade
  for _, at in ipairs(who.sack and chests(c) or {}) do
    for item, count in pairs(who.sack) do
      local got = tnx.containers.insert(at.x, at.y, at.z, item, count, { as = "player:" .. c.owner })
      local left = count - (got and got.ok and got.moved or 0)
      who.sack[item] = left > 0 and left or nil
    end
  end
  if n and n.alive and n.x then make(c, who, n.x, n.y, n.z, n.yaw) end
end

-- The player gives a citizen a trade, which they keep, or nil: they take what the colony lacks, as everyone does. When all
-- the places are taken, the one who suits the trade worst of those the player has not chosen makes room. False: no place.
function Z.employ(c, who, trade)
  if trade then
    local held, worst = 0, nil
    for _, o in ipairs(c.people) do
      if o ~= who and o.job == trade then
        held = held + 1
        if not o.chosen and (not worst or skills.suits(o, trade) < skills.suits(worst, trade)) then worst = o end
      end
    end
    if held >= (Z.places(c)[trade] or 0) then
      if not worst then return false end
      change(c, worst, nil)
    end
  end
  who.chosen = trade and true or nil
  if who.job ~= trade then change(c, who, trade) end
  colony.save(c)
  return true
end

-- What a citizen says: what plagues them, what they miss, or a word for the time of day.
local function line(l, worst)
  return M .. (worst and "talk_" .. worst or l.lacking and "talk_missing" or l.state == "home" and "talk_night" or "talk_day")
end

-- One look at one citizen (`i`: where they stand in the list of the colony). `r` is the round, `k` what it knows of the colony.
local function look(r, k, who, i)
  local c, night, away, orders, lacking = k.c, r.night, k.away, k.orders, k.lacking
  local id, ref = npc_id(c, who), "npc:" .. npc_id(c, who)
  shooed[id] = shooed[id] and shooed[id] > pace and shooed[id] - pace or nil
  local l = live[id]
  if l and away > FAR then
    drop(id)
  elseif not l and away < NEAR and not c.left and r.count < ROOM then
    local at = (night and not shooed[id] and bed_of(c, i)) or not shooed[id] and spot(c, who) or { x = c.x + 0.5, y = c.y + 1, z = c.z + 0.5 }
    make(c, who, at.x, at.y + 0.6, at.z)
    r.count = r.count + 1
  elseif l then
    local n = r.npcs[id]
    if n and n.alive and n.uid >= 0 then
      if not l.ready then
        l.ready = true
        tnx.goals.assign(ref, P .. "life")
        needs.give(ref, who)
        tnx.memory.remember(ref, AROUND, spot(c, who))
        if not l.kept then
          for item, count in pairs(who.sack or {}) do tnx.npcs.give(id, item, count) end -- what they carried when the figure was taken away
          n.items = who.sack or n.items
        end
      end
      if not same(who.sack or {}, n.items or {}) then -- kept in the colony, so it is still theirs after a save or a walk far away
        who.sack = n.items
        colony.save(c, i)
      end
      if who.job and not l.joined then -- may build, break and open chests on the guarded land, and takes jobs from the board of the trade
        l.joined = true
        tnx.areas.set_role(c.area, ref, "member")
        if work.BOARDS[who.job] then tnx.jobs.join(ref, work.BOARDS[who.job]) end
      end
      local fast = who.job and speed(c, who, who.job) or 1
      if tnx.npcs.set_pace and l.pace ~= fast then -- how fast they walk, build and dig: set again when they learn, or get better tools
        l.pace = fast
        tnx.npcs.set_pace(id, fast)
      end
      guard.body(n.uid, id)
      k.out[#k.out + 1] = { id = id, x = n.x, y = n.y, z = n.z, guard = who.job == "guard" and speed(c, who, "guard") * (research.known(c, "training") and 1.25 or 1), l = l }
      local night = night and who.job ~= "guard" -- the guards keep watch at night, and sleep when they must
      local bed = not shooed[id] and bed_of(c, i)
      local in_bed = bed and l.state == "home" and (n.x - bed.x) ^ 2 + (n.z - bed.z) ^ 2 < 9
      if needs.climate() and looks[c.id] % 5 < pace then -- now and then: a coat for one who freezes, a cape for one who is soaked
        for kind, need in pairs({ warmth = needs.COLD, rain = needs.WET }) do
          if needs.low(ref, need) then
            k.stock = k.stock or chests(c) -- read once in a round, however many freeze
            if clothes.dress(who, kind, k.stock, c.owner) then colony.save(c, i) end
          end
        end
      end
      needs.step(ref, TICK * pace, in_bed and (night or needs.low(ref, needs.REST)), clothes.wearing(who))
      needs.keep(ref, who)
      local state = "out"
      if needs.low(ref, needs.HUNGER) then -- food first, then a roof, then the day
        if k.food == nil then k.food = larder(c) or false end
        local food = k.food
        if food then
          state, l.hungry = "eat", (l.state == "eat" and l.hungry or 0) + pace
          -- shortcut: eats from where they stand after a minute, because figures cannot open doors yet (core PR 647)
          if (n.x - food.at.x) ^ 2 + (n.y - food.at.y) ^ 2 + (n.z - food.at.z) ^ 2 < 6.25 or l.hungry > EAT_ANYWAY then
            l.hungry = 0
            local got = tnx.containers.extract(food.x, food.y, food.z, food.item, 1, { as = "player:" .. c.owner }) -- the land is guarded: they take as the owner
            if got and got.ok and got.moved == 1 then
              tnx.needs.add(ref, needs.HUNGER, food.food)
              -- shortcut: a full chest has no room for the empty bowl, and it is gone
              if food.leftover then tnx.containers.insert(food.x, food.y, food.z, food.leftover, 1, { as = "player:" .. c.owner }) end
            else
              k.food = nil -- that chest is out of it: the next one looks again (not after every bite: the food may lie in the last chest)
            end
            state, l.hungry = "out", 0
          end
          who.starved = nil
        else
          if not who.starved and looks[c.id] >= (told[c.id] or 0) then -- once a minute, not a line for each of two hundred
            told[c.id] = looks[c.id] + 30
            tnx.players.message(c.owner, M .. "hungry", { name = who.name })
          end
          who.starved = (who.starved or 0) + pace
          if who.starved > STARVE then k.gone[#k.gone + 1] = { id = id, n = who.n } end
        end
      end
      if state ~= "eat" and bed and (night or needs.low(ref, needs.REST) or needs.wants_home(ref)) then
        state = "home"
      elseif state == "out" and who.job and (orders or who.job ~= "builder") then
        state = "work"
      end
      local food = state == "eat" and k.food -- the chest they are on their way to
      local chest = food and food.x .. "," .. food.z or nil
      if l.state ~= state or l.chest ~= chest then
        l.state, l.chest = state, chest
        local go = food and food.at or state == "home" and bed
        if go then tnx.memory.remember(ref, GO, go) else tnx.memory.forget(ref, GO) end
        if who.job then
          if state == "work" then tnx.memory.remember(ref, WORK .. who.job, spot(c, who, who.job)) else tnx.memory.forget(ref, WORK .. who.job) end
        end
      end
      if state == "work" and who.job == "cook" then
        k.seeds = k.seeds or work.seeds(c)
        if work.cook(c, l, TICK * pace * speed(c, who, "cook"), k.seeds) then k.food = nil end -- there is food now, if there was none
      end
      if state == "work" and hands.ROUND[who.job] and hands.work(c, workplace(c, who, who.job), who.job, l, TICK * pace * speed(c, who, who.job)) then k.food = nil end
      if state == "work" and research.PLACE[who.job] then research.work(c, who.job, TICK * pace * speed(c, who, who.job)) end
      if state == "work" and skills.learn(who, TICK * pace * k.taught) then
        colony.save(c, i)
      end
      -- Stuck: in water, or on the way somewhere without ever getting there. Only getting there starts the count again, so a
      -- night that is shorter than LOST still counts.
      local goal = state == "home" and bed or food and food.at
      local wet = tnx.fluids.at(math.floor(n.x), math.floor(n.y), math.floor(n.z))
      if goal and (n.x - goal.x) ^ 2 + (n.z - goal.z) ^ 2 < 9 and math.abs(n.y - goal.y) < 3 then
        l.stuck = nil
      elseif goal or wet then
        l.stuck = (l.stuck or 0) + TICK * pace
        local home = l.stuck >= LOST and not shooed[id] and bed_of(c, i)
        if home then
          l.stuck = nil
          tnx.entities.teleport({ npc = id }, home.x, home.y + 0.6, home.z)
        end
      end
      -- over the head: the name, and what plagues them or what they do
      local worst = needs.worst(who)
      local text = worst and "row_" .. worst or state == "home" and "row_asleep" or who.job == "builder" and lacking and "row_missing" or who.job and "job_" .. who.job or ""
      if tnx.mobs.set_label and l.label ~= text then
        l.label = text
        tnx.mobs.set_label(ref, { name = who.name, status = text ~= "" and M .. text or nil, color = worst and "#ff9a70" or nil })
      end
      l.lacking = who.job == "builder" and lacking
      -- a line in a bubble when a player comes close, and again now and then while something plagues them
      local near = false
      for _, p in ipairs(r.players) do
        near = near or ((p.x - n.x) ^ 2 + (p.z - n.z) ^ 2 < 25 and math.abs(p.y - n.y) < 3)
      end
      l.quiet = math.max((l.quiet or 0) - pace, 0)
      if tnx.mobs.say and near and not in_bed and l.quiet == 0 and (not l.near or worst or l.lacking) then
        l.quiet = QUIET
        tnx.mobs.say(ref, line(l, worst), { name = who.name })
        tnx.play_sound("nordic_colonies:greet_" .. who.sex, n.x, n.y + 1.6, n.z)
      end
      l.near = near
    end
  end
end

-- After the citizens of a colony: the guards, and at most one who has starved.
local function finish(r, k)
  local c, gone, out = k.c, k.gone, {}
  for _, p in ipairs(k.out) do
    if live[p.id] then out[#out + 1] = p end -- not one who died or left since we looked at them
  end
  guard.tick(c, out, r.now, pace)
  -- after the round, so that nobody is skipped. One at a time, a minute apart: when the food runs out everyone starves at
  -- once, and the owner must have the time to do something about it before the colony is empty
  c.mourn = (c.mourn or 0) - pace
  local g = c.mourn <= 0 and gone[1]
  if g then
    c.mourn = STARVE_APART
    leave(c, g.n, "starved")
    live[g.id] = nil
    tnx.npcs.remove(g.id)
  end
end

-- A round: what is done for each colony as a whole is done at once, and the rest is lined up as steps (one for each building
-- with work to give out, one for each citizen, then the guards) that the ticks of the round share between them.
local function round()
  local steps = {}
  local now = tnx.calendar.get()
  local list = tnx.npcs.list()
  local r = { now = now, night = Z.asleep(now.hour + (now.minute or 0) / 60), count = #list, npcs = {} }
  for _, n in ipairs(list) do r.npcs[n.id] = n end
  local players = {}
  for _, p in ipairs(tnx.players.list()) do
    if (p.frame or 0) == 0 and p.x then players[#players + 1] = p end
  end
  r.players = players
  for _, c in pairs(colony.all()) do
    local function step(f) -- a colony that is gone before its turn is left alone
      steps[#steps + 1] = function()
        if colony.all()[c.id] == c then f() end
      end
    end
    local away = math.huge
    for _, p in ipairs(players) do away = math.min(away, colony.away(c, p.x, p.z)) end
    if away > FAR and not c.left then
      c.left = away_time.now(now)
      colony.save(c)
    elseif away < NEAR and c.left then
      step(function() away_time.back(c, now) end) -- before the citizens: their figures are made when it is done
    end
    move_in(c)
    local want, orders = work.wanted(c), false
    local lacking = false
    for _, b in ipairs(c.buildings) do orders, lacking = orders or b.job ~= nil, lacking or b.missing ~= nil end
    for _, who in ipairs(c.people) do
      if who.job then want[who.job] = (want[who.job] or 0) - 1 end
    end
    looks[c.id] = (looks[c.id] or 0) + pace
    local free = {}
    for _, who in ipairs(c.people) do free[#free + 1] = not who.job and who or nil end
    for _, trade in ipairs(TRADES) do -- those without work take the trades the colony lacks, the one who suits it best first
      while #free > 0 and (want[trade] or 0) > 0 do
        local who, at = skills.best(free, trade)
        table.remove(free, at)
        who.job, want[trade] = trade, want[trade] - 1
        colony.save(c)
      end
    end
    -- food = nil: not looked yet, false: nothing to eat. stock: the chests as clothes.lua read them in this round.
    local k = { c = c, want = want, orders = orders, lacking = lacking, away = away, taught = research.teaching(c), gone = {}, out = {} } -- out: the live citizens, for the guards
    -- new jobs for the buildings every ten seconds, one here and one there between the citizens: looking over a wood or all the
    -- chests is work enough for one tick
    local due = looks[c.id] % 5 < pace and not c.left and c.buildings or {}
    local apart, given = math.max(math.floor(#c.people / (#due + 1)), 1), 0
    local function give()
      given = given + 1
      local b = due[given]
      if b then step(function() work.building(c, b) end) end
    end
    for n, who in ipairs(c.people) do
      if n % apart == 0 then give() end
      step(function()
        for i, other in ipairs(c.people) do -- where they stand now: the list may have changed since the round began
          if other == who then return look(r, k, who, i) end
        end
      end)
    end
    while given < #due do give() end
    if not c.left then step(function() finish(r, k) end) end
  end
  return steps
end

-- Everyone is looked at once in a round, a few in each part, so that a big colony does not stall the server. A big one is
-- looked at half as often: looking at a few at a time costs more in all, as the game must find each of them anew. Where the figures are is asked for all of them at once when the round begins: one list costs less than a question
-- for each citizen.
tnx.on("tick", function()
  if not steps then return end
  if phase == 0 then -- the list of every NPC is work enough for one tick: the citizens come in the next parts
    local all = 0
    for _, c in pairs(colony.all()) do all = all + #c.people end
    pace = all > BIG and 2 or 1
    if fresh then
      fresh, steps, done = false, {}, 0
      old_figures()
    else
      steps, done = round(), 0
    end
  elseif phase % STEP == 0 then
    for _ = 1, math.ceil((#steps - done) / ((TICK * 10 * pace - phase) / STEP)) do
      done = done + 1
      steps[done]()
    end
  end
  phase = (phase + 1) % (TICK * 10 * pace)
end)

-- Figures left from the last time the world was open are taken over as they are. The game saved each with its sack at
-- the very moment of the save, and our own copy can be a look old: theirs is the one that counts. Done at the first look, not
-- at world_started, when the game has not told us yet what they carry.
function old_figures()
  for _, n in ipairs(tnx.npcs.list()) do
    if n.id:sub(1, #P) == P then
      local cid, num = n.id:match("^" .. P .. "c(.-)_(%d+)$")
      local c = colony.all()[tonumber(cid) or cid]
      local mine
      for _, who in ipairs(c and c.people or {}) do
        if tostring(who.n) == num then
          -- kept as it is, with its sack and its work: made again, what it picked up since our last look would be lost
          mine, live[n.id] = true, { colony = c.id, n = who.n, kept = true }
          if n.items then
            who.sack = n.items
            colony.save(c)
          end
        end
      end
      if not mine then tnx.npcs.remove(n.id) end
    end
  end
end

function Z.start()
  live, waited = {}, {}
  fresh = true
  steps, done, phase = {}, 0, 1 -- the first round begins two seconds after the start
end

colony.on_removed = function(c)
  work.forget(c)
  buildings.forget(c)
  for id, l in pairs(live) do
    if l.colony == c.id then drop(id) end
  end
end

-- Someone stands where the builder is to put a block (stuck in a hole in the wall on the way to bed): the figure is taken
-- away and made again at the town hall on the next look, and keeps away from its bed for a while. Without that it was made
-- again at the bed at night, in the house that is being built, and stood in the way once more.
tnx.on("npc_step_failed", function(e)
  if e.reason ~= "blocked_by_body" then return end
  for id in pairs(live) do
    local n = id ~= e.id and tnx.npcs.get(id)
    if n and math.abs(n.x - e.x - 0.5) < 1.5 and math.abs(n.z - e.z - 0.5) < 1.5 and math.abs(n.y - e.y) < 3 then
      drop(id)
      shooed[id] = SHOO
    end
  end
end)

tnx.on("npc_died", function(e)
  local l = live[e.id]
  local c = l and colony.all()[l.colony]
  if not c then return end
  live[e.id] = nil
  leave(c, l.n, "died")
  tnx.npcs.remove(e.id)
end)

tnx.on("npc_used", function(e)
  local l = live[e.id]
  if not l then return end
  local c = colony.all()[l.colony]
  local worst
  for _, who in ipairs(c and c.people or {}) do
    if who.n == l.n then
      worst = needs.worst(who)
      if e.player == c.owner then Z.on_used(e.player, c, who) end -- main.lua: the window of a citizen
    end
  end
  if tnx.mobs.say then
    tnx.mobs.say("npc:" .. e.id, line(l, worst), { name = e.name })
  else
    tnx.players.message(e.player, line(l, worst), { name = e.name })
  end
end)

return Z
