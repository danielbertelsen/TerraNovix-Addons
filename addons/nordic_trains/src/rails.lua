-- Sporet er 3 blokker bredt: pukk, sviller og to skinner i et tverrsnitt motoren trekker langs kurven.
local M = "nordic_trains:"
local C = M .. "trains"
local RAIL = "#9aa0a8"
local R = { PROFILE = M .. "track", RIDE = 0.3 }
local MAX_GRADE = 0.1 -- 1:10

tnx.register_curve_profile({
  id = R.PROFILE, keep_up = true, bend = 3, collision = "none", ride = R.RIDE,
  shapes = {
    { points = { { -1.5, 0 }, { -1.3, 0.08 }, { 1.3, 0.08 }, { 1.5, 0 } }, closed = false, color = "#ffffff", texture = M .. "ballast", roughness = 1 },
    { rect = { -0.81, 0.14, -0.69, 0.3 }, color = RAIL, metallic = 0.8, roughness = 0.4 },
    { rect = { 0.69, 0.14, 0.81, 0.3 }, color = RAIL, metallic = 0.8, roughness = 0.4 },
  },
  pieces = { { box = { 2.5, 0.1, 0.25 }, offset = { 0, 0.1 }, every = 0.7, texture = M .. "sleeper", color = "#ffffff" } },
  hitbox = { -1.5, 0, 1.5, 0.3 },
})

tnx.register_item({ id = M .. "track", stack = 64, category = C, color = RAIL, texture = M .. "track" })
tnx.register_item({ id = M .. "track_layer", stack = 1, category = C, color = RAIL, texture = M .. "track_layer",
  curve_tool = { profile = R.PROFILE, max_length = 128, center = true, split = true,
    radius = { min = 24, max = 160, default = 32 }, cost = { item = M .. "track", per_block = 0.5 } } })
tnx.register_item({ id = M .. "switch_key", stack = 1, category = C, color = "#c0a040", texture = M .. "switch_key" })
tnx.register_item({ id = M .. "wrench", stack = 1, category = C, color = "#b08a50", texture = M .. "wrench" })

-- Boksen rundt hvert spor, så `near` slipper å måle mot alle. Et spor som deles, beholder id-en og blir bare kortere: boksen dekker det ennå.
local boxes = {}
local function box(id)
  local b = boxes[id]
  if not b then
    b = { x1 = math.huge, x2 = -math.huge, z1 = math.huge, z2 = -math.huge }
    local len = tnx.curves.get(id).length
    for i = 0, math.ceil(len / 4) do
      local p = tnx.curves.at(id, math.min(len, i * 4))
      b.x1, b.x2, b.z1, b.z2 = math.min(b.x1, p.x - 2), math.max(b.x2, p.x + 2), math.min(b.z1, p.z - 2), math.max(b.z2, p.z + 2)
    end
    boxes[id] = b
  end
  return b
end

-- Alle sporene som ligger innen `range` blokker fra punktet: { id, off, distance }, nærmeste først.
function R.near(x, y, z, range)
  local out = {}
  for _, id in ipairs(tnx.curves.list("nordic_trains")) do
    local b = box(id)
    local n = x > b.x1 - range and x < b.x2 + range and z > b.z1 - range and z < b.z2 + range and tnx.curves.nearest(id, x, y, z)
    if n and n.off <= range then out[#out + 1] = { id = id, off = n.off, distance = n.distance } end
  end
  table.sort(out, function(a, b) return a.off < b.off end)
  return out
end

function R.switch_name(x, y, z) return string.format("sw:%d:%d:%d", math.floor(x), math.floor(y), math.floor(z)) end

tnx.on("before_curve_place", function(e)
  if e.profile ~= R.PROFILE then return end
  if math.abs(e.to.y - e.from.y) > MAX_GRADE * e.length then
    tnx.players.message(e.player, "nordic_trains.track.steep") -- spillet oversetter ikke `reason`
    return { cancel = true, reason = "" }
  end
end)

local function snow(b) return b == "base:snow" or b:find("snow_layer", 1, true) ~= nil end

-- Tar bort snøen (snølag og snøblokker) i toghøyde nær sporet, fra avstanden `from` til `to` (`from` kan være størst).
-- `at(d)` gir punkt og retning i avstanden d, og `lift` er hvor høyt over sporet det punktet ligger (ruta til et tog går i RIDE).
function R.plow(at, from, to, lift)
  local seen, dir = {}, to < from and -1 or 1
  for d = from, to, 0.5 * dir do
    local p = at(d)
    local low = math.ceil(p.y - lift - 0.05)
    for u = -3, 3, 0.5 do
      local x, z = math.floor(p.x - p.dz * u), math.floor(p.z + p.dx * u)
      for y = low, low + 1 do
        local key = x .. " " .. y .. " " .. z
        if not seen[key] then
          seen[key] = true
          local b = tnx.world.get_block(x, y, z)
          if b and snow(b) then tnx.world.set_block(x, y, z, "base:air") end
        end
      end
    end
  end
end

-- Den første blokka som står for nær sporet mellom `from` og `to` (langs kurven): innen `half` blokker til siden og fra
-- blokk `low` til 5 over sporet. Gir { x, y, z } eller nil.
function R.in_the_way(id, from, to, half, low)
  for d = from, to, 1 do
    local p = tnx.curves.at(id, d)
    for u = -half, half do
      for h = low, 5 do
        local x, y, z = math.floor(p.x - p.dz * u), math.floor(p.y + 0.01) + h, math.floor(p.z + p.dx * u)
        local b = tnx.world.get_block(x, y, z)
        if b and b ~= "base:air" and not snow(b) then return { x = x, y = y, z = z } end
      end
    end
  end
end

-- Vognene er 5 brede, så vi sier fra når noe står så nær sporet at toget stopper der.
tnx.on("curve_placed", function(e)
  if e.profile ~= R.PROFILE then return end
  local hit = R.in_the_way(e.id, 1, e.length - 1, 3, 1)
  if hit then tnx.players.message(e.player, "nordic_trains.track.narrow", hit) end
end)

return R
