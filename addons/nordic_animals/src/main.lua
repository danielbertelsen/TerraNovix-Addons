require("wolf_howl")
require("parts")
require("riding")
require("seasons")
require("dog")

-- Elgen er basens (base:moose). Den får også Nordic Biomes sine merkelapper og elgbrølet, og kan temmes og ris.
-- Modellen er basens med sal (se riding.lua).
tnx.modify_mob("base:moose", {
    habitat = { biomes = { "base:tundra", "#tundra", "#forest", "base:swamp", "#swamp" }, group = { 1, 1 }, weight = 1 },
    sounds = { idle = "nordic_animals:moose_call", hurt = "base:moose_hurt", die = "base:moose_die" },
    model = { id = "nordic_animals:moose", walk_speed = 1.9,
        animations = { idle = "Idle", walk = "Walk", run = "Run", hurt = "Hit", attack = "Attack", death = "Death" } },
    -- `life` byttes ut i hele: basens verdier står her, pluss temming og salen.
    life = { food = { "base:apple", "base:wheat" }, love_seconds = 30, cooldown = 900, grow_seconds = 2400,
        baby_scale = 0.5, litter = { 1, 1 }, crowd = 6, tame = { chance = 0.3 },
        products = { { id = "saddle", seconds = 1e12, empty_look = { textures = { ["2"] = "nordic_animals:saddle_moose" } } } } },
})

-- Modellene (laget av verktoy/bygg_modeller.py). mobs.json leses før modellene, så de legges til her.
local function animated(name, clips)
    local id, animations = "nordic_animals:" .. name, { idle = "Idle" }
    for state, clip in pairs(clips) do animations[state] = clip end
    tnx.modify_mob(id, { model = { id = id, animations = animations } })
end
for _, name in ipairs({ "fox", "hare", "winter_hare", "red_deer", "goat", "cat", "dog", "squirrel", "reindeer", "wolf", "polar_bear" }) do
    animated(name, { walk = "Walk", run = "Run", attack = "Attack", hurt = "Hit", death = "Death" })
end
for _, name in ipairs({ "ptarmigan", "magpie", "bullfinch", "common_gull" }) do
    animated(name, { walk = "Walk", run = "Run", fly = "Fly", hurt = "Hit", death = "Death" })
end
for _, name in ipairs({ "cod", "herring", "salmon", "squid", "humpback" }) do
    animated(name, { walk = "Swim", swim = "Swim", hurt = "Hit", death = "Death" })
end
animated("sleeping_bear", {})
