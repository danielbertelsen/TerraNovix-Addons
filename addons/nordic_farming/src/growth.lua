-- Vekst: hver plante er en blokk (<id>_1, _2, _3). Motoren holder tiden (register_update): den finner plantene selv,
-- husker fravær og søvn, og gir `dt`. Snittet per trinn er `seconds`; sjansen regnes av dt, så resultatet er likt
-- om dt er 5 sekunder eller et døgn. Om vinteren står veksten stille; regn på planten gir litt raskere vekst.
local data = require("data")
local sky = require("sky")
local prefix = "nordic_farming:"
local RAIN = 1.3
local stage_of = {}

for _, crop in ipairs(data.crops) do
  for n = 1, 2 do
    local id = prefix .. crop.id .. "_" .. n
    stage_of[id] = { next = prefix .. crop.id .. "_" .. (n + 1), seconds = crop.seconds }
    tnx.register_update({ block = id, near = 5, away = 30, wake = true })
  end
end

tnx.on("block_update", function(e)
  local st = stage_of[e.block]
  if not st or (e.frame or 0) ~= 0 then return end
  if sky.winter() then return end
  if tnx.world.get_block(e.x, e.y - 1, e.z) ~= "base:farmland" then return end
  local dt = e.dt
  if sky.raining(e) then dt = dt * RAIN end
  if math.random() < 1 - math.exp(-dt / st.seconds) then
    tnx.world.set_block(e.x, e.y, e.z, st.next)
  end
end)
