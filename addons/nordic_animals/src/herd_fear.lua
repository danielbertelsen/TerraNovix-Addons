-- Flokk og fare (punkt 3): felles for flokkdyrene villrein, hjort og geit.
-- Flokken holder sammen med motorens `herd` og ungene følger mora (`life`). Her styres bare frykten:
--   * et dyr ser et rovdyr (ulv, isbjørn, bjørn) eller en spiller (rein og hjort; ikke eieren), eller blir skadet
--   * da flykter alle av samme art innen ALARM_RADIUS samlet bort fra faren i FLEE_SECONDS
--   * de husker stedet (memory `nordic_animals:danger`) i DANGER_SECONDS og holder seg unna det etterpå
-- Styringen bruker mobs.steer, som bare virker fordi atferden `nordic_animals:herd_fear` står i `behaviors`.
local M = {}

M.SPECIES = {
    ["nordic_animals:reindeer"] = { players = true },
    ["nordic_animals:red_deer"] = { players = true },
    ["nordic_animals:goat"] = { players = false },
}
M.PREDATORS = {
    ["nordic_animals:wolf"] = true,
    ["nordic_animals:polar_bear"] = true,
    ["base:bear"] = true,
}
M.ALARM_RADIUS = 16
M.PLAYER_DISTANCE = 10    -- en spiller skremmer bare så nær
M.FLEE_SECONDS = 7
M.DANGER_SECONDS = 120
M.DANGER_RADIUS = 14      -- holder seg så langt unna stedet de husker
M.STEP = 0.4
M.MEMORY_KEY = "nordic_animals:danger"

local fleeing = {}        -- [uid] = { dx, dz, until_time }
local danger = {}         -- [uid] = { x, z, until_time }
local alarmed_at = {}     -- [uid] = tidspunkt for siste alarm (ingen ny alarm før 2 s er gått)
local now, elapsed = 0, 0

tnx.register_behavior{ id = "nordic_animals:herd_fear", interval = 5 }

local function owner_of(uid)
    local ok, owner = pcall(tnx.entities.owner, "mob:" .. uid)
    if ok then return owner end
end

local function find(ref)
    local kind, id = tostring(ref):match("^(%a+):(%d+)$")
    id = tonumber(id)
    if kind == "player" then
        for _, p in ipairs(tnx.players.list()) do if p.id == id then return p end end
    elseif kind == "mob" then
        for _, m in ipairs(tnx.mobs.list()) do if m.uid == id then return m end end
    end
end

local function dist2(a, b)
    local dx, dz = a.x - b.x, a.z - b.z
    return dx * dx + dz * dz
end

-- Alle av arten nær `origin` flykter bort fra `threat` og husker stedet. `player` er referansen når en spiller
-- er faren (eieren skremmer ikke sine egne dyr).
function M.alarm(species, origin, threat, player)
    local r2 = M.ALARM_RADIUS * M.ALARM_RADIUS
    for _, m in ipairs(tnx.mobs.list()) do
        if m.id == species and (m.frame or 0) == (origin.frame or 0) and dist2(m, origin) <= r2
            and not (player and owner_of(m.uid) == player) then
            local dx, dz = m.x - threat.x, m.z - threat.z
            local len = math.sqrt(dx * dx + dz * dz)
            if len < 0.01 then dx, dz, len = 1, 0, 1 end
            fleeing[m.uid] = { dx = dx / len, dz = dz / len, until_time = now + M.FLEE_SECONDS }
            danger[m.uid] = { x = threat.x, z = threat.z, until_time = now + M.DANGER_SECONDS }
            alarmed_at[m.uid] = now
            pcall(tnx.memory.remember, "mob:" .. m.uid, M.MEMORY_KEY,
                { x = math.floor(threat.x), z = math.floor(threat.z) }, M.DANGER_SECONDS)
            tnx.mobs.steer(m.uid, m.x + 12 * dx / len, m.z + 12 * dz / len, true, M.STEP * 2)
        end
    end
end

tnx.on("mob_saw", function(e)
    local s = M.SPECIES[e.id]
    if not s or (alarmed_at[e.uid] and now - alarmed_at[e.uid] < 2) then return end
    local player = e.target_id == "player"
    if not (M.PREDATORS[e.target_id] or (player and s.players and (e.distance or 0) <= M.PLAYER_DISTANCE)) then return end
    if player and owner_of(e.uid) == e.target then return end
    local me, threat = find("mob:" .. e.uid), find(e.target)
    if me and threat then M.alarm(e.id, me, threat, player and e.target or nil) end
end)

tnx.on("mob_hurt", function(e)
    if not M.SPECIES[e.id] or e.health <= 0 or (e.cause ~= "player" and e.cause ~= "mob") then return end
    local threat
    if e.cause == "player" then
        threat = find("player:" .. tostring(e.player))
        if not threat then -- én spiller (enspiller): ta den nærmeste
            local best
            for _, p in ipairs(tnx.players.list()) do
                if not best or dist2(p, e) < dist2(best, e) then best = p end
            end
            threat = best
        end
    elseif e.attacker_uid then
        threat = find("mob:" .. e.attacker_uid)
    end
    if threat then M.alarm(e.id, e, threat, nil) end
end)

tnx.on("tick", function(e)
    elapsed = elapsed + e.dt
    now = now + e.dt
    if elapsed < M.STEP or (next(fleeing) == nil and next(danger) == nil) then
        if elapsed >= M.STEP then elapsed = 0 end
        return
    end
    elapsed = 0
    local by_uid = {}
    for _, m in ipairs(tnx.mobs.list()) do by_uid[m.uid] = m end
    for uid, f in pairs(fleeing) do
        local m = by_uid[uid]
        if not m or now > f.until_time then
            fleeing[uid] = nil
        else
            tnx.mobs.steer(uid, m.x + 12 * f.dx, m.z + 12 * f.dz, true, M.STEP * 2)
        end
    end
    local r2 = M.DANGER_RADIUS * M.DANGER_RADIUS
    for uid, d in pairs(danger) do
        local m = by_uid[uid]
        if now > d.until_time then
            danger[uid] = nil
        elseif m and not fleeing[uid] and dist2(m, d) < r2 then
            local dx, dz = m.x - d.x, m.z - d.z
            local len = math.max(0.01, math.sqrt(dx * dx + dz * dz))
            tnx.mobs.steer(uid, m.x + 6 * dx / len, m.z + 6 * dz / len, false, M.STEP * 2)
        end
    end
end)

local function forget(e) fleeing[e.uid], danger[e.uid], alarmed_at[e.uid] = nil, nil, nil end
tnx.on("mob_killed", forget)
tnx.on("mob_removed", forget)

local function reset() fleeing, danger, alarmed_at, now, elapsed = {}, {}, {}, 0, 0 end
tnx.on("world_started", reset)
tnx.on("world_stopping", reset)

-- For testene.
function M.state() return fleeing, danger end

return M
