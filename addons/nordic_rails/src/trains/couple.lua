-- Kobling: høyreklikk på koblingsbjelken kobler vogna til eller fra. Et tog som stopper mot en vogn, kobler seg på av seg selv.
local rails = require("trains/track")
local B = require("trains/blocks")
local Route = require("trains/route")
local C = require("trains/cars")
local K = {}
local RANGE = C.GAP + 1.2

-- Kobler enden `name` på vogna til en ledig ende rett ved, også når vognene står hver sin vei. Gir true når det gikk.
function K.join(id, name)
  for _, n in ipairs(tnx.subgrids.couplers_near(id, name, RANGE)) do
    if tnx.subgrids.couple(id, name, n.id, n.coupler, { joint = "chain", range = RANGE }).ok then return true end
  end
  return false
end

-- Høyreklikk med tom hånd på koblingsbjelken i en ende av vogna.
tnx.on("block_used", function(e)
  local g = e.block == B.COUPLER and e.item == "" and C.clicked(e)
  local name = g and (e.x == 0 and "rear" or e.x == g.size.x - 1 and "front")
  if not name then return end
  if C.speed(e.frame) > 0.05 then return C.say(e.player, "car.moving") end
  if C.links(e.frame)[name].other then
    tnx.subgrids.decouple(e.frame, name)
    tnx.play_sound("nordic_rails:couple", g.x, g.y + 0.5, g.z)
    return C.say(e.player, "couple.off")
  end
  local joined = K.join(e.frame, name)
  if joined then tnx.play_sound("nordic_rails:couple", g.x, g.y + 0.5, g.z) end
  C.say(e.player, joined and "couple.on" or "couple.none")
end)

-- Den nærmeste sporvekselen i et togspor (sporvekselnøkkelen), eller nil.
function K.switch_near(x, y, z)
  for _, c in ipairs(rails.near(x, y, z, 6)) do
    for sign = -1, 1, 2 do
      local list, p = Route.branches(c.id, sign)
      if #list > 1 and (p.x - x) ^ 2 + (p.z - z) ^ 2 < 36 then return p end
    end
  end
end

function K.changed() end -- drive.lua legger ruta på nytt når en veksel endres

return K
