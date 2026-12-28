-- The people of the colonies. One moves in for each free bed, a little at a time. They are kept in the colony (a name and a number);
-- the figure in the world is only there while a player is near, as in Nordic Villages, because the game holds few NPCs at a time.
local P = "nordic_colonies:"
local M = "mod.nordic_colonies."
local colony = require("colony")
local needs = require("needs")
local clothes = require("clothes")
local buildings = require("buildings")
local work = require("work")
local guard = require("guard")
local Z = {}

local NEAR, FAR = 72, 104     -- blocks from a player to the town hall: figures are made within, taken away outside
local ROOM = 230              -- NPCs in the world before we stop making figures (the game holds 256, and the villages want some)
local WAIT = 30               -- ticks of two seconds between two who move in
local TICK = 2                -- seconds between two looks at everyone
local STARVE = 300            -- ticks with nothing at all to eat before someone leaves the colony (ten minutes)
local STARVE_APART = 30      -- ticks between two who leave because they starve (one minute)
local SHOO = 60                -- looks someone who stood in the builder's way keeps away from the bed (two minutes)
local UNHAPPY = 150           -- ticks under 25 in happiness before someone leaves (five minutes)
local EAT_ANYWAY = 30         -- ticks on the way to a chest before they eat from where they stand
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
  { goal = P .. "stroll", when = { { memory = AROUND } }, act = { wander = 8, around = AROUND, pause = 6 } },
} })

local TRADES = { "builder", "guard", "forester", "farmer", "miner", "courier" }
local looks = {} -- colony id -> ticks, for what is done now and then
local fresh, old_figures -- the first look after the world started: the figures the game saved are taken over first
local shooed = {} -- npc id -> looks left away from the bed: it stood where the builder was to put a block
local live = {}  -- npc id -> { colony, n, state, ready, chest, hungry }
local waited = {} -- colony id -> ticks since someone moved in

local function same(a, b)
  for k, v in pairs(a) do if b[k] ~= v then return false end end
  for k in pairs(b) do if a[k] == nil then return false end end
  return true
end

local function npc_id(c, who) return P .. "c" .. c.id .. "_" .. who.n end

local function bed_of(c, i) return colony.place(c.beds[i]) end

