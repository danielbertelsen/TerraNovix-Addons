-- Vinteren: brunbjørnen ligger i hi (bytter slag til en sovende bjørn og tilbake om våren), og haren får vinterpels.
-- Årstiden leses fra kalenderen; i verdener uten årstider skjer ingenting. Sjekkes hvert annet sekund.
local BEAR, SLEEPING, HARE = "base:bear", "nordic_animals:sleeping_bear", "nordic_animals:hare"
local AWAKE_SECONDS = 120 -- så lenge en skadet bjørn holder seg våken
local bite = { damage = 6, range = 1.9, cooldown = 1.3, chase = 24, give_up = 12 } -- som basens bjørn
-- De brune boksene i harens parts (mobs.json), nummerert fra 1. Resten er alt lyst, eller øyne og snute. Core tar høyst 32.
local WINTER = {
    ["1"] = "#eceeed", ["2"] = "#eceeed", ["4"] = "#f7f8f7", ["5"] = "#eceeed", ["7"] = "#c6c8c8", ["8"] = "#eceeed",
    ["9"] = "#f7f8f7", ["11"] = "#f7f8f7", ["14"] = "#c6c8c8", ["17"] = "#c6c8c8", ["18"] = "#eceeed", ["20"] = "#c6c8c8",
    ["23"] = "#c6c8c8", ["24"] = "#eceeed", ["26"] = "#eceeed", ["27"] = "#c6c8c8", ["28"] = "#dfe1e0", ["29"] = "#eceeed",
    ["30"] = "#c6c8c8", ["31"] = "#dfe1e0", ["32"] = "#eceeed", ["33"] = "#c6c8c8", ["34"] = "#dfe1e0", ["35"] = "#eceeed",
    ["36"] = "#c6c8c8", ["37"] = "#dfe1e0",
}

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
        elseif m.id == HARE then
            local white = m.look ~= nil and m.look.colors ~= nil
            if winter ~= white then tnx.mobs.set_look(m.uid, winter and { colors = WINTER } or {}) end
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
