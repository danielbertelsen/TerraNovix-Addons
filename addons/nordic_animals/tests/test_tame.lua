-- Test av tamdyr (feed.lua) og reinsflokken (reindeer_herd.lua) mot en enkel etterligning av tnx (ingen motor).
-- Kjør fra repo-roten:  lua addons/nordic_animals/tests/test_tame.lua
-- Paring, unger og vekst gjør motoren (`life` i mobs.json); her sjekkes bare det addonen selv gjør.
local src = (arg and arg[0] or ""):gsub("tests/test_tame%.lua$", "src/")
if src == "" or src == arg[0] then src = "addons/nordic_animals/src/" end

local failures = 0
local function check(what, ok)
    if ok then print("  ok   " .. what) else failures = failures + 1; print("  FEIL " .. what) end
end

local handlers, mobs, owners, messages, orders, follows = {}, {}, {}, {}, {}, {}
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
    },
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
dofile(src .. "reindeer_herd.lua")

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

print("Reinsflokk")
mobs = {
    { uid = 10, id = "nordic_animals:reindeer", x = 0, y = 64, z = 0 },
    { uid = 11, id = "nordic_animals:reindeer", x = 3, y = 64, z = 0 },
    { uid = 12, id = "nordic_animals:reindeer", x = 1, y = 64, z = 1, life = { baby = true, mother = 10 } },
    { uid = 20, id = "nordic_animals:wolf", x = -4, y = 64, z = 0 },
}
emit("tick", { dt = 0.5 })
check("kalven får ingen flokkordre", orders[12] == nil)
check("flokken holder sammen", orders[11] ~= nil)
orders = {}
emit("mob_hurt", { uid = 12, id = "nordic_animals:reindeer", health = 3, cause = "mob", attacker_uid = 20, x = 1, y = 64, z = 1 })
check("skadet kalv: mora løper", orders[10] ~= nil and orders[10][1] == "steer" and orders[10][4] == true)
check("skadet kalv: hele flokken løper bort fra ulven", orders[11] ~= nil and orders[11][2] > 3)

print(failures == 0 and "Alle sjekker OK" or (failures .. " feil"))
if failures > 0 then error("test feilet") end
