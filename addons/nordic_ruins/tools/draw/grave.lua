-- Burial places: a gate, narrow ways with niches for the dead, chambers, and the grave of someone who mattered furthest in.
-- Every function draws one part. Floors lie in layer 0 (the feet in layer 1) at the lowest door.
local G = require("grid")
local floor, abs, min, max = math.floor, math.abs, math.min, math.max
local P = {}

-- Walls get worn, floors get worn, cobwebs hang in the corners up under the roof.
local function age(g, dust)
  g:mix("#", "m", 0.3, 5):mix("f", "g", 0.3, 4)
  g:each(function(x, y, z, l)
    if l == "." and y > 1 and g:get(x, y + 1, z) ~= "." and g:walls(x, y, z) == 2 and not g:at_door(x, y, z, 1) and g:chance(x, y, z, 5) < 0.3 then return "W" end
  end)
  return g:scatter("b", (dust or 1) * 0.05, "low"):scatter("P", 0.03, "low")
end

local function shell(sx, sy, sz, salt) return G.new(sx, sy, sz, "#", salt):box(1, 0, 1, sx - 2, 0, sz - 2, "f"):box(1, 1, 1, sx - 2, sy - 2, sz - 2, ".") end

-- A frame of pillar stone round a door in a wall, seen from inside and outside.
local function frame(g, side, y)
  local mx, mz = g.sx // 2, g.sz // 2
  for k = -2, 2 do for j = 0, 3 do
    if abs(k) == 2 or j == 3 then
      local x = (side == "n" or side == "s") and mx + k or (side == "w" and 0 or g.sx - 1)
      local z = (side == "n" or side == "s") and (side == "n" and 0 or g.sz - 1) or mz + k
      if g:get(x, y + j, z) == "#" then g:set(x, y + j, z, "p") end
    end
  end end
end

-- A grave in the floor or on it, `n` cells long from north to south.
local function tomb(g, x, y, z, n, lid)
  g:box(x, y, z, x, y, z + n - 1, "A")
  if lid then g:set(x, y + 1, z, lid) end
end

-- The way in ---------------------------------------------------------------------------------------------------------

-- A gate with two rune stones and fire on both sides.
function P.gate()
  local g = shell(11, 8, 11):doors("new", 1):door("s", 1, { entrance = true })
  frame(g, "s", 1) frame(g, "n", 1)
  for _, x in ipairs({ 2, 8 }) do g:box(x, 1, 3, x, 6, 3, "p"):box(x, 1, 7, x, 6, 7, "p"):set(x, 1, 5, "v") end
  g:set(1, 1, 1, "B") g:set(9, 1, 1, "B")
  return age(g)
end

-- A stair from the caves down to the first door.
function P.descent()
  local g = G.new(9, 14, 19, "#")
  for z = 1, 17 do
    local f = max(0, min(6, floor((z - 4) / 2)))
    g:box(2, 0, z, 6, f, z, "f"):box(2, f + 1, z, 6, f + 5, z, ".")
    if z % 4 == 2 then g:box(1, f, z, 1, f + 4, z, "p"):box(7, f, z, 7, f + 4, z, "p"):set(2, f + 3, z, "p") g:set(6, f + 3, z, "p") end
  end
  g:doors("n", 1):door("s", 7, { entrance = true })
  frame(g, "s", 7) frame(g, "n", 1)
  g:set(2, 1, 1, "B") g:set(6, 1, 1, "B") g:set(2, 7, 17, "T") g:set(6, 7, 17, "T")
  return age(g)
end

-- A low hall behind the gate: benches for those who came to say goodbye, an offering stone in the middle.
function P.porch()
  local g = shell(13, 7, 13):doors("new", 1):door("s", 1, { entrance = true })
  frame(g, "s", 1)
  for _, z in ipairs({ 2, 3, 9, 10 }) do g:set(1, 1, z, "a") g:set(11, 1, z, "a") end
  for _, p in ipairs({ { 3, 3 }, { 9, 3 }, { 3, 9 }, { 9, 9 } }) do g:box(p[1], 1, p[2], p[1], 5, p[2], "p") end
  g:box(5, 1, 6, 7, 1, 6, "a"):set(6, 2, 6, "s")
  g:set(4, 1, 1, "T") g:set(8, 1, 1, "T")
  return age(g)
end

-- Ways ---------------------------------------------------------------------------------------------------------------

