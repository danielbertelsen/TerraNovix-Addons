-- When robbers raid a village (Nordic Enemies puts them out and sends them, see raid.lua there): the people run home and stay in,
-- the guards fight those who come close, and the players who killed robbers are thanked and paid when the last one is gone. The robbers are known by
-- the data field KEY = "<x>,<z>" of the village square, so a raid goes on after a restart. Without Nordic Enemies: no raids.
local KEY = "nordic_enemies_raid"
local PAY, CHIEF = 3, 10 -- copper ingots for a robber and for their chief
local R = {}

tnx.extend("nordic_enemies:raid", "nordic_villages:village", { structure = "nordic_villages:well_square", people = "nordic_villages:" })

local raiders = {} -- square -> the robbers left there
local kills = {}   -- square -> player -> copper earned. shortcut: not kept over a restart in the middle of a raid
local thanked = {} -- square -> the day the thanks last
local warned = {}  -- square -> the horn has sounded for the raid going on

-- Once each tick, before the people are told what to do. day: today.
function R.look(day)
  raiders = {}
  for _, m in ipairs(tnx.mobs.list()) do
    local at = m.data and m.data[KEY]
    if at then
      raiders[at] = raiders[at] or {}
      table.insert(raiders[at], m)
    end
  end
  for at, robbers in pairs(raiders) do
    local m = robbers[1]
    if not warned[at] then warned[at] = true; tnx.play_sound("nordic_villages:horn", m.x, m.y + 2, m.z) end
  end
  for at in pairs(warned) do
    if not raiders[at] then warned[at] = nil end
  end
  for at, by in pairs(kills) do
    if not raiders[at] then
      kills[at], thanked[at] = nil, day + 1
      for player, n in pairs(by) do
        tnx.inventory.give(player, "base:copper_ingot", n)
        tnx.players.message(player, "mod.nordic_villages.raid.paid", { n = n })
      end
    end
  end
end

function R.on(at) return raiders[at] ~= nil end
function R.thanks(at, day) return thanked[at] ~= nil and day <= thanked[at] end

-- A guard goes for the nearest robber who comes close, and does not run out into the dark after them.
function R.fight(id, at, n)
  local best, d
  for _, m in ipairs(raiders[at]) do
    local far = (m.x - n.x) ^ 2 + (m.z - n.z) ^ 2
    if far < 20 * 20 and (not d or far < d) then best, d = m, far end
  end
  if best then
    tnx.mobs.attack("npc:" .. id, "mob:" .. best.uid, { damage = 3, range = 1.6, cooldown = 1.2, chase = 32, give_up = 40 })
  end
end

tnx.on("mob_killed", function(e)
  local at = e.data and e.data[KEY]
  if not at or (e.player or 0) == 0 then return end
  kills[at] = kills[at] or {}
  kills[at][e.player] = (kills[at][e.player] or 0) + (e.id == "nordic_enemies:chief" and CHIEF or PAY)
end)

return R
