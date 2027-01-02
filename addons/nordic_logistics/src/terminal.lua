-- The window of the order terminal, three pages: everything the network has or can make, in one grid (a click asks how many, pick.lua), keep
-- things stocked, and routes (priority and filter of the crates, extractors, inserters and sorters in the network, so nobody has to type
-- /nl_filter with coordinates).
local network = require("network")
local orders = require("orders")
local crafting = require("crafting")
local pick = require("pick")
local TEXT = "nordic_logistics.terminal."
local WINDOW, REACH2, MAX_FILTER, MAX_TILES, MAX_ROWS = "order_terminal", 36, 24, 1000, 200
local WAIT = { no_stock = true, no_room = true, not_connected = true, unloaded = true, no_capacity = true }
local DIM, WARN = "#a99d8d", "#ec957d"

local sessions = {} -- player -> { x, y, z, page, held, route, find (the search over every item is open), pick = { key, item, data, n, keep }, ids = { [row id] = what it stands for } }

local function can_use(player, s)
    if tnx.world.get_block(s.x, s.y, s.z) ~= orders.BLOCK then return false end
    for _, p in ipairs(tnx.players.list()) do
        if p.id == player and (p.frame or 0) == 0 then
            local dx, dy, dz = p.x - s.x - 0.5, p.y - s.y - 0.5, p.z - s.z - 0.5
            return dx * dx + dy * dy + dz * dz <= REACH2 and tnx.areas.can("player:" .. player, "use", { x = s.x, y = s.y, z = s.z }).allowed
        end
    end
    return false
end

local function close(player)
    local s = sessions[player]
    if s and s.pick then tnx.ui.close(player, pick.WINDOW) end
    if s then tnx.ui.close(player, WINDOW) end
    sessions[player] = nil
end

-- A row id that keeps standing for the same thing while the lists move under the player's pointer.
local function row_id(s, kind, value)
    local k = kind .. "|" .. value
    if not s.by[k] then
        s.last = s.last + 1
        s.by[k] = "r" .. s.last
        s.ids["r" .. s.last] = value
    end
    return s.by[k]
end

local function heading(add, text, args) add({ type = "label", text = TEXT .. text, args = args, size = 15, color = DIM }) end

-- When `cut` of `all` kinds had no room in a list: says so, with a button that turns the list into the game's own search over every item, in
-- the player's language. Gives true while that search is open.
local function search_all(add, s, cut, all)
    if cut <= 0 then s.find = nil return false end
    add({ type = "label", text = TEXT .. "too_many", args = { n = cut, all = all }, color = WARN })
    add({ type = "button", id = "find", text = TEXT .. (s.find and "find_back" or "find") })
    if s.find then add({ type = "catalog", id = "all", rows = 5, cell = 52 }) end
    return s.find == true
end

