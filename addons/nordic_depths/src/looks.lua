-- What the letters of the parts are made of. Blocks from other addons are used only when the addon is loaded; without them the
-- place is built from the base game and the blocks of Nordic Depths.
local function has(mod) return tnx.mods.is_loaded(mod) end
local BUILD, BIOMES = has("nordic_building_blocks"), has("nordic_biomes")
local function bb(name, other) return BUILD and "nordic_building_blocks:" .. name or other end
local function nb(name, other) return BIOMES and "nordic_biomes:" .. name or other end
local function own(name) return "nordic_depths:" .. name end

local function with(base, more)
  local out = {}
  for k, v in pairs(base) do out[k] = v end
  for k, v in pairs(more) do out[k] = v end
  return out
end

local common = {
  C = "base:chest", O = "base:chest", T = "base:torch", P = "base:pebbles",
  b = own("bones"), D = own("bones") .. "_re", s = own("skull"), k = own("bone_block"), u = own("urn"), G = own("gold_heap"), B = own("fire_bowl"), F = own("fire_pit"),
  x = own("rubble"), W = own("cobweb"), y = own("fur_bed"), M = own("hanging_meat"), j = own("bars"), J = own("bars") .. "_re", K = own("cauldron"),
  v = own("rune_stone"), V = own("rune_stone") .. "_re", A = own("tomb"), h = own("hanging_lantern"), d = "base:dirt", e = "base:gravel",
}

local L = { graves = {}, mines = {}, trolls = {}, with = with }

-- Graves. "#" wall, "m" worn wall, "f" floor, "g" worn floor, "p" pillar and door frame, "a" the raised floor of the dead, "w" and "l" wood.
local grave = with(common, { w = "base:spruce_planks", l = "base:spruce_log", treasure = own("grave_treasure"), small = own("grave_gift") })
local function stones(id, wall, worn, floor, floor2, pillar, raised, more)
  L.graves[#L.graves + 1] = with(grave, with({ id = id, ["#"] = wall, m = worn, f = floor, g = floor2, p = pillar, a = raised }, more or {}))
end
stones("brick", "base:stone_bricks", bb("mossy_stone_bricks", "base:stone"), "base:stone_bricks", bb("cracked_stone_bricks", "base:gravel"),
  bb("chiseled_stone_bricks", "base:granite"), "base:slate", { weight = 3 })
stones("cairn", bb("cobblestone", "base:stone"), bb("mossy_cobblestone", "base:moss"), "base:dirt", "base:gravel", "base:granite", "base:stone_bricks",
  { weight = 3, w = "base:oak_planks", l = "base:oak_log" })
stones("slate", bb("polished_slate", "base:slate"), "base:slate", "base:deepstone", "base:slate", "base:stone_bricks", "base:granite", { weight = 2 })
stones("granite", bb("polished_granite", "base:granite"), "base:granite", "base:stone_bricks", "base:gravel", "base:basalt", "base:slate", { weight = 2 })
stones("black", bb("basalt_bricks", "base:basalt"), "base:basalt", "base:deepstone", "base:basalt", "base:obsidian", "base:obsidian", { weight = 1, y_max = 90 })
stones("ice", nb("packed_ice", "base:ice"), "base:ice", "base:stone_bricks", nb("packed_ice", "base:ice"), nb("blue_ice", "base:stone_bricks"), "base:slate",
  { weight = 1, y_min = 130 })
if BIOMES then stones("marble", "nordic_biomes:marble", "nordic_biomes:marble", "base:slate", "nordic_biomes:marble", "nordic_biomes:gabbro", "nordic_biomes:marble", { weight = 1 }) end

-- Mines. The walls are the rock itself. "I" prop, "H" beam across, "Q" beam along, "Z" and "X" rails, "o" the ore of the mine, "q" a rarer one.
local mine = with(common, { r = "base:stone", R = bb("cobblestone", "base:gravel"), n = "base:ladder", c = "base:crafting_table", U = "base:furnace",
  Y = own("old_cart"), N = own("old_cart") .. "_re", Z = own("old_rails"), X = own("old_rails") .. "_re", treasure = own("mine_treasure"), small = own("mine_store") })
local function mined(id, ore, rare, wood, more)
  L.mines[#L.mines + 1] = with(mine, with({ id = id, o = ore, q = rare, I = own("prop"), H = own("beam"), Q = own("beam") .. "_re",
    w = "base:" .. wood .. "_planks", l = "base:" .. wood .. "_log" }, more or {}))
end
mined("coal", "base:coal_ore", "base:iron_ore", "spruce", { weight = 4 })
mined("iron", "base:iron_ore", "base:coal_ore", "oak", { weight = 4 })
mined("copper", "base:copper_ore", "base:coal_ore", "spruce", { weight = 4 })
mined("gold", "base:gold_ore", "base:copper_ore", "oak", { weight = 2, y_max = 110 })
mined("diamond", "base:coal_ore", "base:diamond_ore", "spruce", { weight = 1, y_max = 60, r = "base:deepstone" })

-- Troll halls. The walls are the rock itself. "f" trodden floor, "g" and "a" patches, "#" set stones, "l" and "w" wood, "r" what grows or freezes
-- on the floor, "H" what hangs from the roof, "L" a small light that grows or glows.
local troll = with(common, { treasure = own("troll_hoard"), small = own("troll_scraps"), c = "base:crafting_table" })
local function trolls(id, more) L.trolls[#L.trolls + 1] = with(troll, with({ id = id }, more)) end
trolls("moss", { weight = 3, f = "base:dirt", g = "base:gravel", a = nb("cave_moss", "base:moss"), ["#"] = "base:stone", l = "base:spruce_log",
  w = "base:spruce_planks", r = "base:fern", H = nb("hanging_roots", "air"), L = nb("glow_mushroom", "base:fern") })
trolls("stone", { weight = 3, f = "base:gravel", g = "base:stone", a = "base:dirt", ["#"] = "base:granite", l = "base:oak_log", w = "base:oak_planks",
  r = "base:pebbles", H = nb("dripstone", "air"), L = nb("glow_lichen", "base:pebbles") })
trolls("frost", { weight = 2, y_min = 130, f = "base:snow", g = "base:gravel", a = "base:ice", ["#"] = nb("packed_ice", "base:ice"), l = "base:spruce_log",
  w = "base:spruce_planks", r = "base:pebbles", H = nb("icicle", "air"), L = nb("cave_crystal", "base:pebbles") })
trolls("ember", { weight = 2, y_max = 80, f = "base:basalt", g = "base:gravel", a = "base:deepstone", ["#"] = "base:obsidian", l = "base:oak_log",
  w = "base:oak_planks", r = "base:pebbles", H = "air", L = own("embers") })
return L
