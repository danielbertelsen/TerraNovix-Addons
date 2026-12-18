-- Nordic Logistics: items in vacuum pipes (steps 0-1) and on conveyor belts (step 2).
-- Everything runs on the shared standard resource tnx:items (core API 1.169), so pipes and belts also connect to other
-- addons' machines, chests and tanks. Claude writes the logic and data; GPT does models, textures and texts (GPT-NOTAT.md).
require("pipes")
require("belts")
require("filters")
