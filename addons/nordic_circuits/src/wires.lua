-- Bar ledning (som red alloy i Red Power): festes til flaten du klikker (flateledninger, docs/Flateledninger.md),
-- går opp vegger og rundt hjørner. Signalet er av eller på hele veien: rollen "repeater" gir full styrke videre i hver rute,
-- og kjernen regner nivået fra senderne på nytt hvert steg, så en ring av ledning kan ikke holde et signal oppe selv.
-- Den lyser (wire.lit, API 1.197) mens den fører signal.
-- Kanal "*": den kobles til isolerte ledninger i alle farger, porter, lamper og innganger.
local M = require("util").M

tnx.register_block({ id = M .. "wire", shape = "wire", color = "#b3261e", hardness = 0, sound = "stone",
  category = M .. "circuits", textures = { all = M .. "wire" }, wire = { width = 0.1875, height = 0.0625, lit = 3 } })
tnx.register_signal_node({ block = M .. "wire", role = "repeater", channel = "*", max = 15 })

-- Isolerte ledninger i 16 farger (kjernen, API 1.195): hver farge er sin egen kanal, så to farger ved siden av hverandre
-- kobles ikke. De kobles til bar ledning, porter og lamper, og til buntkabelen på sin egen farge.
-- Buntkabelen fører alle 16 fargene side om side.
local COLORS = {
  white = "#f2f2f2", light_gray = "#b4b4b4", gray = "#6e6e6e", black = "#3a3a3a", brown = "#8a5a32", red = "#e03a2e",
  orange = "#f08a24", yellow = "#f5d63a", lime = "#8fdc3c", green = "#3f9b3a", cyan = "#2fb6b6", light_blue = "#6cc4f0",
  blue = "#3a5ae0", purple = "#8a42c8", magenta = "#d24ac4", pink = "#f29ac0",
}
local channels = {}
for c, hex in pairs(COLORS) do
  local id = M .. "insulated_" .. c
  tnx.register_block({ id = id, shape = "wire", color = hex, tint = hex, hardness = 0, sound = "stone",
    category = M .. "circuits", textures = { all = M .. "insulated" }, wire = { width = 0.25, height = 0.125 } })
  tnx.register_signal_node({ block = id, role = "repeater", channel = M .. c, max = 15 })
  channels[#channels + 1] = M .. c
end
table.sort(channels)
tnx.register_block({ id = M .. "bundled", shape = "wire", color = "#3c3c46", hardness = 0, sound = "stone",
  category = M .. "circuits", textures = { all = M .. "bundled" }, wire = { width = 0.375, height = 0.1875 } })
tnx.register_signal_node({ block = M .. "bundled", role = "repeater", bundle = channels, max = 15 })

WIRE_COLORS = COLORS -- recipes.lua
