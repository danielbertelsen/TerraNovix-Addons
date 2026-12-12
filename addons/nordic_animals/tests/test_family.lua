-- Test av livsløp, avkom og mor/unge i Nordic Animals mot en enkel etterligning av tnx (ingen motor).
-- Kjør med en Lua 5.4-tolk fra repo-roten:  lua addons/nordic_animals/tests/test_family.lua
-- Etterligningen følger docs/Livssyklus-og-atferd.md i spillrepoet: life.* teller alder, life.breed gir life_bred,
-- mobs.spawn gir mob_spawned. Den ekte motorsjekken (addon_check) prøver at addonen lastes.
local src = (arg and arg[0] or ""):gsub("tests/test_family%.lua$", "src/")
if src == "" or src == arg[0] then src = "addons/nordic_animals/src/" end

local failures = 0
local function check(what, ok)
    if ok then print("  ok   " .. what) else failures = failures + 1; print("  FEIL " .. what) end
end

-- Etterlignet motor -----------------------------------------------------------------------------------------
local handlers, mobs, next_uid, cycles, lives, relations = {}, {}, 1, {}, {}, {}
local orders, damage_log, calendar, players = {}, {}, { season = "spring", seasons = true, day = 1, hour = 12 }, {}
local owners, messages, taken, next_token = {}, {}, {}, 1
local loaded = {}

local function emit(name, e)
    for _, fn in ipairs(handlers[name] or {}) do fn(e) end
end

local function mob_of(ref)
    local uid = tonumber(ref:match("^mob:(%d+)$"))
    for _, m in ipairs(mobs) do if m.uid == uid then return m end end
end

local function stage_of(def, age)
    local stage
    for _, s in ipairs(def.stages) do if age >= s.age then stage = s.id end end
    return stage
end

local function is_fertile(def, stage)
    for _, f in ipairs(def.fertile) do if f == stage then return true end end
    return false
end

