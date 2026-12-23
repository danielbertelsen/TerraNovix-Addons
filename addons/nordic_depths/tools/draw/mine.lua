-- Abandoned mines: long timbered ways after the ore, shafts, worked-out rooms, and the great vein furthest in.
-- The walls are the rock the mine was dug in; the ore of the mine (letter "o") shows in them.
local G = require("grid")
local floor, abs, min, max = math.floor, math.abs, math.min, math.max
local P = {}

-- Ore in the rock round every opening: `share` of it, in veins.
local function ore(g, share)
  g:each(function(x, y, z, l)
    if l ~= " " or y == 0 and g:get(x, 1, z) == " " then return end
    local near = false
    for _, d in ipairs({ { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }) do
      local n = g:get(x + d[1], y + d[2], z + d[3])
      if n ~= " " and n ~= "o" and n ~= "q" then near = true break end
    end
    local v = g:noise(x + y * 2, z - y, 3, 7)
    if near and v > 0.62 and g:chance(x, y, z, 7) < share then return g:chance(x, y, z, 8) < 0.12 and "q" or "o" end
  end)
  return g
end

local function litter(g, share) return g:scatter("x", 0.05 * (share or 1), "wall"):scatter("P", 0.04 * (share or 1), "low") end

-- A set of timber across a way that runs north to south: two props and a beam. Some of them have given in.
local function set_ns(g, x0, x1, y, z, h)
  local c = g:chance(x0, y, z, 3)
  for x = x0, x1 do if not (c < 0.12 and x == x1) then g:set(x, y + h, z, "H") end end
  g:box(x0, y, z, x0, y + h - 1, z, "I")
  if c >= 0.12 then g:box(x1, y, z, x1, y + h - 1, z, "I") else g:set(x1, y, z, "x") end
  if c > 0.6 then g:set((x0 + x1) // 2, y + h - 1, z, "h") end
end

-- Rough walls: here and there a cell more or less.
local function rough(g)
  return g:each(function(x, y, z, l)
    if l == "." and (x == 1 or x == g.sx - 2) and y > 2 and g:chance(x, y, z, 9) < 0.3 then return " " end
  end)
end

local function drift(len, rails, salt)
  local g = rough(G.new(7, 7, len, " ", salt):box(1, 1, 1, 5, 4, len - 2, "."))
  g:doors("ns", 1)
  for z = 2, len - 3, 4 do set_ns(g, 1, 5, 1, z, 3) end
  if rails then for z = 0, len - 1 do if g:chance(3, 1, z) > 0.12 then g:set(3, 1, z, "Z") end end end
  return ore(litter(g), 0.6)
end
function P.drift() return drift(13, true) end
function P.drift_long() return drift(25, true) end
function P.drift_bare() return drift(17, false) end

-- A crawl after a thin vein, no timber.
function P.crawl()
  local g = G.new(9, 7, 13, " ")
  for z = 1, 11 do
    local m = floor(4.5 + (g:noise(0, z, 3) - 0.5) * 3 * (1 - abs(z - 6) / 6))
    g:box(m - 1, 1, z, m + 1, 3, z, ".")
    if g:chance(m, 4, z) < 0.4 then g:set(m, 4, z, ".") end
  end
  g:doors("ns", 1)
  return ore(litter(g, 2), 1)
end

function P.bend()
  local g = G.new(9, 7, 9, " "):box(2, 1, 2, 7, 4, 7, "."):box(2, 1, 2, 2, 4, 2, " ")
  g:doors("se", 1)
  g:box(4, 1, 5, 4, 1, 8, "Z"):box(5, 1, 4, 8, 1, 4, "X"):set(4, 1, 4, "w")
  for _, p in ipairs({ { 2, 7 }, { 7, 2 }, { 2, 3 } }) do g:box(p[1], 1, p[2], p[1], 3, p[2], "I") end
  g:box(2, 4, 7, 7, 4, 7, "H") g:box(7, 1, 7, 7, 3, 7, "I") g:set(3, 3, 3, "h") g:set(3, 4, 3, "l")
  return ore(litter(g), 0.6)
end

local function crossing(sides, rails)
  local g = G.new(11, 8, 11, " "):box(2, 1, 2, 8, 5, 8, ".")
  g:doors(sides, 1)
  for _, p in ipairs({ { 2, 2 }, { 8, 2 }, { 2, 8 }, { 8, 8 } }) do g:box(p[1], 1, p[2], p[1], 4, p[2], "l") end
  g:box(2, 5, 2, 8, 5, 2, "H"):box(2, 5, 8, 8, 5, 8, "H"):box(2, 5, 3, 2, 5, 7, "Q"):box(8, 5, 3, 8, 5, 7, "Q"):box(5, 5, 3, 5, 5, 7, "Q"):set(5, 4, 5, "h")
  for z = 0, 10 do if sides:find(z < 5 and "n" or "s") then g:set(5, 1, z, "Z") end end
  for x = 0, 10 do if sides:find(x < 5 and "w" or "e") then g:set(x, 1, 5, "X") end end
  g:set(5, 1, 5, "w")
  g:set(3, 1, 3, "x")
  return ore(litter(g), 0.6)
end
function P.fork() return crossing("nse") end
function P.cross() return crossing("nesw") end

-- A way down with steps of plank.
local function ramp(rise, len)
  local g = G.new(7, rise + 7, len, " ")
  for z = 1, len - 2 do
    local f = max(0, min(rise, floor((z - 2) * (rise + 1) / (len - 4))))
    g:box(1, f + 1, z, 5, f + 4, z, ".")
    for x = 2, 4 do g:set(x, f, z, "w") end
    if z % 4 == 2 then set_ns(g, 1, 5, f + 1, z, 3) end
  end
  g:doors("n", 1):door("s", rise + 1)
  return ore(litter(g, 0.5), 0.6)
end
function P.ramp() return ramp(4, 13) end
function P.ramp_long() return ramp(8, 23) end

-- A shaft with a stair of planks round it, the hoist in the middle. Door at the bottom to the north, at the top to the south.
function P.shaft()
  local g = G.new(15, 20, 15, " "):box(1, 1, 1, 13, 16, 13, ".")
  g:box(1, 17, 3, 13, 17, 11, "."):box(3, 17, 1, 11, 17, 13, ".")
  g:doors("n", 1):door("s", 13)
  -- one turn and a half round the walls, two cells wide, a step up for every third cell
  local ring = {}
  for x = 8, 13 do ring[#ring + 1] = { x, 1, 0, 1 } end
  for z = 2, 13 do ring[#ring + 1] = { 13, z, -1, 0 } end
  for x = 12, 1, -1 do ring[#ring + 1] = { x, 13, 0, -1 } end
  for z = 12, 1, -1 do ring[#ring + 1] = { 1, z, 1, 0 } end
  for i, p in ipairs(ring) do
    local f = min(12, floor((i - 1) / 1.5))
    if i <= 30 then
      for k = 0, 1 do
        local x, z = p[1] + p[3] * k, p[2] + p[4] * k
        for y = f + 1, f + 4 do if y < 17 and g:get(x, y, z) ~= " " then g:set(x, y, z, ".") end end
        if f > 0 then g:set(x, f, z, "w") end
      end
    end
  end
  g:box(1, 12, 12, 11, 12, 13, "w")
  for _, p in ipairs({ { 4, 4 }, { 10, 4 }, { 4, 10 }, { 10, 10 } }) do g:box(p[1], 1, p[2], p[1], 16, p[2], "l") end
  for _, y in ipairs({ 5, 9, 16 }) do g:box(5, y, 4, 9, y, 4, "H"):box(5, y, 10, 9, y, 10, "H"):box(4, y, 5, 4, y, 9, "Q"):box(10, y, 5, 10, y, 9, "Q") end
  g:box(5, 16, 7, 9, 16, 7, "l"):set(7, 15, 7, "h") g:set(6, 1, 6, "Y") g:set(8, 1, 8, "x") g:set(7, 8, 10, "h") g:set(9, 4, 4, "h")
  return ore(litter(g), 0.7)
end

-- Rooms where the ore was -------------------------------------------------------------------------------------------

-- A worked-out hole in the rock. `amp`: how uneven, `keep`: pillars of rock left to hold the roof.
local function stope(sx, sy, sz, sides, keep, salt)
  local g = G.new(sx, sy, sz, " ", salt)
  local cx, cz = (sx - 1) / 2, (sz - 1) / 2
  for z = 1, sz - 2 do for x = 1, sx - 2 do
    local r = math.sqrt(((x - cx) / (cx - 0.5)) ^ 2 + ((z - cz) / (cz - 0.5)) ^ 2) + (g:noise(x, z, 4) - 0.5) * 0.45
    if r < 1 then g:box(x, 1, z, x, max(3, min(sy - 2, floor((sy - 2) * (1.15 - r * 0.6) + g:noise(x, z, 3, 1) * 2 - 1))), z, ".") end
  end end
  -- from each door in to the middle
  for s in sides:gmatch(".") do
    if s == "n" then g:box(floor(cx) - 1, 1, 0, floor(cx) + 1, 3, floor(cz), ".") elseif s == "s" then g:box(floor(cx) - 1, 1, floor(cz), floor(cx) + 1, 3, sz - 1, ".")
    elseif s == "w" then g:box(0, 1, floor(cz) - 1, floor(cx), 3, floor(cz) + 1, ".") else g:box(floor(cx), 1, floor(cz) - 1, sx - 1, 3, floor(cz) + 1, ".") end
  end
  g:doors(sides, 1)
  for _, p in ipairs(keep or {}) do
    for y = 1, sy - 2 do for z = p[2], p[2] + 1 do for x = p[1], p[1] + 1 do if g:get(x, y, z) == "." then g:set(x, y, z, p[3] or " ") end end end end
  end
  return g
end

function P.stope()
  local g = stope(17, 9, 17, "nsw", { { 5, 5 }, { 11, 10 }, { 11, 4, "l" }, { 4, 11, "l" } })
  g:set(8, 1, 5, "T") g:set(7, 1, 3, "x")
  return ore(litter(g, 2), 1)
end
function P.stope_high()
  local g = stope(19, 14, 15, "se", { { 5, 4, "l" }, { 13, 4 }, { 5, 9 } })
  for z = 5, 8 do g:box(7, 7, z, 11, 7, z, g:chance(7, 7, z) < 0.8 and "w" or ".") end
  g:box(7, 1, 5, 7, 6, 5, "l"):box(11, 1, 5, 11, 6, 5, "l"):box(7, 1, 8, 7, 6, 8, "l"):box(11, 1, 8, 11, 6, 8, "l"):box(9, 1, 4, 9, 7, 4, "n"):set(9, 1, 5, "l")
  g:box(9, 1, 5, 9, 6, 5, "l") g:set(9, 7, 7, "w") g:set(9, 6, 7, "h") g:set(8, 1, 11, "T") g:set(13, 1, 8, "T")
  return ore(litter(g, 2), 1)
end

-- Where the miners slept and ate.
function P.camp()
  local g = G.new(15, 7, 13, " "):box(1, 1, 1, 13, 4, 11, "."):box(1, 0, 1, 13, 0, 11, "w")
  g:doors("se", 1)
  for z = 1, 11, 5 do g:box(1, 5, z, 13, 5, z, "H"):box(1, 1, z, 1, 4, z, "I"):box(13, 1, z, 13, 4, z, "I") end
  for _, z in ipairs({ 3, 8 }) do g:box(1, 1, z, 1, 1, z + 1, "w"):box(1, 2, z, 1, 2, z + 1, "y"):box(1, 4, z, 1, 4, z + 1, "w") end
  g:box(6, 1, 5, 9, 1, 6, "w"):set(6, 2, 5, "u") g:set(9, 2, 6, "s")
  for _, x in ipairs({ 6, 9 }) do g:set(x, 1, 3, "l") g:set(x, 1, 8, "l") end
  g:set(4, 1, 1, "c") g:set(5, 1, 1, "U") g:set(9, 1, 1, "O") g:set(10, 1, 1, "l") g:box(11, 1, 1, 12, 2, 1, "l")
  g:set(7, 4, 5, "h") g:set(3, 4, 9, "h") g:set(12, 1, 10, "K")
  return litter(g, 0.5):scatter("b", 0.02, "low")
end

-- Timber, stone and tools put by.
function P.store()
  local g = G.new(13, 7, 11, " "):box(1, 1, 1, 11, 4, 9, ".")
  g:doors("s", 1)
  set_ns(g, 1, 11, 1, 3, 3) set_ns(g, 1, 11, 1, 7, 3)
  g:box(1, 1, 1, 4, 2, 1, "l"):box(1, 1, 2, 3, 1, 2, "l"):box(8, 1, 1, 11, 1, 2, "w"):box(9, 2, 1, 10, 2, 1, "w")
  g:set(6, 1, 1, "O") g:set(11, 1, 5, "Y") g:set(1, 1, 5, "Y") g:box(10, 1, 8, 11, 1, 8, "R"):set(11, 2, 8, "x") g:set(6, 3, 3, "h")
  return ore(litter(g), 0.5)
end

-- Two tracks and the carts that were left.
function P.yard()
  local g = G.new(17, 8, 19, " "):box(1, 1, 1, 15, 5, 17, ".")
  g:doors("nsw", 1)
  for z = 3, 15, 4 do
    for x = 1, 15 do g:set(x, 5, z, "H") end
    for _, x in ipairs({ 1, 5, 11, 15 }) do g:box(x, 1, z, x, 4, z, "I") end
    if z % 8 == 3 then g:set(8, 4, z, "h") end
  end
  g:box(8, 1, 0, 8, 1, 18, "Z"):box(13, 1, 2, 13, 1, 16, "Z"):box(0, 1, 9, 7, 1, 9, "X"):set(8, 1, 9, "w")
  g:set(13, 1, 4, "Y") g:set(13, 1, 6, "Y") g:set(13, 1, 13, "Y") g:set(10, 1, 14, "x") g:box(2, 1, 15, 3, 2, 16, "o")
  return ore(litter(g), 0.6)
end

-- The roof came down. One can still get past.
function P.fallen()
  local g = G.new(9, 8, 13, " "):box(1, 1, 1, 7, 5, 11, ".")
  g:doors("ns", 1)
  set_ns(g, 1, 7, 1, 2, 4) set_ns(g, 1, 7, 1, 10, 4)
  for z = 3, 9 do for x = 1, 7 do
    local h = floor((x - 3.2) * (1 - abs(z - 6) / 4.5) * 1.6 + g:noise(x, z, 2) * 1.6)
    for y = 1, min(5, h) do g:set(x, y, z, g:chance(x, y, z) < 0.6 and "r" or "R") end
  end end
  g:set(3, 1, 5, "H") g:set(4, 2, 7, "l") g:scatter("x", 0.2, "wall") g:set(2, 1, 8, "s") g:set(2, 1, 7, "b")
  return ore(litter(g), 0.6)
end

-- The great vein ----------------------------------------------------------------------------------------------------
function P.vein()
  local g = stope(21, 12, 21, "s", { { 5, 13, "l" }, { 14, 14, "l" } })
  g:each(function(x, y, z, l)
    local r = math.sqrt((x - 10) ^ 2 + ((y - 1) * 1.1) ^ 2 + (z - 6) ^ 2) + (g:noise(x + y, z, 2) - 0.5) * 2
    if y > 0 and r < 3.4 then return g:chance(x, y, z) < 0.25 and "q" or g:chance(x, y, z) < 0.8 and "o" or "r" end
  end)
  g:box(9, 1, 9, 11, 1, 10, "w"):set(10, 2, 9, "C") g:set(9, 2, 9, "O") g:set(12, 1, 10, "T") g:set(7, 1, 12, "Y") g:set(12, 1, 12, "s") g:set(13, 1, 12, "b")
  for z = 13, 20 do g:set(10, 1, z, "Z") end
  return ore(litter(g, 1.5), 1)
end

-- The office of the one who owned the mine, behind the vein he kept for himself.
function P.office()
  local g = G.new(15, 8, 17, " "):box(1, 1, 9, 13, 5, 15, "."):box(3, 0, 2, 11, 0, 7, "w"):box(3, 1, 2, 11, 5, 7, ".")
  g:doors("s", 1)
  g:box(2, 1, 8, 12, 5, 8, "w"):box(6, 1, 8, 8, 3, 8, "."):box(2, 1, 1, 12, 5, 1, "w"):box(2, 1, 2, 2, 5, 7, "w"):box(12, 1, 2, 12, 5, 7, "w"):box(3, 5, 2, 11, 5, 7, "w")
  g:set(7, 1, 2, "C") g:set(8, 1, 2, "G") g:set(4, 1, 2, "O") g:box(6, 1, 4, 8, 1, 4, "w"):set(7, 2, 4, "s") g:set(3, 1, 7, "U") g:set(11, 1, 2, "c") g:set(10, 1, 6, "y") g:set(7, 4, 5, "h")
  set_ns(g, 1, 13, 1, 12, 4)
  g:box(1, 1, 9, 3, 3, 10, "o"):set(1, 4, 9, "q") g:set(4, 1, 9, "o") g:box(12, 1, 14, 13, 2, 15, "R"):box(7, 1, 13, 7, 1, 16, "Z")
  return ore(litter(g), 1)
end

-- A deep pit where they hit something: stepped sides, the chest at the bottom.
function P.pit()
  local g = G.new(21, 15, 21, " "):box(1, 6, 1, 19, 12, 19, ".")
  g:each(function(x, y, z, l) if l == "." and y > 9 and max(abs(x - 10), abs(z - 10)) > 9 - (y - 9) - g:noise(x, z, 3) then return " " end end)
  for i = 0, 4 do g:box(4 + i, 5 - i, 4 + i, 16 - i, 5 - i, 16 - i, ".") end
  g:each(function(x, y, z, l)
    if l == " " and y > 0 and y < 6 and g:get(x, y + 1, z) == "." then local c = g:chance(x, y, z) return c < 0.12 and "q" or c < 0.5 and "o" or nil end
  end)
  g:doors("s", 6)
  g:set(10, 1, 10, "C") g:set(9, 1, 10, "s") g:set(9, 1, 9, "b") g:set(11, 1, 10, "O") g:set(11, 1, 11, "T")
  for _, p in ipairs({ { 2, 2 }, { 18, 2 }, { 2, 18 }, { 18, 18 } }) do g:box(p[1], 6, p[2], p[1], 9, p[2], "l") end
  g:box(10, 11, 1, 10, 11, 19, "l"):set(10, 10, 10, "h") g:set(6, 6, 18, "Y") g:set(14, 6, 18, "x")
  return ore(litter(g), 0.6)
end

-- The way in --------------------------------------------------------------------------------------------------------
local function timbered(g, y)
  local m = g.sx // 2
  g:box(m - 2, y, g.sz - 1, m - 2, y + 3, g.sz - 1, "l"):box(m + 2, y, g.sz - 1, m + 2, y + 3, g.sz - 1, "l"):box(m - 2, y + 3, g.sz - 1, m + 2, y + 3, g.sz - 1, "l")
end
function P.adit()
  local g = G.new(11, 8, 13, " "):box(2, 1, 1, 8, 5, 11, ".")
  g:doors("nw", 1):door("s", 1, { entrance = true })
  timbered(g, 1)
  for z = 3, 11, 4 do set_ns(g, 2, 8, 1, z, 4) end
  g:box(5, 1, 0, 5, 1, 12, "Z") g:set(3, 1, 10, "T") g:set(7, 1, 5, "Y") g:set(7, 1, 7, "x")
  return ore(litter(g), 0.6)
end
function P.head()
  local g = G.new(15, 9, 15, " "):box(1, 1, 1, 13, 6, 13, ".")
  g:doors("new", 1):door("s", 1, { entrance = true })
  timbered(g, 1)
  for _, p in ipairs({ { 4, 4 }, { 10, 4 }, { 4, 10 }, { 10, 10 } }) do g:box(p[1], 1, p[2], p[1], 6, p[2], "l") end
  g:box(1, 6, 4, 13, 6, 4, "H"):box(1, 6, 10, 13, 6, 10, "H")
  g:box(7, 1, 0, 7, 1, 14, "Z"):box(0, 1, 7, 6, 1, 7, "X"):box(8, 1, 7, 14, 1, 7, "X"):set(7, 1, 7, "w")
  g:box(1, 1, 1, 3, 2, 1, "l"):set(1, 1, 12, "O") g:set(12, 1, 12, "R") g:set(12, 1, 1, "Y") g:set(5, 5, 4, "h") g:set(9, 5, 10, "h")
  return ore(litter(g), 0.6)
end

-- Down a stair beside the hoist.
function P.lift()
  local g = G.new(13, 16, 17, " "):box(1, 1, 1, 11, 6, 15, ".")
  g:box(1, 7, 6, 11, 13, 15, ".")
  for z = 1, 15 do
    local f = max(0, min(8, z - 5))
    g:box(4, f, z, 8, f, z, f > 0 and "w" or " "):box(4, f + 1, z, 8, f + 4, z, ".")
  end
  g:box(1, 8, 13, 11, 8, 15, "w")
  g:doors("new", 1)
  g:door("s", 9, { entrance = true })
  timbered(g, 9)
  for _, x in ipairs({ 3, 9 }) do for z = 7, 13, 6 do g:box(x, 1, z, x, 13, z, "l") end end
  g:box(1, 13, 7, 11, 13, 7, "H"):box(1, 13, 13, 11, 13, 13, "H"):set(6, 12, 13, "h") g:set(2, 1, 4, "Y") g:set(10, 1, 12, "x") g:set(2, 1, 6, "T") g:set(10, 6, 5, "h")
  return ore(litter(g), 0.6)
end

-- What stands in a door nothing lies behind: rock with ore in it, boards, a fall of stone.
local function shut(rows)
  local g = G.new(3, 3, 1, "r")
  g.markers = { { type = "door", at = { 1, 0, 0 }, dir = "n" } }
  for y, row in ipairs(rows) do for x = 1, 3 do g:set(x - 1, y - 1, 0, row:sub(x, x)) end end
  return g
end

P.shut1 = function() return shut({ "ror", "oor", "rro" }) end
P.shut2 = function() return shut({ "www", "rwr", "www" }) end
P.shut3 = function() return shut({ "RrR", "rRr", "rrR" }) end
return P
