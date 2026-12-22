-- Testhjelper: legger en skinne (kurve med stigning), og melder resultatet som blokker (markører) langs x på toppen av testområdet.
local function mark(i, ok) tnx.world.set_block(40 + i, 120, 40, ok and "base:stone" or "base:dirt") end
tnx.on("command", function(e)
  if e.name == "nm_rail" then
    local y = e.args and tonumber(e.args[1]) or 70
    local r = tnx.curves.create("nordic_minecarts:t1", { profile = "nordic_minecarts:rail", path = true,
      points = { { x = 40.5, y = y + .1, z = 40.5 }, { x = 52.5, y = y + .1, z = 40.5 }, { x = 60.5, y = y + .1, z = 46.5 }, { x = 60.5, y = y + .1, z = 60.5 } } })
    mark(0, r.ok)
  elseif e.name == "nm_rail2" then
    local y = e.args and tonumber(e.args[1]) or 70
    local r = tnx.curves.create("nordic_minecarts:t2", { profile = "nordic_minecarts:rail", path = true,
      points = { { x = 60.5, y = y + .1, z = 60.5 }, { x = 60.5, y = y + .1, z = 76.5 } } })
    mark(4, r.ok)
  elseif e.name == "nm_rail3" then
    local y = e.args and tonumber(e.args[1]) or 70
    local r = tnx.curves.create("nordic_minecarts:t3", { profile = "nordic_minecarts:rail", path = true,
      points = { { x = 60.5, y = y + .1, z = 60.5 }, { x = 64.5, y = y + .1, z = 68.5 }, { x = 70.5, y = y + .1, z = 76.5 } } })
    mark(6, r.ok)
  elseif e.name == "nm_check2" then
    local g
    for _, s in ipairs(tnx.subgrids.list()) do g = tnx.subgrids.get(type(s) == "table" and s.id or s) end
    tnx.log("info", "NM cart z=" .. tostring(g and g.z))
    mark(5, g and g.z > 67)
    mark(7, g and g.x > 63)
  elseif e.name == "nm_check" then
    local n = tnx.curves.nearest("nordic_minecarts:t1", 42.5, 70, 40.5)
    tnx.log("info", "NM nearest " .. tostring(n and n.distance) .. " x=" .. tostring(n and n.x) .. " y=" .. tostring(n and n.y) .. " z=" .. tostring(n and n.z))
    local ids = {}
    for _, s in ipairs(tnx.subgrids.list()) do ids[#ids + 1] = type(s) == "table" and s.id or s end
    mark(1, #ids == 1)
    tnx.log("info", "NM subgrids " .. #ids .. " " .. tostring(ids[1]))
    local g = ids[1] and tnx.subgrids.get(ids[1])
    mark(2, g and g.follow ~= nil)
    mark(3, g and (g.x > 41.5 or g.z > 41.5))
  end
end)
