-- Felles tilstand for livsløp (life.lua) og mor og unge (mother.lua).
-- Alt her kan bygges opp igjen fra motoren (life.get og relasjonen mor), så ingenting lagres med tnx.data.
local M = {
    MOTHER = "nordic_animals:mother", -- relasjon fra ungen til mora
    young = {},      -- [uid ungen] = uid mora (bare mens ungen er i stadiet "young")
    newborn = {},    -- [uid] = uid mora, ungen er nettopp født og venter på life.start
    pending = {},    -- unger som er bestilt med mobs.spawn og ikke har kommet ennå
    mobs = {},       -- [uid] = siste rad fra mobs.list()
    listed_at = -1,
    now = 0,
}

function M.ref(uid)
    return "mob:" .. tostring(uid)
end

function M.uid_of(ref)
    return tonumber(type(ref) == "string" and ref:match("^mob:(%d+)$"))
end

function M.dist2(a, b)
    local dx, dz = a.x - b.x, a.z - b.z
    return dx * dx + dz * dz
end

-- Dyrene nær spillerne, høyst én gang per `max_age` sekunder (mobs.list er et øyeblikksbilde).
function M.list(max_age)
    if M.listed_at >= 0 and M.now - M.listed_at < (max_age or 0.25) then return M.mobs end
    local by_uid = {}
    for _, mob in ipairs(tnx.mobs.list()) do by_uid[mob.uid] = mob end
    M.mobs, M.listed_at = by_uid, M.now
    return by_uid
end

function M.forget(uid)
    M.young[uid], M.newborn[uid] = nil, nil
    M.mobs[uid] = nil
end

function M.reset()
    M.young, M.newborn, M.pending, M.mobs = {}, {}, {}, {}
    M.listed_at, M.now = -1, 0
end

-- Kaller et tnx-kall som kan feile når dyret nettopp er borte; gir nil i stedet for å stoppe addonen.
function M.try(fn, ...)
    local ok, result = pcall(fn, ...)
    if ok then return result end
    return nil
end

return M
