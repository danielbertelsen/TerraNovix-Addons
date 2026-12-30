-- Test hook: moves the player 40 blocks from the nearest ruin that robbers live in (the same rule as director.lua).
local KINDS = { camp = 1, fort = 1, tower = 1, burned = 1, farm = 1, inn = 1, kiln = 1, stand = 1, smithy = 1, castle = 1, mansion = 1 }
local done = false
tnx.on("tick", function()
  if done then return end
  local p = tnx.players.list()[1]
  if not p then return end
  for _, s in ipairs(tnx.structures.find(p.x, p.z, 3000, { mod = "nordic_ruins", limit = 256 })) do
    if KINDS[s.id:match(":(%a+)_") or ""] then
      for _, m in ipairs(s.markers or {}) do
        if m.type == "lair" and (math.floor(m.x) * 31 + math.floor(m.z) * 17) % 5 < 2 then
          done = true
          tnx.log("info", "ne_hook: " .. s.id .. " at " .. m.x .. " " .. m.y .. " " .. m.z)
          tnx.players.teleport(p.id, m.x + 40, m.y + 30, m.z)
          return
        end
      end
    end
  end
end)