-- Niches in two rows on both sides, with what is left of the dead.
local function niches(len, salt)
  local g = G.new(7, 7, len, "#", salt):box(2, 0, 1, 4, 0, len - 2, "f"):box(2, 1, 1, 4, 4, len - 2, "."):box(3, 5, 1, 3, 5, len - 2, ".")
  for z = 2, len - 4, 3 do for _, x in ipairs({ 1, 5 }) do for _, y in ipairs({ 1, 3 }) do
    local c = g:chance(x, y, z)
    if c < 0.85 then
      g:box(x, y, z, x, y, z + 1, ".")
      if c < 0.6 then g:set(x, y, z, c < 0.3 and "s" or "b") g:set(x, y, z + 1, "b") elseif c < 0.7 then g:set(x, y, z + (c < 0.65 and 1 or 0), "u") end
    end
  end end end
  g:doors("ns", 1)
  g:set(2, 1, 1, "T")
  return age(g)
end
function P.niches_short() return niches(12) end
function P.niches_long() return niches(18) end

function P.way()
  local g = shell(5, 5, 7):doors("ns", 1)
  g:set(1, 1, 3, "T")
  return age(g)
end

-- Ribs of pillar stone carry the roof.
function P.ribs()
  local g = G.new(7, 7, 13, "#"):box(1, 0, 1, 5, 0, 11, "f"):box(1, 1, 1, 5, 4, 11, "."):box(2, 5, 1, 4, 5, 11, ".")
  for z = 2, 10, 4 do g:box(1, 1, z, 1, 4, z, "p"):box(5, 1, z, 5, 4, z, "p"):box(2, 5, z, 4, 5, z, "p") g:set(2, 4, z, "p") g:set(4, 4, z, "p") end
  g:doors("ns", 1)
  g:set(1, 1, 4, "u") g:set(5, 1, 8, "u") g:set(1, 1, 8, "T")
  return age(g)
end

function P.bend()
  local g = shell(7, 5, 7):doors("se", 1)
  g:box(1, 1, 1, 1, 3, 5, "#"):box(1, 1, 1, 5, 3, 1, "#")
  g:box(1, 1, 3, 1, 2, 4, "."):box(1, 1, 3, 1, 1, 4, "b"):set(1, 1, 3, "s")
  g:set(2, 1, 2, "T")
  return age(g)
end

function P.fork()
  local g = shell(9, 6, 7):doors("ews", 1)
  g:box(3, 1, 1, 5, 1, 1, "a"):set(4, 2, 1, "s") g:set(3, 2, 1, "T") g:set(1, 1, 1, "u") g:set(7, 1, 1, "u")
  return age(g)
end

function P.cross()
  local g = shell(9, 8, 9):doors("nesw", 1)
  for _, p in ipairs({ { 1, 1 }, { 7, 1 }, { 1, 7 }, { 7, 7 } }) do g:box(p[1], 1, p[2], p[1], 6, p[2], "p") end
  g:box(1, 6, 1, 7, 6, 7, "#"):box(3, 6, 3, 5, 6, 5, ".")
  g:set(2, 1, 1, "B") g:set(6, 1, 7, "B") g:set(1, 1, 6, "u") g:set(7, 1, 2, "u")
  return age(g)
end

-- The roof has come down: rubble and earth along one side.
function P.fallen()
  local g = G.new(9, 8, 11, "#"):box(1, 0, 1, 7, 0, 9, "f"):box(1, 1, 1, 7, 4, 9, ".")
  g:doors("ns", 1)
  for z = 1, 9 do for x = 1, 7 do
    local h = floor((x - 4.5) * (1 - abs(z - 5) / 5.5) * 1.5 + g:noise(x, z, 2) * 1.5)
    for y = 1, min(4, h) do g:set(x, y, z, g:chance(x, y, z) < 0.5 and "d" or g:chance(x, y, z, 1) < 0.5 and "m" or "#") end
    if x > 4 and g:chance(x, 5, z) < 0.7 then g:set(x, 5, z, ".") end
  end end
  g:scatter("x", 0.15, "wall"):set(1, 1, 2, "T")
  return age(g, 2)
end

local function stairs(rise, len, wide)
  local g = G.new(wide + 2, rise + 6, len, "#")
  for z = 1, len - 2 do
    local f = max(0, min(rise, floor((z - 2) * (rise + 1) / (len - 4))))
    g:box(1, 0, z, wide, f, z, "f"):box(1, f + 1, z, wide, f + 4, z, ".")
  end
  g:doors("n", 1):door("s", rise + 1)
  g:set(1, 1, 1, "T") g:set(1, rise + 1, len - 2, "T")
  return age(g, 0.5)
