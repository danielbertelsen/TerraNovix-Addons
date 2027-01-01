-- Klima (punkt 641): temperatur før årstiden (sommer +5, vinter -20), nedbør (1 er vanlig) og hvor mye det blåser (1 er åpent land). Spillet legger til årstid, høyde
-- og vær, avgjør om det regner, sludder eller snør, og lager snøfokk av sterk vind om vinteren. Uten klima har et biom 15 grader.
local P = "nordic_biomes:"
for id, c in pairs({
  highlands              = {  2, 1.2, 1.4, 0.55, 0.70 },
  vidda                  = {  3, 0.7, 1.4, 0.50, 0.65 },
  mountain_plateau       = {  5, 1.0, 1.3, 0.50, 0.65 },
  birch_hillside         = {  9, 1.0, 0.9, 0.55, 0.70 },
  bilberry_spruce_forest = { 11, 1.1, 0.6, 0.70, 0.85 }, -- le og fuktig mellom granene
  bog                    = { 11, 1.3, 1.0, 0.85, 0.95 },
  pine_heath             = { 12, 0.7, 0.7, 0.45, 0.60 }, -- tørr furumo
  hill_pasture           = { 12, 1.0, 1.1, 0.55, 0.70 },
  hay_meadow             = { 15, 1.0, 1.0, 0.50, 0.65 },
  skerries               = { 11, 0.8, 1.5, 0.70, 0.80 }, -- åpent mot havet
  limestone_coast        = { 13, 0.6, 1.3, 0.60, 0.75 }, -- lite regn og mye vind
  glacier                = { -4, 1.2, 1.5, 0.60, 0.75 }, -- kaldt hele året, vind ned breen
  glacier_foreland       = {  4, 0.9, 1.3, 0.55, 0.70 },
  lava_field             = { 13, 0.7, 1.3, 0.45, 0.60 },
  ash_cone               = { 11, 0.7, 1.5, 0.45, 0.60 },
  lava_vent              = { 30, 0.5, 0.8, 0.30, 0.40 }, -- varmt ved lavaen
  old_forest             = { 12, 1.1, 0.4, 0.75, 0.90 }, -- stille og fuktig under store trær
  canyon                 = { 14, 0.7, 0.8, 0.45, 0.60 }, -- lunt og tørt mellom veggene
  oak_grove              = { 16, 0.9, 0.7, 0.60, 0.75 },
}) do
  tnx.register_climate({ id = P .. id, temperature = c[1], precipitation = c[2], wind = c[3], humidity_day = c[4], humidity_night = c[5] })
end
