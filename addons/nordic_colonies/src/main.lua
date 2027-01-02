-- Nordic Colonies: a town hall founds a colony, beds bring people, the town hall shows them.
-- colony.lua: the colonies, their land and beds. citizens.lua: the people. screen.lua: the window of the town hall.

-- Registers other addons can add to without requiring this one (optional_depends + tnx.extend, see README).
-- Rooms: a house with a bed is a room the game follows, so a stove warms the whole house and it keeps the warmth.
-- Only rooms round beds are looked for (anchors), so a builder at work does not make the game search the whole site.
tnx.atmosphere.enable()
tnx.register_room_anchor({ block = "base:bed", side = "self", variants = true })

tnx.register_extension_point({ id = "nordic_colonies:workplace", description = "A block a citizen can work at: what goes in and what comes out",
  fields = { block = "string", input = "table?", output = "any?", skill = "string?", after = "string?" } })
-- The crusher of Nordic Ores and the smelter of Nordic Smithing, named here so that neither has to know of the colony.
-- An entry whose block is not in the game is never met. `after`: wares the crusher takes are not fed to the smelter.
local CRUSHER = "nordic_ores:crusher_controller"
tnx.extend("nordic_colonies:workplace", "nordic_colonies:ores_crusher", { block = CRUSHER })
tnx.extend("nordic_colonies:workplace", "nordic_colonies:smithing_smelter", { block = "nordic_smithing:smelter_controller", after = CRUSHER })
tnx.register_extension_point({ id = "nordic_colonies:building", description = "A building in levels: the structures of its levels, lowest first",
  fields = { levels = "table", name_key = "string?", front = "number?" } })
tnx.register_extension_point({ id = "nordic_colonies:food", description = "An item citizens eat, and how much it fills (0 to 100)",
  fields = { item = "string", food = "number", leftover = "string?" } })

-- The buildings (structures.lua is made by tools/pack.py). Nordic Biomes switches off the birch and pine of the base game
-- and has its own, so the palette then names those.
local biomes = tnx.mods.is_loaded("nordic_biomes")
for _, s in ipairs(require("structures")) do
  if biomes then
    for k, id in pairs(s.palette) do s.palette[k] = (id:gsub("^base:(%a+)_", { birch = "nordic_biomes:birch_", pine = "nordic_biomes:pine_" })) end
  end
  -- nobody can carry water: the cell is left empty, and buildings.lua fills it when the field is done (plans.lua: water)
  for k, id in pairs(s.palette) do
    if id == "base:water" then
      s.palette[k] = nil
      for _, layer in ipairs(s.layers) do
        for z, row in ipairs(layer) do layer[z] = row:gsub((k:gsub("%p", "%%%0")), "."):sub(1, #row) end
      end
    end
  end
  tnx.register_structure(s)
end

local colony = require("colony")
local citizens = require("citizens")
local buildings = require("buildings")
local screen = require("screen")
citizens.on_used = screen.citizen
screen.citizens = citizens

tnx.on("world_started", function()
  colony.load()
  colony.listen()
  citizens.start()
end)

tnx.on("block_used", function(e)
  if (e.block ~= colony.TOWNHALL and e.block ~= buildings.SITE) or (e.frame or 0) ~= 0 then return end
  local c = colony.at(e.x, e.y, e.z)
  if e.block == colony.TOWNHALL then
    if c then screen.open(e.player, c) end
  elseif c and c.owner == e.player then
    screen.site(e.player, c, e.x, e.y, e.z)
  else
    tnx.players.message(e.player, "mod.nordic_colonies." .. (c and "site_owner" or "site_outside"))
  end
end)
