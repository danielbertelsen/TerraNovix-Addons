-- Rød legeringsledning (som red alloy i Red Power): festes til flaten du klikker (flateledninger, docs/Flateledninger.md),
-- går opp vegger og rundt hjørner. Signalet er av eller på hele veien: rollen "repeater" gir full styrke videre i hver rute,
-- og kjernen regner nivået fra senderne på nytt hvert steg, så en ring av ledning kan ikke holde et signal oppe selv.
local M = require("util").M

tnx.register_block({ id = M .. "wire", shape = "wire", color = "#b3261e", hardness = 0, sound = "stone",
  category = M .. "circuits", textures = { all = M .. "wire" }, wire = { width = 0.1875, height = 0.0625 } })
tnx.register_signal_node({ block = M .. "wire", role = "repeater", max = 15 })
