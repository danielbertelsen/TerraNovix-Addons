-- Biomfarger (API 1.175): en faktor på fargen til gress og løv med fargeprofil i hvert biom. Spillet blander glatt
-- mellom biomene. Hvit (#ffffff) er nøytral.
local P = "nordic_biomes:"
for id, color in pairs({
  vidda = "#d8d0a8",                  -- brunt og gulgrått av lav og lyng
  bog = "#b8b88a",                    -- gulgrønn myr
  highlands = "#c4ccc0",              -- gråblått høyfjell
  mountain_plateau = "#ccd0b8",
  pine_heath = "#e8e0b8",             -- tørr furumo
  bilberry_spruce_forest = "#b8d8b0", -- dyp, mørk granskog
  birch_hillside = "#e0f0c0",         -- lys bjørkeli
  oak_grove = "#d0e8b8",
  hay_meadow = "#fff4b0",             -- gyllen slåtteeng
  skerries = "#dcd8b0",               -- vindtørt gress i sprekkene
  limestone_coast = "#ece4b4",
  glacier_foreland = "#d0d0b0",
  lava_field = "#d8dca0",             -- gulgrønn mose på lava
  ash_cone = "#d8d0a0",
  old_forest = "#a8d0a0",             -- dyp skygge
  canyon = "#ece0a8",
  hill_pasture = "#f0f4c8",
}) do
  tnx.register_biome_color({ id = P .. id, color = color })
end
