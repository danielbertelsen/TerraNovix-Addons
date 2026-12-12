-- Mor og unge: når ungen blir skadet, går en mor av en forsvarsart (ulv, isbjørn, elg) til angrep på den som
-- gjorde det. Andre mødre flykter, og ungene følger etter (motorens follow).
local species = require("species")
local family = require("family")
local herd = require("reindeer_herd")

local defend_seconds = 10  -- så lenge mora jager angriperen
local defend_radius = 24   -- lenger unna gir hun opp
local flee_seconds = 6
local update_every = 0.25

local defending = {}       -- [uid mora] = { player | mob, until_time, cooldown, s }
local fleeing = {}         -- [uid mora] = { dx, dz, until_time }
local elapsed = 0

-- Ungen følger mora med motorens `follow` (API 1.105, se life.lua). Atferden under er bare plassen i `behaviors`
-- der ordrene fra mobs.steer (forsvar og flukt her, flokken i reindeer_herd.lua) virker; den svarer aldri på mob_think.
tnx.register_behavior({ id = "nordic_animals:family", interval = 5 })

local function attacker_of(e, mobs)
    if e.cause == "player" and e.player and e.player > 0 then
        for _, p in ipairs(tnx.players.list()) do
            if p.id == e.player then return { player = p.id, x = p.x, y = p.y, z = p.z } end
        end
    elseif e.cause == "mob" and e.attacker_uid then
        local m = mobs[e.attacker_uid]
        if m then return { mob = m.uid, x = m.x, y = m.y, z = m.z } end
    end
end

tnx.on("mob_hurt", function(e)
    if e.health <= 0 or (e.cause ~= "player" and e.cause ~= "mob") then return end
    local mother_uid = family.young[e.uid]
    if not mother_uid then return end
    local mobs = family.list(0)
    local mother = mobs[mother_uid]
    local s = mother and species.get(mother.id)
    if not s then return end
    local threat = attacker_of(e, mobs)
    if not threat or threat.mob == mother_uid then return end
    if s.defend then
        defending[mother_uid] = { player = threat.player, mob = threat.mob, s = s,
            until_time = family.now + defend_seconds, cooldown = 0 }
        fleeing[mother_uid] = nil
    elseif mother.id == "nordic_animals:reindeer" and herd.scare(mother, threat) then
        -- flokken flykter samlet, og ungen løper etter mora
    else
        local dx, dz = mother.x - threat.x, mother.z - threat.z
        local len = math.sqrt(dx * dx + dz * dz)
        if len < 0.01 then dx, dz, len = 1, 0, 1 end
        fleeing[mother_uid] = { dx = dx / len, dz = dz / len, until_time = family.now + flee_seconds }
    end
end)

local function target_of(job, mobs)
    if job.player then
        for _, p in ipairs(tnx.players.list()) do
            if p.id == job.player then return p end
        end
    elseif job.mob then
        return mobs[job.mob]
    end
end

local function step_defend(uid, job, mother, mobs, dt)
    local target = target_of(job, mobs)
    if not target or family.now > job.until_time or (target.frame or 0) ~= (mother.frame or 0)
        or family.dist2(mother, target) > defend_radius * defend_radius then
        defending[uid] = nil
        return
    end
    tnx.mobs.steer(uid, target.x, target.z, true, 0.5)
    job.cooldown = job.cooldown - dt
    local reach = job.s.defend.range + 0.5
    if job.cooldown <= 0 and family.dist2(mother, target) <= reach * reach then
        job.cooldown = job.s.defend.cooldown
        if job.player then
            tnx.players.damage(job.player, job.s.defend.damage, "nordic_animals.death.mother")
        else
            tnx.mobs.damage(job.mob, job.s.defend.damage)
        end
    end
end

tnx.on("tick", function(e)
    if next(defending) == nil and next(fleeing) == nil then return end
    elapsed = elapsed + e.dt
    if elapsed < update_every then return end
    local dt = elapsed
    elapsed = 0
    local mobs = family.list(0)
    for uid, job in pairs(defending) do
        local mother = mobs[uid]
        if mother then step_defend(uid, job, mother, mobs, dt) else defending[uid] = nil end
    end
    for uid, job in pairs(fleeing) do
        local mother = mobs[uid]
        if not mother or family.now > job.until_time then
            fleeing[uid] = nil
        else
            tnx.mobs.steer(uid, mother.x + 12 * job.dx, mother.z + 12 * job.dz, true, 0.5)
        end
    end
end)

tnx.on("mob_killed", function(e)
    defending[e.uid], fleeing[e.uid] = nil, nil
end)

local function reset()
    defending, fleeing, elapsed = {}, {}, 0
end
tnx.on("world_started", reset)
tnx.on("world_stopping", reset)
