-- Nordic Ruins har et bål til pynt. Med begge addonene skal det bare finnes ett bål: pyntebålet står ikke i listene, det gir et
-- bål når du river det, og bruker du det, blir det til et ekte bål du kan fyre i.
local window = require("window")
local PIT, FIRE = "nordic_ruins:fire_pit", "nordic_survival:campfire"

if not tnx.mods.is_loaded("nordic_ruins") then return end

tnx.modify_block(PIT, { inventory = "none", drops = { { item = FIRE } } })

tnx.on("block_used", function(e)
  if e.block ~= PIT or (e.frame or 0) ~= 0 then return end
  if not tnx.areas.can("player:" .. e.player, "build", { x = e.x, y = e.y, z = e.z }).allowed then return end
  tnx.world.set_block(e.x, e.y, e.z, FIRE)
  window.open(e.player, e.x, e.y, e.z, FIRE)
end)
