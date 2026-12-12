-- Livsløp og avkom: hver art har en livssyklus (unge, voksen, gammel), voksne av samme art som er friske og nær
-- hverandre får unger i yngletiden, og ungen fødes ved mora med relasjonen mor. Motoren teller alderen (life.*);
-- addonen avgjør når de parer seg og setter ungen i verden.
local species = require("species")
local family = require("family")

local scan_every = 2        -- sekunder mellom hver gjennomgang av dyrene (livssyklus, unge)
local breed_every = 10      -- sekunder mellom hvert paringsforsøk
local partner_radius = 8    -- hvor nær to voksne må være
local crowd_radius = 32     -- tettheten telles innenfor dette
local breed_chance = 0.35   -- sjanse per par og forsøk, så ikke alle får unger samtidig
local min_health = 0.75     -- andel av full helse som trengs for å pare seg
local max_births = 3        -- høyst så mange kull per forsøk i hele verden
local MOTHER_KEY = "nordic_animals_mother" -- data på ungen: mora sin uid (mobs.set_data, API 1.105)

local scan_left, breed_left = 0, breed_every
local M = {}

tnx.register_relation({ id = family.MOTHER, single = true })

for _, s in pairs(species.by_id) do
    tnx.register_life_cycle({
        id = s.cycle,
        stages = { { id = "young", age = 0 }, { id = "adult", age = s.young }, { id = "old", age = s.old } },
        lifespan = s.lifespan,
        fertile = { "adult" },
        cooldown = s.cooldown,
    })
end

-- En unge: liten, følger mora og har atferdene i `off_young` slått av. Motoren lagrer alt dette med dyret.
local function make_young(mob, s, mother)
    for _, what in ipairs(s.off_young) do tnx.mobs.set_behavior(mob.uid, what, false) end
    if mother then tnx.mobs.follow(mob.uid, mother) end
end

-- Ungen er voksen: full størrelse, slutter å følge mora og får atferdene tilbake.
local function grow_up(mob, s)
    if (mob.scale or 1) < 1 then tnx.mobs.set_scale(mob.uid, 1) end
    local mother = mob.data and mob.data[MOTHER_KEY]
    if mother and mob.follow == family.ref(mother) then tnx.mobs.follow(mob.uid, nil) end
    if mob.off then
        for _, what in ipairs(s.off_young) do
            for _, off in ipairs(mob.off) do
                if off == what then tnx.mobs.set_behavior(mob.uid, what, true) end
            end
        end
    end
end

-- Et dyr uten livssyklus får en: en nyfødt begynner på 0 og får mora si, andre (naturlig spawnet) er voksne.
local function start_life(mob, s)
    local ref = family.ref(mob.uid)
    local mother = family.newborn[mob.uid]
    if mother then
        family.newborn[mob.uid] = nil
        if not family.try(tnx.life.start, ref, s.cycle, 0) then return end
        if family.mobs[mother] then family.try(tnx.entities.relate, ref, family.MOTHER, family.ref(mother)) end
        family.young[mob.uid] = mother
        make_young(mob, s, mother)
    else
        local age = s.young + math.random() * (s.old - s.young) * 0.6
        family.try(tnx.life.start, ref, s.cycle, age)
    end
end

-- Ungen og mora henne, bygd opp fra motoren (etter omstart eller når ungen kommer tilbake i nærheten),
-- og størrelsen etter alderen.
local function refresh_young(mob, info, s)
    if info.stage ~= "young" then
        if family.young[mob.uid] ~= nil or (mob.scale or 1) < 1 then grow_up(mob, s) end
        family.young[mob.uid] = nil
        return
    end
    local scale = species.scale_at(s, info.age)
    if math.abs(scale - (mob.scale or 1)) >= 0.05 then tnx.mobs.set_scale(mob.uid, scale) end
    if family.young[mob.uid] then return end
    local mother = mob.data and tonumber(mob.data[MOTHER_KEY])
    if not mother then
        local links = family.try(tnx.entities.relations, family.ref(mob.uid), family.MOTHER, "out")
        mother = links and links[1] and family.uid_of(links[1].to)
    end
    family.young[mob.uid] = mother or false
end

