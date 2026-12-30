-- Test hook: moves the player above the nearest grave that a haugbonde lives in (the same rule as camps.lua).
local STEP = { n = { 0, 3 }, s = { 0, -3 }, e = { -3, 0 }, w = { 3, 0 } }
local done = false
tnx.on("tick", function()
  if done then return end
  local p = tnx.players.list()[1]
  if not p then return end
  for _, s in ipairs(tnx.structures.find(p.x, p.z, 1000, { mod = "nordic_depths", limit = 256 })) do
    if s.id:find(":grave_") then
      for _, m in ipairs(s.markers or {}) do
        local great = ({ king = 1, ship = 1, throne = 1 })[(m.piece or ""):match("_(%a+)$") or ""]
        local d = great and m.type == "door" and not m.name and STEP[m.dir]
        if d and (math.floor(m.x + d[1]) * 31 + math.floor(m.z + d[2]) * 17) % 5 < 4 then
          done = true
          tnx.log("info", "ne_grave_hook: " .. m.piece .. " at " .. m.x .. " " .. m.y .. " " .. m.z)
          tnx.players.teleport(p.id, m.x, m.y + 36, m.z)
          return
        end
      end
    end
  end
end)
