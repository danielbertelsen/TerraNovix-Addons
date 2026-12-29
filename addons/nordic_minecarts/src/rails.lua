-- Skinnene er 1 blokk brede: to skinner og sviller i et tverrsnitt som motoren trekker langs en glatt 3D-kurve.
-- Profilen holder tverrsnittet loddrett (keep_up), så skinnene ligger flatt i svinger og følger bakker.
local M = "nordic_minecarts:"
local C = M .. "rails"
local RAIL = "#9aa0a8"
local R = {}
local TIE = "#5e4630"

tnx.register_curve_profile({
  id = M .. "rail", keep_up = true, bend = 3, collision = "none", ride = 0.16,
  shapes = {
    { rect = { -0.34, 0.04, -0.24, 0.16 }, color = RAIL, metallic = 0.8, roughness = 0.4 },
    { rect = { 0.24, 0.04, 0.34, 0.16 }, color = RAIL, metallic = 0.8, roughness = 0.4 },
  },
  pieces = { { box = { 1.0, 0.05, 0.14 }, offset = { 0, 0.025 }, every = 0.5, texture = M .. "tie", color = TIE } },
  hitbox = { -0.5, 0, 0.5, 0.2 },
})

tnx.register_item({ id = M .. "rail", stack = 64, category = C, color = RAIL, texture = M .. "rail" })
-- Skinnelegger: høyreklikk start, sikt, høyreklikk slutt; endene legges midt i blokka, musehjulet endrer buradius, og en
-- ende på midten av en skinne lager en sporveksel (core 0.81, punkt 523). 1 skinne per 2 blokker. Banen (path) følger med til vogna.
tnx.register_item({ id = M .. "rail_tool", stack = 1, category = C, color = RAIL, texture = M .. "rail_tool",
  curve_tool = { profile = M .. "rail", max_length = 48, path = true, center = true, split = true, sneak_use = true,
    radius = { min = 3, max = 32, default = 8 }, cost = { item = M .. "rail", per_block = 0.5 } } })
-- Sporvekselnøkkel: bytter hvilken gren vogna tar i en sporveksel (se cart.lua).
tnx.register_item({ id = M .. "switch_key", stack = 1, category = C, color = "#c0a040", texture = M .. "switch_key" })
-- Skrunøkkel: høyreklikk nær en skinne tar den bort og gir skinner tilbake. Skinneleggeren gjør det samme ved snik + høyreklikk
-- (`sneak_use`: bare da sender spillet item_used for den).
tnx.register_item({ id = M .. "wrench", stack = 1, category = C, color = "#b08a50", texture = M .. "wrench" })

local function nearest_rail(x, y, z, range)
  local best, bd
  for _, id in ipairs(tnx.curves.list()) do
    local c = tnx.curves.get(id)
    local n = c and c.profile == M .. "rail" and tnx.curves.nearest(id, x, y, z)
    if n and n.off <= range and (not bd or n.off < bd) then best, bd = id, n.off end
  end
  return best, bd
end

tnx.on("item_used", function(e)
  if (e.item ~= M .. "wrench" and e.item ~= M .. "rail_tool") or not e.has_target then return end
  local id = nearest_rail(e.x + 0.5, e.y + 1, e.z + 0.5, 2.5)
  if not id then return end
  local c = tnx.curves.get(id)
  tnx.curves.remove(id)
  if R.changed then R.changed() end
  if c and c.length then tnx.inventory.give(e.player, M .. "rail", math.ceil(c.length * 0.5)) end
end)

R.nearest_rail = nearest_rail
return R