local function chests(c) -- where the chests of the colony stand, as whole blocks
  local out = {}
  for _, key in ipairs(c.chests) do
    local at = colony.place(key)
    out[#out + 1] = { x = math.floor(at.x), y = at.y, z = math.floor(at.z) }
  end
  return out
end

-- The first chest on the land with something to eat: { at, x, y, z, item, food }, or nil.
local function larder(c)
  local food = needs.food()
  for _, key in ipairs(c.chests) do
    local at = colony.place(key)
    local x, y, z = math.floor(at.x), at.y, math.floor(at.z)
    local got = tnx.containers.list(x, y, z)
    for item in pairs(got and got.items or {}) do
      if food[item] then return { at = at, x = x, y = y, z = z, item = item, food = food[item] } end
    end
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
  waited[c.id] = (waited[c.id] or WAIT) + (happy >= 80 and 2 or 1)
  c.sad = happy < 25 and (c.sad or 0) + 1 or nil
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

local function tick()
  if fresh then
    fresh = false
    return old_figures()
  end
  local now = tnx.calendar.get()
  local night = Z.asleep(now.hour + (now.minute or 0) / 60)
  local players = {}
  for _, p in ipairs(tnx.players.list()) do
    if (p.frame or 0) == 0 and p.x then players[#players + 1] = p end
  end
  local count = #tnx.npcs.list()
  for _, c in pairs(colony.all()) do
    move_in(c)
    local food, gone = nil, {} -- nil: not looked yet, false: nothing to eat
    local stock -- the chests as clothes.lua read them in this look
    local want, orders = work.wanted(c), false
    local lacking = false
    for _, b in ipairs(c.buildings) do orders, lacking = orders or b.job ~= nil, lacking or b.missing ~= nil end
    for _, who in ipairs(c.people) do
      if who.job then want[who.job] = (want[who.job] or 0) - 1 end
    end
    looks[c.id] = (looks[c.id] or 0) + 1
    if looks[c.id] % 5 == 0 then work.tick(c) end -- new jobs for the buildings every ten seconds
    for _, who in ipairs(c.people) do -- those without work take the trades the colony lacks
      for _, trade in ipairs(TRADES) do
        if not who.job and (want[trade] or 0) > 0 then
          who.job, want[trade] = trade, want[trade] - 1
          colony.save(c)
        end
      end
    end
    local out = {} -- the live citizens, for the guards
    local away = math.huge
    for _, p in ipairs(players) do away = math.min(away, ((p.x - c.x) ^ 2 + (p.z - c.z) ^ 2) ^ 0.5) end
    for i, who in ipairs(c.people) do
      local id, ref = npc_id(c, who), "npc:" .. npc_id(c, who)
      shooed[id] = shooed[id] and shooed[id] > 1 and shooed[id] - 1 or nil
      local l = live[id]
      if l and away > FAR then
        drop(id)
      elseif not l and away < NEAR and count < ROOM then
        local at = (night and not shooed[id] and bed_of(c, i)) or { x = c.x + 0.5, y = c.y + 1, z = c.z + 0.5 }
        tnx.npcs.create(id, "nordic_villages:" .. (who.job == "guard" and "guard_" or "villager_") .. who.sex, at.x, at.y + 0.6, at.z, who.name, "player:" .. c.owner)
        live[id], count = { colony = c.id, n = who.n }, count + 1
      elseif l then
        local n = tnx.npcs.get(id)
        if n and n.alive and n.uid >= 0 then
          if not l.ready then
            l.ready = true
            tnx.goals.assign(ref, P .. "life")
            needs.give(ref, who)
            tnx.memory.remember(ref, AROUND, { x = c.x + 0.5, y = c.y, z = c.z + 0.5 })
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
          guard.body(n.uid, id)
          out[#out + 1] = { id = id, x = n.x, y = n.y, z = n.z, guard = who.job == "guard", l = l }
          local night = night and who.job ~= "guard" -- the guards keep watch at night, and sleep when they must
          local bed = not shooed[id] and bed_of(c, i)
          local in_bed = bed and l.state == "home" and (n.x - bed.x) ^ 2 + (n.z - bed.z) ^ 2 < 9
          if needs.climate() and looks[c.id] % 5 == 0 then -- now and then: a coat for one who freezes, a cape for one who is soaked
            for kind, need in pairs({ warmth = needs.COLD, rain = needs.WET }) do
              if needs.low(ref, need) then
                stock = stock or chests(c) -- read once in a look, however many freeze
                if clothes.dress(who, kind, stock, c.owner) then colony.save(c, i) end
              end
            end
          end
          needs.step(ref, TICK, in_bed and (night or needs.low(ref, needs.REST)), clothes.wearing(who))
          needs.keep(ref, who)
          local state = "out"
          if needs.low(ref, needs.HUNGER) then -- food first, then a roof, then the day
            if food == nil then food = larder(c) or false end
            if food then
              state, l.hungry = "eat", (l.state == "eat" and l.hungry or 0) + 1
              -- shortcut: eats from where they stand after a minute, because figures cannot open doors yet (core PR 647)
              if (n.x - food.at.x) ^ 2 + (n.y - food.at.y) ^ 2 + (n.z - food.at.z) ^ 2 < 6.25 or l.hungry > EAT_ANYWAY then
                l.hungry = 0
                local got = tnx.containers.extract(food.x, food.y, food.z, food.item, 1, { as = "player:" .. c.owner }) -- the land is guarded: they take as the owner
                if got and got.ok and got.moved == 1 then
                  tnx.needs.add(ref, needs.HUNGER, food.food)
                else
                  food = nil -- that chest is out of it: the next one looks again (not after every bite: the food may lie in the last chest)
                end
                state, l.hungry = "out", 0
              end
              who.starved = nil
            else
              who.starved = (who.starved or 0) + 1
              if who.starved == 1 then tnx.players.message(c.owner, M .. "hungry", { name = who.name }) end
              if who.starved > STARVE then gone[#gone + 1] = { id = id, n = who.n } end
            end
          end
          if state ~= "eat" and bed and (night or needs.low(ref, needs.REST) or needs.wants_home(ref)) then
            state = "home"
          elseif state == "out" and who.job and (orders or who.job ~= "builder") then
            state = "work"
          end
          local chest = state == "eat" and food.x .. "," .. food.z or nil
          if l.state ~= state or l.chest ~= chest then
            l.state, l.chest = state, chest
            local go = state == "eat" and food.at or state == "home" and bed
            if go then tnx.memory.remember(ref, GO, go) else tnx.memory.forget(ref, GO) end
            if who.job then
              if state == "work" then tnx.memory.remember(ref, WORK .. who.job, { x = c.x + 0.5, y = c.y, z = c.z + 0.5 }) else tnx.memory.forget(ref, WORK .. who.job) end
            end
          end
          -- over the head: the name, and what plagues them or what they do
          local worst = needs.worst(who)
          local text = worst and "row_" .. worst or state == "home" and "row_asleep" or who.job == "builder" and lacking and "row_missing" or who.job and "job_" .. who.job or ""
          if tnx.mobs.set_label and l.label ~= text then
            l.label = text
            tnx.mobs.set_label(ref, { name = who.name, status = text ~= "" and M .. text or nil, color = worst and "#ff9a70" or nil })
          end
        end
      end
    end
    guard.tick(c, out, now)
    -- after the round, so that nobody is skipped. One at a time, a minute apart: when the food runs out everyone starves at
    -- once, and the owner must have the time to do something about it before the colony is empty
    c.mourn = (c.mourn or 0) - 1
    local g = c.mourn <= 0 and gone[1]
    if g then
      c.mourn = STARVE_APART
      leave(c, g.n, "starved")
      live[g.id] = nil
      tnx.npcs.remove(g.id)
    end
  end
end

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
  tnx.timers.every(TICK, P .. "tick")
end

tnx.on("timer", function(e) if e.name == P .. "tick" then tick() end end)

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
    if who.n == l.n then worst = needs.worst(who) end
  end
  tnx.players.message(e.player, M .. (worst and "talk_" .. worst or l.state == "home" and "talk_night" or "talk_day"), { name = e.name })
end)

return Z
