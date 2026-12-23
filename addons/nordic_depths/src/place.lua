-- From a drawn part (drawn_*.lua) and a look (looks.lua) to structures and places.
local M = {}

local function rows(text)
  local out = {}
  for r in text:gmatch("[^/]+") do out[#out + 1] = r end
  return out
end

-- What is the same whatever the part is made of: the layers, the doors, the letters, the chests.
local function read(part)
  if part.layers then return part end
  part.layers, part.markers, part.letters, part.chests = {}, {}, {}, {}
  for i, m in ipairs(part[1]) do part.markers[i] = { type = m[1], at = { m[2], m[3], m[4] }, dir = m[5], name = m[6] } end
  for y, text in ipairs(part[2]) do
    part.layers[y] = rows(text)
    for l in text:gmatch("[^ ./]") do part.letters[l] = true end
    if text:find("[CO]") then
      for z, row in ipairs(part.layers[y]) do
        for x, l in row:gmatch("()([CO])") do part.chests[#part.chests + 1] = { at = { x - 1, y - 1, z - 1 }, great = l == "C" } end
      end
    end
  end
  return part
end

function M.register(id, part, look, more)
  read(part)
  local palette, contents = {}, nil
  for l in pairs(part.letters) do palette[l] = look[l] or error("nordic_depths: no block for the letter " .. l .. " in " .. id) end
  for i, c in ipairs(part.chests) do
    contents = contents or {}
    contents[i] = { at = c.at, table = c.great and look.treasure or look.small }
  end
  tnx.register_structure({ id = "nordic_depths:" .. id, layers = part.layers, markers = part.markers, palette = palette, contents = contents, turn_blocks = true,
    anchor = more and more.anchor, placement = more and more.placement })
  return "nordic_depths:" .. id
end

-- One kind of place in all its looks. o: name, drawn, looks, parts { { name, weight, most } }, ends (names), anchor (of the ends),
-- greats (the rooms with the great chest, one per place), front(i, k) = the main piece of look i with great room k, size, y_min, y_max.
function M.kind(o)
  local D = o.drawn
  for i, look in ipairs(o.looks) do
    local name = function(part) return o.name .. "_" .. look.id .. "_" .. part end
    local parts, ends, greats = {}, {}, {}
    for _, p in ipairs(o.parts) do
      local n = D[p[1] .. "_b"] and 2 or 1
      for t = 1, n do
        local part = p[1] .. (t == 2 and "_b" or "")
        parts[#parts + 1] = { structure = M.register(name(part), D[part], look), weight = p[2], count = { 0, p[3] and math.ceil(p[3] / n) or 48 } }
      end
    end
    for k, e in ipairs(o.ends) do ends[k] = M.register(name(e), D[e], look, { anchor = o.anchor }) end
    for k, g in ipairs(o.greats) do greats[k] = M.register(name(g), D[g], look) end
    for k, front in ipairs(o.fronts) do
      local all = { { structure = greats[(i + k) % #greats + 1], count = 1 } }
      for _, p in ipairs(parts) do all[#all + 1] = p end
      M.register(name(front), D[front], look, { placement = { where = "place", y_min = look.y_min or o.y_min, y_max = look.y_max or o.y_max,
        place = { size = o.size, weight = look.weight, parts = all, ends = ends } } })
    end
  end
end

return M
