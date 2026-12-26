-- Hvor godt veggene holder på varmen (0 til 1). Uten tall slipper en vegg alt gjennom.
local INSULATION = {
  [0.3] = { "oak_planks", "spruce_planks", "dirt", "clay" },
  [0.4] = { "oak_log", "spruce_log", "snow" },
  [0.1] = { "stone", "granite", "slate", "basalt", "sandstone", "deepstone", "stone_bricks" },
}
for insulation, blocks in pairs(INSULATION) do
  for _, b in ipairs(blocks) do tnx.modify_block("base:" .. b, { insulation = insulation }) end
end
-- Nordic Biomes bytter ut bjørk og furu fra basen med sine egne og har flere tresorter.
local biomes = tnx.mods.is_loaded("nordic_biomes")
for _, tree in ipairs(biomes and { "alder", "aspen", "birch", "juniper", "larch", "pine", "rowan", "willow" } or { "birch", "pine" }) do
  local id = (biomes and "nordic_biomes:" or "base:") .. tree
  tnx.modify_block(id .. "_planks", { insulation = 0.3 })
  tnx.modify_block(id .. "_log", { insulation = 0.4 })
end
if tnx.mods.is_loaded("nordic_building_blocks") then
  for _, c in ipairs({ "red", "orange", "yellow", "lime", "green", "cyan", "light_blue", "blue" }) do
    tnx.modify_block("nordic_building_blocks:wool_" .. c, { insulation = 0.6 })
  end
end
