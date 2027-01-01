-- Nordic Maps: what this world lets the maps show. `world_options` in mod.json belong to the world, so on a server the server decides.
local M = "nordic_maps:"
local R = {}

-- The layers of this addon, in the order of the list beside the map. `option`: the world option that can take it away.
R.layers = {
  { id = "waypoints", color = "#e0913a" },
  { id = "players", color = "#7fd0ff", option = "show_players" },
  { id = "villages", color = "#ffe08a", option = "show_villages" },
  { id = "vehicles", color = "#ffd24a", option = "show_vehicles" },
  { id = "rails", color = "#dcdcdc" },
  { id = "people", color = "#c9a0ff", option = "show_people" },
  { id = "animals", color = "#f2f2f2", option = "show_animals" },
  { id = "enemies", color = "#ff5a4a", option = "show_enemies" },
}
for _, l in ipairs(R.layers) do
  tnx.register_map_layer({ id = M .. l.id, label_key = "mod.nordic_maps.layer." .. l.id, color = l.color })
end
-- (the player's choice is saved with the layers)
tnx.register_map_layer({ id = M .. "minimap", label_key = "mod.nordic_maps.minimap" })

local function open(id)
  local v = tnx.settings.get(id)
  return v == "always" or (v == "cheats" and tnx.rules.get("cheats") == true)
end
-- All the land, also where the player has not been: the player's own setting, unless the world says no.
function R.shows_all(player) return tnx.settings.get("show_all") ~= "never" and tnx.settings.get("all_land", player) == true end
function R.may_teleport() return open("teleport") end
function R.may_minimap() return tnx.settings.get("minimap") end

function R.allowed(layer) return not layer.option or tnx.settings.get(layer.option) == true end

-- Is the layer allowed in this world, and turned on by the player?
function R.shown(player, id)
  for _, l in ipairs(R.layers) do
    if l.id == id then return R.allowed(l) and tnx.map.layer_shown("player:" .. player, M .. id) end
  end
end

return R
