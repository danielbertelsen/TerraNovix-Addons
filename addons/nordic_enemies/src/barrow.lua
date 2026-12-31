-- The haugbonde: the old farmer in his grave (Nordic Depths; camps.lua puts him there). He stands still until a chest in the grave is
-- opened, and then he goes for the one who stands closest to it.
local ID = "nordic_enemies:barrow_dweller"

tnx.on("loot_chest_opened", function(e)
  if not e.table:find("^nordic_depths:grave") then return end
  local function far(a) return math.sqrt((a.x - e.x) ^ 2 + (a.y - e.y) ^ 2 + (a.z - e.z) ^ 2) end
  local thief
  for _, p in ipairs(tnx.players.list()) do
    if (p.frame or 0) == (e.frame or 0) and (not thief or far(p) < far(thief)) then thief = p end
  end
  if not thief or far(thief) > 12 then return end
  local woke = false
  for _, m in ipairs(tnx.mobs.list()) do
    if m.id == ID and far(m) < 32 then
      woke = tnx.mobs.attack(m.uid, "player:" .. thief.id, { damage = 6, range = 1.9, cooldown = 1.3, chase = 40, give_up = 20 }) or woke
    end
  end
  if woke then tnx.players.message(thief.id, "mod.nordic_enemies.barrow") end
end)
