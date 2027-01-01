-- The id to use for a block or an item ("addon:name"), or nil when its addon is not there. `mods.is_loaded` does not count the base
-- game, nor this addon while it loads. Nordic Biomes switches off the birch and pine of the base game and has its own.
return function(id)
  -- one steel bar: the one Nordic Machines makes, when it is on (as in the smelter)
  if id == "nordic_smithing:steel_ingot" and tnx.mods.is_loaded("nordic_machines") then return "nordic_machines:steel_ingot" end
  local mod, name = id:match("^(.-):(.+)$")
  if mod == "base" and (name:find("^birch_") or name:find("^pine_")) and tnx.mods.is_loaded("nordic_biomes") then return "nordic_biomes:" .. name end
  return (mod == "base" or mod == "nordic_villages" or tnx.mods.is_loaded(mod)) and id or nil
end
