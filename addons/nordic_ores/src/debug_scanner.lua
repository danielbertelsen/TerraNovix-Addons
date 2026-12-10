local ITEM = "nordic_ores:debug_scanner"
local MESSAGE = "nordic_ores.debug_scanner."
local RADIUS = 200
local CHUNK_SIZE = 32
local ROWS_PER_TICK = 128

local function chunk_distance(origin, start)
    local offset = math.max(start - origin, origin - (start + CHUNK_SIZE - 1), 0)
    return offset * offset
end

local function nearby_chunks(x, y, z)
    local chunks = {}
    for cy = math.max(0, (y - RADIUS) // CHUNK_SIZE), (y + RADIUS) // CHUNK_SIZE do
        for cz = (z - RADIUS) // CHUNK_SIZE, (z + RADIUS) // CHUNK_SIZE do
            for cx = (x - RADIUS) // CHUNK_SIZE, (x + RADIUS) // CHUNK_SIZE do
                local bx, by, bz = cx * CHUNK_SIZE, cy * CHUNK_SIZE, cz * CHUNK_SIZE
                local distance = chunk_distance(x, bx) + chunk_distance(y, by) + chunk_distance(z, bz)
                if distance <= RADIUS * RADIUS then
                    chunks[#chunks + 1] = { x = bx, y = by, z = bz, distance = distance }
                end
            end
        end
    end
    table.sort(chunks, function(a, b) return a.distance < b.distance end)
    return chunks
end

local function scan_row(scan, chunk, messages)
    local pos = scan.pos
    pos.y = chunk.y + scan.row // CHUNK_SIZE
    pos.z = chunk.z + scan.row % CHUNK_SIZE
    local dy, dz = pos.y - scan.y, pos.z - scan.z
    local row_distance = dy * dy + dz * dz
    if row_distance > scan.best then return end
    local x_limit = math.floor(math.sqrt(scan.best - row_distance))
    for x = math.max(chunk.x, scan.x - x_limit), math.min(chunk.x + CHUNK_SIZE - 1, scan.x + x_limit) do
        local dx = x - scan.x
        local distance = row_distance + dx * dx
        if distance <= scan.best then
            pos.x = x
            local key = messages[tnx.world.get_block(pos)]
            if key then
                scan.best = distance
                scan.result = { key = key, x = x, y = pos.y, z = pos.z }
            end
        end
    end
end

local function scan_step(scan, messages)
    for _ = 1, ROWS_PER_TICK do
        local chunk = scan.chunks[scan.index]
        if not chunk or chunk.distance > scan.best then return true end
        if scan.row == 0 and not tnx.chunks.is_loaded({ x = chunk.x, y = chunk.y, z = chunk.z, frame = scan.pos.frame }) then
            scan.index = scan.index + 1
        else
            scan_row(scan, chunk, messages)
            scan.row = scan.row + 1
            if scan.row == CHUNK_SIZE * CHUNK_SIZE then
                scan.index = scan.index + 1
                scan.row = 0
            end
        end
    end
    return false
end

return function(ores, hosts)
    local messages = {}
    for _, ore in ipairs(ores) do
        for _, host in pairs(hosts) do
            local id = "nordic_ores:" .. ore.id .. "_ore_" .. host
            messages[id] = MESSAGE .. ore.id
            messages[id .. "_rich"] = MESSAGE .. ore.id .. "_rich"
        end
    end

    -- Held items emit item_used for the local player. One scan runs at a time.
    local scan
    tnx.on("item_used", function(event)
        if event.item ~= ITEM then return end
        if scan then
            if scan.player == event.player then
                scan = nil
                tnx.players.message(event.player, MESSAGE .. "cancelled")
            end
            return
        end
        for _, player in ipairs(tnx.players.list()) do
            if player.id == event.player then
                local x, y, z = math.floor(player.x), math.floor(player.y), math.floor(player.z)
                scan = {
                    player = player.id, pos = { frame = player.frame or 0 }, index = 1, row = 0,
                    x = x, y = y, z = z, best = RADIUS * RADIUS, chunks = nearby_chunks(x, y, z),
                }
                tnx.players.message(player.id, MESSAGE .. "start", { radius = RADIUS })
                return
            end
        end
    end)

    tnx.on("tick", function()
        if not scan or not scan_step(scan, messages) then return end
        local result = scan.result
        if result then
            tnx.players.message(scan.player, result.key, {
                x = result.x, y = result.y, z = result.z,
                distance = string.format("%.1f", math.sqrt(scan.best)),
            })
        else
            tnx.players.message(scan.player, MESSAGE .. "empty", { radius = RADIUS })
        end
        scan = nil
    end)

    tnx.on("player_left", function(event)
        if scan and scan.player == event.id then scan = nil end
    end)
    tnx.on("world_stopping", function() scan = nil end)
end
