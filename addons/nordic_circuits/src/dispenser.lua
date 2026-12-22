-- Dispenser: ved hvert nytt signal tar den én gjenstand fra kista bak seg. Står det en kiste foran, legges den der; ellers
-- kastes den ut foran. shortcut: addons kan ikke lage egne kisteblokker ennå (punkt 519), så lageret er kista bak.
local U = require("util")
local M = U.M
local DISPENSER = M .. "dispenser"

tnx.register_block({ id = DISPENSER, rotates = true, hardness = 1.5, sound = "stone", tool = "pickaxe", category = M .. "circuits",
  textures = { all = M .. "dispenser_side", front = M .. "dispenser_front" } })
tnx.register_signal_node({ block = DISPENSER, role = "receiver", channel = "*", max = 15, rotates = true })

local BASES = { [DISPENSER] = true }

local function fire(x, y, z, f)
  local d = f.d
  local bx, by, bz = x - d[1], y - d[2], z - d[3]
  local c = tnx.containers.list(bx, by, bz)
  if not (c and c.ok and c.kind == "chest" and c.slots[1]) then return end
  local s = c.slots[1]
  local fx, fy, fz = x + d[1], y + d[2], z + d[3]
  local front = tnx.containers.list(fx, fy, fz)
  if front and front.ok and front.kind == "chest" then
    tnx.containers.move({ x = bx, y = by, z = bz }, { x = fx, y = fy, z = fz }, s.item, 1)
    return
  end
  local r = tnx.containers.extract(bx, by, bz, s.item, 1, { slot = s.slot })
  if r and r.ok and r.moved > 0 then
    local st = r.stacks[1]
    tnx.drops.spawn(st.item, 1, fx + 0.5, fy + 0.3, fz + 0.5, { data = st.data, velocity = { x = d[1] * 3, y = 1, z = d[3] * 3 } })
  end
end

tnx.on("signal_changed", function(e)
  if e.from ~= 0 or e.to <= 0 then return end
  local f = U.facing(U.block(e.x, e.y, e.z), BASES)
  if f then fire(e.x, e.y, e.z, f) end
end)
