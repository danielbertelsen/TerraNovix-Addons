-- Vannplanter (0.7.0): nøkkerose på stille ferskvann og sjøgress på grunn bunn. Biomer kan bare sette planter på land,
-- så dette er en generatorkrok (trinn «final», ren funksjon av chunken): få prøver per chunk, og bare chunker der
-- vannflata ligger. Slås av med verdensvalget «Vannplanter».
local P = "nordic_biomes:"
local LILY, GRASS = P .. "water_lily", P .. "seagrass"
local BOTTOMS = { ["base:sand"] = true, ["base:gravel"] = true, ["base:clay"] = true, ["base:mud"] = true, ["base:dirt"] = true }

local function air(b) return b == nil or b == "air" or b == "base:air" end

-- g.surface: `height` er første celle over fast bunn, `water` første luftcelle over vannflata (vannet fyller height til water - 1).
tnx.on_generate({ stage = "final", y_min = 96, y_max = 360 }, function(g)
  if g.option("nordic_biomes_water_plants") == false then return end
  local y0, y1 = g.y0, g.y0 + g.size - 1
  for _ = 1, 10 do
    local x = g.x0 + g.random(0, g.size - 1)
    local z = g.z0 + g.random(0, g.size - 1)
    local s = g.surface(x, z)
    local floor, surface = s.height, s.water
    -- Hver blokk må ligge i denne chunken, men ikke hele vannsøylen: havflata (128) er en chunkgrense, så bunnen
    -- ligger nesten alltid i chunken under flata.
    if surface and surface > floor then
      local depth = surface - floor
      local biome = s.biome
      local sea = biome == "base:ocean" or biome == "base:coast"
      if not sea and surface - 1 >= y0 and surface <= y1 and g.random(1, 100) <= 22
          and g.get(x, surface - 1, z) == "base:water" and air(g.get(x, surface, z)) then
        g.set(x, surface, z, LILY)
      elseif depth <= 7 and floor - 1 >= y0 and floor <= y1 and BOTTOMS[g.get(x, floor - 1, z) or ""]
          and g.get(x, floor, z) == "base:water" and g.random(1, 100) <= (sea and 55 or 18) then
        g.set(x, floor, z, GRASS)
      end
    end
  end
end)
