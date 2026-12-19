-- Hakken (verktøytypen `hoe` i items.json gir en hakke i hvert verktøymateriale): høyreklikk på gress eller jord med
-- fri luft over lager åker. Spaden gjør det samme i basen, så hakken er det nordiske valget. Hakken slites ikke av pløying ennå.
local tillable = { ["base:grass"] = true, ["base:dirt"] = true }

tnx.on("item_used", function(e)
  if not e.has_target or not e.item or not e.item:match("_hoe$") then return end
  local b = tnx.world.get_block(e.x, e.y, e.z)
  if not tillable[b] then return end
  local above = tnx.world.get_block(e.x, e.y + 1, e.z)
  if above ~= "air" and above ~= "base:air" then return end
  tnx.world.set_block(e.x, e.y, e.z, "base:farmland")
  tnx.play_sound("base:till", e.x + 0.5, e.y + 0.5, e.z + 0.5)
end)
