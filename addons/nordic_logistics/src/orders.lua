-- Orders: the terminal asks the network for things (tnx.transport.order, API 1.21), and the engine moves them there from the storages that
-- have them. Next to a chest the terminal hands over to the chest; without one the things wait in its eight places for the player.
-- "Keep stocked" holds an amount of a thing in the terminal and its chests: it counts them and orders what is missing.
local network = require("network")
local P = "nordic_logistics:"
local M = { BLOCK = P .. "order_terminal", KEEP = P .. "keep_stocked", MAX_KEEP = 8, MAX_STOPS = 8, KEEP_EVERY = 5,
            TRAVEL = 5 } -- blocks per second: what is ordered is seen on its way through the pipes (core 875)

-- A machine only for its places (`slots`): port "none" keeps the automatic flow of the network out of them, so nothing but an order fills
-- them and nothing pulls the things back out. A machine must have a buffer; this one is for a thing that does not exist.
local slots = {}
for i = 1, 8 do slots["s" .. i] = { capacity = 64, port = "none" } end
tnx.register_machine({ id = M.BLOCK, block = M.BLOCK, screen = false, buffers = { [P .. "none"] = { capacity = 1, port = "none" } }, slots = slots })

local fields = {}
for i = 1, M.MAX_KEEP do
    fields["i" .. i] = { type = "string", default = "" }
    fields["n" .. i] = { type = "integer", unit = "1", min = 0, max = 9999, default = 0 }
end
tnx.register_component_type({ id = M.KEEP, fields = fields })
tnx.set_components(M.BLOCK, { components = { [M.KEEP] = {} } })

local function at(p, x, y, z) return p.x == x and p.y == y and p.z == z end

