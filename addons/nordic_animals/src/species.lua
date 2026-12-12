-- Livsløp per art: hvor lenge ungene er unge, når arten får unger, hvor mange og hvor tett.
-- Tidene er sekunder i spillet (ett døgn er 1200 s med standard dagslengde).
-- `seasons` er årstidene arten får unger i (nil = hele året). `cap` er høyst så mange av arten innen 32 blokker
-- før de slutter å få unger. `defend` gjelder mødre som går til angrep når ungen blir skadet.
local DAY = 1200

local species = {
    fox        = { young = 1.5 * DAY, litter = { 1, 3 }, seasons = { "spring" },           cap = 5 },
    hare       = { young = 0.75 * DAY, litter = { 1, 3 }, seasons = { "spring", "summer" }, cap = 7 },
    red_deer   = { young = 2 * DAY,   litter = { 1, 1 }, seasons = { "spring" },           cap = 7 },
    goat       = { young = 1.5 * DAY, litter = { 1, 2 }, seasons = { "spring", "summer" }, cap = 7 },
    cat        = { young = 1 * DAY,   litter = { 1, 3 },                                    cap = 5 },
    dog        = { young = 1.25 * DAY, litter = { 1, 3 },                                   cap = 5 },
    squirrel   = { young = 0.75 * DAY, litter = { 1, 2 }, seasons = { "spring", "summer" }, cap = 5 },
    reindeer   = { young = 2 * DAY,   litter = { 1, 1 }, seasons = { "spring" },           cap = 12 },
    wolf       = { young = 2 * DAY,   litter = { 1, 3 }, seasons = { "spring" },           cap = 6,
                   defend = { damage = 4, range = 1.9, cooldown = 1.25 } },
    polar_bear = { young = 3 * DAY,   litter = { 1, 2 }, seasons = { "winter" },           cap = 3,
                   defend = { damage = 7, range = 2.6, cooldown = 1.55 } },
    moose      = { young = 2 * DAY,   litter = { 1, 2 }, seasons = { "spring" },           cap = 5,
                   defend = { damage = 7, range = 1.9, cooldown = 1.35 } },
}

local M = { DAY = DAY, by_id = {} }

for name, s in pairs(species) do
    s.id = "nordic_animals:" .. name
    s.cycle = s.id                       -- én livssyklus per art: bare samme art får unger sammen
    s.old = s.old or 20 * DAY            -- gammel fra denne alderen
    s.lifespan = s.lifespan or 30 * DAY  -- dør av alderdom her
    s.cooldown = s.cooldown or 2 * DAY   -- mellom hvert kull
    M.by_id[s.id] = s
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
