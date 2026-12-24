-- Nordic Villages: the plan of a village in base:regions worlds (site hook, API 1.190, docs/Landsbyflater.md in the game repo).
-- The well square in the middle, one street through it along the hill, the houses on both sides of the street at its level with
-- their front to it, and a knot at each end where the main roads meet the village. Only what is used is levelled; the rest stays
-- land. Other world types use the `children` of the square in worldgen.json.
local P = "nordic_villages:"

local loaded = require("loaded")
require("loot")

-- The houses (houses.lua is written by tools/houses.py). A palette entry names a block of another addon first when it is loaded.
local HOUSES = {}
local function first_loaded(blocks)
  for id in blocks:gmatch("[^|]+") do
    if id == "." then return "air" end
    if loaded(id) then return loaded(id) end
  end
end
for _, h in ipairs(require("houses")) do
  if h.needs and not tnx.mods.is_loaded(h.needs) then goto next end
  local palette = {}
  for k, blocks in pairs(h.palette) do palette[k] = first_loaded(blocks) end
  tnx.register_structure({ id = P .. h.id, anchor = h.anchor, layers = h.layers, palette = palette, contents = h.contents, markers = h.markers, turn_blocks = true,
    foundation = { block = "base:stone", depth = 6 } })
  HOUSES[h.id] = h
  ::next::
end

-- What a village has, the most important first: { house, at least, at most }. The first `FIXED` keep their place, the rest is shuffled.
local PLAN = {
  { "chieftain_hall", 1, 1 }, { "general_store", 1, 1 }, { "inn", 1, 1 }, { "farmhouse", 1, 1 }, { "smithy", 1, 1 }, { "red_cottage", 1, 1 },
  { "stave_church", 0, 1 }, { "bakery", 0, 1 }, { "windmill", 0, 1 }, { "longhouse", 0, 1 }, { "weaver_house", 0, 1 }, { "turf_cabin", 0, 1 },
  { "storehouse", 0, 1 }, { "bathhouse", 0, 1 }, { "old_cabin", 0, 1 }, { "barn", 0, 1 }, { "carpentry_workshop", 0, 1 }, { "watchtower", 0, 1 },
  { "farmhouse", 0, 1 }, { "red_cottage", 0, 1 }, { "oak_cottage", 0, 1 }, { "stone_cottage", 0, 1 }, { "timber_house", 0, 1 }, -- only with Nordic Building Blocks
}
local FIXED = 6
local SQUARE = 8            -- half the well square
local CUT, FILL = 7, 5      -- most land taken away and filled up under a house
local STEP, CLIMB = 6, 3    -- the street: blocks between its points, most rise between two

-- The turn that points a front (the last row of a template) towards (dx, dz).
local function facing(dx, dz)
  if dz ~= 0 then return dz > 0 and 0 or 2 end
  return dx > 0 and 3 or 1
end

