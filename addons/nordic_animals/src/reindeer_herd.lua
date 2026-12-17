local reindeer_id = "nordic_animals:reindeer"
local update_interval = 0.4
local order_seconds = 0.8
local max_herd_size = 5
local join_radius = 12
local scare_radius = 5
local flee_seconds = 7
local offsets = {{-2.5, -1.5}, {2.5, -1.5}, {-2.5, 2}, {2.5, 2}}
local herds, herd_by_uid = {}, {}
local elapsed = 0

tnx.register_behavior{ id = "nordic_animals:reindeer_herd", interval = update_interval }

local function distance_squared(a, b)
    local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
    return dx * dx + dy * dy + dz * dz
end

local function closest_herd(reindeer, positions)
    local closest, best = nil, join_radius * join_radius
    for _, herd in ipairs(herds) do
        if #herd.members < max_herd_size then
            local distance = distance_squared(reindeer, positions[herd.members[1]])
            if distance <= best then
                closest, best = herd, distance
            end
        end
    end
    return closest
end

local function update_herds(mobs, just_hurt)
    local positions, uids = {}, {}
    for _, mob in ipairs(mobs) do
        -- kalver følger mora (motorens flokk i `life`), ikke denne flokken
        if mob.id == reindeer_id and not (mob.life and mob.life.baby) then
            positions[mob.uid] = mob
            uids[#uids + 1] = mob.uid
        end
    end
    if just_hurt and not positions[just_hurt.uid] then
        positions[just_hurt.uid] = just_hurt
        uids[#uids + 1] = just_hurt.uid
    end

    for index = #herds, 1, -1 do
        local members = herds[index].members
        for member = #members, 1, -1 do
            local uid = members[member]
            if not positions[uid] then
                herd_by_uid[uid] = nil
                table.remove(members, member)
            end
        end
        if #members == 0 then
            table.remove(herds, index)
        end
    end

    table.sort(uids)
    for _, uid in ipairs(uids) do
        if not herd_by_uid[uid] then
            local herd = closest_herd(positions[uid], positions)
            if not herd then
                herd = { members = {}, flee_left = 0 }
                herds[#herds + 1] = herd
            end
            herd.members[#herd.members + 1] = uid
            herd_by_uid[uid] = herd
        end
    end
    return positions
end

local function start_flee(herd, reindeer, threat)
    local dx, dz = 1, 0
    if threat then
        dx, dz = reindeer.x - threat.x, reindeer.z - threat.z
        if dx * dx + dz * dz < 0.001 then dx, dz = 1, 0 end
    end
    local length = math.sqrt(dx * dx + dz * dz)
    herd.flee_x, herd.flee_z = dx / length, dz / length
    herd.flee_left = flee_seconds
end

local function find_nearby_threat(herd, positions, players)
    local threatened, threat, best = nil, nil, scare_radius * scare_radius
    for _, uid in ipairs(herd.members) do
        local reindeer = positions[uid]
        for _, player in ipairs(players) do
            local distance = distance_squared(reindeer, player)
            if distance < best then
                threatened, threat, best = reindeer, player, distance
            end
        end
    end
    return threatened, threat
end

local function move_herd(herd, positions)
    if herd.flee_left > 0 then
        for _, uid in ipairs(herd.members) do
            local reindeer = positions[uid]
            tnx.mobs.steer(uid, reindeer.x + 12 * herd.flee_x,
                reindeer.z + 12 * herd.flee_z, true, order_seconds)
        end
        return
    end

    local leader = positions[herd.members[1]]
    for index = 2, #herd.members do
        local uid = herd.members[index]
        local reindeer = positions[uid]
        local offset = offsets[index - 1]
        local x, z = leader.x + offset[1], leader.z + offset[2]
        local dx, dz = x - reindeer.x, z - reindeer.z
        local distance = dx * dx + dz * dz
        if distance > 1 then
            tnx.mobs.steer(uid, x, z, distance > 36, order_seconds)
        else
            tnx.mobs.stand(uid, order_seconds)
        end
    end
end

tnx.on("mob_hurt", function(event)
    if event.id ~= reindeer_id or event.health <= 0
        or (event.cause ~= "player" and event.cause ~= "mob") then return end
    local mobs = tnx.mobs.list()
    -- En skadet kalv skremmer flokken til mora.
    local hurt = event
    for _, mob in ipairs(mobs) do
        if mob.uid == event.uid and mob.life and mob.life.baby and mob.life.mother then
            for _, other in ipairs(mobs) do
                if other.uid == mob.life.mother then hurt = other break end
            end
            break
        end
    end
    local positions = update_herds(mobs, hurt == event and event or nil)
    local threats, attacker = mobs, event.attacker_uid
    if event.cause == "player" then threats, attacker = tnx.players.list(), event.player end
    local threat
    for _, candidate in ipairs(threats) do
        local id = event.cause == "player" and candidate.id or candidate.uid
        if id == attacker then
            threat = candidate
            break
        end
    end
    local herd = herd_by_uid[hurt.uid]
    if not herd then return end
    start_flee(herd, hurt, threat)
    move_herd(herd, positions)
end)

tnx.on("tick", function(event)
    elapsed = elapsed + event.dt
    if elapsed < update_interval then return end
    local step = elapsed
    elapsed = 0
    local positions = update_herds(tnx.mobs.list())
    if #herds == 0 then return end
    local players = tnx.players.list()
    for _, herd in ipairs(herds) do
        herd.flee_left = math.max(0, herd.flee_left - step)
        if herd.flee_left == 0 then
            local reindeer, threat = find_nearby_threat(herd, positions, players)
            if threat then start_flee(herd, reindeer, threat) end
        end
        move_herd(herd, positions)
    end
end)

tnx.on("world_started", function()
    herds, herd_by_uid = {}, {}
    elapsed = 0
end)
