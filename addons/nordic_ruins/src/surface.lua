-- Over the ground: abandoned buildings scattered across the land. The buildings are drawn by tools/build.py (ruins.lua); where
-- and how often they stand is PLACES below. Every building has a "lair" marker (structures.find), for later enemy addons.
local P = "nordic_ruins:"
local loaded = require("loaded")
require("loot")

local function first_loaded(blocks)
  for id in blocks:gmatch("[^|]+") do
    if id == "." then return "air" end
    if loaded(id) then return loaded(id) end
  end
end

-- kind = { chance per variant, biomes, max slope under it }. For every variant the world is split in squares of SPACING
-- blocks, and a square gets it with `chance` percent. Raise the chance for more ruins.
local SPACING = 384
local TEMPERATE, COLD = { "#temperate" }, { "#forest", "#cold", "#wet" }
local PLACES = {
  cabin = { 9, COLD, 4 }, camp = { 7, nil, 4 }, tower = { 6, nil, 4 }, burned = { 5, { "#temperate", "#forest" }, 4 },
  farm = { 6, TEMPERATE, 4 }, longhouse = { 5, { "#temperate", "#cold" }, 3 }, mill = { 5, { "#grassland", "#cold" }, 3 },
  church = { 4, { "#temperate", "#cold" }, 3 }, stones = { 5, nil, 3 }, mound = { 5, { "#temperate", "#cold" }, 3 },
  boathouse = { 14, { "#coast", "#freshwater", "#wet" }, 3 }, smithy = { 12, TEMPERATE, 5 }, inn = { 7, TEMPERATE, 4 },
  minemouth = { 8, { "#mountain", "#cold", "#forest" }, 5 }, kiln = { 7, { "#forest" }, 4 }, stand = { 5, { "#forest", "#grassland" }, 4 },
  fort = { 3, nil, 3 }, gamme = { 5, { "#cold", "#forest" }, 4 }, chapel = { 5, { "#temperate", "#cold" }, 3 },
  hayloft = { 6, { "#grassland", "#temperate" }, 4 }, manor = { 7, TEMPERATE, 5 }, runestone = { 5, nil, 4 },
}
-- Every ruin gets its ground levelled, and the land slopes softly down to it (`blend` blocks). The big ones are rare (squares of
-- 1024 blocks) and may move more ground, so the gate is never buried or hanging.
local GRAND, GRAND_SPACING = { "#temperate", "#forest", "#grassland" }, 1024
local PLOT = { max_cut = 4, max_fill = 4, margin = 1, blend = 8 }
local GRAND_PLOT = { max_cut = 8, max_fill = 8, margin = 4, blend = 20 }
for kind, chance in pairs({ mansion = 40, castle = 45, abbey = 45 }) do
  PLACES[kind] = { chance, GRAND, 8, spacing = GRAND_SPACING, plot = GRAND_PLOT }
end

for _, h in ipairs(require("ruins")) do
  local palette = {}
  for k, blocks in pairs(h.palette) do palette[k] = first_loaded(blocks) end
  local def = { id = P .. h.id, anchor = h.anchor, layers = h.layers, palette = palette, contents = h.contents, markers = h.markers,
    turn_blocks = true }
  local place = PLACES[h.id:match("^(%a+)_%d")]
  if place then
    def.placement = { spacing = place.spacing or SPACING, chance = place[1], biomes = place[2], max_slope = place[3],
      check_footprint = true, plot = place.plot or PLOT }
    if h.id:match("^farm_") then -- the farm has its outbuildings around the house
      def.placement.children = {
        { structure = P .. "barn", count = { 1, 1 }, radius = { 14, 20 } },
        { structure = P .. "storehouse", count = { 0, 1 }, radius = { 12, 20 } },
        { structure = P .. "well", count = { 1, 1 }, radius = { 8, 16 } },
      }
      def.placement.path = { block = "base:gravel", width = 2, around = true }
    end
  end
  tnx.register_structure(def)
end
