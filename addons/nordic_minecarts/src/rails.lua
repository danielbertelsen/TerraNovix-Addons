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
-- Skinnetang: høyreklikk start, sikt, høyreklikk slutt; endene legges midt i blokka, buen følger det du sikter på, og en ende på
-- midten av en skinne lager en sporveksel. 1 skinne per 2 blokker. Snik + høyreklikk (`sneak_use`: da sender spillet item_used) tar
-- opp en skinne eller en vogn, se cart.lua.
tnx.register_item({ id = M .. "rail_tool", stack = 1, category = C, color = RAIL, texture = M .. "rail_tool",
  curve_tool = { profile = M .. "rail", max_length = 48, path = true, center = true, split = true, sneak_use = true,
    radius = { min = 3, max = 32 }, cost = { item = M .. "rail", per_block = 0.5 } } })
-- Sporvekselnøkkel: bytter hvilken gren vogna tar i en sporveksel.
tnx.register_item({ id = M .. "switch_key", stack = 1, category = C, color = "#c0a040", texture = M .. "switch_key" })

function R.changed() end -- train.lua: vognene som kjører, må få ny rute

-- Skinnene innen `range` blokker fra punktet: { id, off, distance }, nærmeste først.
function R.near(x, y, z, range)
  local out = {}
  for _, id in ipairs(tnx.curves.list()) do
    local c = tnx.curves.get(id)
    local n = c and c.profile == M .. "rail" and tnx.curves.nearest(id, x, y, z)
    if n and n.off <= range then out[#out + 1] = { id = id, off = n.off, distance = n.distance } end
  end
  table.sort(out, function(a, b) return a.off < b.off end)
  return out
end

function R.nearest_rail(x, y, z, range)
  local c = R.near(x, y, z, range)[1]
  if c then return c.id, c.off end
end

function R.lift(player, x, y, z)
  local id = R.nearest_rail(x, y, z, 2.5)
  local c = id and tnx.curves.get(id)
  if not c then return end
  tnx.curves.remove(id)
  R.changed()
  tnx.inventory.give(player, M .. "rail", math.ceil(c.length * 0.5))
end

function R.junction_key(x, y, z) return string.format("sw:%d:%d:%d", math.floor(x), math.floor(y), math.floor(z)) end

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
  tnx.data.set(R.junction_key(p.x, p.y, p.z), to_branch and "branch" or "straight")
  R.changed()
end

-- Bytter hvilken gren vogna tar (rett fram eller avgrening) der den nærmeste skinna deler seg.
function R.switch(player, x, y, z)
  local id = R.nearest_rail(x, y, z, 3)
  local cur = id and tnx.curves.get(id)
  if not (cur and cur.points) then return end
  local bp, bd
  for _, p in ipairs({ cur.points[1], cur.points[#cur.points] }) do
    local d = (p.x - x) ^ 2 + (p.z - z) ^ 2
    if #(tnx.curves.at_point(p.x, p.y, p.z) or {}) > 2 and (not bd or d < bd) then bp, bd = p, d end
  end
  if not bp then return end
  local key = R.junction_key(bp.x, bp.y, bp.z)
  local to_branch = tnx.data.get(key) ~= "branch"
  tnx.data.set(key, to_branch and "branch" or "straight")
  tnx.players.message(player, to_branch and "nordic_minecarts.switch.branch" or "nordic_minecarts.switch.straight")
  R.changed()
end

return R
