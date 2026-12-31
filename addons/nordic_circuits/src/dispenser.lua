-- Dispenser: eget lager med 9 plasser (høyreklikk, eller trakt/bånd). Ved hvert nytt signal tar den én gjenstand derfra.
-- Står det en kiste foran, legges den der; ellers kastes den ut foran.
local U = require("util")
local M = U.M
local DISPENSER = M .. "dispenser"

tnx.register_block({ id = DISPENSER, rotates = true, up_down = true, storage = { slots = 9 }, hardness = 1.5, sound = "stone", tool = "pickaxe", category = M .. "circuits",
  textures = { all = M .. "dispenser_side", front = M .. "dispenser_front" } })
tnx.register_signal_node({ block = DISPENSER, role = "receiver", channel = "*", max = 15, rotates = true })

local BASES = { [DISPENSER] = true }

local function fire(x, y, z, f)
  local d = f.d
  local c = tnx.containers.list(x, y, z)
  if not (c and c.ok and c.slots[1]) then return end
  local s = c.slots[1]
  tnx.play_sound(M .. "click", x + 0.5, y + 0.5, z + 0.5)
  local fx, fy, fz = x + d[1], y + d[2], z + d[3]
  local front = tnx.containers.list(fx, fy, fz)
  if front and front.ok and front.kind == "chest" then
    tnx.containers.move({ x = x, y = y, z = z }, { x = fx, y = fy, z = fz }, s.item, 1)
    return
  end
  local r = tnx.containers.extract(x, y, z, s.item, 1, { slot = s.slot })
  if r and r.ok and r.moved > 0 then
    local st = r.stacks[1]
    tnx.drops.spawn(st.item, 1, fx + 0.5, fy + 0.3, fz + 0.5, { data = st.data, velocity = { x = d[1] * 3, y = d[2] * 3 + 1, z = d[3] * 3 } })
  end
end

tnx.on("signal_changed", function(e)
  if e.from ~= 0 or e.to <= 0 then return end
  local f = U.facing(U.block(e.x, e.y, e.z), BASES)
  if f then fire(e.x, e.y, e.z, f) end
end)
