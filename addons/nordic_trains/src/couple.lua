-- Kobling: høyreklikk på koblingsbjelken kobler vogna til eller fra. Et tog som stopper mot en vogn, kobler seg på av seg selv.
local rails = require("rails")
local B = require("blocks")
local Route = require("route")
local C = require("cars")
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
    return C.say(e.player, "couple.off")
  end
  C.say(e.player, K.join(e.frame, name) and "couple.on" or "couple.none")
end)

-- Sporvekselnøkkel: bytter mellom rett fram og avgrening i den nærmeste vekselen.
local function junction(x, y, z)
  for _, c in ipairs(rails.near(x, y, z, 6)) do
    for sign = -1, 1, 2 do
      local list, p = Route.branches(c.id, sign)
      if #list > 1 and (p.x - x) ^ 2 + (p.z - z) ^ 2 < 36 then return p end
    end
  end
end

tnx.on("item_used", function(e)
  if e.item ~= "nordic_trains:switch_key" or not e.has_target or tnx.subgrids.get(e.frame or 0) then return end
  local p = junction(e.x + 0.5, e.y + 1, e.z + 0.5)
  if not p then return C.say(e.player, "switch.none") end
  if C.near(p.x, p.y, p.z, 3) then return C.say(e.player, "switch.busy") end
  local name = rails.switch_name(p.x, p.y, p.z)
  local branch = tnx.data.get(name) ~= "branch"
  tnx.data.set(name, branch and "branch" or "straight")
  C.say(e.player, branch and "switch.branch" or "switch.straight")
  K.changed()
end)

function K.changed() end -- drive.lua legger ruta på nytt når en veksel endres

return K
