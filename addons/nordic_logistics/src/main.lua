-- Nordic Logistics: items in vacuum pipes (steps 0-1), on conveyor belts (step 2), liquids and gases in pipes (steps 3-4).
-- Everything runs on the shared standard resource tnx:items (core API 1.169), so pipes and belts also connect to other
-- addons' machines, chests and tanks. Claude writes the logic and data; GPT does models, textures and texts (GPT-NOTAT.md).
require("pipes")
require("belts")
require("filters")
require("fluids")
