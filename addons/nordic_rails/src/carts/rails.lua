-- Skinnene er 1 blokk brede: to skinner og sviller i et tverrsnitt som motoren trekker langs en glatt 3D-kurve.
-- Profilen holder tverrsnittet loddrett (keep_up), så skinnene ligger flatt i svinger og følger bakker.
local M = "nordic_rails:"
local C = M .. "carts"
local tracks = require("tracks")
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
-- Skinnetang: høyreklikk start, sikt, høyreklikk slutt; endene legges midt i blokka, buen følger det du sikter på, og en ende på
-- midten av en skinne lager en sporveksel. 1 skinne per 2 blokker. Snik + høyreklikk (`sneak_use`: da sender spillet item_used) tar
-- opp en skinne eller en vogn, se carts/cart.lua.
tnx.register_item({ id = M .. "rail_tool", stack = 1, category = C, color = RAIL, texture = M .. "rail_tool",
  curve_tool = { profile = M .. "rail", max_length = 48, path = true, center = true, split = true, sneak_use = true,
    radius = { min = 3, max = 32 }, cost = { item = M .. "rail", per_block = 0.5 } } })
function R.changed() end -- run.lua: vognene som kjører, må få ny rute

-- Skinnene innen `range` blokker fra punktet: { id, off, distance }, nærmeste først. Også dem en annen addon har lagt.
function R.near(x, y, z, range) return tracks.near(M .. "rail", x, y, z, range) end

function R.nearest_rail(x, y, z, range)
  local c = R.near(x, y, z, range)[1]
  if c then return c.id, c.off end
end

function R.lift(player, x, y, z)
  local id = R.nearest_rail(x, y, z, 2.5)
  if id and tracks.lift(player, id, M .. "rail") then R.changed() end
end

-- Delingspunktet nærmest punktet, høyst 3 blokker unna (vekseldrevet).
function R.junction(x, y, z)
  local best, bd
  -- R.near måler også høyden fra midten av blokka ned til skinna, så den må søke litt lenger enn 3.
  for _, r in ipairs(R.near(x, y, z, 4)) do
    local points = tnx.curves.get(r.id).points
    for _, p in ipairs(points and { points[1], points[#points] } or {}) do
      local d = (p.x - x) ^ 2 + (p.z - z) ^ 2
      if d <= 9 and (not bd or d < bd) and #(tnx.curves.at_point(p.x, p.y, p.z) or {}) > 2 then best, bd = p, d end
    end
  end
  return best
end

function R.set_switch(x, y, z, to_branch)
  local p = R.junction(x, y, z)
  if not p then return end
  tracks.set_branch(p, to_branch)
  R.changed()
end

-- Sporvekselen i en ende av den nærmeste skinna (sporvekselnøkkelen), eller nil.
function R.switch_near(x, y, z)
  local id = R.nearest_rail(x, y, z, 3)
  local cur = id and tnx.curves.get(id)
  local bp, bd
  for _, p in ipairs(cur and cur.points and { cur.points[1], cur.points[#cur.points] } or {}) do
    local d = (p.x - x) ^ 2 + (p.z - z) ^ 2
    if #(tnx.curves.at_point(p.x, p.y, p.z) or {}) > 2 and (not bd or d < bd) then bp, bd = p, d end
  end
  return bp
end

return R