end
function P.stair() return stairs(4, 11, 3) end
function P.stair_long() return stairs(8, 19, 5) end

-- A stair that winds round a pillar, up from the north door to the west one.
function P.winding()
  local g = G.new(11, 14, 11, "#")
  for z = 1, 9 do for x = 1, 9 do
    local dx, dz = x - 5, z - 5
    if max(abs(dx), abs(dz)) >= 2 then
      local a = math.atan(dx, -dz) / (2 * math.pi) -- 0 north, a quarter east
      if a < -0.07 then a = a + 1 end
      local f = max(0, min(8, floor((a - 0.1) / 0.55 * 9)))
      if a < 0.86 then g:box(x, 0, z, x, f, z, "f"):box(x, f + 1, z, x, f + 4, z, ".") end
    else g:box(x, 0, z, x, 13, z, "p") end
  end end
  g:door("n", 1):door("w", 9)
  g:set(6, 1, 1, "T") g:set(1, 9, 6, "T")
  return age(g, 0.5)
end

-- Chambers -----------------------------------------------------------------------------------------------------------

-- Two rows of stone coffins.
function P.crypt()
  local g = shell(13, 7, 15):doors("nse", 1)
  for i, z in ipairs({ 2, 6, 10 }) do for _, x in ipairs({ 2, 4, 8, 10 }) do
    local c = g:chance(x, 1, z)
    if not (x == 10 and i == 2) then tomb(g, x, 1, z, 3, c < 0.3 and "s" or c < 0.45 and "u") end
  end end
  g:set(1, 1, 1, "B") g:set(11, 1, 13, "B")
  return age(g, 2)
end

-- Shelves of urns, and one small chest among them.
function P.urns()
  local g = shell(11, 7, 9):doors("s", 1)
  for z = 1, 6 do for _, x in ipairs({ 1, 9 }) do g:set(x, 1, z, "a") g:set(x, 3, z, "a") g:set(x, 5, z, "p") end end
  for x = 1, 9 do g:set(x, 1, 1, "a") g:set(x, 3, 1, "a") g:set(x, 5, 1, "p") end
  g:each(function(x, y, z, l)
    if l == "." and (y == 2 or y == 4) and g:get(x, y - 1, z) == "a" then
      local c = g:chance(x, y, z)
      return c < 0.6 and "u" or c < 0.7 and "s" or nil
    end
  end)
  g:set(5, 2, 1, "O") g:set(4, 1, 2, "T")
  return age(g)
end

-- A round chamber under a dome, with a ring of standing stones.
function P.dome()
  local g = G.new(15, 12, 15, "#")
  g:each(function(x, y, z)
    local r = math.sqrt((x - 7) ^ 2 + (z - 7) ^ 2)
    if y == 0 and r < 6.6 then return r < 3 and "a" or "f" end
    if y >= 1 and y <= 10 and r < (y < 4 and 6.6 or 6.6 * math.sqrt(max(0, 1 - ((y - 3) / 7.8) ^ 2))) then return "." end
  end)
  g:doors("ns", 1)
  for i = 0, 7 do
    local a = (i + 0.5) * math.pi / 4
    local x, z = floor(7.5 + 4.6 * math.sin(a)), floor(7.5 - 4.6 * math.cos(a))
    g:set(x, 1, z, (i % 4 == 0 or i % 4 == 3) and "v" or "V")
  end
  g:set(7, 1, 7, "B")
  return age(g)
end

-- A hall with two rows of pillars, coffins between them and the wall.
function P.pillars()
  local g = shell(17, 10, 21):doors("nesw", 1)
  g:box(1, 8, 1, 3, 8, 19, "#"):box(13, 8, 1, 15, 8, 19, "#")
  for z = 3, 17, 7 do for _, x in ipairs({ 4, 12 }) do
    g:box(x, 1, z, x, 8, z, "p"):set(x, 1, z - 1, "a") g:set(x, 1, z + 1, "a")
    g:set(x + (x == 4 and 1 or -1), 7, z, "p")
  end end
  for _, z in ipairs({ 5, 13 }) do tomb(g, 2, 1, z, 3, "s") tomb(g, 14, 1, z, 3, g:chance(1, 1, z) < 0.5 and "u" or nil) end
  g:box(7, 0, 1, 9, 0, 19, "a")
  g:set(6, 1, 5, "B") g:set(10, 1, 5, "B") g:set(6, 1, 15, "B") g:set(10, 1, 15, "B")
  return age(g)
