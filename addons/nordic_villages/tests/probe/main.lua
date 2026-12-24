-- Only for nv_spill_test.gd: puts the player at the nearest village, and logs its houses.
tnx.on("world_started", function() tnx.timers.every(1, "nv_probe") end)
tnx.on("timer", function(e)
  if e.name ~= "nv_probe" then return end
  local p = tnx.players.list()[1]
  local v = p and tnx.structures.nearest(p.x, p.z, { id = "nordic_villages:well_square", radius = 4096 })
  if not v then return end
  tnx.timers.cancel("nv_probe")
  for _, h in ipairs(v.pieces) do
    local l = {}
    for _, m in ipairs(h.markers or {}) do l[#l + 1] = m.type .. ":" .. m.name .. ":" .. m.x .. "," .. m.y .. "," .. m.z .. ":" .. tostring(m.dir) end
    tnx.log("info", string.format("NV_HOUSE %s %d %d %d rot %d %s", h.id, h.x, h.y, h.z, h.rotation, table.concat(l, " ")))
  end
  tnx.players.teleport(p.id, v.x + 0.5, v.y + 30, v.z + 0.5)
end)
