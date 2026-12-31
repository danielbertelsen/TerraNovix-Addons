-- Nordic Logistics: items in vacuum pipes (steps 0-1), on conveyor belts (step 2), liquids and gases in pipes (steps 3-4),
-- orders and routes from a terminal (step 5), crafting benches, the big tank, and drawers, barrels, larger chests and the big storage.
-- Everything runs on the shared standard resource tnx:items (core API 1.169), so pipes and belts also connect to other
-- addons' machines, chests and tanks. Claude writes the logic and data; GPT does models, textures and texts (GPT-NOTAT.md).
require("pipes")
require("belts")
require("filters")
require("fluids")
require("terminal")
require("big_tank")
require("drawers")
require("big_storage")
