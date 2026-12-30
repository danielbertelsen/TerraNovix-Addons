-- Ville planter i Nordic Biomes (punkt 783): små klynger av urter, fargeplanter og korn i biomene de hører hjemme i.
-- Generatorkrok (trinn «final», ren funksjon av chunken). Uten Nordic Biomes finnes ingen av biomene, og ingenting skjer.
local B, W = "nordic_biomes:", "nordic_farming:wild_"
local PLANTS = {
  [B .. "hay_meadow"] = { "barley", "oats", "flax", "pea", "weld" },
  [B .. "hill_pasture"] = { "turnip", "woad", "weld", "flax" },
  [B .. "oak_grove"] = { "onion", "madder" },
  [B .. "birch_hillside"] = { "onion", "pea", "cabbage" },
  [B .. "pine_heath"] = { "woad", "madder" },
}
-- Bare på levende bakke, og bare over luft eller gress (ikke blomster, sopp eller trær).
local SOIL = { ["base:grass"] = true, ["base:moss"] = true, [B .. "meadow_turf"] = true }
local FREE = { air = true, ["base:air"] = true, ["base:tall_grass"] = true, [B .. "short_meadow_grass"] = true }

local biomes = {}
for id in pairs(PLANTS) do biomes[#biomes + 1] = id end
table.sort(biomes)

tnx.on_generate({ stage = "final", y_min = 96, y_max = 360, biomes = biomes }, function(g)
  if g.random(1, 100) > 30 then return end -- omtrent hver tredje chunk får en klynge
  local size = g.size
  local x, z = g.x0 + g.random(2, size - 3), g.z0 + g.random(2, size - 3)
  local plants = PLANTS[g.surface(x, z).biome]
  if not plants then return end
  local block = W .. plants[g.random(1, #plants)]
  for _ = 1, 6 do
    local px, pz = x + g.random(-2, 2), z + g.random(-2, 2)
    local y = g.surface(px, pz).height
    if y > g.y0 and y < g.y0 + size and SOIL[g.get(px, y - 1, pz) or ""] and FREE[g.get(px, y, pz) or "air"] then
      g.set(px, y, pz, block)
    end
  end
end)
