-- A box of cells that becomes a part of a place under the ground. One letter per cell: " " leaves the rock as it is, "." is air,
-- the rest are looked up in a palette (src/depths/looks.lua). Run by tools/lag_data.py, never in the game: the game reads src/depths/drawn_*.lua.
-- Everything is drawn from hash(), never from a random generator, so a part is the same in every world and on every machine.
local G = {}
G.__index = G
G.take = 0 -- the same part drawn once more, with other chances

local function hash(x, y, z, salt)
  local h = (x * 374761393 + y * 668265263 + z * 2147483647 + salt * 1274126177) & 0xffffffff
  h = ((h ~ (h >> 13)) * 1103515245) & 0xffffffff
  h = ((h ~ (h >> 16)) * 2654435761) & 0xffffffff
  return ((h ~ (h >> 15)) & 0xffffff) / 16777216
end

-- Smooth noise from 0 to 1 over the ground plan.
local function noise(x, z, scale, salt)
  local u, v = x / scale, z / scale
  local i, j = math.floor(u), math.floor(v)
  local a, b = u - i, v - j
  a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
  local n, m = hash(i, 0, j, salt), hash(i + 1, 0, j, salt)
  local p, q = hash(i, 0, j + 1, salt), hash(i + 1, 0, j + 1, salt)
  return (n + (m - n) * a) * (1 - b) + (p + (q - p) * a) * b
end

-- sx, sy, sz cells, all of `fill`. `salt` makes the chance in this part its own.
function G.new(sx, sy, sz, fill, salt)
  local g = setmetatable({ sx = sx, sy = sy, sz = sz, salt = (salt or sx * 31 + sy * 7 + sz) + G.take * 1009, markers = {}, c = {} }, G)
  for i = 1, sx * sy * sz do g.c[i] = fill end
  return g
end

function G:inside(x, y, z) return x >= 0 and y >= 0 and z >= 0 and x < self.sx and y < self.sy and z < self.sz end
function G:get(x, y, z) return self:inside(x, y, z) and self.c[1 + x + self.sx * (z + self.sz * y)] or " " end
function G:set(x, y, z, l) if self:inside(x, y, z) then self.c[1 + x + self.sx * (z + self.sz * y)] = l end end
function G:chance(x, y, z, k) return hash(x, y, z, self.salt + (k or 0) * 97) end
function G:noise(x, z, scale, k) return noise(x, z, scale, self.salt + (k or 0) * 97) end

function G:box(x0, y0, z0, x1, y1, z1, l)
  for y = y0, y1 do for z = z0, z1 do for x = x0, x1 do self:set(x, y, z, l) end end end
  return self
end

-- Calls f(x, y, z, letter) for every cell; a letter it returns is put there.
function G:each(f)
  for y = 0, self.sy - 1 do for z = 0, self.sz - 1 do for x = 0, self.sx - 1 do
    local l = f(x, y, z, self:get(x, y, z))
    if l then self:set(x, y, z, l) end
  end end end
  return self
end

-- Turns `share` of the cells with letter `from` into `to`, in patches when `scale` is given.
function G:mix(from, to, share, scale)
  local k = string.byte(to)
  return self:each(function(x, y, z, l)
    if l == from and (scale and self:noise(x + y * 3, z - y * 2, scale, k) * 0.7 + self:chance(x, y, z, k) * 0.3 or self:chance(x, y, z, k)) < share then return to end
  end)
end

local function open(l) return l == "." end

-- Is (x, y, z) the free cell over a floor (not over a beam, a lamp or the like)?
function G:on_floor(x, y, z)
  return open(self:get(x, y, z)) and y > 0 and not open(self:get(x, y - 1, z)) and not ("HQIThBFCOuvVyYNZXKGsbDPxWMLrjJkn"):find(self:get(x, y - 1, z), 1, true)
end

function G:walls(x, y, z)
  local n = 0
  for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do if not open(self:get(x + d[1], y, z + d[2])) then n = n + 1 end end
  return n
end

-- Loose things on the floor: `share` of the free floor cells. where = "wall" only beside a wall, "low" things one may walk over anywhere.
-- The way in from every door stays clear of things one cannot walk over.
function G:scatter(l, share, where)
  local put, k = {}, string.byte(l) + 300
  for y = 1, self.sy - 1 do for z = 0, self.sz - 1 do for x = 0, self.sx - 1 do
    if self:on_floor(x, y, z) and self:chance(x, y, z, k) < share and not self:at_door(x, y, z, where == "wall" and 2 or 0) then
      local n = self:walls(x, y, z)
      if where ~= "wall" or n == 1 or n == 2 then put[#put + 1] = { x, y, z } end
    end
  end end end
  for _, p in ipairs(put) do self:set(p[1], p[2], p[3], l == "b" and (p[1] + p[2] + p[3]) % 2 == 0 and "D" or l) end -- bones lie both ways
  return self
end

function G:at_door(x, y, z, more)
  for _, m in ipairs(self.markers) do
    local a = m.at
    if math.abs(x - a[1]) <= 1 + more and math.abs(z - a[3]) <= 1 + more and y >= a[2] - 1 and y <= a[2] + 3 then return true end
  end
  return false
end

-- An opening in the outer wall on `side` (n e s w) with its floor under layer y. `o`: w and h (3 and 3), at (the middle along the wall),
-- entrance = true for the way in from the caves, name for a kind of door that only meets its own.
function G:door(side, y, o)
  o = o or {}
  local w, h = (o.w or 3) // 2, o.h or 3
  local along = side == "n" or side == "s"
  local m = o.at or (along and self.sx // 2 or self.sz // 2)
  local x, z = along and m or (side == "w" and 0 or self.sx - 1), along and (side == "n" and 0 or self.sz - 1) or m
  local dx, dz = side == "w" and 1 or side == "e" and -1 or 0, side == "n" and 1 or side == "s" and -1 or 0
  for k = -w, w do for j = 0, h - 1 do
    local px, pz = along and x + k or x, along and z or z + k
    self:set(px, y + j, pz, ".")
    for i = 1, 4 do -- through a thick wall in to the room
      if self:get(px + dx * i, y + j, pz + dz * i) ~= " " then break end
      self:set(px + dx * i, y + j, pz + dz * i, ".")
    end
  end end
  self.markers[#self.markers + 1] = { type = o.entrance and "entrance" or "door", at = { x, y, z }, dir = side, name = not o.entrance and o.name or nil }
  return self
end

function G:doors(sides, y, o) for s in sides:gmatch(".") do self:door(s, y, o) end return self end

function G:layers()
  local out = {}
  for y = 0, self.sy - 1 do
    out[y + 1] = {}
    for z = 0, self.sz - 1 do
      local i = 1 + self.sx * (z + self.sz * y)
      out[y + 1][z + 1] = table.concat(self.c, "", i, i + self.sx - 1)
    end
  end
  return out
end

-- The part as text for src/depths/drawn_*.lua: layers from below, rows from north to south.
function G:text()
  local layers, marks = {}, {}
  for i, l in ipairs(self:layers()) do layers[i] = table.concat(l, "/") end
  for i, m in ipairs(self.markers) do
    marks[i] = string.format("{%q,%d,%d,%d,%q%s}", m.type, m.at[1], m.at[2], m.at[3], m.dir, m.name and string.format(",%q", m.name) or "")
  end
  return "{{" .. table.concat(marks, ",") .. "},{\n\"" .. table.concat(layers, "\",\n\"") .. "\"}}"
end

G.hash = hash
return G