end

-- Walls of bone.
function P.bones()
  local g = shell(11, 7, 13):doors("sn", 1)
  g:each(function(x, y, z, l)
    if y >= 1 and y <= 4 and l == "." and (x == 1 or x == 9) then
      local c = g:chance(x, y, z)
      return y == 4 and (c < 0.5 and "s" or "#") or c < 0.55 and "k" or "#"
    end
  end)
  g:box(4, 1, 5, 4, 1, 7, "k"):box(6, 1, 5, 6, 1, 7, "k"):set(4, 2, 6, "s") g:set(6, 2, 6, "s")
  g:set(2, 1, 1, "T") g:set(8, 1, 11, "T")
  return age(g, 4)
end

-- An altar where gifts were laid.
function P.altar()
  local g = shell(13, 9, 13):doors("sw", 1)
  g:box(2, 1, 1, 10, 1, 4, "a"):box(3, 2, 1, 9, 2, 2, "a"):box(5, 3, 1, 7, 3, 1, "a")
  g:set(6, 4, 1, "O") g:set(5, 4, 1, "s") g:set(7, 4, 1, "u")
  g:set(3, 2, 4, "B") g:set(9, 2, 4, "B") g:set(4, 3, 2, "G")
  for _, x in ipairs({ 1, 11 }) do for _, z in ipairs({ 2, 10 }) do g:box(x, 1, z, x, 7, z, "p") end end
  g:set(3, 1, 8, "v") g:set(9, 1, 8, "v")
  return age(g)
end

-- The one great grave ------------------------------------------------------------------------------------------------

-- A king under a stone lid on a raised floor.
function P.king()
  local g = shell(15, 11, 17):doors("s", 1)
  g:box(2, 1, 2, 12, 1, 10, "a"):box(3, 2, 3, 11, 2, 8, "a")
  g:box(6, 3, 4, 8, 3, 7, "A"):set(7, 4, 4, "s") g:set(7, 4, 6, "b")
  g:box(5, 3, 3, 9, 3, 3, "p"):box(6, 4, 3, 8, 4, 3, "p"):set(7, 5, 3, "s")
  g:set(7, 1, 1, "C")
  for _, x in ipairs({ 1, 13 }) do for z = 3, 13, 5 do g:box(x, 1, z, x, 9, z, "p") end end
  for _, p in ipairs({ { 4, 3, 4 }, { 10, 3, 4 }, { 4, 3, 7 }, { 10, 3, 6 }, { 5, 3, 8 }, { 6, 1, 1 }, { 8, 1, 1 } }) do g:set(p[1], p[2], p[3], "G") end
  g:set(3, 2, 10, "B") g:set(11, 2, 10, "B") g:set(2, 1, 14, "B") g:set(12, 1, 14, "B") g:set(4, 1, 12, "v") g:set(10, 1, 12, "v")
  g:set(12, 1, 1, "u") g:set(2, 1, 1, "u")
  return age(g)
end

-- A ship with everything its owner needed, inside a ship of standing stones.
function P.ship()
  local g = G.new(19, 12, 31, "#"):box(1, 0, 1, 17, 0, 29, "d")
  g:each(function(x, y, z)
    if y >= 1 and y <= 10 and x >= 1 and x <= 17 and z >= 1 and z <= 29 and (y < 5 or abs(x - 9) < 9 * math.sqrt(1 - ((y - 4) / 7) ^ 2)) then return "." end
  end)
  g:doors("s", 1)
  local function half(z) return 3.6 * math.sqrt(max(0, 1 - ((z - 13) / 10.5) ^ 2)) end
  for z = 3, 23 do
    local w = floor(half(z) + 0.5)
    for x = -w, w do g:set(9 + x, 1, z, "l") end
    if z > 3 and z < 23 then
      for _, k in ipairs({ -1, 1 }) do g:set(9 + k * w, 2, z, "w") if abs(z - 13) > 6 then g:set(9 + k * w, 3, z, "w") end end
      if w > 0 and floor(half(z - 1) + 0.5) < w then g:set(9 - w, 3, z, "w") g:set(9 + w, 3, z, "w") end
    end
  end
  g:box(9, 2, 2, 9, 5, 2, "l"):box(9, 2, 3, 9, 4, 3, "l"):set(9, 6, 2, "s") g:box(9, 2, 23, 9, 4, 23, "l"):box(9, 2, 24, 9, 5, 24, "l")
  g:box(9, 2, 13, 9, 8, 13, "l"):box(7, 8, 13, 11, 8, 13, "l")
  g:box(8, 2, 9, 10, 2, 11, "a"):box(9, 3, 9, 9, 3, 11, "A"):set(9, 4, 9, "s")
  g:set(9, 2, 7, "C") g:set(8, 2, 7, "G") g:set(10, 2, 7, "G") g:set(8, 2, 16, "O") g:set(10, 2, 16, "u") g:set(10, 2, 17, "u") g:set(9, 2, 18, "y")
  for z = 5, 21, 4 do for _, k in ipairs({ -1, 1 }) do g:set(9 + k * 7, 1, z, "V") end end
  g:set(6, 1, 26, "v") g:set(12, 1, 26, "v") g:set(5, 1, 1, "B") g:set(13, 1, 1, "B") g:set(3, 1, 27, "B") g:set(15, 1, 27, "B")
  g:box(7, 1, 12, 7, 1, 14, "l"):set(5, 1, 12, "f") g:set(5, 1, 13, "f") g:set(5, 1, 14, "f")
  g:mix("d", "e", 0.35, 3)
  return age(g, 0.6)
