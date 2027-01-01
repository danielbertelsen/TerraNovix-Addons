-- The window of a network: everything in the racks and everything the assemblers can make in one grid (a click asks how many, pick.lua), the
-- jobs under way, and the player's bag (a click puts it in). Opened at a terminal or a goods hatch, or with a tablet near an access point.
local rules = require("rules")
local hall = require("hall")
local nets = require("net")
local crafting = require("crafting")
local assembler = require("assembler")
local ports = require("ports")
local pick = require("pick")
local P, TEXT = rules.P, rules.L .. "terminal."
local M = { BLOCK = P .. "terminal", ACCESS = P .. "access_point", TABLET = P .. "tablet",
    MAX_TILES = 1000, -- the tiles in one window, the bag too
    MANY = 300, REST = 4 } -- more tiles than MANY are drawn again every REST seconds: the whole list is sent each time, and a full one costs the player a frame of about 20 ms
hall.endpoint(M.BLOCK, true)
hall.endpoint(M.ACCESS)

-- s = { x, y, z, block (where it was opened, or the access point), remote, pick = { key, item, data, n }, ids }
local function ok(player, s)
    if not s.remote then return rules.can_use(player, s, s.block) end
    local net = nets.of(s)
    return net ~= nil and tnx.world.get_block(s.x, s.y, s.z) == M.ACCESS and rules.player_at(player, s, rules.RANGE[net.tier]) ~= nil
        and tnx.inventory.count(player, M.TABLET) > 0 and tnx.areas.can("player:" .. player, "use", { x = s.x, y = s.y, z = s.z }).allowed
end

local function heading(add, text, args) add({ type = "label", text = TEXT .. text, args = args, size = 15, color = rules.DIM }) end

