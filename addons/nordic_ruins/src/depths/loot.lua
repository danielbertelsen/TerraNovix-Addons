-- What lies in the chests. One great chest in every place (treasure), a few small ones.
local function loot(id, pools) tnx.register_loot_table({ id = "nordic_ruins:" .. id, pools = pools }) end
local function one(item, weight, a, b, quality) return { item = "base:" .. item, weight = weight, count = a and { a, b } or 1, quality = quality } end

loot("grave_gift", {
  { rolls = { 1, 3 }, entries = { one("copper_ingot", 6, 1, 4), one("feather", 4, 1, 4), one("leather", 4, 1, 3), one("wool", 4, 1, 3), one("gold_ingot", 2), one("wheat_seeds", 3, 2, 6), { weight = 3 } } },
})
loot("grave_treasure", {
  { entries = { { item = "nordic_ruins:kings_seal", weight = 1 } } }, -- the relic of the place (goals.lua)
  { rolls = { 4, 6 }, entries = { one("gold_ingot", 8, 2, 5), one("copper_ingot", 6, 3, 8), one("iron_ingot", 6, 2, 6), one("diamond", 2, 1, 2, 2) } },
  { chance = 50, entries = { one("iron_sword", 3), one("diamond_sword", 1, nil, nil, 1) } },
  { entries = { one("gold_ingot", 1, 2, 4) } },
})
loot("mine_store", {
  { rolls = { 2, 4 }, entries = { one("coal", 8, 3, 10), one("torch", 6, 2, 8), one("bread", 4, 1, 3), one("oak_planks", 4, 4, 12), one("copper_ingot", 3, 1, 3), one("iron_ingot", 3, 1, 3), one("bucket", 1), one("ladder", 3, 2, 8) } },
})
loot("mine_treasure", {
  { entries = { { item = "nordic_ruins:mountain_heart", weight = 1 } } }, -- the relic of the place (goals.lua)
  { rolls = { 4, 6 }, entries = { one("iron_ingot", 8, 3, 8), one("coal", 6, 8, 20), one("gold_ingot", 5, 1, 5), one("copper_ingot", 6, 4, 10), one("diamond", 2, 1, 3, 2) } },
  { entries = { one("iron_pickaxe", 5), one("diamond_pickaxe", 1, nil, nil, 1) } },
  { chance = 40, entries = { one("iron_shovel", 1), one("iron_axe", 1) } },
})
loot("troll_scraps", {
  { rolls = { 2, 4 }, entries = { one("raw_meat", 6, 1, 4), one("leather", 5, 1, 4), one("wool", 3, 1, 4), one("egg", 2, 1, 3), one("copper_ingot", 3, 1, 4), one("gold_ingot", 1, 1, 2) } },
})
loot("troll_hoard", {
  { entries = { { item = "nordic_ruins:troll_stone", weight = 1 } } }, -- the relic of the place (goals.lua)
  { rolls = { 5, 8 }, entries = { one("gold_ingot", 9, 2, 8), one("copper_ingot", 5, 4, 12), one("iron_ingot", 5, 2, 8), one("diamond", 3, 1, 3, 2), one("leather", 3, 2, 6), one("bucket", 1) } },
  { chance = 35, entries = { one("diamond_pickaxe", 1), one("diamond_axe", 1), one("diamond_sword", 1) } },
})
