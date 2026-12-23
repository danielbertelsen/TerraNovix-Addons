-- Kobling: tasten kobler vognene nærmest spilleren til eller fra. Et tog som stopper mot en vogn, kobler seg på av seg selv.
local rails = require("rails")
local Route = require("route")
local C = require("cars")
local K = {}
local RANGE = C.GAP + 1.2
tnx.register_key({ id = "couple", key = "U", text = "nordic_trains.key.couple" })

-- Kobler enden `name` på vogna til en ledig ende rett ved. Gir "ok", "turned" (vognene står hver sin vei) eller nil.
function K.join(id, name)
  local want = name == "front" and "rear" or "front"
  local turned
  for _, n in ipairs(tnx.subgrids.couplers_near(id, name, RANGE)) do
    if n.coupler ~= want then
      turned = true
    elseif tnx.subgrids.couple(id, name, n.id, want, { joint = "chain", range = RANGE }).ok then
      return "ok"
    end
  end
  return turned and "turned" or nil
end

local function nearest_end(player)
  local p = C.player(player)
  if not p then return end
  local best, bd
  for id in pairs(C.all()) do
    for name, c in pairs(C.links(id)) do
      if name == "front" or name == "rear" then
        local d = (c.world.x - p.x) ^ 2 + (c.world.y - p.y) ^ 2 + (c.world.z - p.z) ^ 2
        if d < 36 and (not bd or d < bd) then best, bd = { id = id, name = name, other = c.other }, d end
      end
    end
  end
  return best
end

tnx.on("key_pressed", function(e)
  if e.key ~= "couple" then return end
  local at = nearest_end(e.player)
  if not at then return C.say(e.player, "couple.none") end
  if C.speed(at.id) > 0.05 then return C.say(e.player, "car.moving") end
  if at.other then
    tnx.subgrids.decouple(at.id, at.name)
    return C.say(e.player, "couple.off")
  end
  local r = K.join(at.id, at.name)
  C.say(e.player, r == "ok" and "couple.on" or r == "turned" and "couple.turned" or "couple.none")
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
  if e.item ~= "nordic_trains:switch_key" or not e.has_target then return end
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
