-- The building as the player sees it before it is ordered: see-through blocks in the world (the preview of the game that machines
-- of many blocks use), which can be moved and turned. The builder clears what stands in the way, so that shows red.
local P = "nordic_colonies:"
local buildings = require("buildings")
local V = {}
local ID = "building"
local SECONDS = 600 -- a preview somebody walked away from goes away by itself

local shapes = {}
for _, s in ipairs(require("structures")) do shapes[s.id] = s end

local CW = { n = "e", e = "s", s = "w", w = "n" }
local whirls = {} -- block -> whether it has turned variants (id_rw, id_rn, id_re)

-- The block turned a quarter clockwise, by the names the game gives its variants (block_variants.gd, block_turns.gd).
local function turn(id)
  local base, d = id:match("^(.*)_r([nesw])$") -- models: the front to the south is the block as written
  if base then return d == "e" and base or base .. "_r" .. CW[d] end
  local stair, side, rest = id:match("^(.*_stair)_([nesw])(.*)$")
  if stair then return side == "w" and rest == "" and stair or stair .. "_" .. CW[side] .. rest end
  if id:find("_stair$") then return id .. "_e" end
  local door, row, way, more = id:match("^(.*)_([labu])([nesw])([lr][oc])$")
  if not door and (id:find(":door_") or id:find(":gate_")) then door, row, way, more = id, "l", "n", "lc" end
  if door then return row .. CW[way] .. more == "lnlc" and door or door .. "_" .. row .. CW[way] .. more end
  local bed, part, to = id:match("^(.*bed)_([fh])([nesw])$")
  if not bed and id:find(":bed$") then bed, part, to = id, "f", "n" end
  if bed then return part .. CW[to] == "fn" and bed or bed .. "_" .. part .. CW[to] end
  local ladder, on = id:match("^(.*:ladder)_?([esw]?)$")
  if ladder then return on == "w" and ladder or ladder .. "_" .. CW[on == "" and "n" or on] end
  if whirls[id] == nil then
    whirls[id] = false
    for _, b in ipairs(tnx.blocks.list({ search = id .. "_rw" }) or {}) do whirls[id] = whirls[id] or b.id == id .. "_rw" end
  end
  return whirls[id] and id .. "_rw" or id
end

-- The blocks of building `b` ({ kind, x, y, z, rot }) at `level`, as they will stand. Empty for a building of another addon: only
-- the game knows its blocks. The cell of the building site is left out: it goes when the door comes.
-- shortcut: no preview of those, until a structure can be read from Lua
function V.cells(b, level, site)
  local s = shapes[(buildings.kind(b.kind).levels[level]:gsub("^" .. P, ""))]
  local out, turned = {}, {}
  for y, layer in ipairs(s and s.layers or {}) do
    local dy = y - 1 - s.anchor[2]
    for z, row in ipairs(layer) do
      for x = 1, dy >= -1 and #row or 0 do -- the shaft of a mine is not shown
        local id = s.palette[row:sub(x, x)]
        if id and id ~= "base:air" then
          if not turned[id] then
            local t = id
            for _ = 1, b.rot do t = turn(t) end
            turned[id] = t
          end
          local wx, wy, wz = buildings.world(b, x - 1 - s.anchor[1], dy, z - 1 - s.anchor[3])
          -- the floor takes the place of the ground: only what will hang over a slope is shown of it
          local there = dy < 0 and tnx.world.get_block(wx, wy, wz) or "base:air"
          if there == "base:air" and not (wx == site.x and wy == site.y and wz == site.z) then out[#out + 1] = { x = wx, y = wy, z = wz, block = turned[id] } end
        end
      end
    end
  end
  return out
end

function V.show(player, b, level, site)
  local cells = V.cells(b, level, site)
  if #cells == 0 then return V.clear(player) end
  tnx.build.preview(player, ID, cells, { seconds = SECONDS })
end

function V.clear(player) tnx.build.clear_preview(player, ID) end

return V
