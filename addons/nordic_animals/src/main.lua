require("wolf_howl")
require("herd_fear")
require("predators")
require("feed")

-- Elgen er basens (base:moose). Den får også Nordic Biomes sine merkelapper og elgbrølet.
tnx.modify_mob("base:moose", {
    habitat = { biomes = { "base:tundra", "#tundra", "#forest", "base:swamp", "#swamp" }, group = { 1, 1 }, weight = 1 },
    sounds = { idle = "nordic_animals:moose_call", hurt = "base:moose_hurt", die = "base:moose_die" },
})

-- Data-defined mobs are registered before GLB assets. Add the models after both are loaded.
local animated_animals = {
    { id = "nordic_animals:fox", walk_speed = 1.9 },
    { id = "nordic_animals:wolf", walk_speed = 1.8 },
    { id = "nordic_animals:reindeer", walk_speed = 1.65 },
}
for _, animal in ipairs(animated_animals) do
    local ok, err = pcall(tnx.register_mob, {
        id = animal.id,
        model = {
            id = animal.id,
            walk_speed = animal.walk_speed,
            animations = {
                idle = "Idle",
                walk = "Walk",
                run = "Run",
                attack = "Bite",
                hurt = "Hit",
            },
        },
    })
    if not ok then
        tnx.log("warn", "Using the box model for " .. animal.id .. ": " .. tostring(err))
    end
end

local squirrel = "nordic_animals:squirrel"
tnx.register_behavior{ id = "nordic_animals:squirrel_escape", interval = 0.2 }

local escapes = {}
local elapsed = 0
local radius = 8
local climb_height = 5
local directions = {{1, 0}, {0, 1}, {-1, 0}, {0, -1}}
local open_blocks = {
    ["base:air"] = true,
    ["air"] = true,
    ["base:tall_grass"] = true,
    ["base:fern"] = true,
    ["nordic_biomes:heather"] = true,
    ["nordic_biomes:bilberry"] = true,
    ["nordic_biomes:bilberry_picked"] = true,
    ["nordic_biomes:hazel"] = true,
    ["nordic_biomes:pine_sapling"] = true,
    ["nordic_biomes:spruce_sapling"] = true,
    ["nordic_biomes:birch_sapling"] = true,
    ["nordic_biomes:oak_sapling"] = true,
    ["nordic_biomes:oak_litter"] = true,
    ["nordic_biomes:pine_litter"] = true,
    ["nordic_biomes:spruce_litter"] = true,
    ["nordic_biomes:birch_litter"] = true,
    ["nordic_biomes:short_meadow_grass"] = true,
    ["nordic_biomes:oxeye_daisy"] = true,
    ["nordic_biomes:harebell"] = true,
    ["nordic_biomes:red_clover"] = true,
    ["nordic_biomes:moss_campion"] = true,
    ["base:oak_leaves"] = true,
    ["base:spruce_needles"] = true,
    ["base:bush_leaves"] = true,
}

local function is_trunk(id)
    return id ~= nil and tnx.world.has_tag(id, "#base:logs")
end

local function is_open(id)
    return id ~= nil and (open_blocks[id] or id:match("^nordic_biomes:[%w_]+_leaves$")
        or tnx.world.has_tag(id, "#base:leaves"))
end

local function has_support(id)
    return id ~= nil and not is_open(id) and not id:match("^base:water")
        and not id:match("^base:lava")
end

local function dist_squared(x, z, target_x, target_z)
    local dx, dz = x - target_x, z - target_z
    return dx * dx + dz * dz
end

