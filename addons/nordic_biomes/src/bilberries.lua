-- Plukket blåbærlyng blir moden igjen. Motoren holder tiden (register_update): den finner lyngen selv, og tiden
-- går videre over omstart, fravær og søvn. Snittet er REGROW_SECONDS, regnet av dt, så det er likt nær og borte.
local ripe = "nordic_biomes:bilberry"
local picked = ripe .. "_picked"
local REGROW_SECONDS = 90

tnx.register_update({ block = picked, near = 5, away = 30, wake = true })

tnx.on("block_update", function(e)
  if e.block ~= picked or (e.frame or 0) ~= 0 then return end
  if math.random() < 1 - math.exp(-e.dt / REGROW_SECONDS) then
    tnx.world.set_block(e.x, e.y, e.z, ripe)
  end
end)
