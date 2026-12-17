-- Test av tamdyr (feed.lua), flokk og fare (herd_fear.lua) og rovdyr (predators.lua) mot en enkel etterligning av tnx (ingen motor).
-- Kjør fra repo-roten:  lua addons/nordic_animals/tests/test_animals.lua
-- Paring, unger og vekst gjør motoren (`life` i mobs.json); her sjekkes bare det addonen selv gjør.
local src = (arg and arg[0] or ""):gsub("tests/test_animals%.lua$", "src/")
if src == "" or src == arg[0] then src = "addons/nordic_animals/src/" end

local failures = 0
local function check(what, ok)
    if ok then print("  ok   " .. what) else failures = failures + 1; print("  FEIL " .. what) end
end

local handlers, mobs, owners, messages, orders, follows = {}, {}, {}, {}, {}, {}
local attacks, behavior, memory = {}, {}, {}
local function emit(name, e) for _, fn in ipairs(handlers[name] or {}) do fn(e) end end

tnx = {
    on = function(name, fn) handlers[name] = handlers[name] or {}; table.insert(handlers[name], fn) end,
    register_behavior = function() end,
    log = function() end,
    mobs = {
        list = function() return mobs end,
        follow = function(uid, target)
            follows[uid] = target or false
            for _, m in ipairs(mobs) do if m.uid == uid then m.follow = target end end
        end,
        steer = function(uid, x, z, run) orders[uid] = { "steer", x, z, run } end,
        stand = function(uid) orders[uid] = { "stand" } end,
        attack = function(uid, target) attacks[uid] = target or false end,
        set_behavior = function(uid, b, on) behavior[uid .. ":" .. b] = on
            for _, m in ipairs(mobs) do if m.uid == uid then
                local off = {}
                for _, x in ipairs(m.off or {}) do if x ~= b then off[#off + 1] = x end end
                if not on then off[#off + 1] = b end
                m.off = off
            end end
        end,
    },
    memory = { remember = function(ref, key, v) memory[ref .. "|" .. key] = v end },
    players = {
        list = function() return { { id = 1, x = 100, y = 64, z = 100 } } end,
        message = function(_, key) messages[#messages + 1] = key end,
    },
    entities = {
        owner = function(ref) return owners[ref] end,
        set_owner = function(ref, owner) owners[ref] = owner end,
    },
}

dofile(src .. "feed.lua")
local fear = dofile(src .. "herd_fear.lua")
local pred = dofile(src .. "predators.lua")

print("Tamdyr")
mobs = { { uid = 1, id = "nordic_animals:goat", x = 0, y = 64, z = 0 }, { uid = 2, id = "nordic_animals:wolf", x = 0, y = 64, z = 0 } }
emit("mob_fed", { player = 1, uid = 1, id = "nordic_animals:goat", item = "base:wheat", what = "love" })
check("den som mater geita blir eier", owners["mob:1"] == "player:1")
check("meldingene sier at dyret stoler på deg og er klart",
    messages[1] == "nordic_animals.feed.owned" and messages[2] == "nordic_animals.feed.love")
emit("mob_fed", { player = 2, uid = 1, id = "nordic_animals:goat", item = "base:wheat", what = "wait" })
check("en annen som mater tar ikke over", owners["mob:1"] == "player:1")
emit("mob_fed", { player = 1, uid = 2, id = "nordic_animals:wolf", item = "base:raw_meat", what = "love" })
check("ulven blir ikke tam", owners["mob:2"] == nil)
emit("mob_used", { player = 1, uid = 1, id = "nordic_animals:goat", item = nil })
check("tom hånd: geita følger eieren", follows[1] == "player:1")
emit("mob_used", { player = 1, uid = 1, id = "nordic_animals:goat", item = "" })
check("tom hånd igjen: geita blir", follows[1] == false)
follows = {}
emit("mob_used", { player = 2, uid = 1, id = "nordic_animals:goat", item = nil })
check("andre enn eieren kan ikke styre geita", follows[1] == nil)
emit("mob_used", { player = 1, uid = 1, id = "nordic_animals:goat", item = "base:stone" })
check("med noe i hånda skjer ingenting", follows[1] == nil)

print("Flokk og fare")
mobs = {
    { uid = 10, id = "nordic_animals:reindeer", x = 0, y = 64, z = 0 },
    { uid = 11, id = "nordic_animals:reindeer", x = 3, y = 64, z = 0 },
    { uid = 12, id = "nordic_animals:reindeer", x = 1, y = 64, z = 1, life = { baby = true, mother = 10 } },
    { uid = 13, id = "nordic_animals:reindeer", x = 60, y = 64, z = 0 },
    { uid = 14, id = "nordic_animals:red_deer", x = 2, y = 64, z = 2 },
    { uid = 20, id = "nordic_animals:wolf", x = -8, y = 64, z = 0, health = 20, max_health = 20 },
}
orders = {}
emit("mob_saw", { uid = 10, id = "nordic_animals:reindeer", target = "mob:20", target_id = "nordic_animals:wolf", distance = 8 })
check("reinen som ser ulven, flykter bort fra den", orders[10] ~= nil and orders[10][4] == true and orders[10][2] > 0)
check("resten av flokken og kalven flykter også", orders[11] ~= nil and orders[12] ~= nil)
check("rein langt unna merker ingenting", orders[13] == nil)
check("hjorten (annen art) flykter ikke med reinflokken", orders[14] == nil)
check("faren huskes (memory)", memory["mob:11|nordic_animals:danger"] ~= nil and memory["mob:11|nordic_animals:danger"].x == -8)
orders = {}
emit("tick", { dt = 0.5 })
check("flukten fortsetter i neste steg", orders[11] ~= nil and orders[11][4] == true)
for _ = 1, 20 do emit("tick", { dt = 0.5 }) end
orders = {}
mobs[2].x, mobs[2].z = -2, 0
emit("tick", { dt = 0.5 })
check("etter flukten holder reinen seg unna stedet den husker (går, løper ikke)", orders[11] ~= nil and orders[11][4] == false and orders[11][2] > -2)
orders = {}
emit("mob_saw", { uid = 14, id = "nordic_animals:red_deer", target = "player:1", target_id = "player", distance = 20 })
check("en spiller langt unna skremmer ikke", orders[14] == nil)
mobs[#mobs + 1] = { uid = 30, id = "nordic_animals:goat", x = 50, y = 64, z = 50 }
emit("mob_saw", { uid = 30, id = "nordic_animals:goat", target = "player:1", target_id = "player", distance = 3 })
check("geita er ikke redd spillere", orders[30] == nil)

print("Rovdyr og byttedyr")
emit("world_started", {})
mobs = {
    { uid = 40, id = "nordic_animals:wolf", x = 0, y = 64, z = 0, health = 20, max_health = 20 },
    { uid = 41, id = "nordic_animals:wolf", x = 4, y = 64, z = 0, health = 20, max_health = 20 },
    { uid = 42, id = "nordic_animals:wolf", x = 2, y = 64, z = 3, health = 10, max_health = 20, life = { baby = true } },
    { uid = 50, id = "nordic_animals:red_deer", x = 10, y = 64, z = 0, health = 16, max_health = 16 },
    { uid = 51, id = "nordic_animals:red_deer", x = 15, y = 64, z = 0, health = 5, max_health = 16 },
    { uid = 52, id = "base:moose", x = 6, y = 64, z = 0, health = 28, max_health = 28 },
}
attacks = {}
emit("tick", { dt = 1.0 })
check("flokken velger den svake hjorten, ikke den friske eller elgen", attacks[40] == "mob:51" and attacks[41] == "mob:51")
check("valpen er ikke med på jakta", attacks[42] == nil)
mobs[#mobs + 1] = { uid = 53, id = "nordic_animals:reindeer", x = 20, y = 64, z = 0, health = 6, max_health = 18, life = { baby = true } }
attacks = {}
emit("tick", { dt = 1.0 })
check("så lenge flokken er i et angrep, velges ikke noe nytt", attacks[40] == nil)
emit("mob_attack_ended", { uid = 40, reason = "far" })
emit("mob_attack_ended", { uid = 41, reason = "far" })
emit("tick", { dt = 1.0 })
check("en unge går foran den svake voksne", attacks[40] == "mob:53")
attacks = {}
emit("mob_killed", { uid = 53, id = "nordic_animals:reindeer", x = 20, y = 64, z = 0, attacker_id = "nordic_animals:wolf", attacker_uid = 40 })
check("ulvene som drepte, blir mette (jakt av)", behavior["40:hunt"] == false and behavior["41:hunt"] == false)
check("valpen rører vi ikke", behavior["42:hunt"] == nil)
check("mette ulver slutter å angripe", attacks[40] == false and attacks[41] == false)
attacks = {}
emit("tick", { dt = 1.0 })
check("mette ulver jakter ikke", attacks[40] == nil and attacks[41] == nil)
for _ = 1, 601 do emit("tick", { dt = 1.0 }) end
check("etter 10 minutter er de sultne igjen", behavior["40:hunt"] == true and behavior["41:hunt"] == true)
mobs = { { uid = 60, id = "nordic_animals:wolf", x = 0, y = 64, z = 0, health = 20, max_health = 20 },
         { uid = 61, id = "base:moose", x = 5, y = 64, z = 0, health = 28, max_health = 28 } }
attacks = {}
emit("tick", { dt = 1.0 })
check("en ulv alene går ikke på en voksen elg", attacks[60] == nil)
mobs[#mobs + 1] = { uid = 70, id = "nordic_animals:fox", x = 30, y = 64, z = 0 }
emit("mob_killed", { uid = 71, id = "nordic_animals:hare", x = 30, y = 64, z = 0, attacker_id = "nordic_animals:fox", attacker_uid = 70 })
check("reven blir mett etter en hare", behavior["70:hunt"] == false)
mobs[3] = { uid = 72, id = "nordic_animals:fox", x = 90, y = 64, z = 0, off = { "hunt" } }
emit("tick", { dt = 1.0 })
check("en rev som var mett da verdenen ble lagret, blir sulten igjen", behavior["72:hunt"] == true)

print(failures == 0 and "Alle sjekker OK" or (failures .. " feil"))
if failures > 0 then error("test feilet") end