local function spawn(id, x, y, z, opts, token)
    opts = opts or {}
    local m = { uid = next_uid, id = id, x = x, y = y, z = z, health = 20, max_health = 20,
        scale = opts.scale or 1, data = opts.data, off = {} }
    next_uid = next_uid + 1
    mobs[#mobs + 1] = m
    emit("mob_spawned", { uid = m.uid, id = id, x = x, y = y, z = z, token = token,
        mod = token and "nordic_animals" or nil, data = m.data, scale = m.scale })
    return m
end

local function off_list(m)
    local out = {}
    for what, off in pairs(m.off) do if off then out[#out + 1] = what end end
    return #out > 0 and out or nil
end

tnx = {
    on = function(name, fn) handlers[name] = handlers[name] or {}; table.insert(handlers[name], fn) end,
    log = function() end,
    register_mob = function() end,
    register_behavior = function() end,
    register_relation = function() end,
    register_life_cycle = function(def) cycles[def.id] = def end,
    play_sound = function() end,
    data = { get = function() end, set = function() end },
    calendar = { get = function() return calendar end },
    world = { get_block = function() return "base:air" end, has_tag = function() return false end },
    inventory = { take = function(p, item, n) taken[#taken + 1] = { player = p, item = item, n = n } end },
    players = {
        message = function(p, key) messages[#messages + 1] = key end,
        list = function() return players end,
        damage = function(id, amount, cause) damage_log[#damage_log + 1] = { player = id, amount = amount, cause = cause } end,
    },
    mobs = {
        list = function()
            local out = {}
            for _, m in ipairs(mobs) do out[#out + 1] = { uid = m.uid, id = m.id, x = m.x, y = m.y, z = m.z,
                health = m.health, max_health = m.max_health, scale = m.scale, data = m.data, follow = m.follow,
                off = off_list(m) } end
            return out
        end,
        spawn = function(id, pos, opts)
            local t = next_token
            next_token = next_token + 1
            spawn(id, pos.x, pos.y, pos.z, opts, t)
            return t
        end,
        set_scale = function(uid, s) mob_of("mob:" .. uid).scale = s end,
        set_behavior = function(uid, what, on) mob_of("mob:" .. uid).off[what] = not on end,
        follow = function(uid, target)
            local m = mob_of("mob:" .. uid)
            if type(target) == "number" then target = "mob:" .. target end
            m.follow = target
        end,
        steer = function(uid, x, z, run) orders[uid] = { kind = "steer", x = x, z = z, run = run } end,
        stand = function(uid) orders[uid] = { kind = "stand" } end,
        damage = function(uid, amount) damage_log[#damage_log + 1] = { mob = uid, amount = amount } end,
        kill = function(uid)
            for i, m in ipairs(mobs) do
                if m.uid == uid then table.remove(mobs, i); emit("mob_killed", { uid = uid, id = m.id }); return end
            end
        end,
    },
    life = {
        start = function(ref, cycle, age)
            if not mob_of(ref) then error("there is no mob " .. ref) end
            lives[ref] = { cycle = cycle, age = age or 0, cooldown = 0 }
            return true
        end,
        get = function(ref)
            if not mob_of(ref) then error("there is no mob " .. ref) end
            local l = lives[ref]
            if not l then return nil end
            local def = cycles[l.cycle]
            local stage = stage_of(def, l.age)
            return { cycle = l.cycle, age = l.age, stage = stage, fertile = is_fertile(def, stage),
                cooldown = l.cooldown, ended = def.lifespan and l.age >= def.lifespan or false }
        end,
        set_age = function(ref, age) lives[ref].age = age; return true end,
        breed = function(a, b)
            local la, lb = lives[a], lives[b]
            if not la or not lb then return { ok = false, reason = "no_life" } end
            if la.cycle ~= lb.cycle then return { ok = false, reason = "other_cycle" } end
            if la.cooldown > 0 or lb.cooldown > 0 then return { ok = false, reason = "cooldown" } end
            local def = cycles[la.cycle]
            la.cooldown, lb.cooldown = def.cooldown, def.cooldown
            emit("life_bred", { a = a, b = b, cycle = la.cycle })
            return { ok = true }
        end,
    },
    entities = {
        owner = function(ref) return owners[ref] end,
        set_owner = function(ref, o) owners[ref] = o; return true end,
        relate = function(a, rel, b) relations[a .. "|" .. rel] = b end,
        relations = function(a, rel)
            local to = relations[a .. "|" .. rel]
            if to then return { { from = a, relation = rel, to = to } } end
            return {}
        end,
    },
}

function require(name)
    if loaded[name] == nil then
        local chunk = assert(loadfile(src .. name .. ".lua"))
        local result = chunk(name)
        loaded[name] = result == nil and true or result
    end
    return loaded[name]
end

local function run(seconds, dt)
    dt = dt or 0.1
    for _ = 1, math.floor(seconds / dt + 0.5) do
        for _, l in pairs(lives) do
            l.age = l.age + dt
            l.cooldown = math.max(0, l.cooldown - dt)
        end
        emit("tick", { dt = dt })
    end
end

math.randomseed(7)
dofile(src .. "main.lua")
local family = require("family")
local species = require("species")
emit("world_started", {})

-- Tester ----------------------------------------------------------------------------------------------------
print("Livsløp")
check("alle 11 landdyr har livssyklus", (function()
    local n = 0
    for _ in pairs(cycles) do n = n + 1 end
    return n == 11
end)())
local cow1 = spawn("nordic_animals:moose", 0, 64, 0)
local cow2 = spawn("nordic_animals:moose", 3, 64, 0)
local fish = spawn("nordic_animals:cod", 10, 50, 0)
run(2.5)
local l1 = tnx.life.get("mob:" .. cow1.uid)
check("naturlig spawnet elg får livssyklus som voksen", l1 and l1.stage == "adult")
check("torsk får ingen livssyklus", tnx.life.get("mob:" .. fish.uid) == nil)

print("Paring og fødsel")
calendar.season = "autumn"
run(30)
check("ingen unger utenfor yngletiden", #mobs == 3)
calendar.season = "spring"
local before = #mobs
for _ = 1, 30 do
    run(10)
    if #mobs > before then break end
end
check("to voksne elger nær hverandre får unge(r) om våren", #mobs > before)
run(2.5)
local calf
for _, m in ipairs(mobs) do
    if m.uid > fish.uid then calf = m end
end
local calf_life = calf and tnx.life.get("mob:" .. calf.uid)
check("ungen starter som unge (alder 0)", calf_life and calf_life.stage == "young" and calf_life.age < 5)
local mother_ref = calf and relations["mob:" .. calf.uid .. "|nordic_animals:mother"]
check("ungen har relasjonen mor til en av foreldrene",
    mother_ref == "mob:" .. cow1.uid or mother_ref == "mob:" .. cow2.uid)
check("foreldrene har ventetid etterpå", tnx.life.get("mob:" .. cow1.uid).cooldown > 0)
local count = #mobs
run(60)
check("ventetiden hindrer nye kull med en gang", #mobs == count)

print("Mor og unge")
local mother = mob_of(mother_ref)
check("ungen er liten ved fødselen", calf.scale < 0.6)
check("ungen følger mora (motorens follow)", calf.follow == mother_ref)
check("elgkalven har gjengjeldelse og angrep av", calf.off.retaliate and calf.off.attack_melee)
players[1] = { id = 1, x = calf.x + 1, y = calf.y, z = calf.z }
family.listed_at = -1
emit("mob_hurt", { uid = calf.uid, id = calf.id, x = calf.x, y = calf.y, z = calf.z, health = 10, cause = "player", player = 1 })
mother.x, mother.z = players[1].x - 1, players[1].z
family.listed_at = -1
run(1)
check("elgkua jager spilleren som skadet kalven", orders[mother.uid] and orders[mother.uid].kind == "steer"
    and orders[mother.uid].run)
check("elgkua slår spilleren", #damage_log > 0 and damage_log[1].player == 1 and damage_log[1].amount == 7
    and damage_log[1].cause == "nordic_animals.death.mother")

print("Hare-mor flykter")
local h1 = spawn("nordic_animals:hare", 100, 64, 0)
local h2 = spawn("nordic_animals:hare", 101, 64, 0)
run(2.5)
local n = #mobs
for _ = 1, 40 do
    run(10)
    if #mobs > n then break end
end
local leveret
for _, m in ipairs(mobs) do if m.id == "nordic_animals:hare" and m.uid > h2.uid then leveret = m end end
check("harene får unger", leveret ~= nil)
run(2.5)
if leveret then
    local hm = mob_of(relations["mob:" .. leveret.uid .. "|nordic_animals:mother"])
    players[1] = { id = 1, x = hm.x - 3, y = hm.y, z = hm.z }
    family.listed_at = -1
    emit("mob_hurt", { uid = leveret.uid, id = leveret.id, x = leveret.x, y = leveret.y, z = leveret.z, health = 2,
        cause = "player", player = 1 })
    run(0.5)
    check("hare-mora løper bort fra spilleren", orders[hm.uid] and orders[hm.uid].run and orders[hm.uid].x > hm.x)
end

print("Vokse opp og alderdom")
if calf then
    lives["mob:" .. calf.uid].age = species.get(calf.id).young / 2
    run(2.5)
    check("halvveis i ungdomstiden er ungen omtrent 0.75 stor", math.abs(calf.scale - 0.75) < 0.06)
    tnx.life.get("mob:" .. calf.uid)
    lives["mob:" .. calf.uid].age = species.get(calf.id).young + 1
    run(2.5)
    check("kalven blir voksen og slutter å følge mora", family.young[calf.uid] == nil and calf.follow == nil)
    check("voksen kalv har full størrelse og atferdene tilbake", calf.scale == 1 and not calf.off.retaliate
        and not calf.off.attack_melee)
    lives["mob:" .. calf.uid].age = species.get(calf.id).lifespan
    emit("life_ended", { ref = "mob:" .. calf.uid, cycle = calf.id, age = species.get(calf.id).lifespan })
    check("et dyr som når levetiden dør", mob_of("mob:" .. calf.uid) == nil)
end

print("Tetthet")
local wolves = {}
for i = 1, 6 do wolves[i] = spawn("nordic_animals:wolf", 300 + i, 64, 0) end
run(2.5)
local wn = #mobs
run(600)
check("ulver stopper å få unger ved taket (6 innen 32 blokker)", #mobs == wn)

print("Mating og tamdyr")
local g1 = spawn("nordic_animals:goat", 500, 64, 0)
local g2 = spawn("nordic_animals:goat", 502, 64, 0)
run(2.5)
calendar.season = "autumn"
local function use(m, item)
    for _, fn in ipairs(handlers.mob_used) do
        fn({ player = 1, uid = m.uid, id = m.id, item = item, count = 1, x = m.x, y = m.y, z = m.z })
    end
end
local goats = #mobs
use(g1, "base:wheat")
check("mat tas fra inventaret", taken[#taken] and taken[#taken].item == "base:wheat")
check("den som mater blir eier", owners["mob:" .. g1.uid] == "player:1")
check("én matet geit gir ingen unger", #mobs == goats)
use(g2, "base:apple")
check("to matede geiter får unger med en gang, også om høsten", #mobs > goats)
local kid = mobs[#mobs]
run(2.5)
local before_age = lives["mob:" .. kid.uid].age
use(kid, "base:wheat")
check("mat til en unge gjør den eldre", lives["mob:" .. kid.uid].age > before_age + 100)
use(g1, "base:wheat")
check("en geit med ventetid blir ikke klar", messages[#messages] == "nordic_animals.feed.not_ready")
use(g1, "")
check("tom hånd: geita følger eieren", g1.follow == "player:1")
use(g1, "")
check("tom hånd igjen: geita blir", g1.follow == nil)
use(g2, "base:raw_meat")
check("feil mat gjør ingenting", taken[#taken].item ~= "base:raw_meat")
local hare = spawn("nordic_animals:hare", 600, 64, 0)
local n_taken = #taken
use(hare, "base:wheat")
check("ville dyr uten food kan ikke mates", #taken == n_taken)

print(failures == 0 and "ALT OK" or (failures .. " FEIL"))
if failures > 0 then error(failures .. " feil", 0) end
