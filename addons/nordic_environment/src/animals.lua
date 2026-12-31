-- Animals that stand in toxic air lose a little health now and then. Being hurt makes the peaceful ones run, so most get away. Villagers, colonists
-- and other figures of addons are left alone.
local air = require("air")
local EVERY = 20

tnx.on("world_started", function() tnx.timers.every(EVERY, "animals") end)
tnx.on("timer", function(e)
  if e.name ~= "animals" or not air.on() then return end
  local places, animals = {}, {}
  for _, m in ipairs(tnx.mobs.list()) do
    if not m.npc and not m.ent then
      animals[#animals + 1] = m
      places[#places + 1] = { x = m.x, y = m.y + .5, z = m.z, frame = m.frame }
    end
  end
  for i, there in ipairs(tnx.pollution.at_many(places)) do
    if air.level(there) == 4 then tnx.mobs.damage(animals[i].uid, 1) end
  end
end)
