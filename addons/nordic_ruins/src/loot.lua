-- What was left behind in the chests. Things of other addons are added when they are loaded.
local P = "nordic_ruins:"
local loaded = require("loaded")

-- "id weight min-max", or "addon:id weight min-max" (left out without the addon).
local function entries(list)
  local out = {}
  for line in list:gmatch("[^,]+") do
    local id, weight, a, b = line:match("^%s*(%S+)%s+(%d+)%s*(%d*)%-?(%d*)")
    if not id:find(":", 1, true) then id = "base:" .. id end
    id = loaded(id)
    if id then
      out[#out + 1] = { item = id, weight = tonumber(weight), count = a ~= "" and { tonumber(a), tonumber(b ~= "" and b or a) } or 1 }
    end
  end
  return out
end

local function loot(id, ...)
  local pools = {}
  for _, p in ipairs({ ... }) do pools[#pools + 1] = { rolls = p[1], chance = p.chance, entries = entries(p[2]) } end
  tnx.register_loot_table({ id = P .. id, pools = pools })
end

-- Under water (sea.lua): what went down with the boats, and what lies caught by old nets.
loot("wreck", { { 3, 5 }, "iron_ingot 6 1-4, copper_ingot 6 2-6, coal 4 2-6, gold_ingot 3 1-3, torch 2 1-4, leather 3 1-3, nordic_ores:silver_ingot 4 1-4" },
  { { 1, 1 }, "diamond 2 1-2, gold_ingot 4 2-5, iron_sword 3, iron_pickaxe 2", chance = 40 })
loot("net", { { 1, 3 }, "nordic_boats:cod 5 1-3, nordic_boats:herring 6 1-4, stick 4 1-4, leather 3 1-2, iron_ingot 2, copper_ingot 3 1-3, gold_ingot 1" })

loot("home", { { 2, 4 }, "stick 6 2-6, coal 5 1-4, torch 5 1-5, leather 4 1-3, wool 4 1-3, bread 3 1-2, bucket 2, copper_ingot 3 1-3, feather 3 1-4" },
  { { 1, 1 }, "iron_ingot 3 1-3, gold_ingot 1, shears 2", chance = 25 })
loot("farm", { { 2, 5 }, "wheat_seeds 8 2-6, wheat 6 2-8, egg 2 1-2, stone_shovel 2, shears 2, bucket 2, stick 4 2-6, nordic_farming:potato 6 2-5, nordic_farming:carrot 5 2-5" })
loot("camp", { { 2, 4 }, "coal 6 2-6, torch 6 2-6, raw_meat 3 1-3, cooked_meat 3 1-2, leather 4 1-3, apple 4 1-3, copper_ingot 3 1-4, iron_ingot 2 1-2" })
loot("tower", { { 3, 5 }, "iron_ingot 7 1-4, copper_ingot 6 2-6, coal 5 2-8, torch 5 2-8, ladder 3 2-6, bread 3 1-3, nordic_ores:silver_ingot 3 1-3" },
  { { 1, 1 }, "iron_sword 4, iron_pickaxe 2, diamond 1, gold_ingot 4 1-3", chance = 40 })
loot("church", { { 2, 4 }, "gold_ingot 5 1-3, copper_ingot 5 2-5, wool 3 1-3, torch 4 2-6, nordic_ores:silver_ingot 6 1-4" })
loot("hidden", { { 3, 5 }, "gold_ingot 8 2-5, iron_ingot 5 2-6, diamond 2 1-2, nordic_ores:silver_ingot 6 2-6" },
  { { 1, 1 }, "diamond_sword 1, diamond_pickaxe 1, iron_sword 4, iron_axe 3", chance = 50 })
-- The mansions, the castles and the abbey.
loot("noble", { { 3, 5 }, "gold_ingot 6 1-3, wool 5 2-5, leather 4 1-4, copper_ingot 4 2-6, coal 3 2-6, nordic_ores:silver_ingot 7 1-5" },
  { { 1, 1 }, "diamond 2, gold_ingot 5 2-4, iron_sword 3", chance = 35 })
loot("study", { { 3, 5 }, "feather 7 2-6, leather 6 2-5, torch 5 2-6, stick 3 2-6, copper_ingot 4 1-4, gold_ingot 2 1-2" },
  { { 1, 1 }, "diamond 1, gold_ingot 3 1-2", chance = 25 })
loot("armoury", { { 2, 3 }, "iron_sword 5, iron_axe 4, iron_pickaxe 3, iron_shovel 3" },
  { { 2, 4 }, "iron_ingot 6 2-6, coal 4 3-8, leather 5 2-5, stick 4 2-6, nordic_smithing:steel_ingot 4 1-3, nordic_smithing:bronze_ingot 5 2-5" })
loot("treasure", { { 4, 6 }, "gold_ingot 9 3-8, diamond 4 1-3, iron_ingot 4 3-8, nordic_ores:silver_ingot 8 4-9, nordic_ores:platinum_ingot 2 1-2" },
  { { 1, 1 }, "diamond_sword 3, diamond_pickaxe 3, diamond_axe 2", chance = 60 })
