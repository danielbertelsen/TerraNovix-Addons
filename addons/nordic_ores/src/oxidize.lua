-- Kobberblokka oksiderer i fire trinn (ny, preget, værslitt, oksidert). Bare dekor: ingenting annet avhenger av trinnet.
-- Motoren holder tiden (register_update gir `dt`, også etter søvn og tid borte), så sjansen regnes av dt og er lik
-- om dt er 5 sekunder eller et døgn. Blokka må ha minst én side mot luft; regn gir raskere slitasje. Øks skraper ett trinn tilbake.
local M = "nordic_ores:"
local stages = { "copper_block", "copper_block_exposed", "copper_block_weathered", "copper_block_oxidized" }
local SECONDS = 2400 -- snitt per trinn (40 minutter)
local RAIN = 1.5
local nxt, prev = {}, {}
for i, s in ipairs(stages) do
  if stages[i + 1] then
    nxt[M .. s] = M .. stages[i + 1]
    tnx.register_update({ block = M .. s, near = 30, away = 120, wake = true })
  end
  if i > 1 then prev[M .. s] = M .. stages[i - 1] end
end

local function open_air(x, y, z)
  for _, d in ipairs({ { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }) do
    local b = tnx.world.get_block(x + d[1], y + d[2], z + d[3])
    if b == "air" or b == "base:air" then return true end
  end
  return false
end

local function raining()
  local w = tnx.weather and tnx.weather.get and tnx.weather.get()
  return w ~= nil and (w.precipitation == "rain" or w.precipitation == "sleet")
end

tnx.on("block_update", function(e)
  local to = nxt[e.block]
  if not to or (e.frame or 0) ~= 0 then return end
  if not open_air(e.x, e.y, e.z) then return end
  local dt = e.dt
  if raining() then dt = dt * RAIN end
  if math.random() < 1 - math.exp(-dt / SECONDS) then
    tnx.world.set_block(e.x, e.y, e.z, to)
  end
end)

tnx.on("item_used", function(e)
  if not e.has_target or not e.item or not e.item:match("_axe$") then return end
  local to = prev[tnx.world.get_block(e.x, e.y, e.z)]
  if not to then return end
  tnx.world.set_block(e.x, e.y, e.z, to)
  tnx.play_sound("base:till", e.x + 0.5, e.y + 0.5, e.z + 0.5)
end)