-- Everything there is and everything that can be made, as tiles. A green corner: it can be made. What is only made has no number.
-- More kinds than the window takes: those with their own data first (only a tile can name them), then what can be made, then as the racks come.
-- The search is then the game's own over every item, in the player's language, so the rest is found too.
local function goods(add, s, net, most)
    local stock, had = nets.stock(net)
    local makes = select(2, assembler.recipes(net))
    local own, can, rest, tiles = {}, {}, {}, {}
    for _, e in ipairs(stock) do
        local group = e.data and own or makes[e.item] and can or rest
        group[#group + 1] = e
    end
    for item in pairs(makes) do
        if not had[item] then can[#can + 1] = { key = item, item = item } end
    end
    for _, group in ipairs({ own, can, rest }) do
        for i = 1, math.min(#group, most - #tiles) do
            local e = group[i]
            tiles[#tiles + 1] = { key = e.key, item = e.item, count = e.count, color = group == can and rules.GREEN or nil,
                note = group == own and TEXT .. "own_state" or group == can and TEXT .. "can_make" or nil }
        end
    end
    local all = #own + #can + #rest
    if all == 0 then return add({ type = "label", text = TEXT .. "empty", color = rules.WARN }) end
    if all > #tiles then
        add({ type = "label", text = TEXT .. "too_many", args = { n = all - #tiles, all = all }, color = rules.WARN })
        add({ type = "button", id = "find", text = TEXT .. (s.find and "find_back" or "find") })
        if s.find then return add({ type = "catalog", id = "all", rows = 5, cell = 52 }) end
    end
    s.find = nil
    if #tiles > M.MANY then s.rest = M.REST end
    table.sort(tiles, function(a, b) return a.key < b.key end)
    for _, t in ipairs(tiles) do t.id, t.key = rules.row_id(s, "goods", t.key), nil end
    add({ type = "list", id = "goods", rows = tiles, cell = 52, height = 290, search = all == #tiles, press = true, placeholder = TEXT .. "search" })
end

local function jobs(add, s, net)
    local rows = {}
    for _, j in ipairs(crafting.jobs(net)) do
        local left, all = 0, 0
        for _, st in ipairs(j.steps) do left, all = left + st.left, all + st.runs end
        local note = j.lacks == "room" and "job_no_room" or j.lacks and "job_no_assembler" or j.waits and "job_waits" or "job_working"
        local args = { percent = all > 0 and math.floor(100 * (all - left) / all) or 100, by = j.by }
        if j.by and note == "job_working" then note = "job_working_by" -- punkt 912
        elseif j.by then args.status, note = TEXT .. note, "ordered_by" end
        rows[#rows + 1] = { id = rules.row_id(s, "job", tostring(j.id)), item = j.item, count = j.count,
            args = args, note = TEXT .. note,
            color = j.lacks and rules.WARN or nil }
    end
    if #rows == 0 then return end
    heading(add, "jobs", { n = math.min(#rows, net.jobs), max = net.jobs })
    add({ type = "list", id = "jobs", rows = rows, height = 110, press = true })
end

local function bag_rows(player, s)
    local bag, rows = tnx.inventory.list(player), {}
    for i = 1, bag and bag.size or 0 do
        local b = bag.slots[i]
        if b then rows[#rows + 1] = { id = rules.row_id(s, "bag", i .. "|" .. tnx.items.key(b.item, b.data)), item = b.item, count = b.count } end
    end
    return rows
end

local function off(net)
    for _, h in ipairs(net.halls) do if h.why then return rules.L .. "hall." .. h.why end end
    return rules.L .. "hall.loading"
end

-- Puts what is in a place of the bag into the racks. Gives false when there was no room for all of it.
local function store(player, net, slot, key)
    local b = tnx.inventory.list(player)
    b = b and b.slots[slot]
    if not b or key and tnx.items.key(b.item, b.data) ~= key then return true end
    local n = nets.put(net, b.item, b.count, b.data)
    local took = n > 0 and tnx.inventory.take_slot(player, slot, n) or 0
    if took < n then nets.take(net, tnx.items.key(b.item, b.data), n - took) end
    return n == b.count
end

local amount -- the small window
local window = rules.window("terminal", {
    ok = ok,
    draw = function(player, s)
        if amount.get(player) then return end -- it lies over this one
        local net, widgets = nets.of(s), {}
        local function add(w) widgets[#widgets + 1] = w end
        s.rest = 1
        if not net then add({ type = "label", text = TEXT .. "no_network", color = rules.WARN })
        elseif not net.on then
            add({ type = "label", text = off(net), color = rules.WARN })
            heading(add, "locked")
        else
            heading(add, "help")
            local rows = bag_rows(player, s)
            goods(add, s, net, M.MAX_TILES - #rows)
            jobs(add, s, net)
            if #rows > 0 and not s.find then -- the search needs the height
                heading(add, "bag")
                add({ type = "list", id = "bag", rows = rows, cell = 52, height = 124, press = true })
                add({ type = "button", id = "store_all", text = TEXT .. "store_all" })
            end
        end
        return { title = TEXT .. "title", width = 960, widgets = widgets }
    end,
    press = function(player, s, e)
        local net = nets.of(s)
        if not net or not net.on then return end
        local value = s.ids and s.ids[e.row]
        if e.button == "find" then s.find = not s.find
        elseif e.button == "all" and e.item and not nets.has(net, e.item) and not select(2, assembler.recipes(net))[e.item] then
            rules.say(player, "terminal.none", { item = rules.name(e.item) })
        elseif e.button == "all" and e.item or e.button == "goods" and value then
            value = e.button == "all" and e.item or value
            local t = tnx.items.split_key(value)
            amount.open(player, { x = s.x, y = s.y, z = s.z, block = s.block, remote = s.remote, key = value, item = t.item, data = t.data, n = 1 })
        elseif e.button == "jobs" and value then crafting.cancel(tonumber(value))
        elseif e.button == "bag" and value then
            local slot, key = value:match("^(%d+)|(.*)$")
            if not store(player, net, tonumber(slot), key) then rules.say(player, "terminal.no_room") end
        elseif e.button == "store_all" then
            local all = true
            for slot = 10, (tnx.inventory.list(player) or { size = 0 }).size do all = store(player, net, slot) and all end -- 1 to 9 are in the belt
            if not all then rules.say(player, "terminal.no_room") end
        end
    end,
    closed = function(player) amount.close(player) end,
})

amount = rules.window("amount", {
    ok = ok,
    draw = function(player, s)
        local net = nets.of(s)
        if net and net.on then return pick.draw(net, s) end
        amount.close(player)
    end,
    change = function(_, s, e) pick.read(s, e.values.amount) end,
    press = function(player, s, e)
        local net = nets.of(s)
        pick.read(s, e.values.amount)
        local step = tonumber(e.button:match("^step(%d)$"))
        if step then return pick.step(s, step) end
        if e.button == "go" and net then
            local done, why = pick.go(net, s, player)
            if not done then return rules.say(player, "pick." .. why) end
        end
        amount.close(player)
        window.render(player)
    end,
    closed = function(player) window.render(player) end,
})

-- What a job made goes straight to the one who asked, when they still stand there.
crafting.done[1] = function(net, job)
    local s = window.get(job.player)
    if s and nets.of(s) == net and ok(job.player, s) then
        local n = math.min(job.count, math.floor((job.have[job.item] or 0) + 0.0001), rules.bag_room(job.player, job.item))
        if n > 0 then
            tnx.inventory.give(job.player, job.item, n)
            job.have[job.item] = job.have[job.item] - n
        end
        if n == job.count then return end
    end
    rules.say(job.player, "terminal.done", { n = job.count, item = rules.name(job.item) })
end

local function open(player, pos, block, remote)
    amount.close(player)
    window.open(player, { x = pos.x, y = pos.y, z = pos.z, block = block, remote = remote })
end
tnx.on("block_used", function(e)
    local block = rules.base_id(e.block)
    if (block == M.BLOCK or block == ports.HATCH) and (e.frame or 0) == 0 then open(e.player, e, block) end
end)

-- The tablet finds the nearest access point of a network with power.
tnx.on("item_used", function(e)
    if e.item ~= M.TABLET or (e.frame or 0) ~= 0 then return end
    local best, near
    for _, net in ipairs(nets.all) do
        for _, a in ipairs(net.on and net.ends[M.ACCESS] or {}) do
            local p = rules.player_at(e.player, a, rules.RANGE[net.tier])
            local d = p and (p.x - a.x) ^ 2 + (p.y - a.y) ^ 2 + (p.z - a.z) ^ 2
            if d and (not near or d < near) then best, near = a, d end
        end
    end
    if not best then return rules.say(e.player, "terminal.no_signal") end
    open(e.player, best, M.ACCESS, true)
end)

return M
