-- Tamdyr. Mating, paring og vekst gjør motoren (`life` i mobs.json, API 1.165); maten gir hendelsen mob_fed.
--   mat                 melding om hva maten gjorde (klar for unger, ungen vokste, venter)
--   første mat          spilleren blir eier (entities.set_owner) hvis dyret ikke har eier
--   tom hånd            eieren slår «følg meg» av og på (mob_used)
-- Gjelder dyrene med `food` i `life` (geit, villrein, hund og katt).
local TAME = {
    ["nordic_animals:goat"] = true,
    ["nordic_animals:reindeer"] = true,
    ["nordic_animals:dog"] = true,
    ["nordic_animals:cat"] = true,
}

local function tell(player, key)
    tnx.players.message(player, "nordic_animals.feed." .. key, {})
end

local function owner_of(uid)
    local ok, owner = pcall(tnx.entities.owner, "mob:" .. uid)
    if ok then return owner end
end

tnx.on("mob_fed", function(e)
    if not TAME[e.id] or not e.player or e.player <= 0 then return end
    if not owner_of(e.uid) then
        pcall(tnx.entities.set_owner, "mob:" .. e.uid, "player:" .. e.player)
        tell(e.player, "owned")
    end
    local said = { love = "love", grow = "grow", wait = "not_ready" }
    if said[e.what] then tell(e.player, said[e.what]) end
end)

tnx.on("mob_used", function(e)
    if not TAME[e.id] or (e.item ~= nil and e.item ~= "") then return end
    local me = "player:" .. e.player
    if owner_of(e.uid) ~= me then return end
    local following = false
    for _, mob in ipairs(tnx.mobs.list()) do
        if mob.uid == e.uid then following = mob.follow == me break end
    end
    if following then
        tnx.mobs.follow(e.uid, nil)
        tell(e.player, "stay")
    else
        tnx.mobs.follow(e.uid, me, { distance = 2.5, max = 48, run = true })
        tell(e.player, "follow")
    end
end)
