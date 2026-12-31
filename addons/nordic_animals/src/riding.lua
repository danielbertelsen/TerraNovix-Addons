-- Sal og tøyler: eieren setter en sal på en tam villrein, hjort eller elg (høyreklikk med salen) og rir den med tøylene i hånden.
-- Alt er vanlig API: mob_used, seats.sit (drive) og key_pressed. Salen lagres på dyret (mobs.set_data).
-- Salen synes: modellene har den gjennomsiktig (verktoy/pattedyr.py), og dyret har et "produkt" `saddle` i `life` som bytter
-- inn teksturen når det står tomt (mobs.json og main.lua). 0 = sal på, 1 = uten.
-- Høyden på setet, der rytteren sitter (uten den havner rytteren oppå hodet).
local rideable = { ["nordic_animals:reindeer"] = 1.08, ["nordic_animals:red_deer"] = 1.22, ["base:moose"] = 1.77 }
local saddle, reins = "nordic_animals:saddle", "nordic_animals:reins"

local function say(player, key) pcall(tnx.players.message, player, key, {}) end

local function show_saddle(uid, on) tnx.mobs.set_life(uid, { products = { saddle = on and 0 or 1 } }) end

-- En unge begynner uten "produkter", så den ville hatt sal på når den ble voksen.
tnx.on("mob_grown", function(e)
    if rideable[e.id] then show_saddle(e.uid, e.data ~= nil and e.data.nordic_animals_saddle == true) end
end)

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
        show_saddle(e.uid, true)
        tnx.inventory.take(e.player, saddle, 1)
        say(e.player, "mod.nordic_animals.saddled")
    elseif not saddled then
        say(e.player, "mod.nordic_animals.not_saddled")
    else
        tnx.seats.sit("player:" .. e.player, "mob:" .. e.uid, { tag = "nordic_animals", drive = true, offset = { 0, rideable[e.id] * (e.scale or 1), 0 } })
    end
end)

-- Motoren styrer dyret selv fra tastene og blikket (drive, API 1.186): fram dit rytteren ser, til siden, løp med sprint.
-- Y (kan endres under Kontroller) får dyret til å grynte. H er spisetasten i core.
tnx.register_key({ id = "grunt", key = "Y", text = "mod.nordic_animals.key_grunt" })
tnx.on("key_pressed", function(e)
    if e.key ~= "grunt" then return end
    local seat = tnx.seats.get("player:" .. e.player)
    if not seat or seat.tag ~= "nordic_animals" or seat.kind ~= "entity" then return end
    local uid = tonumber(tostring(seat.entity):sub(5))
    for _, m in ipairs(tnx.mobs.list()) do
        if m.uid == uid then
            pcall(tnx.play_sound, "nordic_animals:goat_idle", m.x, m.y, m.z, 0.8, 0.6)
            return
        end
    end
end)
