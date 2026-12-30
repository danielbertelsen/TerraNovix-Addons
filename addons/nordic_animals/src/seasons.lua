-- Vinteren: brunbjørnen ligger i hi (bytter slag til en sovende bjørn og tilbake om våren), og haren får vinterpels (også
-- et eget slag, siden en modell ikke kan få nye farger).
-- Årstiden leses fra kalenderen; i verdener uten årstider skjer ingenting. Sjekkes hvert annet sekund.
local BEAR, SLEEPING = "base:bear", "nordic_animals:sleeping_bear"
local HARE, WHITE = "nordic_animals:hare", "nordic_animals:winter_hare"
local AWAKE_SECONDS = 120 -- så lenge en skadet bjørn holder seg våken
local bite = { damage = 6, range = 1.9, cooldown = 1.3, chase = 24, give_up = 12 } -- som basens bjørn

local awake = {} -- bjørnens uid -> sekunder igjen
local elapsed = 0

local function update(dt)
    local calendar = tnx.calendar.get()
    if not calendar then return end
    local winter = calendar.season == "winter"
    for uid, left in pairs(awake) do
        awake[uid] = left > dt and left - dt or nil
    end
    for _, m in ipairs(tnx.mobs.list()) do
        if m.id == BEAR and winter and not awake[m.uid] then
            tnx.mobs.set_type(m.uid, SLEEPING)
        elseif m.id == SLEEPING and not winter then
            tnx.mobs.set_type(m.uid, BEAR)
        elseif m.id == HARE and winter then
            tnx.mobs.set_type(m.uid, WHITE)
        elseif m.id == WHITE and not winter then
            tnx.mobs.set_type(m.uid, HARE)
        end
    end
end

tnx.on("world_started", function() awake, elapsed = {}, 0 end)

tnx.on("tick", function(e)
    elapsed = elapsed + e.dt
    if elapsed < 2 then return end
    update(elapsed)
    elapsed = 0
end)

-- Slår noen en sovende bjørn, våkner den og går til angrep.
tnx.on("mob_hurt", function(e)
    if e.id == BEAR then awake[e.uid] = AWAKE_SECONDS end
    if e.id ~= SLEEPING then return end
    awake[e.uid] = AWAKE_SECONDS
    tnx.mobs.set_type(e.uid, BEAR)
    if (e.player or 0) > 0 then
        tnx.mobs.attack(e.uid, "player:" .. e.player, bite)
    elseif e.attacker_uid then
        tnx.mobs.attack(e.uid, e.attacker_uid, bite)
    end
end)
