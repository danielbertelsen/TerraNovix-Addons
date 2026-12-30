-- The nøkk: when it gets hold of someone it pulls them out into the water, and down when they are in it.
local ID = "nordic_enemies:nokken"
local PULL, LIFT, DOWN = 9, 4, 5 -- blocks a second: towards it, over the edge of the bank, under

tnx.on("before_player_damage", function(e)
  if e.cause ~= "mob" or e.attacker_id ~= ID then return end
  local p
  for _, one in ipairs(tnx.players.list()) do
    if one.id == e.player then p = one end
  end
  if not p then return end
  local by, best
  for _, m in ipairs(tnx.mobs.list()) do -- the event does not say which one it was: the closest
    local d = (m.x - p.x) ^ 2 + (m.z - p.z) ^ 2
    if m.id == ID and (not best or d < best) then by, best = m, d end
  end
  if not by then return end
  local len = math.max(0.5, math.sqrt(best))
  local wet = (tnx.world.get_block(math.floor(p.x), math.floor(p.y + 0.5), math.floor(p.z)) or ""):find("water")
  tnx.players.push(p.id, { x = (by.x - p.x) / len * PULL, y = wet and -DOWN or LIFT, z = (by.z - p.z) / len * PULL })
end)
