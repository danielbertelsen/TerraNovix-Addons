-- Stempel: mottaker som skyver opptil 12 blokker én rute fram når signalet kommer, og trekker hodet inn når det går.
-- Skyvet er world.move_region (glir pent på klienten); hodet settes først når serveren melder at flyttingen gikk (region_moved),
-- så det aldri skriver over en blokk. Blokker som ikke kan graves (berggrunn, beskyttet) stopper stempelet.
local U = require("util")
local M = U.M
local PISTON, HEAD = M .. "piston", M .. "piston_head"
local MAX_PUSH = 12

tnx.register_block({ id = PISTON, rotates = true, up_down = true, hardness = 1.5, sound = "stone", tool = "pickaxe", category = M .. "circuits",
  textures = { all = M .. "piston_side", front = M .. "piston_front", back = M .. "piston_back" } })
tnx.register_signal_node({ block = PISTON, role = "receiver", channel = "*", max = 15, rotates = true })
-- hodet: plate ytterst og stang tilbake til stempelet (forsiden mot sør i grunnstillingen)
tnx.register_block({ id = HEAD, shape = "boxes", rotates = true, up_down = true, hardness = 1.5, sound = "stone", placeable = false, drops = {},
  boxes = { { 0, 0, 0.75, 1, 1, 1 }, { 0.375, 0.375, 0, 0.625, 0.625, 0.75 } }, textures = { all = M .. "piston_front" } })

local BASES = { [PISTON] = true }

local function hiss(x, y, z) tnx.play_sound(M .. "piston", x + 0.5, y + 0.5, z + 0.5) end

local function push(x, y, z, f, suf)
  local d = f.d
  local n = 0 -- blokker foran som skal skyves
  while true do
    local cx, cy, cz = x + d[1] * (n + 1), y + d[2] * (n + 1), z + d[3] * (n + 1)
    local id = U.block(cx, cy, cz)
    if U.empty(id) or id:match("^base:water") then break end
    if n == MAX_PUSH then return end
    local c = tnx.world.can_dig(cx, cy, cz, { into = "drop" })
    if c and (c.reason == "unbreakable" or c.reason == "protected") then return end
    n = n + 1
  end
  hiss(x, y, z)
  if n == 0 then
    tnx.world.set_block(x + d[1], y + d[2], z + d[3], HEAD .. suf)
    return
  end
  local tag = string.format("nc_piston %d %d %d %s", x, y, z, suf)
  tnx.world.move_region(x + d[1], y + d[2], z + d[3], x + d[1] * n, y + d[2] * n, z + d[3] * n, d[1], d[2], d[3], tag)
end

tnx.on("region_moved", function(e)
  if e.mod ~= "nordic_circuits" or not e.ok then return end
  local x, y, z, suf = (e.tag or ""):match("^nc_piston (%-?%d+) (%-?%d+) (%-?%d+) ?(%S*)$")
  if not x then return end
  x, y, z = tonumber(x), tonumber(y), tonumber(z)
  local f = U.FACES[suf]
  if U.block(x, y, z) ~= PISTON .. suf then return end
  local hx, hy, hz = x + f.d[1], y + f.d[2], z + f.d[3]
  if U.empty(U.block(hx, hy, hz)) then tnx.world.set_block(hx, hy, hz, HEAD .. suf) end
end)

local function retract(x, y, z, f, suf)
  local hx, hy, hz = x + f.d[1], y + f.d[2], z + f.d[3]
  if U.block(hx, hy, hz) == HEAD .. suf then
    hiss(x, y, z)
    tnx.world.set_block(hx, hy, hz, "base:air")
  end
end

tnx.on("signal_changed", function(e)
  local id = U.block(e.x, e.y, e.z)
  local f, _, suf = U.facing(id, BASES)
  if not f then return end
  if e.from == 0 and e.to > 0 then push(e.x, e.y, e.z, f, suf)
  elseif e.to == 0 then retract(e.x, e.y, e.z, f, suf) end
end)

-- stempelet brytes: hodet går med
tnx.on("block_changed", function(e)
  local f, _, suf = U.facing(e.old or "", BASES)
  if f and not BASES[U.split(e.new or "")] then retract(e.x, e.y, e.z, f, suf) end
end, { blocks = { "nordic_circuits:*" } })
