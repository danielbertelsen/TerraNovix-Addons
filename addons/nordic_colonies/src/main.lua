-- Nordic Colonies: a town hall founds a colony, beds bring people, the town hall shows them.
-- colony.lua: the colonies, their land and beds. citizens.lua: the people. screen.lua: the window of the town hall.

-- Registers other addons can add to without requiring this one (optional_depends + tnx.extend, see README).
tnx.register_extension_point({ id = "nordic_colonies:workplace", description = "A block a citizen can work at: what goes in and what comes out",
  fields = { block = "string", input = "table?", output = "any?", skill = "string?" } })
tnx.register_extension_point({ id = "nordic_colonies:building", description = "A building in levels: the structures of its levels, lowest first",
  fields = { levels = "table", name_key = "string?", front = "number?" } })
tnx.register_extension_point({ id = "nordic_colonies:food", description = "An item citizens eat, and how much it fills (0 to 100)",
  fields = { item = "string", food = "number" } })
tnx.register_extension_point({ id = "nordic_colonies:clothing", description = "An item citizens wear, and how many degrees it warms",
  fields = { item = "string", warmth = "number" } })

local colony = require("colony")
local citizens = require("citizens")
local buildings = require("buildings")
local screen = require("screen")

tnx.on("world_started", function()
  colony.load()
  citizens.start()
end)

tnx.on("block_used", function(e)
  if (e.block ~= colony.TOWNHALL and e.block ~= buildings.SITE) or (e.frame or 0) ~= 0 then return end
  local c = colony.at(e.x, e.y, e.z)
  if e.block == colony.TOWNHALL then
    if c then screen.open(e.player, c, citizens) end
  elseif c and c.owner == e.player then
    screen.site(e.player, c, e.x, e.y, e.z)
  else
    tnx.players.message(e.player, "mod.nordic_colonies.site_outside")
  end
end)