local function tree_route(e)
    local start_x, start_y, start_z = math.floor(e.x), math.floor(e.y + 0.05), math.floor(e.z)
    local start = { x = start_x, z = start_z }
    local queue = {start}
    local seen = { [start_x .. ":" .. start_z] = true }
    local first = 1
    while first <= #queue do
        local current = queue[first]
        first = first + 1
        for _, dir in ipairs(directions) do
            local x = current.x + dir[1]
            local z = current.z + dir[2]
            if dist_squared(x, z, start_x, start_z) <= radius * radius then
                local key = x .. ":" .. z
                if not seen[key] then
                    seen[key] = true
                    local block = tnx.world.get_block(x, start_y, z)
                    if is_trunk(block) and is_trunk(tnx.world.get_block(x, start_y + 1, z))
                        and is_trunk(tnx.world.get_block(x, start_y + 2, z)) then
                        local climb_y = start_y + 2
                        while climb_y < start_y + climb_height
                            and is_trunk(tnx.world.get_block(x, climb_y + 1, z)) do
                            climb_y = climb_y + 1
                        end
                        local reverse = {}
                        local node = current
                        while node do
                            reverse[#reverse + 1] = node
                            node = node.previous
                        end
                        local route = {}
                        -- Skip the start cell when the tree is more than one cell away.
                        for i = math.max(1, #reverse - 1), 1, -1 do
                            route[#route + 1] = { x = reverse[i].x + 0.5, z = reverse[i].z + 0.5 }
                        end
                        return {
                            route = route, index = 1,
                            tree_x = x, tree_z = z, ground_y = start_y,
                            climb_y = climb_y,
                            climb_x = x + 0.5, climb_z = z + 0.5,
                            remaining = 12,
                        }
                    end
                    if is_open(block) and has_support(tnx.world.get_block(x, start_y - 1, z)) then
                        queue[#queue + 1] = { x = x, z = z, previous = current }
                    end
                end
            end
        end
    end
end

local function ground_escape(e)
    local dx, dz = 0, 0
    if e.cause == "mob" and e.attacker_uid then
        for _, mob in ipairs(tnx.mobs.list()) do
            if mob.uid == e.attacker_uid then
                dx, dz = e.x - mob.x, e.z - mob.z
                break
            end
        end
    elseif e.player and e.player > 0 then
        for _, player in ipairs(tnx.players.list()) do
            if player.id == e.player then
                dx, dz = e.x - player.x, e.z - player.z
                break
            end
        end
    end
    local length = math.sqrt(dx * dx + dz * dz)
    if length < 0.01 then
        local angle = math.random() * 2 * math.pi
        dx, dz, length = math.cos(angle), math.sin(angle), 1
    end
    return { flee_x = e.x + 40 * dx / length, flee_z = e.z + 40 * dz / length, remaining = 7 }
end

local function follow(uid, job, x, z)
    if not job.route then
        tnx.mobs.steer(uid, job.flee_x, job.flee_z, true, 0.6)
        return
    end

    local point = job.route[job.index]
    while point and dist_squared(x, z, point.x, point.z) < 0.16 do
        job.index = job.index + 1
        point = job.route[job.index]
    end
    if point then
        tnx.mobs.steer(uid, point.x, point.z, false, 0.6)
    else
        -- Walk into the trunk so the engine can engage climbing.
        tnx.mobs.steer(uid, job.climb_x, job.climb_z, false, 0.6)
    end
end

tnx.on("mob_hurt", function(e)
    if e.id ~= squirrel or e.health <= 0 then return end
    if e.cause ~= "player" and e.cause ~= "mob" then return end
    local job = tree_route(e) or ground_escape(e)
    escapes[e.uid] = job
    follow(e.uid, job, e.x, e.z)
end)

tnx.on("tick", function(e)
    if next(escapes) == nil then return end
    elapsed = elapsed + e.dt
    if elapsed < 0.2 then return end
    local step = elapsed
    elapsed = 0
    local active = {}
    for _, mob in ipairs(tnx.mobs.list()) do
        if mob.id == squirrel and escapes[mob.uid] then active[mob.uid] = mob end
    end
    for uid, job in pairs(escapes) do
        local mob = active[uid]
        job.remaining = job.remaining - step
        if job.remaining <= 0
            or (job.route and not is_trunk(tnx.world.get_block(job.tree_x, job.ground_y, job.tree_z))) then
            escapes[uid] = nil
        elseif mob then
            if job.route and mob.y >= job.climb_y
                and dist_squared(mob.x, mob.z, job.tree_x + 0.5, job.tree_z + 0.5) < 1.3 then
                tnx.mobs.stand(uid, 2)
                escapes[uid] = nil
            else
                follow(uid, job, mob.x, mob.z)
            end
        end
    end
end)

tnx.on("mob_killed", function(e)
    if e.id == squirrel then escapes[e.uid] = nil end
end)

local function reset()
    escapes = {}
    elapsed = 0
end
tnx.on("world_started", reset)
tnx.on("world_stopping", reset)
