-- On the sea floor: wrecks of wooden boats in deep water and old nets nearer land, with a chest in each. They are drawn here, a
-- block at a time; a space in a layer leaves the water (never air: that would be a hole in the sea).
local P = "nordic_ruins:"

local PALETTE = { K = "base:spruce_log", H = "base:spruce_planks", D = "base:oak_planks", M = "base:oak_log", C = "base:chest", B = "base:stone", N = P .. "old_net" }

-- The same "chance" for a cell every time: the sea floor must be made alike everywhere.
local function broken(x, y, z, seed, share) return (x * 73 + y * 151 + z * 37 + seed * 59) % 100 < share end

local function grid(w, h, l)
  local g = { w = w, h = h, l = l, cells = {} }
  function g.put(x, y, z, c)
    if x >= 0 and x < w and y >= 0 and y < h and z >= 0 and z < l then g.cells[y * 10000 + z * 100 + x] = c end
  end
  function g.get(x, y, z) return g.cells[y * 10000 + z * 100 + x] end
  function g.layers()
    local out = {}
    for y = 0, h - 1 do
      local rows = {}
      for z = 0, l - 1 do
        local row = {}
        for x = 0, w - 1 do row[#row + 1] = g.get(x, y, z) or " " end
        rows[#rows + 1] = table.concat(row)
      end
      out[#out + 1] = rows
    end
    return out
  end
  return g
end

-- A boat along z, `len` long and 2 * half + 1 wide: a keel sunk into the floor, ribs and planks with holes in them, what is left
-- of the deck in the ends, a broken mast, ballast and the chests. `gap`: rows that are gone, where the boat broke in two.
local function wreck(len, half, mast, seed, gap)
  local w, mid = half * 2 + 1, half
  local g = grid(w, mast + 2, len)
  for z = 0, len - 1 do
    local from_end = math.min(z, len - 1 - z)
    local wide = math.min(half, 1 + from_end // 2)
    if not (gap and z >= gap and z < gap + 2) then
      g.put(mid, 0, z, "K")
      for x = mid - wide + 1, mid + wide - 1 do g.put(x, 0, z, "K") end
      for y = 1, 3 do
        for _, x in ipairs({ mid - wide, mid + wide }) do
          -- the higher the plank, the more of them are gone; ribs (every third row) hold longer
          local share = (z % 3 == 0) and y * 8 or y * 22
          if not broken(x, y, z, seed, share) then g.put(x, y, z, z % 3 == 0 and "K" or "H") end
        end
      end
      if from_end == 0 then g.put(mid, 1, z, "K"); g.put(mid, 2, z, "K"); g.put(mid, 3, z, "K"); g.put(mid, 4, z, "K") end
      if from_end >= 1 and from_end <= 3 then -- the deck in bow and stern
        for x = mid - wide + 1, mid + wide - 1 do
          if not broken(x, 3, z, seed, 30) then g.put(x, 3, z, "D") end
        end
      elseif broken(mid, 1, z, seed, 30) then
        g.put(mid + (z % 2 == 0 and 1 or -1), 1, z, "B") -- ballast
      end
    end
  end
  local m = len // 2 - 2
  for y = 1, mast do g.put(mid, y, m, "M") end
  for z = m + 1, math.min(len - 2, m + 5) do g.put(mid - 1, 1, z, "M") end -- the top of the mast, fallen
  local chests = { { mid, 1, 2 } }
  if len > 14 then chests[2] = { mid, 1, len - 3 } end
  local contents = {}
  for _, at in ipairs(chests) do
    g.put(at[1], at[2], at[3], "C")
    contents[#contents + 1] = { at = at, table = P .. "wreck" }
  end
  return g, contents
end

-- A net hung on two posts and sunk: torn, with a crate that came down with it.
local function net(len, seed)
  local g = grid(5, 4, len)
  for _, z in ipairs({ 0, len - 1 }) do
    g.put(2, 0, z, "K"); g.put(2, 1, z, "K"); g.put(2, 2, z, "K")
  end
  for z = 1, len - 2 do
    local x = 2 + ((z > len // 3 and z < 2 * len // 3) and 1 or 0) -- it bellies out in the middle
    for y = 1, 2 do
      if not broken(x, y, z, seed, y == 2 and 25 or 10) then g.put(x, y, z, "N") end
    end
  end
  g.put(0, 1, len // 2, "C")
  return g, { { at = { 0, 1, len // 2 }, table = P .. "net" } }
end

local function add(id, g, contents, placement)
  local layers = g.layers()
  local palette, used = {}, {}
  for _, rows in ipairs(layers) do
    for _, row in ipairs(rows) do
      for c in row:gmatch("%S") do used[c] = true end
    end
  end
  for c in pairs(used) do palette[c] = PALETTE[c] end
  tnx.register_structure({ id = P .. id, anchor = { g.w // 2, 1, g.l // 2 }, layers = layers, palette = palette, contents = contents,
    turn_blocks = true, placement = placement })
end

-- One square of `spacing` blocks in the sea gets it with `chance` percent.
local function floor_of(water, spacing, chance)
  return { water = water, spacing = spacing, chance = chance, max_slope = 3, check_footprint = true }
end

for i, s in ipairs({ { 11, 2, 5, 1 }, { 17, 3, 7, 2 }, { 17, 3, 5, 3, 7 } }) do
  local g, contents = wreck(s[1], s[2], s[3], s[4], s[5])
  add("wreck_" .. (i - 1), g, contents, floor_of({ 10, 120 }, 256, 40))
end
for i, len in ipairs({ 7, 11 }) do
  local g, contents = net(len, i)
  add("net_" .. (i - 1), g, contents, floor_of({ 4, 30 }, 256, 25))
end
