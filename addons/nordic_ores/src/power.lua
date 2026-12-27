-- Built-in mechanical sources use the same axle network as other addons.
local SHAFT = "tnx:shaft"
local CRANK = "nordic_ores:hand_crank"
local MOTOR = "nordic_ores:creative_motor"
local CLICK_SECONDS, MAX_SECONDS = 3, 12
local now, cranks = 0, {}

tnx.register_grid_node({ block = MOTOR, resource = SHAFT, role = "source", rpm = 60, max_torque = 100 })
tnx.register_grid_node({ block = CRANK, resource = SHAFT, role = "source",
    rpm = 0, max_torque = 0.000001, ranges = { rpm = { 0, 60 }, max_torque = { 0, 0.000001, 100 } } })

tnx.on("block_used", function(event)
    if event.block ~= CRANK or (event.frame or 0) ~= 0 or (event.item or "") ~= "" then return end
    local pos = { x = event.x, y = event.y, z = event.z }
    if not tnx.areas.can("player:" .. event.player, "use", pos).allowed then return end
    local result = tnx.grid.set(pos.x, pos.y, pos.z, { rpm = 60, max_torque = 100 })
    if not result or not result.ok then return end
    local key = pos.x .. "," .. pos.y .. "," .. pos.z
    local active = cranks[key]
    pos.until_time = math.min(math.max(active and active.until_time or now, now) + CLICK_SECONDS, now + MAX_SECONDS)
    cranks[key] = pos
end)

local function stop(pos)
    local block = tnx.world.get_block(pos)
    if block ~= CRANK then return block ~= nil end
    local result = tnx.grid.set(pos.x, pos.y, pos.z, { rpm = 0, max_torque = 0 })
    return result and result.ok
end

tnx.on("tick", function(event)
    now = now + event.dt
    for key, pos in pairs(cranks) do
        if now >= pos.until_time and stop(pos) then cranks[key] = nil end
    end
end)
tnx.on("world_stopping", function()
    for _, pos in pairs(cranks) do stop(pos) end
    now, cranks = 0, {}
end)
