-- Mating og tamdyr (høyreklikk på dyret, hendelsen mob_used fra API 1.105). Gjelder artene med `food` i species.lua
-- (geit, villrein, hund og katt):
--   mat til en voksen   dyret blir parringsklart i 30 s; to klare av samme art innen 8 blokker får unger med en gang
--                       (uansett årstid og tetthet, men ikke med ventetid eller lav helse)
--   mat til en unge     ungen blir eldre med en tidel av ungdomstiden
--   første mat          spilleren blir eier (entities.set_owner) hvis dyret ikke har eier
--   tom hånd            eieren slår «følg meg» av og på
local species = require("species")
local family = require("family")
local life = require("life")

local love_seconds = 30
local partner_radius = 8
local grow_share = 0.1      -- andel av ungdomstiden en matbit gir

local love = {}             -- [uid] = tidspunkt (family.now) da dyret ikke lenger er klart

local function tell(player, key, args)
    tnx.players.message(player, "nordic_animals.feed." .. key, args or {})
end

local function owner_of(uid)
    return family.try(tnx.entities.owner, family.ref(uid))
end

-- Finn en annen parringsklar voksen av samme art og la dem få unger.
local function try_mate(mob, s)
    local mobs = family.list(0)
    local r2 = partner_radius * partner_radius
    for uid, other in pairs(mobs) do
        if uid ~= mob.uid and other.id == mob.id and (love[uid] or -1) > family.now
            and (other.frame or 0) == (mob.frame or 0) and family.dist2(other, mob) <= r2 and life.ready(other) then
            local result = family.try(tnx.life.breed, family.ref(mob.uid), family.ref(uid))
            if result and result.ok then
                love[mob.uid], love[uid] = nil, nil
                return true
            end
        end
    end
    return false
end

local function feed(e, mob, s)
    tnx.inventory.take(e.player, e.item, 1)
    local ref = family.ref(e.uid)
    if not owner_of(e.uid) then
        family.try(tnx.entities.set_owner, ref, "player:" .. e.player)
        tell(e.player, "owned")
    end
    local info = family.try(tnx.life.get, ref)
    if not info then return end
    if info.stage == "young" then
        family.try(tnx.life.set_age, ref, math.min(info.age + s.young * grow_share, s.young))
        tell(e.player, "grow")
    elseif not life.ready(mob) then
        tell(e.player, "not_ready")
    else
        love[e.uid] = family.now + love_seconds
        if try_mate(mob, s) then tell(e.player, "bred") else tell(e.player, "love") end
    end
end

local function toggle_follow(e, mob)
    local me = "player:" .. e.player
    if owner_of(e.uid) ~= me then return end
    if mob.follow == me then
        tnx.mobs.follow(e.uid, nil)
        tell(e.player, "stay")
    else
        tnx.mobs.follow(e.uid, me, { distance = 2.5, max = 48, run = true })
        tell(e.player, "follow")
    end
end

tnx.on("mob_used", function(e)
    local s = species.get(e.id)
    if not s or not s.eats then return end
    local mob = family.list(0)[e.uid]
    if not mob then return end
    if e.item ~= nil and s.eats[e.item] then
        feed(e, mob, s)
    elseif e.item == nil or e.item == "" then
        toggle_follow(e, mob)
    end
end)

tnx.on("mob_killed", function(e) love[e.uid] = nil end)
tnx.on("mob_removed", function(e) love[e.uid] = nil end)

local function reset() love = {} end
tnx.on("world_started", reset)
tnx.on("world_stopping", reset)
