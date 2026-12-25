-- En temmet, voksen hund som følger eieren, angriper dyret som skader eieren, hunden selv, eller som eieren slår.
-- Følgingen er motorens (life.tame). Dyr med eier, NPC-er og spillere angripes aldri, og en hund som er bedt om å bli, blir.
local DOG = "nordic_animals:dog"
local CALL_RANGE = 24    -- så langt fra målet hører hunden etter
local ATTACKER_RANGE = 8 -- så nær spilleren må dyret som slo, stå
local bite = { damage = 4, range = 1.4, cooldown = 1, chase = 20, give_up = 25 }
local busy = {}          -- hundens uid -> true mens den angriper, så den fullfører før den bytter mål

local function distance2(a, b)
    local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
    return dx * dx + dy * dy + dz * dz
end

local function same_world(a, b) return (a.frame or 0) == (b.frame or 0) end

local function send_dogs(owner, foe, mobs)
    if foe.npc or foe.ent or tnx.entities.owner("mob:" .. foe.uid) then return end
    for _, m in ipairs(mobs) do
        local life = m.id == DOG and not busy[m.uid] and m.life
        if life and life.owner == owner and not life.stay and not life.baby
            and same_world(m, foe) and distance2(m, foe) <= CALL_RANGE * CALL_RANGE then
            busy[m.uid] = tnx.mobs.attack(m.uid, foe.uid, bite) and true or nil
        end
    end
end

local function find(mobs, uid)
    for _, m in ipairs(mobs) do
        if m.uid == uid then return m end
    end
end

-- Lytter bare (svarer aldri). Hendelsen sier hvilket slag som slo, ikke hvilket dyr, så det nærmeste av slaget er målet.
tnx.on("before_player_damage", function(e)
    if e.cause ~= "mob" or not e.attacker_id then return end
    local player
    for _, p in ipairs(tnx.players.list()) do
        if p.id == e.player then player = p end
    end
    if not player then return end
    local mobs = tnx.mobs.list()
    local foe, best = nil, ATTACKER_RANGE * ATTACKER_RANGE
    for _, m in ipairs(mobs) do
        if m.id == e.attacker_id and same_world(m, player) and distance2(m, player) <= best then
            foe, best = m, distance2(m, player)
        end
    end
    if foe then send_dogs("player:" .. e.player, foe, mobs) end
end)

tnx.on("mob_hurt", function(e)
    if (e.player or 0) > 0 then
        send_dogs("player:" .. e.player, e, tnx.mobs.list())
    elseif e.id == DOG and e.attacker_uid then
        local mobs = tnx.mobs.list()
        local dog, foe = find(mobs, e.uid), find(mobs, e.attacker_uid)
        if dog and foe and dog.life and dog.life.owner then send_dogs(dog.life.owner, foe, mobs) end
    end
end)

local function done(e) busy[e.uid] = nil end
tnx.on("mob_attack_ended", function(e)
    done(e)
    -- Følgingen etter temming slipper etter 32 blokker, og en jakt kan ende lenger unna enn det.
    local dog = find(tnx.mobs.list(), e.uid)
    if dog and dog.id == DOG and dog.life and dog.life.owner and not dog.life.stay then
        tnx.mobs.follow(dog.uid, dog.life.owner, { distance = 3, max = 128, run = true })
    end
end)
tnx.on("mob_killed", done)
tnx.on("mob_removed", done)
