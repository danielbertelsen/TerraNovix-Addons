-- Livsløp per art: hvor lenge ungene er unge, når arten får unger, hvor mange og hvor tett.
-- Tidene er sekunder i spillet (ett døgn er 1200 s med standard dagslengde).
-- `seasons` er årstidene arten får unger i (nil = hele året). `cap` er høyst så mange av arten innen 32 blokker
-- før de slutter å få unger. `defend` gjelder mødre som går til angrep når ungen blir skadet.
-- `food` er det dyret kan mates med (høyreklikk): voksne blir parringsklare, unger vokser fortere, og dyret får eier.
-- `off_young` er atferder som er slått av mens dyret er unge (en valp jakter ikke).
local DAY = 1200

local species = {
    fox        = { young = 1.5 * DAY, litter = { 1, 3 }, seasons = { "spring" },           cap = 5 },
    hare       = { young = 0.75 * DAY, litter = { 1, 3 }, seasons = { "spring", "summer" }, cap = 7 },
    red_deer   = { young = 2 * DAY,   litter = { 1, 1 }, seasons = { "spring" },           cap = 7 },
    goat       = { young = 1.5 * DAY, litter = { 1, 2 }, seasons = { "spring", "summer" }, cap = 7,
                   food = { "base:wheat", "base:apple" } },
    cat        = { young = 1 * DAY,   litter = { 1, 3 },                                    cap = 5,
                   food = { "base:raw_meat", "base:cooked_meat" } },
    dog        = { young = 1.25 * DAY, litter = { 1, 3 },                                   cap = 5,
                   food = { "base:raw_meat", "base:cooked_meat" } },
    squirrel   = { young = 0.75 * DAY, litter = { 1, 2 }, seasons = { "spring", "summer" }, cap = 5 },
    reindeer   = { young = 2 * DAY,   litter = { 1, 1 }, seasons = { "spring" },           cap = 12,
                   food = { "base:wheat", "base:apple" } },
    wolf       = { young = 2 * DAY,   litter = { 1, 3 }, seasons = { "spring" },           cap = 6,
                   defend = { damage = 4, range = 1.9, cooldown = 1.25 }, off_young = { "hunt" } },
    polar_bear = { young = 3 * DAY,   litter = { 1, 2 }, seasons = { "winter" },           cap = 3,
                   defend = { damage = 7, range = 2.6, cooldown = 1.55 }, off_young = { "attack_melee" } },
    moose      = { young = 2 * DAY,   litter = { 1, 2 }, seasons = { "spring" },           cap = 5,
                   defend = { damage = 7, range = 1.9, cooldown = 1.35 }, off_young = { "retaliate", "attack_melee" } },
}

local M = { DAY = DAY, by_id = {},
    YOUNG_SCALE = 0.5,  -- størrelsen ved fødselen; ungen vokser jevnt til 1 som voksen
}

for name, s in pairs(species) do
    s.id = "nordic_animals:" .. name
    s.cycle = s.id                       -- én livssyklus per art: bare samme art får unger sammen
    s.old = s.old or 20 * DAY            -- gammel fra denne alderen
    s.lifespan = s.lifespan or 30 * DAY  -- dør av alderdom her
    s.cooldown = s.cooldown or 2 * DAY   -- mellom hvert kull
    s.off_young = s.off_young or {}
    if s.food then
        s.eats = {}
        for _, item in ipairs(s.food) do s.eats[item] = true end
    end
    M.by_id[s.id] = s
end

-- Størrelsen en unge skal ha ved denne alderen (1 for voksne).
function M.scale_at(s, age)
    if age >= s.young then return 1 end
    return M.YOUNG_SCALE + (1 - M.YOUNG_SCALE) * age / s.young
end

function M.get(id)
    return M.by_id[id]
end

function M.in_season(s, calendar)
    if not calendar then return false end
    if not s.seasons or calendar.seasons == false then return true end
    for _, season in ipairs(s.seasons) do
        if season == calendar.season then return true end
    end
    return false
end

return M
