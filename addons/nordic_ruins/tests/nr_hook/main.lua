-- Test hook: puts the player inside the great room of the nearest grave.
local STEP = { n = { 0, 3 }, s = { 0, -3 }, e = { -3, 0 }, w = { 3, 0 } }
local done = false
tnx.on("tick", function()
  if done then return end
  local p = tnx.players.list()[1]
  if not p then return end
  for _, s in ipairs(tnx.structures.find(p.x, p.z, 1000, { mod = "nordic_ruins", limit = 256 })) do
    for _, piece in ipairs(s.id:find(":grave_") and s.pieces or {}) do
      local m = ({ king = 1, ship = 1, throne = 1 })[piece.id:match("_(%a+)$") or ""] and piece.markers and piece.markers[1]
      if m then
        local d = STEP[m.dir] or { 0, 0 }
        done = true
        tnx.players.teleport(p.id, m.x + d[1], m.y, m.z + d[2])
        return
      end
    end
  end
end)