-- Everything the storages have and the benches can make, as tiles. A green corner: it can be made. What is only made has no number.
-- When there are too many, those with their own data come first (only a tile can name them), then what can be made.
local function goods(add, s, id, height)
    local own, can, rest, tiles, had = {}, {}, {}, {}, {}
    local makes = select(2, crafting.recipes(s))
    for _, e in ipairs((network.stock(s.nodes))) do
        -- only whole kinds can be kept stocked: a worn tool or another thing with its own state is ordered one by one
        if id == "order" or not e.data then
            had[e.key] = true
            local group = e.data and own or makes[e.item] and can or rest
            group[#group + 1] = e
        end
    end
    for item in pairs(makes) do
        if not had[item] then can[#can + 1] = { key = item, item = item } end
    end
    local all = #own + #can + #rest
    if all == 0 then return add({ type = "label", text = TEXT .. "empty", color = WARN }) end
    for _, group in ipairs({ own, can, rest }) do
        for i = 1, math.min(#group, MAX_TILES - #tiles) do
            local e = group[i]
            tiles[#tiles + 1] = { key = e.key, item = e.item, count = e.count, color = group == can and pick.GREEN or nil,
                note = group == own and TEXT .. "own_state" or group == can and TEXT .. "can_make" or nil }
        end
    end
    if search_all(add, s, all - #tiles, all) then return end
    table.sort(tiles, function(a, b) return a.key < b.key end)
    for _, t in ipairs(tiles) do t.id, t.key = row_id(s, "stock", t.key), nil end
    add({ type = "list", id = id, rows = tiles, cell = 52, height = height, search = all == #tiles, press = true, placeholder = TEXT .. "search" })
end

-- What lies ready, what is on its way and what the benches are making. A click takes it, or stops it.
local function busy_rows(s)
    local rows = {}
    local function row(value, item, count, note, color, by)
        local args
        if by then note, args = TEXT .. "ordered_by", { status = note, by = by } end -- punkt 912
        if #rows < 120 then rows[#rows + 1] = { id = row_id(s, "busy", value), item = item, count = count, note = note, args = args, color = color } end
    end
    local ready_by = orders.ready_by(s)
    for _, w in ipairs(orders.waiting(s)) do row("take " .. w.key, w.item, math.floor(w.count), TEXT .. "ready", pick.GREEN, ready_by[w.item]) end
    for _, j in ipairs(crafting.jobs(s)) do
        local left, all = 0, 0
        for _, st in ipairs(j.steps) do left, all = left + st.left, all + st.runs end
        row("job " .. j.id, j.item, j.count, TEXT .. (j.lacks and "job_waits" or left == all and "job_fetching" or left > 0 and "job_working" or "on_the_way"), j.lacks and WARN or nil, j.by)
    end
    for _, o in ipairs(orders.active(s)) do
        local waits = o.state == "waiting"
        row("active " .. o.id, tnx.items.split_key(o.item).item, math.ceil(o.left), TEXT .. (waits and "wait_" .. (WAIT[o.reason] and o.reason or "other") or "on_the_way"), waits and WARN or nil, orders.ordered_by(o.name))
    end
    return rows
end

local function order_page(add, s)
    heading(add, "order_help")
    goods(add, s, "order", 290)
    local rows = busy_rows(s)
    if #rows > 0 then
        heading(add, "busy")
        add({ type = "list", id = "busy", rows = rows, height = 120, press = true })
    end
end

local function keep_page(add, s)
    local rows = {}
    for _, k in ipairs(orders.keep(s)) do rows[#rows + 1] = { id = row_id(s, "keep", k.item), item = k.item, count = k.count } end
    heading(add, "keep_help")
    if #rows > 0 then add({ type = "list", id = "kept", rows = rows, height = 130, press = true }) end
    if s.held ~= "" then add({ type = "button", id = "keep_held", text = TEXT .. "keep_held" }) end
    goods(add, s, "keep", 240) -- what the benches can make can be kept stocked too
end

local function name_of(block)
    local base = network.base_id(block)
    return base:find("^nordic_logistics:") and "block." .. base:gsub(":", ".") or base
end

local function allowed(r)
    local f = tnx.transport.filter(r.x, r.y, r.z)
    return f and f.block and f.block.allow or {}
end

local function routes_page(add, s)
    local r = s.route
    local info = r and tnx.grid.info(r.x, r.y, r.z)
    if not info or tnx.world.get_block(r.x, r.y, r.z) ~= r.block then
        s.route = nil
        heading(add, "routes_help")
        local rows = {}
        for _, n in ipairs(s.nodes) do
            if #rows == MAX_ROWS then break end
            rows[#rows + 1] = { id = row_id(s, "route", n.x .. "," .. n.y .. "," .. n.z), text = TEXT .. "route",
                args = { name = name_of(n.block), x = n.x, y = n.y, z = n.z, priority = n.priority, filter = #allowed(n) }, note = TEXT .. "route_note" }
        end
        if #rows == 0 then return add({ type = "label", text = TEXT .. "no_routes", color = WARN }) end
        return add({ type = "list", id = "route", rows = rows, height = 340, search = true, press = true, placeholder = TEXT .. "search" })
    end
    add({ type = "label", text = TEXT .. "route", args = { name = name_of(r.block), x = r.x, y = r.y, z = r.z }, size = 18 })
    if info.role == "storage" then
        add({ type = "slider", id = "priority", text = TEXT .. "priority", min = -100, max = 100, step = 10, value = r.priority, notify = true })
        heading(add, "priority_help")
    end
    heading(add, "filter_help")
    local rows, listed = {}, {}
    for _, item in ipairs(allowed(r)) do
        listed[item] = true
        local thing = tnx.items.exists(item) -- "#tag" and "mod:*" have no name of their own
        rows[#rows + 1] = { id = row_id(s, "filter", item), item = thing and item or nil, text = not thing and item or nil, note = TEXT .. "in_filter", color = "#9fd48a" }
    end
    local cut = 0
    for _, e in ipairs((network.stock(s.nodes))) do
        if not listed[e.item] then
            listed[e.item] = true
            if #rows == MAX_ROWS then cut = cut + 1 else rows[#rows + 1] = { id = row_id(s, "filter", e.item), item = e.item } end
        end
    end
    if not search_all(add, s, cut, #rows + cut) and #rows > 0 then add({ type = "list", id = "filter", rows = rows, height = 240, search = cut == 0, press = true, placeholder = TEXT .. "search" }) end
    add({ type = "button", id = "back", text = TEXT .. "back" })
end

local PAGES = { order = order_page, keep = keep_page, routes = routes_page }

local function render(player)
    local s = sessions[player]
    if not s then return end
    if not can_use(player, s) then return close(player) end
    -- the way through the network is walked every fifth time; what is in the storages is read every time
    s.age = (s.age or 0) + 1
    if not s.nodes or s.age >= 5 then s.nodes, s.age = network.scan(s, s.page ~= "routes"), 0 end
    if s.pick then return pick.render(player, s) end
    local tabs = {}
    for i, id in ipairs({ "order", "keep", "routes" }) do tabs[i] = { id = id, text = TEXT .. "page_" .. id } end
    local widgets = { { type = "tabs", id = "page", tabs = tabs, value = s.page, notify = true } }
    PAGES[s.page](function(w) widgets[#widgets + 1] = w end, s)
    tnx.ui.open(player, WINDOW, { title = "block.nordic_logistics.order_terminal", width = 960, widgets = widgets })
end

tnx.on("block_used", function(e)
    if e.block ~= orders.BLOCK or (e.frame or 0) ~= 0 then return end
    local s = { x = e.x, y = e.y, z = e.z, page = "order", held = e.item or "", ids = {}, by = {}, last = 0 }
    if not network.may_use(e.player, s) then return end
    if not can_use(e.player, s) then return end
    close(e.player)
    sessions[e.player] = s
    render(e.player)
end)

local function say(player, key, args) tnx.players.message(player, TEXT .. key, args) end

local function toggle_filter(r, item)
    local list, found = {}, false
    for _, id in ipairs(allowed(r)) do
        if id == item then found = true else list[#list + 1] = id end
    end
    if not found then list[#list + 1] = item end
    if #list > MAX_FILTER then return false end
    tnx.transport.set_filter(r.x, r.y, r.z, #list > 0 and { allow = list } or nil)
    return true
end

-- Opens the small window for a thing.
local function choose(s, key, keep, n)
    local t = tnx.items.split_key(key)
    s.pick = { key = key, item = t.item, data = t.data, keep = keep, n = n }
end

-- A click in the search over every item: what a click on the same thing in the list would have done.
local function found(player, s, item)
    if s.page == "routes" then
        if s.route and not toggle_filter(s.route, item) then say(player, "filter_full") end
    elseif s.page == "keep" or select(2, network.stock(s.nodes))[item] or select(2, crafting.recipes(s))[item] then
        choose(s, item, s.page == "keep", s.page == "keep" and 64 or 1)
    else say(player, "none") end
end

local BUSY = {
    active = function(_, _, id) tnx.transport.cancel_order(tonumber(id)) end,
    job = function(_, _, id) crafting.cancel(tonumber(id)) end,
    take = function(player, s, key)
        for _, w in ipairs(orders.waiting(s)) do
            if w.key == key then
                local n = tnx.transport.extract(s.x, s.y, s.z, key, w.count)
                if n > 0 then tnx.inventory.give(player, w.item, n, w.data) end
                if n >= w.count then orders.forget_ready(s, w.item) end
            end
        end
    end,
}

local ACTIONS = {
    order = function(_, s, key) choose(s, key, false, 1) end,
    keep = function(_, s, item) choose(s, item, true, 64) end,
    kept = function(_, s, item) orders.set_keep(s, item, 0) end,
    busy = function(player, s, value)
        local what, id = value:match("^(%l+) (.*)$")
        BUSY[what](player, s, id)
    end,
    route = function(player, s, key)
        for _, n in ipairs(s.nodes) do
            if n.x .. "," .. n.y .. "," .. n.z == key then
                if tnx.areas.can("player:" .. player, "use", { x = n.x, y = n.y, z = n.z }).allowed then s.route = n else say(player, "protected") end
            end
        end
    end,
    filter = function(player, s, item) if s.route and not toggle_filter(s.route, item) then say(player, "filter_full") end end,
}

local function leave_pick(player, s)
    s.pick = nil
    tnx.ui.close(player, pick.WINDOW)
end

-- A button in the small window.
local function pick_action(player, s, e)
    local p = s.pick
    if e.button == "back" then return leave_pick(player, s) end
    pick.read(p, e.values.amount)
    local step = tonumber(e.button:match("^step(%d)$"))
    if step then return pick.step(p, step) end
    if e.button ~= "go" then return end
    if p.keep then
        if not orders.set_keep(s, p.key, p.n) then say(player, "keep_full") end
        return leave_pick(player, s)
    end
    s.nodes = network.scan(s, true)
    local ok, why = pick.order(s, player)
    if not ok then return tnx.players.message(player, "nordic_logistics." .. why) end
    tnx.play_sound("nordic_logistics:order", s.x + 0.5, s.y + 0.5, s.z + 0.5)
    leave_pick(player, s)
end

tnx.on("ui_action", function(e)
    local s = sessions[e.player]
    if not s or e.window ~= (s.pick and pick.WINDOW or WINDOW) then return end
    if not can_use(e.player, s) then return close(e.player) end
    if e.button == "" then return end -- closed: ui_closed
    if s.pick then pick_action(e.player, s, e)
    elseif e.button == "back" then s.route, s.nodes, s.find = nil, nil, nil
    elseif e.button == "find" then s.find = not s.find
    elseif e.button == "all" and e.item and s.nodes then found(e.player, s, e.item)
    elseif e.button == "keep_held" then choose(s, s.held, true, 64)
    elseif ACTIONS[e.button] and s.ids[e.row] then ACTIONS[e.button](e.player, s, s.ids[e.row]) end
    render(e.player)
end)

tnx.on("ui_changed", function(e)
    local s = sessions[e.player]
    if not s or e.window ~= (s.pick and pick.WINDOW or WINDOW) then return end
    if not can_use(e.player, s) then return close(e.player) end
    if s.pick then pick.read(s.pick, e.values.amount)
    elseif e.field == "page" and PAGES[e.value] then s.page, s.route, s.nodes, s.find = e.value, nil, nil, nil
    elseif e.field == "priority" and s.route then
        s.route.priority = math.floor(e.value) -- grid.info says the new one only after the next step of the network
        tnx.grid.set(s.route.x, s.route.y, s.route.z, { priority = s.route.priority })
    else return end
    render(e.player)
end)

local elapsed = 0
tnx.on("tick", function(e)
    elapsed = elapsed + e.dt
    if elapsed < 1 then return end
    elapsed = 0
    for player in pairs(sessions) do render(player) end
end)
tnx.on("ui_closed", function(e)
    local s = sessions[e.player]
    if e.window == WINDOW then close(e.player)
    elseif s and e.window == pick.WINDOW then
        s.pick = nil
        render(e.player)
    end
end)
tnx.on("player_left", function(e) sessions[e.id] = nil end)
tnx.on("world_stopping", function() sessions = {} end)
