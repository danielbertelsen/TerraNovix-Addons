require("wolf_howl")
require("parts")
require("riding")
require("dog")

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
