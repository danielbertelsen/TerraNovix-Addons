-- Conveyor belts. A belt is a directed conductor (role = "conveyor", API 1.169): items go from what stands behind it to what
-- stands in front. Belts in a row are one line without delay; a belt pointing into the side of another joins it, which makes
-- turns and merges. `conveyor` in blocks.json also moves players, animals and dropped items standing on top (API 1.170).
local R = "tnx:items"

tnx.register_grid_node({ block = "nordic_logistics:belt", resource = R, role = "conveyor", rate = 8, rotates = true, sound = "nordic_logistics:conveyor",
                         belt_view = { color = "#3c3c3c", height = 0.46, speed = 1.5, cargo = "item" } })
tnx.register_grid_node({ block = "nordic_logistics:belt_fast", resource = R, role = "conveyor", rate = 16, rotates = true, sound = "nordic_logistics:conveyor",
                         belt_view = { color = "#5a3a2c", height = 0.46, speed = 3.0, cargo = "item" } })

-- Rising belt (API 1.179): in at the back, out UP. The game draws it as a 45 degree slope that rises one block; put a belt junction on top
-- of it (it takes from below and gives to a belt leading away) and continue with ordinary belts from there.
tnx.register_grid_node({ block = "nordic_logistics:belt_rise", resource = R, role = "conveyor", rate = 8, rotates = true, sound = "nordic_logistics:conveyor",
                         ports = { south = "in", up = "out" },
                         belt_view = { color = "#3c3c3c", height = 0.05, speed = 1.5, cargo = "item" } })

-- Junction: an undirected piece with all six ports. Belts pointing into it give, belts leading away take, so it splits one
-- belt into several or merges several into one; it also lets belts meet pipes, chests and machines.
tnx.register_grid_node({ block = "nordic_logistics:belt_junction", resource = R, role = "conductor", rate = 16 })
