-- The numbers and the few things every file here needs.
local P = "nordic_bifrost:"
local M = { P = P, L = "nordic_bifrost.", DATA = P .. "data", CARDS = 4, KINDS = 64,
    GREEN = "#9fd48a", WARN = "#ec957d", DIM = "#a99d8d", REACH2 = 36 }

-- Tier 1 to 4. Disks: how much they hold. Processors: how many jobs at once, how fast (a crafting bench in Nordic Logistics is 1), and the
-- watts on top while they work. Tier 3 and 4 need 22 kV.
M.DISKS, M.CPUS, M.HV_TIER = {}, {}, 3
local function card(list, name, tier, values)
    values.tier, values.id = tier, P .. name .. "_" .. tier
    list[values.id] = values
end
for tier, v in ipairs({ { 4096, 20 }, { 16384, 100 }, { 65536, 600 }, { 262144, 4000 } }) do card(M.DISKS, "disk", tier, { size = v[1], watts = v[2] }) end
for tier, v in ipairs({ { 1, 2, 50, 150 }, { 2, 4, 250, 750 }, { 4, 8, 1500, 4500 }, { 8, 16, 10000, 30000 } }) do
    card(M.CPUS, "processor", tier, { jobs = v[1], speed = v[2], watts = v[3], work = v[4] })
end
M.HALL_WATTS = 200
M.PORT_RATE = { [0] = 32, 32, 128, 512, 2048 } -- things a second through one port, by the best tier in the network
M.RANGE = { [0] = 32, 32, 64, 128, 256 }       -- blocks from an access point the tablet works

function M.key(p) return p.x .. "," .. p.y .. "," .. p.z end
function M.same(a, b) return a.x == b.x and a.y == b.y and a.z == b.z end
function M.base_id(block) return (tostring(block):gsub("_r[nesw]$", "")) end
function M.turned(id) return { id, id .. "_rw", id .. "_rn", id .. "_re" } end
function M.say(player, key, args) tnx.players.message(player, M.L .. key, args) end
M.DIRS = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }

-- The player, when they stand within reach of pos (or within `range` blocks).
function M.player_at(player, pos, range)
    for _, p in ipairs(tnx.players.list()) do
        if p.id == player and (p.frame or 0) == 0 then
            local dx, dy, dz = p.x - pos.x - 0.5, p.y - pos.y - 0.5, p.z - pos.z - 0.5
            if dx * dx + dy * dy + dz * dz <= (range and range * range or M.REACH2) then return p end
        end
    end
end
-- The right an area keeps from this player here, or nil. Both are asked: a colony guards `open`, not `use` (punkt 944).
function M.denied(player, pos)
    for _, right in ipairs({ "use", "open" }) do
        if not tnx.areas.can("player:" .. player, right, { x = pos.x, y = pos.y, z = pos.z }).allowed then return right end
    end
end
function M.tell(player, pos)
    local right = M.denied(player, pos)
    if right then tnx.players.message(player, "area.denied." .. right) end
end
-- What a machine puts into or takes out of a chest or furnace, it does for whoever owns the land it stands on: an area shuts out
-- what has no name.
function M.land(pos)
    local area = tnx.areas.at({ x = pos.x, y = pos.y, z = pos.z })[1]
    return area and area.owner
end
function M.can_use(player, pos, block)
    return M.base_id(tnx.world.get_block(pos.x, pos.y, pos.z)) == block and M.player_at(player, pos) ~= nil
        and not M.denied(player, pos)
end

local facts = {} -- item -> what items.list says
function M.fact(item)
    if not next(facts) then for _, i in ipairs(tnx.items.list({ max = 65536 })) do facts[i.id] = i end end
    return facts[item] or {}
end
function M.name(item) return (M.fact(item).block and "block." or "item.") .. item:gsub(":", ".") end
function M.stack(item) return math.max(1, M.fact(item).stack or 64) end

-- How many more of a stack (its key) the player's bag has room for.
function M.bag_room(player, key)
    local bag = tnx.inventory.list(player)
    if not bag then return 0 end
    local room, size = 0, M.stack(tnx.items.split_key(key).item)
    for i = 1, bag.size do
        local s = bag.slots[i]
        if not s then room = room + size elseif tnx.items.key(s.item, s.data) == key then room = room + math.max(0, size - s.count) end
    end
    return room
end

-- A row id that keeps standing for the same thing while the lists move under the player's pointer. s.ids[id] is the thing.
function M.row_id(s, kind, value)
    s.by, s.ids, s.last = s.by or {}, s.ids or {}, s.last or 0
    local k = kind .. "|" .. value
    if not s.by[k] then
        s.last = s.last + 1
        s.by[k] = "r" .. s.last
        s.ids["r" .. s.last] = value
    end
    return s.by[k]
end

-- Windows all go the same way: one per player, opened from a block, drawn again every second and after each answer.
-- draw() may set s.rest: the seconds to the next time by itself, for a window that is heavy to send.
-- def = { ok = function(player, s), draw = function(player, s) -> window, press = function(player, s, e), change = function(player, s, e) }
function M.window(id, def)
    local sessions, w = {}, {}
    function w.close(player)
        if sessions[player] then tnx.ui.close(player, id) end
        sessions[player] = nil
    end
    function w.get(player) return sessions[player] end
    function w.render(player)
        local s = sessions[player]
        if not s then return end
        if not def.ok(player, s) then return w.close(player) end
        s.rested = 0
        local win = def.draw(player, s)
        if win then tnx.ui.open(player, id, win) end
    end
    function w.open(player, s)
        if not def.ok(player, s) then return M.tell(player, s) end
        sessions[player] = s
        w.render(player)
    end
    local function answer(what)
        return function(e)
            local s = sessions[e.player]
            if not s or e.window ~= id or e.button == "" then return end
            if not def.ok(e.player, s) then return w.close(e.player) end
            if def[what] then def[what](e.player, s, e) end
            w.render(e.player)
        end
    end
    tnx.on("ui_action", answer("press"))
    tnx.on("ui_changed", answer("change"))
    tnx.on("ui_closed", function(e)
        if e.window ~= id or not sessions[e.player] then return end
        sessions[e.player] = nil
        if def.closed then def.closed(e.player) end
    end)
    tnx.on("player_left", function(e) sessions[e.id] = nil end)
    tnx.on("world_stopping", function() sessions = {} end)
    M.every(1, function()
        for player, s in pairs(sessions) do
            s.rested = s.rested + 1
            if s.rested >= (s.rest or 1) or not def.ok(player, s) then w.render(player) end
        end
    end)
    return w
end

-- Calls fn(seconds since last time) about every `seconds`.
function M.every(seconds, fn)
    local elapsed = 0
    tnx.on("tick", function(e)
        elapsed = elapsed + e.dt
        if elapsed < seconds then return end
        local dt = elapsed
        elapsed = 0
        fn(dt)
    end)
end

return M
