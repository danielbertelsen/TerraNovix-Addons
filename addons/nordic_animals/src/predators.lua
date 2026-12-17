-- Rovdyr og byttedyr (punkt 4).
--   * Ulveflokk: voksne ulver innen PACK_RADIUS av hverandre jakter sammen. Er ingen av dem i et angrep, velger flokken
--     ett bytte innen HUNT_RADIUS: unger først, så det svakeste (minst helse i forhold til full). En voksen elg tas bare
--     av en flokk på minst MOOSE_PACK. Alle i flokken angriper det samme byttet (mobs.attack).
--   * Mette rovdyr: når en ulv eller rev dreper et dyr, slutter den (og ulvene rundt) å jakte i SATED_SECONDS
--     (mobs.set_behavior "hunt" av).
--   * Reven jakter hare, rype og høne og ulven unngår bjørn og isbjørn: det står i `behaviors` i mobs.json.
local M = {}

M.WOLF = "nordic_animals:wolf"
M.FOX = "nordic_animals:fox"
M.PREY = {
    ["nordic_animals:hare"] = true,
    ["nordic_animals:red_deer"] = true,
    ["nordic_animals:reindeer"] = true,
    ["base:moose"] = true,
}
M.PACK_RADIUS = 16
M.HUNT_RADIUS = 24
M.MOOSE_PACK = 3
M.SATED_SECONDS = { [M.WOLF] = 600, [M.FOX] = 300 }
M.STEP = 1.0
M.ATTACK = { damage = 4, range = 1.9, cooldown = 1.25, chase = 28, give_up = 30 }

local sated = {}       -- [uid] = tidspunkt da dyret blir sultent igjen
local attacking = {}   -- [uid ulv] = uid byttet
local now, elapsed = 0, 0

local function dist2(a, b)
    local dx, dz = a.x - b.x, a.z - b.z
    return dx * dx + dz * dz
end

local function is_baby(m) return m.life ~= nil and m.life.baby == true end

local function has_off(m, behavior)
    for _, b in ipairs(m.off or {}) do if b == behavior then return true end end
    return false
end

local function weakness(prey)
    if is_baby(prey) then return 0 end
    local max = prey.max_health or 0
    if max <= 0 then return 2 end
    return 1 + (prey.health or max) / max
end

-- Voksne, sultne ulver i grupper etter avstand (enkel sammenslåing: en ulv blir med i den første flokken med en ulv nær).
function M.packs(mobs)
    local packs = {}
    local r2 = M.PACK_RADIUS * M.PACK_RADIUS
    for _, m in ipairs(mobs) do
        if m.id == M.WOLF and not is_baby(m) and not sated[m.uid] then
            local joined
            for _, pack in ipairs(packs) do
                for _, w in ipairs(pack) do
                    if (w.frame or 0) == (m.frame or 0) and dist2(w, m) <= r2 then joined = pack break end
                end
                if joined then break end
            end
            if joined then joined[#joined + 1] = m else packs[#packs + 1] = { m } end
        end
    end
    return packs
end

function M.choose_prey(pack, mobs)
    local cx, cz = 0, 0
    for _, w in ipairs(pack) do cx, cz = cx + w.x, cz + w.z end
    local center = { x = cx / #pack, z = cz / #pack }
    local best, best_score
    local r2 = M.HUNT_RADIUS * M.HUNT_RADIUS
    for _, m in ipairs(mobs) do
        if M.PREY[m.id] and (m.frame or 0) == (pack[1].frame or 0) and dist2(m, center) <= r2
            and (m.id ~= "base:moose" or is_baby(m) or #pack >= M.MOOSE_PACK) then
            local score = weakness(m) + dist2(m, center) / (r2 * 10)  -- avstand avgjør bare ved likt
            if not best or score < best_score then best, best_score = m, score end
        end
    end
    return best
end

local function hunt_step(mobs)
    for _, pack in ipairs(M.packs(mobs)) do
        local busy = false
        for _, w in ipairs(pack) do if attacking[w.uid] then busy = true break end end
        if not busy then
            local prey = M.choose_prey(pack, mobs)
            if prey then
                for _, w in ipairs(pack) do
                    attacking[w.uid] = prey.uid
                    tnx.mobs.attack(w.uid, "mob:" .. prey.uid, M.ATTACK)
                end
            end
        end
    end
end

local function make_sated(uid)
    sated[uid] = now + M.SATED_SECONDS[M.WOLF]
    attacking[uid] = nil
    pcall(tnx.mobs.attack, uid, nil)
    pcall(tnx.mobs.set_behavior, uid, "hunt", false)
end

tnx.on("mob_killed", function(e)
    sated[e.uid], attacking[e.uid] = nil, nil
    if e.attacker_id == M.FOX and e.attacker_uid then
        sated[e.attacker_uid] = now + M.SATED_SECONDS[M.FOX]
        pcall(tnx.mobs.set_behavior, e.attacker_uid, "hunt", false)
    elseif e.attacker_id == M.WOLF then
        local r2 = M.PACK_RADIUS * M.PACK_RADIUS
        for _, m in ipairs(tnx.mobs.list()) do
            if m.id == M.WOLF and not is_baby(m) and (m.uid == e.attacker_uid or dist2(m, e) <= r2) then
                make_sated(m.uid)
            end
        end
    end
end)

tnx.on("mob_attack_ended", function(e)
    attacking[e.uid] = nil
end)

tnx.on("mob_removed", function(e) sated[e.uid], attacking[e.uid] = nil, nil end)

tnx.on("tick", function(e)
    now = now + e.dt
    elapsed = elapsed + e.dt
    if elapsed < M.STEP then return end
    elapsed = 0
    local mobs = tnx.mobs.list()
    for uid, t in pairs(sated) do if now >= t then sated[uid] = nil end end
    -- Sulten igjen (også dyr som var mette da verdenen ble lagret: `off` lagres med dyret, tiden her gjør ikke).
    for _, m in ipairs(mobs) do
        if (m.id == M.WOLF or m.id == M.FOX) and not is_baby(m) and has_off(m, "hunt")
            and not sated[m.uid] then
            pcall(tnx.mobs.set_behavior, m.uid, "hunt", true)
        end
    end
    hunt_step(mobs)
end)

local function reset() sated, attacking, now, elapsed = {}, {}, 0, 0 end
tnx.on("world_started", reset)
tnx.on("world_stopping", reset)

function M.state() return sated, attacking end

return M