tnx.on_generate({ stage = "site", structure = P .. "well_square" }, function(s)
  local reach = s.radius + 6
  -- How far a street from (x, z) goes in direction (dx, dz): the level at each point, STEP blocks apart from the edge of the square.
  local function walk(x, z, y, dx, dz)
    local levels = { [0] = y }
    local k = 0
    while true do
      local u = SQUARE + 1 + (k + 1) * STEP
      local px, pz = x + dx * u, z + dz * u
      if (px - s.x) ^ 2 + (pz - s.z) ^ 2 > reach ^ 2 or math.abs(s.land(px, pz) - y) > CLIMB then return levels, k end
      y, k = s.land(px, pz), k + 1
      levels[k] = y
    end
  end

  -- The square: of the even plots, the one with the longest street near the middle. Across the slope before up it.
  local across_x = math.abs(s.uphill_x) <= math.abs(s.uphill_z)
  local c, ux, uz, best
  for _, p in ipairs(s.plots) do
    for _, along_x in ipairs({ true, false }) do
      local dx, dz = along_x and 1 or 0, along_x and 0 or 1
      local _, k1 = walk(p.x, p.z, p.y, dx, dz)
      local _, k2 = walk(p.x, p.z, p.y, -dx, -dz)
      local score = math.min(k1 + k2, 10) + math.min(k1, k2) - ((p.x - s.x) ^ 2 + (p.z - s.z) ^ 2) ^ 0.5 / 8
      if along_x == across_x then score = score + 1 end
      if not best or score > best then best, c, ux, uz = score, p, dx, dz end
    end
  end
  if not c or not s.house(P .. "well_square", c.x, c.z, 0) then return end
  -- u: along the street. v: from the street towards a side.
  local function at(u, v) return c.x + ux * u - uz * v, c.z + uz * u + ux * v end

  -- One house with its front `dist` blocks from the line at u, on side v (1 or -1), at height y. False if the land is too uneven.
  local function build(h, u, side, dist, y)
    local v = side * (dist + h.front)
    for _, du in ipairs({ -h.side, 0, h.side }) do
      for _, dv in ipairs({ -h.front, 0, h.back }) do
        local x, z = at(u + du, v + side * dv)
        local land = s.land(x, z)
        if land - y > CUT or y - land > FILL then return false end
      end
    end
    local x, z = at(u, v)
    local rot = facing(uz * side, -ux * side)
    if h.north then rot = (rot + 2) % 4 end
    return (s.house(P .. h.id, x, z, rot, y))
  end

  -- The two halves of the street, as far as the land allows.
  local ways = {}
  for _, dir in ipairs({ 1, -1 }) do
    local levels, last = walk(c.x, c.z, c.y, ux * dir, uz * dir)
    ways[#ways + 1] = { dir = dir, y = levels, last = last, stop = SQUARE + 1, next = { [1] = SQUARE + 3, [-1] = SQUARE + 3 } }
  end
  local function level(way, u) -- of the street u blocks from the middle
    local k = math.max(0, math.min(way.last, math.floor((u - SQUARE - 1) / STEP + 0.5)))
    return way.y[k]
  end

  -- What is built, in turn: beside the square first, then outwards on the side that has come the shortest way.
  local list = {}
  for _, h in ipairs(PLAN) do
    for _ = 1, HOUSES[h[1]] and s.random(h[2], h[3]) or 0 do list[#list + 1] = HOUSES[h[1]] end
  end
  for i = #list, FIXED + 2, -1 do
    local k = s.random(FIXED + 1, i)
    list[i], list[k] = list[k], list[i]
  end
  local across = { 1, -1 }
  for _, h in ipairs(list) do
    local done = false
    while not done and #across > 0 do
      local side = across[1]
      done = build(h, 0, side, SQUARE + 4, c.y)
      table.remove(across, 1)
      if done then s.road({ { at(0, side * (SQUARE + 1)) }, { at(0, side * (SQUARE + 3)) } }) end
    end
    while not done do
      local way, side
      for _, w in ipairs(ways) do
        for _, sd in ipairs({ 1, -1 }) do
          if w.next[sd] and (not way or w.next[sd] < way.next[side]) then way, side = w, sd end
        end
      end
      if not way then break end
      local u, gap = way.next[side] + h.side, s.random(3, 5)
      if u > SQUARE + 1 + way.last * STEP then
        way.next[side] = nil -- this side is full
      elseif build(h, way.dir * u, side, gap, level(way, u)) then
        done = true
        way.next[side] = u + h.side + s.random(3, 6)
        way.stop = math.max(way.stop, u)
        s.road({ { at(way.dir * u, side) }, { at(way.dir * u, side * (gap - 1)) } })
      else
        way.next[side] = way.next[side] + 4
      end
    end
  end

  -- The street, three blocks wide, to the last house and a little on; the main roads meet it there.
  for _, way in ipairs(ways) do
    local last = math.min(way.last, math.max(1, math.ceil((way.stop - SQUARE - 1) / STEP) + 1))
    if last > 0 then
      for v = -1, 1 do
        local line = {}
        for k = 0, last do line[#line + 1] = { at(way.dir * (SQUARE + 1 + k * STEP), v) } end
        s.road(line)
      end
    end
    s.knot(at(way.dir * (SQUARE + 1 + last * STEP), 0))
  end
end)

require("villagers")
