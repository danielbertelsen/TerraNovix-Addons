-- The people of the colonies. One moves in for each free bed, a little at a time. They are kept in the colony (a name and a number);
-- the figure in the world is only there while a player is near, as in Nordic Villages, because the game holds few NPCs at a time.
local P = "nordic_colonies:"
local M = "mod.nordic_colonies."
local colony = require("colony")
local needs = require("needs")
local buildings = require("buildings")
local Z = {}

local NEAR, FAR = 72, 104     -- blocks from a player to the town hall: figures are made within, taken away outside
local ROOM = 230              -- NPCs in the world before we stop making figures (the game holds 256, and the villages want some)
local WAIT = 30               -- ticks of two seconds between two who move in
local TICK = 2                -- seconds between two looks at everyone
local STARVE = 300            -- ticks with nothing at all to eat before someone leaves the colony (ten minutes)
local EAT_ANYWAY = 30         -- ticks on the way to a chest before they eat from where they stand
local NAMES = {
  m = { "Aksel", "Arne", "Bjørn", "Eirik", "Einar", "Gunnar", "Halvor", "Håkon", "Ivar", "Knut", "Leif", "Magnus", "Nils", "Odd", "Olav", "Ragnar", "Sigurd", "Steinar", "Torstein", "Trygve" },
  f = { "Alma", "Astrid", "Aud", "Dagny", "Embla", "Frida", "Gerd", "Gudrun", "Hedda", "Hilde", "Ingrid", "Kari", "Liv", "Ragnhild", "Randi", "Sigrid", "Solveig", "Tora", "Turid", "Unni" },
}

local GO, AROUND, WORK = P .. "go", P .. "around", P .. "work"
tnx.register_goal_set({ id = P .. "life", rules = {
  { goal = P .. "go", when = { { memory = GO } }, act = { go = { memory = GO }, reach = 1.5 } },
  { goal = P .. "work", when = { { memory = WORK } }, act = { work = buildings.BOARD } },
  { goal = P .. "stroll", when = { { memory = AROUND } }, act = { wander = 8, around = AROUND, pause = 6 } },
} })

local live = {}  -- npc id -> { colony, n, state, ready, chest, hungry }
local waited = {} -- colony id -> ticks since someone moved in

local function npc_id(c, who) return P .. "c" .. c.id .. "_" .. who.n end

local function bed_of(c, i) return colony.place(c.beds[i]) end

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

local function move_in(c)
  local cap = math.min(#c.beds, tnx.settings.get("max_citizens") or 50)
  waited[c.id] = (waited[c.id] or WAIT) + 1
  if #c.people >= cap or waited[c.id] < WAIT then return end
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
    local orders, builders = false, 0
    for _, b in ipairs(c.buildings) do orders = orders or b.job ~= nil end
    for _, who in ipairs(c.people) do builders = builders + (who.job == "builder" and 1 or 0) end
    for _, who in ipairs(c.people) do -- the first without work becomes a builder when there is something to build
      if orders and builders < buildings.builders(c) and not who.job then
        who.job, builders = "builder", builders + 1
        colony.save(c)
      end
    end
    local away = math.huge
    for _, p in ipairs(players) do away = math.min(away, ((p.x - c.x) ^ 2 + (p.z - c.z) ^ 2) ^ 0.5) end
    for i, who in ipairs(c.people) do
      local id, ref = npc_id(c, who), "npc:" .. npc_id(c, who)
      local l = live[id]
      if l and away > FAR then
        drop(id)
      elseif not l and away < NEAR and count < ROOM then
        local at = (night and bed_of(c, i)) or { x = c.x + 0.5, y = c.y + 1, z = c.z + 0.5 }
        tnx.npcs.create(id, "nordic_villages:villager_" .. who.sex, at.x, at.y + 0.6, at.z, who.name, "player:" .. c.owner)
        live[id], count = { colony = c.id, n = who.n }, count + 1
      elseif l then
        local n = tnx.npcs.get(id)
        if n and n.alive and n.uid >= 0 then
          if not l.ready then
            l.ready = true
            tnx.goals.assign(ref, P .. "life")
            needs.give(ref, who)
            tnx.memory.remember(ref, AROUND, { x = c.x + 0.5, y = c.y, z = c.z + 0.5 })
          end
          if who.job == "builder" and not l.builder then -- may build, break and open chests on the guarded land, and takes orders from the board
            l.builder = true
            tnx.areas.set_role(c.area, ref, "member")
            tnx.jobs.join(ref, buildings.BOARD)
          end
          local bed = bed_of(c, i)
          local in_bed = bed and l.state == "home" and (n.x - bed.x) ^ 2 + (n.z - bed.z) ^ 2 < 9
          needs.step(ref, n, TICK, in_bed and (night or needs.low(ref, needs.REST)))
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
                if got and got.ok and got.moved == 1 then tnx.needs.add(ref, needs.HUNGER, food.food) end
                food = nil -- the next one looks again: that may have been the last piece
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
          elseif state == "out" and who.job == "builder" and orders then
            state = "work"
          end
          local chest = state == "eat" and food.x .. "," .. food.z or nil
          if l.state ~= state or l.chest ~= chest then
            l.state, l.chest = state, chest
            local go = state == "eat" and food.at or state == "home" and bed
            if go then tnx.memory.remember(ref, GO, go) else tnx.memory.forget(ref, GO) end
            if state == "work" then tnx.memory.remember(ref, WORK, { x = c.x + 0.5, y = c.y, z = c.z + 0.5 }) else tnx.memory.forget(ref, WORK) end
          end
        end
      end
    end
    for _, g in ipairs(gone) do -- after the round, so that nobody is skipped
      leave(c, g.n, "starved")
      live[g.id] = nil
      tnx.npcs.remove(g.id)
    end
  end
end

-- Figures left from the last time the world was open are made again from the colonies.
function Z.start()
  live, waited = {}, {}
  for _, n in ipairs(tnx.npcs.list()) do
    if n.id:sub(1, #P) == P then tnx.npcs.remove(n.id) end
  end
  tnx.timers.every(TICK, P .. "tick")
end

tnx.on("timer", function(e) if e.name == P .. "tick" then tick() end end)

colony.on_removed = function(c)
  buildings.forget(c)
  for id, l in pairs(live) do
    if l.colony == c.id then drop(id) end
  end
end

-- Someone stands where the builder is to put a block (stuck in a hole in the wall on the way to bed): the figure is taken
-- away and made again at the town hall on the next look.
tnx.on("npc_step_failed", function(e)
  if e.reason ~= "blocked_by_body" then return end
  for id in pairs(live) do
    local n = id ~= e.id and tnx.npcs.get(id)
    if n and math.abs(n.x - e.x - 0.5) < 1.5 and math.abs(n.z - e.z - 0.5) < 1.5 and math.abs(n.y - e.y) < 3 then drop(id) end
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
