-- Lootabellen til trollskatten (strukturen nordic_biomes:troll_hoard i bergsalene, worldgen.json).
-- Kista fylles første gang den åpnes; samme verden gir samme innhold.
tnx.register_loot_table({
	id = "nordic_biomes:troll_hoard",
	pools = {
		{ rolls = { 2, 4 }, entries = {
			{ item = "base:gold_ingot", weight = 6, count = { 1, 4 } },
			{ item = "base:iron_ingot", weight = 8, count = { 2, 6 } },
			{ item = "base:copper_ingot", weight = 6, count = { 2, 8 } },
			{ item = "base:coal", weight = 6, count = { 4, 12 } },
			{ item = "base:diamond", weight = 1, quality = 2 },
		} },
		{ chance = 40, entries = { { item = "base:leather", count = { 1, 3 } }, { item = "base:wool", count = { 1, 3 } } } },
	},
})