local function scan()
    local mobs = family.list(0)
    for uid in pairs(family.young) do
        if not mobs[uid] then family.young[uid] = nil end
    end
    for uid, mob in pairs(mobs) do
        local s = species.get(mob.id)
        if s then
            local info = family.try(tnx.life.get, family.ref(uid))
            if not info then
                start_life(mob, s)
            else
                refresh_young(mob, info, s)
            end
        end
    end
end

local function crowded(s, mob, mobs)
    local n, r2 = 0, crowd_radius * crowd_radius
    for _, other in pairs(mobs) do
        if other.id == s.id and (other.frame or 0) == (mob.frame or 0) and family.dist2(other, mob) <= r2 then
            n = n + 1
        end
    end
    return n >= s.cap
end

function M.ready(mob)
    if (mob.max_health or 0) > 0 and mob.health < mob.max_health * min_health then return false end
    local info = family.try(tnx.life.get, family.ref(mob.uid))
    return info and info.fertile and (info.cooldown or 0) <= 0 and not info.ended
end

-- Par voksne av samme art som er nær hverandre. Hvert dyr er med i høyst ett par per forsøk.
local function try_breeding()
    local calendar = tnx.calendar.get()
    local mobs = family.list(0)
    local taken, births = {}, 0
    local uids = {}
    for uid in pairs(mobs) do uids[#uids + 1] = uid end
    table.sort(uids)
    for _, uid in ipairs(uids) do
        if births >= max_births then return end
        local a = mobs[uid]
        local s = species.get(a.id)
        if s and not taken[uid] and species.in_season(s, calendar) and M.ready(a) and not crowded(s, a, mobs) then
            local r2 = partner_radius * partner_radius
            for _, other_uid in ipairs(uids) do
                local b = mobs[other_uid]
                if other_uid ~= uid and not taken[other_uid] and b.id == a.id and (b.frame or 0) == (a.frame or 0)
                    and family.dist2(a, b) <= r2 and M.ready(b) then
                    taken[uid], taken[other_uid] = true, true
                    if math.random() < breed_chance then
                        local result = family.try(tnx.life.breed, family.ref(uid), family.ref(other_uid))
                        if result and result.ok then births = births + 1 end
                    end
                    break
                end
            end
        end
    end
end

-- Foreldrene er godtatt: mora (den første av de to) får ungene ved seg.
tnx.on("life_bred", function(e)
    local s = species.get(e.cycle)
    local mother_uid = family.uid_of(e.a)
    local mother = s and mother_uid and family.list(0)[mother_uid]
    if not mother then return end
    local count = math.random(s.litter[1], s.litter[2])
    for i = 1, count do
        local angle = (i / count) * 2 * math.pi
        local x, z = mother.x + 0.6 * math.cos(angle), mother.z + 0.6 * math.sin(angle)
        tnx.mobs.spawn(s.id, { x = x, y = mother.y, z = z, frame = mother.frame or 0 },
            { scale = species.YOUNG_SCALE, data = { [MOTHER_KEY] = mother_uid } })
    end
end)

-- Ungen kommer med mora sin uid i data (fra vår egen mobs.spawn), og får livssyklusen i neste gjennomgang.
tnx.on("mob_spawned", function(e)
    if e.mod ~= "nordic_animals" or not species.get(e.id) then return end
    local mother = e.data and tonumber(e.data[MOTHER_KEY])
    if mother then family.newborn[e.uid] = mother end
end)

tnx.on("mob_removed", function(e)
    family.forget(e.uid)
end)

tnx.on("life_ended", function(e)
    local uid = family.uid_of(e.ref)
    if uid and species.get(e.cycle) then tnx.mobs.kill(uid) end
end)

tnx.on("mob_killed", function(e)
    family.forget(e.uid)
end)

tnx.on("tick", function(e)
    family.now = family.now + e.dt
    scan_left = scan_left - e.dt
    breed_left = breed_left - e.dt
    if scan_left > 0 and breed_left > 0 then return end
    if scan_left <= 0 then
        scan_left = scan_every
        scan()
    end
    if breed_left <= 0 then
        breed_left = breed_every
        try_breeding()
    end
end)

local function reset()
    family.reset()
    scan_left, breed_left = 0, breed_every
end
tnx.on("world_started", reset)
tnx.on("world_stopping", reset)

return M
