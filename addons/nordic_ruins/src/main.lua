-- Nordic Ruins: abandoned buildings scattered across the land. The buildings are drawn by tools/build.py (ruins.lua); where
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

-- kind = { spacing, chance per variant, biomes, max slope under it }. The world is split in squares of `spacing` blocks;
-- each square gets the variant with `chance` percent. Raise the chance for more ruins.
local PLACES = {
  cabin = { 256, 10, { "#forest", "#cold", "#wet" }, 4 },
  camp = { 256, 8, nil, 4 },
  tower = { 256, 6, nil, 4 },
  burned = { 256, 6, { "#temperate", "#forest" }, 4 },
  farm = { 256, 7, { "#temperate" }, 3 },
  longhouse = { 256, 5, { "#temperate", "#cold" }, 3 },
  mill = { 256, 5, { "#grassland", "#cold" }, 3 },
  church = { 256, 4, { "#temperate", "#cold" }, 3 },
}

for _, h in ipairs(require("ruins")) do
  local palette = {}
  for k, blocks in pairs(h.palette) do palette[k] = first_loaded(blocks) end
  local def = { id = P .. h.id, anchor = h.anchor, layers = h.layers, palette = palette, contents = h.contents, markers = h.markers,
    turn_blocks = true }
  local place = PLACES[h.id:match("^(%a+)_%d")]
  if place then
    def.placement = { spacing = place[1], chance = place[2], biomes = place[3], max_slope = place[4], check_footprint = true }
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
