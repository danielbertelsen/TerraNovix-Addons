-- The people of the colonies. One moves in for each free bed, a little at a time. They are kept in the colony (a name and a number);
-- the figure in the world is only there while a player is near, as in Nordic Villages, because the game holds few NPCs at a time.
local P = "nordic_colonies:"
local M = "mod.nordic_colonies."
local colony = require("colony")
local Z = {}

local NEAR, FAR = 72, 104     -- blocks from a player to the town hall: figures are made within, taken away outside
local ROOM = 60               -- NPCs in the world before we stop making figures (the game holds 64, and the villages want some)
local WAIT = 30               -- ticks of two seconds between two who move in
local NAMES = {
  m = { "Aksel", "Arne", "Bjørn", "Eirik", "Einar", "Gunnar", "Halvor", "Håkon", "Ivar", "Knut", "Leif", "Magnus", "Nils", "Odd", "Olav", "Ragnar", "Sigurd", "Steinar", "Torstein", "Trygve" },
  f = { "Alma", "Astrid", "Aud", "Dagny", "Embla", "Frida", "Gerd", "Gudrun", "Hedda", "Hilde", "Ingrid", "Kari", "Liv", "Ragnhild", "Randi", "Sigrid", "Solveig", "Tora", "Turid", "Unni" },
}

local GO, AROUND = P .. "go", P .. "around"
tnx.register_goal_set({ id = P .. "life", rules = {
  { goal = P .. "go", when = { { memory = GO } }, act = { go = { memory = GO }, reach = 1.5 } },
  { goal = P .. "stroll", when = { { memory = AROUND } }, act = { wander = 8, around = AROUND, pause = 6 } },
} })

local live = {}  -- npc id -> { colony, n, state }
local waited = {} -- colony id -> ticks since someone moved in

local function npc_id(c, who) return P .. "c" .. c.id .. "_" .. who.n end

local function bed_of(c, i)
  local x, y, z = (c.beds[i] or ""):match("^(-?%d+),(-?%d+),(-?%d+)$")
  return x and { x = x + 0.5, y = y + 0, z = z + 0.5 }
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
          end
          local state = night and bed_of(c, i) and "home" or "out"
          if l.state ~= state then -- to bed at night, about the town hall by day
            l.state = state
            if state == "home" then
              tnx.memory.remember(ref, GO, bed_of(c, i))
            else
              tnx.memory.forget(ref, GO)
              tnx.memory.remember(ref, AROUND, { x = c.x + 0.5, y = c.y, z = c.z + 0.5 })
            end
          end
        end
      end
    end
  end
end

-- Figures left from the last time the world was open are made again from the colonies.
function Z.start()
  live, waited = {}, {}
  for _, n in ipairs(tnx.npcs.list()) do
    if n.id:sub(1, #P) == P then tnx.npcs.remove(n.id) end
  end
  tnx.timers.every(2, P .. "tick")
end

tnx.on("timer", function(e) if e.name == P .. "tick" then tick() end end)

colony.on_removed = function(c)
  for id, l in pairs(live) do
    if l.colony == c.id then drop(id) end
  end
end

tnx.on("npc_died", function(e)
  local l = live[e.id]
  local c = l and colony.all()[l.colony]
  if not c then return end
  for i, who in ipairs(c.people) do
    if who.n == l.n then
      table.remove(c.people, i)
      tnx.players.message(c.owner, M .. "died", { name = who.name })
      break
    end
  end
  colony.save(c)
  drop(e.id)
end)

tnx.on("npc_used", function(e)
  local l = live[e.id]
  if l then tnx.players.message(e.player, M .. (l.state == "home" and "talk_night" or "talk_day"), { name = e.name }) end
end)

return Z
