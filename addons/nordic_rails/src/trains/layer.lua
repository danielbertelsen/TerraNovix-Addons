-- Ett steg (1 blokk) av tunnelen foran boren: hva som skal graves, og hva som må tettes for at tunnelen skal holde tørr og ha gulv.
-- Bare lesing; bore.lua graver og setter blokkene.
local rails = require("trains/track")
local B = require("trains/blocks")
local L = {}
local HIGH = 6.8              -- blokker fra sporet til taket: vogna (0,3 + 6) og litt til i overgangen til en bakke
local EDGE = 0.02             -- en blokk som bare så vidt tangerer tunnelen, er ikke i den
local FALLS = { ["base:sand"] = true, ["base:gravel"] = true }
local fluid = {}              -- blokk -> er den en væske?

local function is_fluid(block)
  if fluid[block] == nil then fluid[block] = (tnx.physics.block(block) or {}).medium == "fluid" end
  return fluid[block]
end

-- Steget fra `p` til `q` ({ x, y, z, wide }), der y er høyden på sporet. Gir { dig = blokkene i tunnelen, set = { x, y, z, block } }
-- eller nil når noe av det ikke er lastet.
function L.look(p, q)
  local dx, dz = q.x - p.x, q.z - p.z
  local len = math.sqrt(dx * dx + dz * dz)
  dx, dz = dx / len, dz / len
  local ext = 0.5 * (math.abs(dx) + math.abs(dz)) - EDGE -- halve blokka, målt langs og på tvers av sporet
  local slack = q.wide and 0.12 or 0.001 -- i en sving er det en kile mellom to steg på yttersiden
  local half = (q.wide and 3 or 2.5) + ext
  local y1, y2 = math.floor(math.min(p.y, q.y) + 0.001) - 1, math.floor(math.max(p.y, q.y) + HIGH) + 1
  -- Boksen rundt blokkene med midten fra -ext til len + ext + 1 langs sporet og half + 1 til hver side.
  local mx, mz, l, w = p.x + dx * (len + 1) / 2, p.z + dz * (len + 1) / 2, (len + 1) / 2 + ext, half + 1
  local rx, rz = math.abs(dx) * l + math.abs(dz) * w, math.abs(dz) * l + math.abs(dx) * w
  local x1, z1, x2, z2 = math.floor(mx - rx), math.floor(mz - rz), math.floor(mx + rx), math.floor(mz + rz)
  local s = tnx.world.scan(x1, y1, z1, x2, y2, z2, { positions = true, max = 4096 })
  if s.unloaded > 0 then return nil end
  local wide = x2 - x1 + 1
  local at = {}
  for _, b in ipairs(s.positions) do at[((b.y - y1) * 64 + b.z - z1) * wide + b.x - x1] = b.block end
  local out = { dig = {}, set = {} }
  local function put(x, y, z, block) out.set[#out.set + 1] = { x = x, y = y, z = z, block = block } end
  for z = z1, z2 do
    for x = x1, x2 do
      local cx, cz = x + 0.5 - p.x, z + 0.5 - p.z
      local along, off = cx * dx + cz * dz, math.abs(cz * dx - cx * dz)
      if along > -ext and along < len + ext + 1 and off < half + 1 then
        local y = p.y + (q.y - p.y) * math.max(0, math.min(1, along / len))
        local floor, top = math.floor(y + 0.001), math.floor(y + HIGH)
        local inside = off < half and along < len + ext
        local mine = inside and along > -slack and along < len + slack - 0.002 -- gulvet hører til ett steg
        local low = y + 0.001 - floor >= 0.5                         -- i en bakke: en halv blokk under sporet
        for cy = floor - 1, top + 1 do
          local b = at[((cy - y1) * 64 + z - z1) * wide + x - x1]
          local wet = b and is_fluid(b)
          if inside and cy > floor and cy <= top or mine and cy == floor then
            if mine and cy == floor and low and (not b or wet) then
              put(x, cy, z, B.LINING_SLAB)
            elseif wet then
              put(x, cy, z, "base:air")
            elseif b and not (cy == floor and low and b == B.LINING_SLAB) then
              out.dig[#out.dig + 1] = { x = x, y = cy, z = z, block = b }
            end
          elseif wet and inside and along < 0 and cy == floor then
            put(x, cy, z, "base:air") -- rent inn der sporet alt ligger
          elseif wet or mine and (cy == floor - 1 and not b or cy == top + 1 and FALLS[b or ""]) then
            put(x, cy, z, B.LINING)
          end
        end
      end
    end
  end
  return out
end

-- Et annet spor i veien: det ligger foran `q`, ikke bak (der ligger borens eget).
function L.track_ahead(p, q)
  local dx, dz = q.x - p.x, q.z - p.z
  for _, c in ipairs(rails.near(q.x, q.y, q.z, 3)) do
    local a = tnx.curves.at(c.id, c.distance)
    if (a.x - q.x) * dx + (a.z - q.z) * dz > 0.3 then return true end
  end
  return false
end

return L