local function chests(t)
    local list = {}
    for _, d in ipairs(network.DIRS) do
        local c = tnx.containers.list(t.x + d[1], t.y + d[2], t.z + d[3])
        if c.ok and c.kind == "chest" then list[#list + 1] = { x = t.x + d[1], y = t.y + d[2], z = t.z + d[3] } end
    end
    return list
end

-- What waits in the terminal: { { key, item, count, data } }.
function M.waiting(t)
    local c = tnx.transport.contents(t.x, t.y, t.z)
    return c and c.stacks or {}
end

-- The orders on their way to this terminal, with `left` = what has not come yet.
function M.active(t)
    local list = {}
    for _, o in ipairs(tnx.transport.orders()) do
        if at(o.to, t.x, t.y, t.z) then
            o.item, o.amount = next(o.items)
            o.left = math.max(0, o.amount - (o.moved[o.item] or 0))
            list[#list + 1] = o
        end
    end
    return list
end

-- Orders up to `amount` of an entry from network.stock. Gives how many were ordered (0: none), and why not.
function M.order(t, entry, amount, name)
    if not entry then return 0, "no_stock" end
    local from, have = {}, 0
    for i = 1, math.min(#entry.from, M.MAX_STOPS) do
        local f = entry.from[i]
        from[i] = { f.x, f.y, f.z }
        have = have + f.n
    end
    local n = math.min(amount, have)
    local r = tnx.transport.order({ from = from, to = { t.x, t.y, t.z }, items = { [entry.key] = n }, name = name, travel = M.TRAVEL })
    if not r.ok then return 0, r.reason end
    return n
end

-- Who asked for something in the window, and that name as it is put in the order's name ("by <name>", punkt 912).
function M.player_name(player)
    for _, p in ipairs(tnx.players.list()) do
        if p.id == player and p.name and p.name ~= "" then return p.name end
    end
end

function M.order_by(name) return name and ("by " .. name):sub(1, 64) or nil end

function M.ordered_by(order_name) return (order_name or ""):match("^by (.*)$") end

-- Who the things waiting in a terminal were ordered by (punkt 917): the order's name is gone once they have arrived.
local function ready_key(t) return "ready_by " .. t.x .. "," .. t.y .. "," .. t.z end
function M.ready_by(t) return tnx.data.get(ready_key(t)) or {} end
function M.forget_ready(t, item)
    local d = M.ready_by(t)
    d[item] = nil
    if next(d) then tnx.data.set(ready_key(t), d) else tnx.data.remove(ready_key(t)) end
end
-- Call before ordering: while some of the item already waits or is on its way, both names stand.
function M.remember_ready(t, item, who)
    if not who then return end
    local d, more = M.ready_by(t), false
    for _, w in ipairs(M.waiting(t)) do more = more or w.item == item end
    for _, o in ipairs(M.active(t)) do more = more or tnx.items.split_key(o.item).item == item end
    local old = more and d[item]
    if old and not (", " .. old .. ", "):find(", " .. who .. ", ", 1, true) then who = (old .. ", " .. who):sub(1, 64) elseif old then who = old end
    d[item] = who
    tnx.data.set(ready_key(t), d)
end

-- The same for an entry that lies in more storages than one order can visit.
function M.order_all(t, entry, amount, name)
    local left, why = amount, nil
    for i = 1, #entry.from, M.MAX_STOPS do
        if left <= 0 then break end
        local n, reason = M.order(t, { key = entry.key, from = { table.unpack(entry.from, i, i + M.MAX_STOPS - 1) } }, left, name)
        left, why = left - n, reason
    end
    return amount - left, why
end

-- The things to keep stocked: { { item, count } }.
function M.keep(t)
    local c, list = tnx.components.get_block(t.x, t.y, t.z, M.KEEP) or {}, {}
    for i = 1, M.MAX_KEEP do
        if (c["i" .. i] or "") ~= "" then list[#list + 1] = { item = c["i" .. i], count = c["n" .. i] } end
    end
    return list
end

-- Sets how many of an item to keep (0 = no longer). Gives false when all eight lines are taken.
function M.set_keep(t, item, count)
    local list, found = M.keep(t), false
    for i = #list, 1, -1 do
        if list[i].item == item then
            found = true
            if count > 0 then list[i].count = count else table.remove(list, i) end
        end
    end
    if not found and count > 0 then list[#list + 1] = { item = item, count = count } end
    if #list > M.MAX_KEEP then return false end
    local values = {}
    for i = 1, M.MAX_KEEP do
        values["i" .. i] = list[i] and list[i].item or ""
        values["n" .. i] = list[i] and list[i].count or 0
    end
    tnx.components.set_block(t.x, t.y, t.z, M.KEEP, values)
    return true
end

-- Hands what waits in the terminal over to the chests next to it.
local function deliver(t)
    local stacks = M.waiting(t)
    if #stacks == 0 then return end
    for _, c in ipairs(chests(t)) do
        for _, s in ipairs(stacks) do
            if s.count >= 1 then
                local r = tnx.containers.insert(c.x, c.y, c.z, s.item, math.floor(s.count), { data = s.data, as = network.land(t) })
                if r.ok and r.moved > 0 then s.count = s.count - tnx.transport.extract(t.x, t.y, t.z, s.key, r.moved) end
            end
        end
    end
end

-- Orders what is missing of the things to keep stocked. What the storages do not have, the crafting benches make (crafting.lua sets these).
function M.being_made() return {} end
function M.make() end

local function restock(t)
    local keep = M.keep(t)
    if #keep == 0 then return end
    local coming, have, stock = {}, {}, nil
    for _, o in ipairs(M.active(t)) do
        if o.name == "keep" and o.state == "waiting" then
            tnx.transport.cancel_order(o.id) -- its stops ran dry: ask again from those that have it now
        else
            coming[o.item] = (coming[o.item] or 0) + o.left
        end
    end
    for item, n in pairs(M.being_made(t)) do coming[item] = (coming[item] or 0) + n end
    for _, s in ipairs(M.waiting(t)) do have[s.item] = (have[s.item] or 0) + s.count end
    local boxes = chests(t)
    for _, k in ipairs(keep) do
        local n = (have[k.item] or 0) + (coming[k.item] or 0)
        for _, c in ipairs(boxes) do n = n + (tnx.containers.count(c.x, c.y, c.z, k.item).count or 0) end
        if n < k.count then
            if not stock then stock = select(2, network.stock(network.scan(t, true))) end
            if stock[k.item] then n = n + M.order(t, stock[k.item], k.count - n, "keep") end
            if n < k.count and not coming[k.item] then M.make(t, k.item, k.count - n) end
        end
    end
end

local elapsed, round = 0, 0
tnx.on("tick", function(e)
    elapsed = elapsed + e.dt
    if elapsed < 1 then return end
    elapsed, round = 0, round + 1
    for i, m in ipairs(tnx.machines.list(M.BLOCK)) do
        deliver(m)
        if (round + i) % M.KEEP_EVERY == 0 then restock(m) end -- spread over the seconds
    end
end)

-- A machine of ours is being taken away: its things go to the player, or on the ground.
function M.give_back(e, item, n, data)
    if n <= 0 then return end
    if (e.player or 0) > 0 then tnx.inventory.give(e.player, item, n, data)
    else tnx.drops.spawn(item, n, e.x + 0.5, e.y + 0.5, e.z + 0.5, { data = data }) end
end

-- Breaking the terminal gives back what waits in it. (Its orders fail by themselves: the rest stays where it was.)
tnx.on("before_machine_remove", function(e)
    if e.machine ~= M.BLOCK then return end
    tnx.data.remove(ready_key(e))
    for _, s in ipairs(M.waiting(e)) do M.give_back(e, s.item, tnx.transport.extract(e.x, e.y, e.z, s.key, s.count), s.data) end
end)

return M
