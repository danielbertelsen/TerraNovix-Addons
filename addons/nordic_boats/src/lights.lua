-- Lanternene: et klikk på én tenner eller slukker alle om bord. Blokka lyser opp dekket; `fx.set` lyser på vannet og kaia rundt.
local B = require("blocks")
local S = require("boats")
local MAX = 12 -- båter med lys rundt seg samtidig, se effects.lua
local lit, count = {}, 0
local ALL = {}
for _, id in ipairs(B.LAMPS) do ALL[#ALL + 1] = id ALL[#ALL + 1] = id .. "_off" end

local function dark(id)
  if lit[id] then
    lit[id], count = nil, count - 1
    tnx.fx.remove("l" .. id)
  end
end

function S.weighed(id, g)
  local at
  local _, kind = S.get(id)
  for _, p in ipairs(S.scan(g, { blocks = { B.LAMPS[1] } }).positions) do
    if p.y >= kind.rim - 1 and (not at or p.y > at.y) then at = p end -- den øverste, og ikke en nede i skroget
  end
  if not at then return dark(id) end
  if not lit[id] then
    if count >= MAX then return end
    lit[id], count = true, count + 1
  end
  tnx.fx.set("l" .. id, { x = at.x, y = at.y, z = at.z, frame = id }, { range = 96, light = { color = "#ffdca0", energy = 2.5, range = 12, flicker = 0 } })
end

function S.lamp(e, g)
  local base = B.plain(e.block)
  if base ~= B.LAMPS[1] and base ~= B.LAMPS[2] and base ~= B.LAMPS[3] then return false end
  local on = base ~= e.block
  local cells = g and S.scan(g, { blocks = ALL }).positions or { { x = e.x, y = e.y, z = e.z, block = e.block } }
  for _, at in ipairs(cells) do
    tnx.world.set_block({ x = at.x, y = at.y, z = at.z, frame = e.frame }, B.plain(at.block) .. (on and "" or "_off"))
  end
  return true
end

tnx.on("subgrid_disassembled", function(e) dark(e.id) end)
