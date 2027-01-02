-- Varmeovnen (punkt 775): går på strøm fra Nordic Power. To blokker med samme strømnode: den mørke uten strøm, og den glødende
-- med varme, som motoren bytter mellom uten at noe rives. Høyreklikk slår den av og på.
if not tnx.mods.is_loaded("nordic_power") then return end

local P = "nordic_survival:"
local OFF, ON, NODE = P .. "electric_heater", P .. "electric_heater_on", P .. "heater_node"
local WATTS, HEAT = 2000, 5 -- W fra nettet og kW varme
local TEXT = "mod.nordic_survival.heater."

tnx.register_grid_node_type({ id = NODE, resource = "tnx:power", role = "consumer", rate = WATTS, accepts = { min = 200, max = 260 } })
for _, b in ipairs({ { OFF, "#6d727a" }, { ON, "#d9662b", heat = HEAT, light = 7, light_color = "#ff7a30", placeable = false, drops = OFF } }) do
  tnx.register_block({ id = b[1], category = P .. "survival", shape = "cube", hardness = 1.5, tool = "pickaxe", sound = "metal", interact = "mod",
    color = b[2], textures = { all = b[1] }, heat = b.heat, light = b.light, light_color = b.light_color, placeable = b.placeable, drops = b.drops })
  tnx.bind_grid_node({ block = b[1], node_type = NODE })
  tnx.register_update({ block = b[1], near = 2, away = 30 })
end
tnx.register_recipe({ id = OFF, type = "shapeless", station = "base:workbench",
  ingredients = { { item = "base:iron_ingot", count = 4 }, { item = "base:copper_ingot", count = 2 } }, result = { item = OFF, count = 1 } })

tnx.on("block_update", function(e)
  if e.block ~= OFF and e.block ~= ON then return end
  local i = tnx.grid.info(e.x, e.y, e.z)
  if not i then return end -- nettet har ikke regnet ennå
  local want = (i.enabled ~= false and math.abs(i.flow or 0) >= WATTS / 2) and ON or OFF
  if want ~= e.block then tnx.grid.set_variant(e.x, e.y, e.z, want) end
end)

tnx.on("block_used", function(e)
  if e.block ~= OFF and e.block ~= ON then return end
  if not tnx.areas.can("player:" .. e.player, "use", { x = e.x, y = e.y, z = e.z }).allowed then return end
  local s = tnx.components.get_block(e.x, e.y, e.z, "tnx:grid_node") or {}
  local on = s.enabled == false
  tnx.components.set_block(e.x, e.y, e.z, "tnx:grid_node", { enabled = on })
  local i = tnx.grid.info(e.x, e.y, e.z)
  tnx.players.message(e.player, TEXT .. (not on and "off" or (i and i.network.supply > 0) and "on" or "no_power"))
end)
