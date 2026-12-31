-- Seilene: heise, fire og legge duken over på le side, og hvor mye vinden drar. Seilet trimmer seg selv; det som teller, er vinkelen
-- mellom baugen og vinden. Rett mot vinden gir det ingenting, så da må båten krysse.
local B = require("blocks")
local S = require("boats")
local L = {}
local PULL = 4000          -- newton per seilblokk i frisk vind, med vinden inn fra siden
local FRESH = 12           -- m/s: her drar seilet for fullt
local LEAST = 0.3          -- m/s: litt trekk er det alltid, så en båt i le ikke blir liggende
local HEEL = 0.35          -- hvor høyt over tyngdepunktet vinden tar, i blokker. Lavt, så båten krenger uten å ta inn vann
local POLAR = { { 0, 0 }, { 35, 0 }, { 50, 0.6 }, { 90, 1 }, { 130, 0.95 }, { 180, 0.7 } } -- grader fra vinden -> del av trekket
local SIDES = { [""] = { 0, 1 }, _rn = { 0, -1 }, _re = { 1, 0 }, _rw = { -1, 0 } } -- dreiningen -> siden duken henger på (lokal x, z)
local OTHER = { [""] = "_rn", _rn = "", _re = "_rw", _rw = "_re" }
local FROM = { [0] = "ahead", "port_bow", "port", "port_quarter", "astern", "starboard_quarter", "starboard", "starboard_bow" }

local function polar(angle)
  for i = 2, #POLAR do
    local a, b = POLAR[i - 1], POLAR[i]
    if angle <= b[1] then return a[2] + (b[2] - a[2]) * (angle - a[1]) / (b[1] - a[1]) end
  end
  return POLAR[#POLAR][2]
end

-- Vinden der båten er: { speed, x, z (dit den blåser, i båtens egne retninger), from (navn), pull (0 til 1 for vinkelen) }.
function L.wind(g)
  local w = tnx.wind.at({ x = g.x, y = g.y + g.size.y / 2, z = g.z, frame = g.frame })
  if not w then return { speed = 0, x = 0, z = 0, from = "ahead", pull = 0 } end
  local yaw = math.rad(g.yaw)
  local off = (math.deg(math.atan(w.z, -w.x) - S.bow(g)) + 180) % 360 - 180 -- dit vinden kommer fra, mot venstre for baugen
  return { speed = w.speed, x = w.x * math.cos(yaw) - w.z * math.sin(yaw), z = w.x * math.sin(yaw) + w.z * math.cos(yaw),
    from = FROM[math.floor(off / 45 + 0.5) % 8], pull = polar(math.abs(off)) }
end

-- Newton forover, og dreiemomentet som krenger båten, for `n` seilblokker med `part` (0 til 1) av duken oppe.
function L.force(n, part, wind)
  local most = n * part * PULL * math.min(1, math.sqrt(math.max(LEAST, wind.speed) / FRESH))
  return most * wind.pull, { roll = most * HEEL * wind.z, pitch = -most * HEEL * wind.x }
end

function L.up(cells)
  for _, at in ipairs(cells) do
    if B.turned(at.block) == B.SAIL then return true end
  end
  return false
end

-- Setter seilene opp eller ned. Oppe henger duken på le side av masta. Nede ligger den rullet nederst, med et fall opp til toppen.
function L.set(id, cells, up, wind)
  local filled, changed = {}, false
  for _, at in ipairs(cells) do filled[at.x .. "/" .. at.y .. "/" .. at.z] = true end
  for _, at in ipairs(cells) do
    local base = B.turned(at.block)
    local way = at.block:sub(#base + 1)
    local side = SIDES[way]
    if up and side[1] * wind.x + side[2] * wind.z < -0.15 then way = OTHER[way] end -- litt slark, så den ikke blafrer rett forfra
    local want = (up and B.SAIL or filled[at.x .. "/" .. (at.y - 1) .. "/" .. at.z] and B.SAIL_LINE or B.SAIL_ROLL) .. way
    if want ~= at.block then
      tnx.world.set_block({ x = at.x, y = at.y, z = at.z, frame = id }, want)
      at.block = want
      changed = true
    end
  end
  local g = changed and tnx.subgrids.get(id)
  if g then tnx.play_sound("nordic_boats:sail", g.x, g.y + 2, g.z) end
end

return L
