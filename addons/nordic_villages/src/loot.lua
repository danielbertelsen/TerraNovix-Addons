-- What lies in the chests of the houses. Things of other addons are added when they are loaded.
local P = "nordic_villages:"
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

local SEEDS = "wheat_seeds 8 2-6, nordic_farming:potato 6 2-5, nordic_farming:carrot 6 2-5, nordic_farming:barley_seeds 5 2-6, nordic_farming:cabbage_seeds 4 1-4, nordic_farming:flax_seeds 3 1-4"
local BREAD = "bread 8 1-3, apple 6 1-4, berries 5 2-6, nordic_farming:rye_bread 5 1-2, nordic_farming:lefse 4 1-3, nordic_farming:honey 3 1-2"

loot("home", { { 2, 4 }, BREAD }, { { 1, 3 }, "wool 5 1-3, leather 5 1-3, stick 4 2-6, coal 4 1-4, torch 6 2-6, feather 3 1-4, bucket 1, shears 1, copper_ingot 2 1-2" }, { { 1, 1 }, "gold_ingot 1", chance = 8 })
loot("chief", { { 3, 5 }, "gold_ingot 8 1-3, iron_ingot 7 2-5, copper_ingot 6 3-8, diamond 1, leather 4 2-5, nordic_ores:silver_ingot 6 1-4" }, { { 1, 1 }, "iron_sword 5, diamond_sword 1, nordic_smithing:bronze_helmet 2, nordic_smithing:steel_chestplate 1", chance = 60 })
loot("church", { { 2, 4 }, "gold_ingot 4 1-2, copper_ingot 5 1-4, bread 6 1-3, torch 6 2-6, wool 4 1-3, nordic_farming:beeswax 5 1-4, nordic_farming:honey 4 1-2, nordic_ores:silver_ingot 5 1-3" })
loot("store", { { 4, 6 }, "torch 7 4-10, coal 6 3-8, stick 4 4-10, leather 4 1-4, wool 5 2-5, copper_ingot 5 1-4, iron_ingot 3 1-3, bucket 3, shears 3, lighter 2, ladder 4 3-8, glass 5 2-8" }, { { 1, 2 }, SEEDS })
loot("farm", { { 2, 4 }, SEEDS }, { { 2, 3 }, "wheat 8 3-10, egg 4 1-4, bucket 2, milk_bucket 1, shears 2, stone_shovel 2, nordic_farming:potato 5 2-6" })
loot("food", { { 3, 5 }, BREAD }, { { 2, 4 }, "cooked_meat 6 1-4, raw_meat 5 1-4, wheat 6 3-9, egg 4 1-4, nordic_farming:smoked_meat 6 1-4, nordic_farming:smoked_salmon 4 1-3, nordic_farming:potato 5 3-8" })
loot("kitchen", { { 3, 5 }, BREAD .. ", dough 5 1-4, wheat 6 2-8, egg 4 1-4, cooked_meat 4 1-3, nordic_farming:wheat_flour 6 2-6, nordic_farming:bowl 3 1-3, nordic_farming:honey_cake 2" })
loot("hunter", { { 2, 4 }, "raw_meat 6 1-4, cooked_meat 5 1-3, leather 8 2-6, feather 6 2-7, stick 4 2-8" }, { { 1, 1 }, "iron_sword 2, stone_sword 4, iron_axe 2, shears 2", chance = 60 })
loot("mill", { { 3, 5 }, "wheat 9 4-12, wheat_seeds 6 3-9, dough 4 1-4, bread 4 1-3, nordic_farming:wheat_flour 7 3-9, nordic_farming:rye_flour 6 3-8, nordic_farming:barley 5 3-8" })
loot("weaver", { { 3, 5 }, "wool 10 2-7, feather 3 1-4, leather 3 1-3, shears 3, nordic_farming:linen_thread 7 2-6, nordic_farming:dye_red 3 1-3, nordic_farming:dye_blue 3 1-3, nordic_farming:dye_yellow 3 1-3, nordic_farming:flax 5 2-6" })
loot("smith", { { 3, 5 }, "coal 8 3-10, iron_ingot 7 1-5, copper_ingot 7 2-6, nordic_ores:tin_ingot 5 1-4, nordic_smithing:bronze_ingot 4 1-3, nordic_smithing:coke 4 1-4, nordic_machines:bolts 3 2-6" }, { { 1, 1 }, "iron_pickaxe 3, iron_axe 3, iron_shovel 3, iron_sword 2", chance = 70 })
loot("carpenter", { { 3, 5 }, "oak_planks 8 6-20, spruce_planks 7 6-20, birch_planks 5 4-12, stick 6 4-12, ladder 4 2-6, glass 4 2-6, nordic_villages:window 4 1-4" }, { { 1, 1 }, "stone_axe 3, iron_axe 2", chance = 60 })
loot("guard", { { 2, 4 }, "torch 7 3-8, bread 6 1-3, cooked_meat 5 1-3, iron_ingot 3 1-2, leather 4 1-3" }, { { 1, 1 }, "stone_sword 4, iron_sword 3, nordic_smithing:bronze_chestplate 1", chance = 60 })
loot("old", { { 1, 3 }, "stick 6 1-4, torch 5 1-3, coal 4 1-2, leather 4 1-2, wheat_seeds 4 1-3, feather 3 1-3" })
loot("hidden", { { 2, 4 }, "gold_ingot 7 1-3, copper_ingot 5 2-6, diamond 2, iron_ingot 4 1-4, nordic_ores:silver_ingot 5 1-4" })
