local wolf_id = "nordic_animals:wolf"
local howl_id = "nordic_animals:wolf_distant_howl"
local save_key = "last_wolf_howl_day"
local check_interval = 2
local start_hour, end_hour = 19, 22
local min_distance_squared, max_distance_squared = 24 * 24, 32 * 32
local elapsed = 0
local last_howl_day

local function nearest_player_distance_squared(wolf, players)
    local closest = math.huge
    for _, player in ipairs(players) do
        local dx, dy, dz = player.x - wolf.x, player.y - wolf.y, player.z - wolf.z
        closest = math.min(closest, dx * dx + dy * dy + dz * dz)
    end
    return closest
end

local function find_distant_wolf(players)
    local selected
    local best_distance = max_distance_squared
    for _, mob in ipairs(tnx.mobs.list()) do
        if mob.id == wolf_id then
            local distance = nearest_player_distance_squared(mob, players)
            if distance >= min_distance_squared and distance <= best_distance then
                selected, best_distance = mob, distance
            end
        end
    end
    return selected
end

tnx.on("world_started", function()
    elapsed = 0
    last_howl_day = tnx.data.get(save_key)
end)

tnx.on("tick", function(event)
    elapsed = elapsed + event.dt
    if elapsed < check_interval then return end
    elapsed = 0

    local calendar = tnx.calendar.get()
    if not calendar or calendar.day == last_howl_day
        or calendar.hour < start_hour or calendar.hour >= end_hour then return end

    local players = tnx.players.list()
    if #players == 0 then return end
    local wolf = find_distant_wolf(players)
    if not wolf then return end

    last_howl_day = calendar.day
    tnx.data.set(save_key, last_howl_day)
    tnx.play_sound(howl_id, wolf.x, wolf.y, wolf.z)
end)
