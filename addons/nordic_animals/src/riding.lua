-- Sal og tøyler: eieren setter en sal på en tam villrein (høyreklikk med salen) og rir den med tøylene i hånden.
-- Alt er vanlig API: mob_used, seats.sit, seat_input og mobs.steer. Salen lagres på dyret (mobs.set_data).
local rideable = { ["nordic_animals:reindeer"] = true }
local saddle, reins = "nordic_animals:saddle", "nordic_animals:reins"

local function say(player, key) pcall(tnx.players.message, player, key, {}) end

local function owned_by(uid, player)
    local ok, owner = pcall(tnx.entities.owner, "mob:" .. uid)
    return ok and owner == "player:" .. player
end

tnx.on("mob_used", function(e)
    if e.item ~= saddle and e.item ~= reins then
        return
    end
    if not rideable[e.id] then
        if e.item == saddle then say(e.player, "mod.nordic_animals.cannot") end
        return
    end
    if not owned_by(e.uid, e.player) then
        return say(e.player, "mod.nordic_animals.not_owner")
    end
    local saddled = e.data ~= nil and e.data.nordic_animals_saddle == true
    if e.item == saddle then
        if saddled then return end
        tnx.mobs.set_data(e.uid, "nordic_animals_saddle", true)
        tnx.inventory.take(e.player, saddle, 1)
        say(e.player, "mod.nordic_animals.saddled")
    elseif not saddled then
        say(e.player, "mod.nordic_animals.not_saddled")
    else
        tnx.seats.sit("player:" .. e.player, "mob:" .. e.uid, { tag = "nordic_animals" })
    end
end)

local function look_of(player)
    for _, p in ipairs(tnx.players.list()) do
        if p.id == player then return p end
    end
end

-- Fram styrer dyret dit rytteren ser; snik går av (seats.sit sneak_leaves).
tnx.on("seat_input", function(e)
    if e.kind ~= "entity" or not tostring(e.entity):find("^mob:") or e.forward <= 0.1 then
        return
    end
    local p = look_of(e.player)
    if p and p.look then
        pcall(tnx.mobs.steer, tonumber(e.entity:sub(5)), p.x + p.look.x * 6, p.z + p.look.z * 6, e.sprint, 1)
    end
end)
