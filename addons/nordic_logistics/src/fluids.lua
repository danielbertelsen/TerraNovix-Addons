-- Liquids and gases (steps 3 and 4). Everything runs on the shared standard resources tnx:fluid and tnx:gas (core API 1.169),
-- so these pipes also fill other addons' tanks and machine tanks (Smithing's liquid fuel hatch, Ores' machines).
-- Amounts are m3: one source block in the world is 1 m3, a bucket 1 m3.
local F, G = "tnx:fluid", "tnx:gas"
local TEXT = "nordic_logistics."

-- With Nordic Power on, pumps and the compressor run on electricity (a cable touching any side). Without it they run by themselves.
local PUMP, COMPRESSOR = "nordic_logistics:pump", "nordic_logistics:compressor"
local WATTS = tnx.mods.is_loaded("nordic_power") and { [PUMP] = 500, [COMPRESSOR] = 1500 } or {}
local function draws(block) return WATTS[block] and { resource = "tnx:power", rate = WATTS[block] } end

-- Glass pipe for liquids: 2 m3/s. Thick liquids go slower by themselves (viscosity on the fluid type).
-- `pipe_view` (API 1.179): the glass shows the liquid (its own texture and colour) running the way it goes.
tnx.register_grid_node({ block = "nordic_logistics:fluid_pipe", resource = F, role = "conductor", rate = 2,
                         pipe_view = { speed = 1.5, radius = 0.2 } })

-- Pump: one way (in at the back, out at the front, turns with the block), fills what is in front up to 300 kPa.
tnx.register_grid_node({ block = "nordic_logistics:pump", resource = F, role = "valve", rate = 1, pressure = 300, sound = "nordic_logistics:pump",
                         ports = { south = "in", north = "out" }, rotates = true, power = draws(PUMP) })

-- Intake: takes source blocks from the world below it (reaches 8 blocks down through air, then takes the top source of the lake).
-- Low priority, so tanks pull from it.
tnx.register_grid_node({ block = "nordic_logistics:fluid_intake", resource = F, role = "storage", rate = 1, capacity = 2,
                         intake = "down", priority = -50 })

-- Outlet: puts liquid out into the world below it (fills a pool from the bottom). High priority, so it pulls from tanks.
tnx.register_grid_node({ block = "nordic_logistics:fluid_outlet", resource = F, role = "storage", rate = 1, capacity = 2,
                         outlet = "down", priority = 50 })

-- Tank: 16 m3 of one liquid; the glass shows how full it is, in the texture and colour of the liquid it holds most of (API 1.179).
tnx.register_grid_node({ block = "nordic_logistics:tank", resource = F, role = "storage", rate = 4, capacity = 16,
                         fill_view = { from = { 0.06, 0.04, 0.06 }, to = { 0.94, 0.96, 0.94 }, color = "#3a7bd5", alpha = 0.8 } })

-- Shutoff valve: a pipe piece that can be closed. Right-click opens and closes it (enabled in tnx:grid_node).
tnx.register_grid_node({ block = "nordic_logistics:shutoff_valve", resource = F, role = "conductor", rate = 2 })

-- Gas: metal pipe (up to 1200 kPa), compressor (fills what is in front up to 600 kPa), gas tank (8 m3, full at 1000 kPa).
tnx.register_grid_node({ block = "nordic_logistics:gas_pipe", resource = G, role = "conductor", rate = 2, max_pressure = 1200,
                         pipe_view = { speed = 2.0, radius = 0.18 } })
tnx.register_grid_node({ block = "nordic_logistics:compressor", resource = G, role = "valve", rate = 0.5, pressure = 600, sound = "nordic_logistics:compressor",
                         ports = { south = "in", north = "out" }, rotates = true, power = draws(COMPRESSOR) })
tnx.register_grid_node({ block = "nordic_logistics:gas_tank", resource = G, role = "storage", rate = 2, capacity = 8, pressure = 1000 })

tnx.on("block_used", function(e)
    local base = e.block:gsub("_r[wen]$", "")
    if WATTS[base] then
        local i = tnx.grid.info(e.x, e.y, e.z)
        tnx.players.message(e.player, TEXT .. (i and i.unpowered and "no_power" or "powered"))
        return
    end
    if e.block ~= "nordic_logistics:shutoff_valve" then return end
    local s = tnx.components.get_block(e.x, e.y, e.z, "tnx:grid_node") or {}
    local open = s.enabled == false -- closed now: open it
    tnx.components.set_block(e.x, e.y, e.z, "tnx:grid_node", { enabled = open })
    tnx.play_sound("nordic_logistics:valve", e.x + 0.5, e.y + 0.5, e.z + 0.5)
    tnx.players.message(e.player, TEXT .. (open and "valve_open" or "valve_closed"))
end)
