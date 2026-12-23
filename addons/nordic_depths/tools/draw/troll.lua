-- Where trolls live: one great hall with fire, and the holes round it. Everything is large, and nothing is straight.
local G = require("grid")
local floor, abs, min, max, sqrt = math.floor, math.abs, math.min, math.max, math.sqrt
local P = {}
local DOOR = { w = 5, h = 5, name = "troll" }

-- A hole in the rock with uneven walls, roof and floor. The floor lies in layer 0 at the doors and rises up to `hills` further in.
-- `block(x, z)` = true keeps the rock there (pillars, a shape of its own).
local function hole(sx, sy, sz, sides, hills, block, salt)
  local g = G.new(sx, sy, sz, " ", salt)
  local cx, cz = (sx - 1) / 2, (sz - 1) / 2
  g.floor = {}
  local function near_way(x, z) -- cells to the way from a door to the middle
    local d = 99
    for s in sides:gmatch(".") do
      if s == "n" and z <= cz or s == "s" and z >= cz then d = min(d, abs(x - cx)) end
      if s == "w" and x <= cx or s == "e" and x >= cx then d = min(d, abs(z - cz)) end
    end
    return d
  end
  for z = 0, sz - 1 do for x = 0, sx - 1 do
    local inner = x > 0 and z > 0 and x < sx - 1 and z < sz - 1
    local r = sqrt(((x - cx) / (cx - 1)) ^ 2 + ((z - cz) / (cz - 1)) ^ 2) + (g:noise(x, z, 6) - 0.5) * 0.4 + (g:noise(x, z, 3, 1) - 0.5) * 0.15
    local way = near_way(x, z)
    if inner and (r < 1 and not (block and way > 3 and block(x, z)) or way <= 2.6 + g:noise(x, z, 3, 4)) then
      local f = floor(min(1, max(0, way - 3) / 5) * hills * g:noise(x, z, 7, 2) * 1.4)
      local top = (sy - 2) * sqrt(max(0.1, 1 - min(1, r) ^ 2 * 0.8)) + (g:noise(x, z, 4, 3) - 0.5) * 3
      top = max(f + 5, min(sy - 2, floor(top)))
      g:box(x, f + 1, z, x, top, z, ".")
      local c = g:noise(x, z, 4, 5)
      g:box(x, 0, z, x, f, z, c < 0.28 and "a" or c > 0.68 and "g" or "f")
      g.floor[x + sx * z] = f
    end
  end end
  -- over a troll's head the walls bulge out and in
  local over = {}
  g:each(function(x, y, z, l)
    if y < 4 or y > sy - 2 or x < 1 or z < 1 or x > sx - 2 or z > sz - 2 then return end
    local n, side = g:noise(x + y * 1.7, z - y * 1.3, 3, 6), 0
    for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do if (g:get(x + d[1], y, z + d[2]) == ".") ~= (l == ".") then side = side + 1 end end
    if side > 0 and (l == " " and n > 0.6 or l == "." and n < 0.36 and near_way(x, z) > 3) then over[#over + 1] = { x, y, z, l == " " and "." or " " } end
  end)
  for _, o in ipairs(over) do g:set(o[1], o[2], o[3], o[4]) end
  return g:doors(sides, 1, DOOR)
end

local function at(g, x, z) return (g.floor[x + g.sx * z] or 0) + 1 end
local function put(g, x, z, l, up) g:set(x, at(g, x, z) + (up or 0), z, l) end

-- Things that hang from the roof, grow on the floor or were dropped there.
local function live(g, mess)
  g:each(function(x, y, z, l)
    if l == "." and y > 5 and g:get(x, y + 1, z) == " " and g:chance(x, y, z, 11) < 0.07 then return "H" end
  end)
  g:scatter("L", 0.05, "wall"):scatter("r", 0.03, "low"):scatter("b", 0.02 * (mess or 1), "low"):scatter("x", 0.05, "wall")
  return g:scatter("s", 0.006 * (mess or 1), "wall")
end

-- A fire with a ring of stone.
local function fire(g, x, z, r)
  local y = at(g, x, z)
  for k = -r, r do for i = -r, r do
    local d = sqrt(i * i + k * k)
    if d < r - 0.3 then g:set(x + i, y, z + k, "F") elseif d < r + 0.6 and (i + k) % 2 == 0 then g:set(x + i, y, z + k, "#") end
  end end
  if r > 1 then g:set(x, y + 1, z, "F") end
end

-- The ribs and the skull of something larger than a troll, from (x, z) towards the south.
local function carcass(g, x, z, n)
  local y = at(g, x, z)
  for i = 0, n - 1 do
    g:set(x, y, z + i, "k")
    if i % 2 == 1 and i < n - 2 then
      for _, s in ipairs({ -1, 1 }) do g:set(x + 2 * s, y, z + i, "k") g:set(x + 3 * s, y + 1, z + i, "k") g:set(x + 3 * s, y + 2, z + i, "k") g:set(x + 2 * s, y + 3, z + i, "k") end
    end
  end
  g:box(x - 1, y, z - 3, x + 1, y + 1, z - 1, "k"):set(x - 1, y + 1, z - 3, ".") g:set(x + 1, y + 1, z - 3, ".")
end

-- A seat or a table of rough stone or logs.
local function boulder(g, x, z, l) put(g, x, z, l or "#") put(g, x + 1, z, l or "#") put(g, x, z + 1, l or "#") end

local function gate(g) -- the way in from the caves, in the middle of the south wall
  for _, m in ipairs(g.markers) do if m.dir == "s" then m.type, m.name = "entrance", nil end end
  return g
end

-- Halls -------------------------------------------------------------------------------------------------------------

-- A round hall with one great fire and seats of stone round it.
function P.hearth()
  local g = hole(39, 19, 37, "nesw", 3)
  fire(g, 19, 18, 3)
  for i = 0, 9 do
    local a = i * math.pi / 5 + 0.3
    boulder(g, floor(19.5 + 8 * math.sin(a)), floor(18.5 + 8 * math.cos(a)))
  end
  g:box(15, 1, 18, 15, 5, 18, "l"):box(23, 1, 18, 23, 5, 18, "l"):box(15, 6, 18, 23, 6, 18, "l"):set(19, 5, 18, "K")
  carcass(g, 9, 11, 9)
  for _, p in ipairs({ { 28, 9 }, { 29, 9 }, { 28, 10 }, { 30, 27 }, { 31, 27 } }) do put(g, p[1], p[2], "y") end
  return live(gate(g))
end

-- A long hall with a table for giants.
function P.feast()
  local g = hole(29, 17, 47, "nesw", 1)
  g:box(12, 0, 6, 16, 0, 40, "f")
  g:box(13, 1, 9, 13, 1, 9, "l"):box(15, 1, 9, 15, 1, 9, "l")
  for z = 9, 19 do for x = 13, 15 do g:set(x, 2, z, "w") end end
  for z = 27, 37 do for x = 13, 15 do g:set(x, 2, z, "w") end end
  for _, z in ipairs({ 9, 14, 19, 27, 32, 37 }) do g:set(13, 1, z, "l") g:set(15, 1, z, "l") g:set(14, 1, z, "l") end
  for _, z in ipairs({ 10, 11, 12, 15, 16, 17, 28, 29, 30, 33, 34, 35 }) do g:set(12, 1, z, "l") g:set(16, 1, z, "l") end
  for i, z in ipairs({ 10, 13, 16, 18, 28, 31, 33, 36 }) do g:set(13 + i % 3, 3, z, ({ "b", "s", "u", "K" })[i % 4 + 1]) end
  fire(g, 7, 23, 2) fire(g, 21, 23, 2)
  for _, z in ipairs({ 6, 40 }) do for _, x in ipairs({ 8, 20 }) do put(g, x, z, "B") end end
  return live(gate(g), 2)
end

-- The rock was left standing in thick pillars, with a small fire in every room between them.
function P.pillars()
  local g = hole(43, 16, 39, "nesw", 2, function(x, z)
    for _, p in ipairs({ { 13, 11 }, { 29, 12 }, { 12, 27 }, { 30, 26 }, { 21, 9 } }) do if sqrt((x - p[1]) ^ 2 + (z - p[2]) ^ 2) < 2.8 + (x * 7 + z * 3) % 3 * 0.3 then return true end end
  end)
  fire(g, 21, 19, 2)
  for _, p in ipairs({ { 8, 14 }, { 34, 15 }, { 15, 32 }, { 27, 32 } }) do fire(g, p[1], p[2], 1) boulder(g, p[1] + 2, p[2] - 2) end
  for _, p in ipairs({ { 6, 18 }, { 36, 19 }, { 7, 17 }, { 37, 20 } }) do put(g, p[1], p[2], "y") end
  carcass(g, 26, 5 + 3, 5)
  return live(gate(g))
end

-- The king of the hall sits on steps of rock at the far end.
function P.throne()
  local g = hole(37, 21, 45, "ews", 2)
  for i = 0, 3 do
    for z = 5, 15 - i * 2 do for x = 9 + i, 27 - i do
      if g:get(x, 2 + i, z) == "." or i > 0 and g:get(x, i, z) == "f" then g:box(x, 1, z, x, i + 1, z, "f"):box(x, i + 2, z, x, i + 6, z, ".") g.floor[x + 37 * z] = i + 1 end
    end end
  end
  g:box(16, 5, 6, 20, 5, 8, "#"):box(16, 6, 6, 20, 10, 6, "#"):box(16, 6, 7, 16, 7, 8, "#"):box(20, 6, 7, 20, 7, 8, "#"):box(17, 6, 7, 19, 6, 8, "y")
  g:set(16, 11, 6, "k") g:set(20, 11, 6, "k") g:set(16, 12, 6, "k") g:set(20, 12, 6, "k") g:set(18, 11, 6, "s")
  for _, p in ipairs({ { 13, 9 }, { 23, 9 }, { 12, 17 }, { 24, 17 } }) do put(g, p[1], p[2], "B") end
  fire(g, 18, 24, 2)
  for _, z in ipairs({ 19, 23, 27, 31 }) do boulder(g, 12, z, "l") boulder(g, 24, z, "l") end
  carcass(g, 8, 28, 7)
  return live(gate(g))
end

-- Ways and rooms ----------------------------------------------------------------------------------------------------
function P.tunnel() return live(hole(11, 9, 15, "ns", 0, function(x) return abs(x - 5) > 3 end)) end
function P.tunnel_long() return live(hole(13, 10, 23, "ns", 1)) end
function P.bend() return live(hole(15, 9, 15, "se", 1)) end
function P.fork() return live(hole(17, 10, 17, "sew", 1)) end

-- Up over ledges of rock.
function P.climb()
  local g = G.new(13, 16, 21, " ")
  for z = 1, 19 do
    local f = max(0, min(6, floor((z - 3) * 7 / 15)))
    for x = 1, 11 do
      local e = abs(x - 6) + (g:noise(x, z, 3) - 0.5) * 3
      if e < 4.2 or abs(x - 6) <= 2 then
        local c = g:noise(x, z, 4, 5)
        g:box(x, 0, z, x, f, z, c < 0.28 and "a" or c > 0.68 and "g" or "f"):box(x, f + 1, z, x, f + 5 + (e < 2.5 and 2 or 0), z, ".")
      end
    end
  end
  return live(g:door("n", 1, DOOR):door("s", 7, DOOR))
end

-- Beds of hide.
function P.den()
  local g = hole(21, 11, 19, "s", 1)
  for _, p in ipairs({ { 4, 6 }, { 9, 3 }, { 14, 5 } }) do for i = 0, 2 do for k = 0, 3 do
    if g:get(p[1] + i, at(g, p[1] + i, p[2] + k), p[2] + k) == "." then put(g, p[1] + i, p[2] + k, "y") end
  end end end
  fire(g, 10, 11, 1) put(g, 6, 12, "O") put(g, 15, 11, "l") put(g, 16, 11, "u")
  return live(g)
end

-- Meat for the winter.
function P.larder()
  local g = hole(19, 10, 19, "sw", 1)
  for _, z in ipairs({ 5, 9 }) do
    g:box(4, 6, z, 14, 6, z, "l"):box(4, 1, z, 4, 6, z, "l"):box(14, 1, z, 14, 6, z, "l")
    for x = 5, 13, 2 do g:set(x, 5, z, "M") end
  end
  g:box(12, 1, 13, 14, 1, 13, "w"):set(13, 2, 13, "b") put(g, 5, 13, "K") put(g, 11, 4, "O")
  return live(g, 4)
end

-- What they did not eat.
function P.pit()
  local g = hole(21, 12, 21, "sn", 2)
  carcass(g, 5, 7, 7) carcass(g, 15, 9, 6)
  g:scatter("k", 0.04, "wall")
  return live(g, 8)
end

-- Bars, and someone who waited.
function P.cage()
  local g = hole(19, 9, 17, "e", 0)
  for z = 3, 13 do for y = 1, 7 do if g:get(6, y, z) == "." and z ~= 8 then g:set(6, y, z, y < 5 and "J" or "#") end end end
  for y = 3, 7 do if g:get(6, y, 8) == "." then g:set(6, y, 8, y < 5 and "J" or "#") end end
  for z = 5, 11, 3 do g:set(4, 1, z, z == 8 and "O" or "b") end
  g:set(3, 1, 6, "s") g:set(4, 1, 10, "y") g:set(9, 1, 5, "B")
  return live(g, 3)
end

-- A garden in the dark, a spring of light for a troll with green fingers.
function P.garden()
  local g = hole(23, 12, 21, "sw", 3)
  g:mix("f", "a", 0.8, 5):scatter("L", 0.16):scatter("r", 0.25, "low")
  boulder(g, 11, 8)
  return live(g, 0.3)
end

-- The treasure of the trolls ----------------------------------------------------------------------------------------
local function heap(g, cx, cz, r)
  for z = cz - r, cz + r do for x = cx - r, cx + r do
    if sqrt((x - cx) ^ 2 + (z - cz) ^ 2) < r - g:chance(x, 1, z, 20) * 1.5 and g:get(x, at(g, x, z), z) == "." then put(g, x, z, "G") end
  end end
end
function P.hoard()
  local g = hole(25, 13, 25, "s", 1)
  heap(g, 12, 9, 4) g:set(12, at(g, 12, 9), 9, "#") g:set(12, at(g, 12, 9) + 1, 9, "C")
  put(g, 7, 9, "O") put(g, 6, 13, "B") put(g, 18, 13, "B") put(g, 16, 6, "u") put(g, 17, 7, "u") put(g, 8, 5, "s")
  return live(g)
end
function P.nest()
  local g = hole(27, 14, 23, "s", 2)
  for z = 5, 11 do for x = 9, 17 do local r = sqrt((x - 13) ^ 2 + (z - 8) ^ 2)
    if r > 2.6 and r < 3.9 and z < 11 then put(g, x, z, "l") elseif r <= 2.6 then put(g, x, z, r < 1 and "C" and (x == 13 and z == 8) and "C" or "y") end
  end end
  heap(g, 6, 11, 2) heap(g, 20, 11, 2) put(g, 9, 14, "B") put(g, 17, 14, "B")
  carcass(g, 21, 7, 4)
  return live(g, 2)
end
function P.shrine()
  local g = hole(25, 16, 27, "s", 0)
  g:box(9, 1, 5, 15, 1, 11, "#"):box(10, 2, 5, 14, 2, 9, "#"):box(11, 3, 5, 13, 3, 7, "#"):set(12, 4, 6, "C") g:set(11, 4, 6, "G") g:set(13, 4, 6, "G") g:set(11, 3, 8, "G") g:set(14, 3, 8, "G")
  for i, p in ipairs({ { 6, 7 }, { 18, 7 }, { 6, 13 }, { 18, 13 }, { 8, 18 }, { 16, 18 } }) do g:box(p[1], 1, p[2], p[1], 3 + i % 3, p[2], "#"):set(p[1], 4 + i % 3, p[2], i % 2 == 0 and "s" or "k") end
  g:set(9, 2, 11, "B") g:set(15, 2, 11, "B") g:set(10, 3, 9, "B") g:set(14, 3, 9, "B")
  return live(g)
end

-- A door nothing lies behind: stones rolled in front of it.
local function boulders()
  local g = G.new(5, 5, 1, "#")
  g.markers = { { type = "door", at = { 2, 0, 0 }, dir = "n", name = "troll" } }
  return g:mix("#", "g", 0.35)
end

P.shut1 = boulders
return P
