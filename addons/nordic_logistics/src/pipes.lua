-- Vacuum pipes for items. A pipe is a conductor in tnx:items; the net hands things from sources to receivers at once
-- (a vacuum pipe is instant, nothing is "on its way"). `connects` in blocks.json makes the pipe look joined on six sides.
local R = "tnx:items"

-- 32 items/s through a pipe (the weakest block of a net sets how much the whole net moves).
-- `pipe_view` (API 1.179): the glass shows the real items moving along the pipe, the way they go.
tnx.register_grid_node({ block = "nordic_logistics:vacuum_pipe", resource = R, role = "conductor", rate = 32,
                         pipe_view = { speed = 3.0, cargo_size = 0.2, cargo_count = 2 } })

-- Extractor: pulls from a chest or furnace next to it into the net (container = "in"). The net never fills it (core 850), so finished
-- parts from a machine cannot run back into it, and it holds only a few of each thing: ingots nobody takes leave room for the coal.
tnx.register_grid_node({ block = "nordic_logistics:extractor", resource = R, role = "storage", rate = 8, capacity = 32, slots = 8,
                         slot_capacity = 4, container = "in", network_fill = false })

-- Inserter: puts net items into a chest or furnace next to it (container = "out"). High priority, so it fills first.
tnx.register_grid_node({ block = "nordic_logistics:inserter", resource = R, role = "storage", rate = 8, capacity = 16, slots = 2,
                         container = "out" })

-- Sorter: a one-way valve (in at the back, out at the front, turns with the block) that lets through what its filter allows.
tnx.register_grid_node({ block = "nordic_logistics:sorter", resource = R, role = "valve", rate = 16,
                         ports = { south = "in", north = "out" }, rotates = true })

-- Crate: stores up to 512 things in 8 kinds; a high-priority crate with a filter pulls its items out of the others.
tnx.register_grid_node({ block = "nordic_logistics:crate", resource = R, role = "storage", rate = 16, capacity = 512, slots = 8, gather = true })
