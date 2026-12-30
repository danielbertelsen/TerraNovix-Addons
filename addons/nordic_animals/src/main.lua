require("wolf_howl")
require("parts")
require("riding")
require("seasons")
require("dog")

-- Elgen er basens (base:moose). Den får også Nordic Biomes sine merkelapper og elgbrølet, og kan temmes og ris.
tnx.modify_mob("base:moose", {
    habitat = { biomes = { "base:tundra", "#tundra", "#forest", "base:swamp", "#swamp" }, group = { 1, 1 }, weight = 1 },
    sounds = { idle = "nordic_animals:moose_call", hurt = "base:moose_hurt", die = "base:moose_die" },
    -- `life` byttes ut i hele: basens verdier står her, pluss temming.
    life = { food = { "base:apple", "base:wheat" }, love_seconds = 30, cooldown = 900, grow_seconds = 2400,
        baby_scale = 0.5, litter = { 1, 1 }, crowd = 6, tame = { chance = 0.3 } },
})

-- Data-defined mobs are registered before GLB assets. Add the models after both are loaded.
local animated_animals = {
    { id = "nordic_animals:fox", walk_speed = 1.9 },
    { id = "nordic_animals:wolf", walk_speed = 1.8 },
    { id = "nordic_animals:reindeer", walk_speed = 1.65 },
    { id = "nordic_animals:sleeping_bear", walk_speed = 1 },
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