end

-- The dead one sits on a throne, the guard lies along the walls.
function P.throne()
  local g = shell(17, 12, 23):doors("s", 1)
  g:box(4, 1, 1, 12, 1, 7, "a"):box(5, 2, 1, 11, 2, 5, "a"):box(6, 3, 1, 10, 3, 3, "a")
  g:box(7, 4, 1, 9, 7, 1, "p"):box(7, 4, 2, 7, 5, 2, "p"):box(9, 4, 2, 9, 5, 2, "p"):set(8, 4, 2, "k") g:set(8, 5, 2, "s") g:set(8, 8, 1, "s")
  g:set(12, 2, 2, "C") g:set(4, 2, 2, "O")
  for z = 5, 19, 7 do for _, x in ipairs({ 4, 12 }) do g:box(x, 1, z + 3, x, 10, z + 3, "p") end end
  for z = 9, 17, 4 do tomb(g, 1, 1, z, 3, "s") tomb(g, 15, 1, z, 3, g:chance(2, 1, z) < 0.5 and "s" or "u") end
  g:box(7, 0, 8, 9, 0, 21, "a")
  g:set(5, 3, 4, "B") g:set(11, 3, 4, "B") g:set(6, 1, 12, "B") g:set(10, 1, 12, "B") g:set(6, 1, 19, "B") g:set(10, 1, 19, "B")
  g:set(6, 4, 3, "G") g:set(10, 4, 3, "G") g:set(11, 2, 6, "G") g:set(5, 2, 6, "G") g:set(13, 1, 1, "G")
  return age(g)
end

-- A well of steps down to a grave in the middle: the chest stands at the bottom.
function P.well()
  local g = G.new(17, 13, 17, "#"):box(1, 4, 1, 15, 11, 15, "."):box(1, 3, 1, 15, 3, 15, "f")
  for i = 0, 2 do g:box(4 + i, 3 - i, 4 + i, 12 - i, 3 - i, 12 - i, "."):box(4 + i, 2 - i, 4 + i, 12 - i, 2 - i, 12 - i, i == 2 and "a" or "f") end
  g:doors("s", 4)
  g:set(8, 1, 7, "C") g:set(7, 1, 7, "G") g:set(9, 1, 7, "G") g:set(7, 1, 9, "G") g:set(9, 1, 9, "s")
  for _, p in ipairs({ { 3, 3 }, { 13, 3 }, { 3, 13 }, { 13, 13 } }) do g:box(p[1], 4, p[2], p[1], 11, p[2], "p") end
  for _, p in ipairs({ { 8, 2 }, { 2, 8 }, { 14, 8 } }) do g:set(p[1], 4, p[2], p[1] == 8 and "v" or "V") end
  for _, p in ipairs({ { 1, 1 }, { 15, 1 }, { 1, 15 }, { 15, 15 } }) do g:set(p[1], 4, p[2], "B") end
  g:set(6, 4, 1, "u") g:set(10, 4, 1, "u")
  return age(g)
end

-- What stands in a door nothing lies behind --------------------------------------------------------------------------
local function wall(l, deep)
  local g = G.new(3, 3, 1, l)
  g.markers = { { type = "door", at = { 1, 0, 0 }, dir = "n" } }
  if deep then g:mix("#", "d", 0.35):mix("#", "m", 0.4) end
  return g
end

P.shut1 = function() return wall("#") end
P.shut2 = function() return wall("#", true) end
return P
