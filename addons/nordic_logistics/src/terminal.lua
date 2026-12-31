-- The window of the order terminal, four pages: order from the network, have it made (craft_page.lua), keep things stocked, and routes (priority and filter of the
-- crates, extractors, inserters and sorters in the network, so nobody has to type /nl_filter with coordinates).
local network = require("network")
local orders = require("orders")
local craft = require("craft_page")
local TEXT = "nordic_logistics.terminal."
local WINDOW, REACH2, MAX_FILTER = "order_terminal", 36, 24
local WAIT = { no_stock = true, no_room = true, not_connected = true, unloaded = true, no_capacity = true }
local DIM, WARN = "#a99d8d", "#ec957d"

local sessions = {} -- player -> { x, y, z, page, amount, held, route, ids = { [row id] = what it stands for } }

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
    if sessions[player] then tnx.ui.close(player, WINDOW) end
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

local function amounts(add, s)
    local options = {}
    for i, n in ipairs({ "1", "2", "4", "8", "10", "16", "32", "64", "100", "256" }) do options[i] = { id = n, text = n } end
    add({ type = "choice", id = "amount", text = TEXT .. "amount", options = options, value = tostring(s.amount), notify = true })
end

local function stock_list(add, s, id, stock, more)
    local rows = {}
    for _, e in ipairs(stock) do
        if #rows == 120 then break end
        -- only whole kinds can be kept stocked: a worn tool or another thing with its own state is ordered one by one
        if id == "order" or not e.data then
            rows[#rows + 1] = { id = row_id(s, "stock", e.key), item = e.item, count = e.count, note = e.data and TEXT .. "own_state" or nil }
        end
    end
    for _, r in ipairs(more or {}) do rows[#rows + 1] = r end
    if #rows == 0 then return add({ type = "label", text = TEXT .. "empty", color = WARN }) end
    add({ type = "list", id = id, rows = rows, height = 240, search = true, press = true, placeholder = TEXT .. "search" })
end

local function order_page(add, s)
    amounts(add, s)
    heading(add, "order_help")
    stock_list(add, s, "order", (network.stock(s.nodes)))
    local rows = {}
    for _, o in ipairs(orders.active(s)) do
        if #rows == 40 then break end
        local waits = o.state == "waiting"
        rows[#rows + 1] = { id = row_id(s, "active", tostring(o.id)), item = tnx.items.split_key(o.item).item, count = math.ceil(o.left),
            note = TEXT .. (waits and "wait_" .. (WAIT[o.reason] and o.reason or "other") or "on_the_way"), color = waits and WARN or nil }
    end
    if #rows > 0 then
        heading(add, "active")
        add({ type = "list", id = "active", rows = rows, height = 100, press = true })
    end
    rows = {}
    for _, w in ipairs(orders.waiting(s)) do rows[#rows + 1] = { id = row_id(s, "take", w.key), item = w.item, count = math.floor(w.count) } end
    if #rows > 0 then
        heading(add, "ready")
        add({ type = "list", id = "take", rows = rows, height = 100, press = true })
    end
end

local function keep_page(add, s)
    local rows = {}
    for _, k in ipairs(orders.keep(s)) do rows[#rows + 1] = { id = row_id(s, "keep", k.item), item = k.item, count = k.count } end
    heading(add, "keep_help")
    if #rows > 0 then add({ type = "list", id = "kept", rows = rows, height = 130, press = true }) end
    amounts(add, s)
    if s.held ~= "" then add({ type = "button", id = "keep_held", text = TEXT .. "keep_held" }) end
    local stock, had = network.stock(s.nodes), {}
    for _, e in ipairs(stock) do had[e.key] = true end
    stock_list(add, s, "keep", stock, craft.rows(s, { row_id = row_id }, had)) -- what the benches can make can be kept stocked too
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
            if #rows == 120 then break end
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
    for _, e in ipairs((network.stock(s.nodes))) do
        if #rows == 120 then break end
        if not listed[e.item] then
            listed[e.item] = true
            rows[#rows + 1] = { id = row_id(s, "filter", e.item), item = e.item }
        end
    end
    if #rows > 0 then add({ type = "list", id = "filter", rows = rows, height = 240, search = true, press = true, placeholder = TEXT .. "search" }) end
    add({ type = "button", id = "back", text = TEXT .. "back" })
end

local HELPERS = { amounts = amounts, heading = heading, row_id = row_id }
local PAGES = { order = order_page, craft = function(add, s) craft.page(add, s, HELPERS) end, keep = keep_page, routes = routes_page }

local function render(player)
    local s = sessions[player]
    if not s then return end
    if not can_use(player, s) then return close(player) end
    -- the way through the network is walked every fifth time; what is in the storages is read every time
    s.age = (s.age or 0) + 1
    if not s.nodes or s.age >= 5 then s.nodes, s.age = network.scan(s, s.page ~= "routes"), 0 end
    local tabs = {}
    for i, id in ipairs({ "order", "craft", "keep", "routes" }) do tabs[i] = { id = id, text = TEXT .. "page_" .. id } end
    local widgets = { { type = "tabs", id = "page", tabs = tabs, value = s.page, notify = true } }
    PAGES[s.page](function(w) widgets[#widgets + 1] = w end, s)
    tnx.ui.open(player, WINDOW, { title = "block.nordic_logistics.order_terminal", width = 520, widgets = widgets })
end

tnx.on("block_used", function(e)
    if e.block ~= orders.BLOCK or (e.frame or 0) ~= 0 then return end
    local s = { x = e.x, y = e.y, z = e.z, page = "order", amount = 16, held = e.item or "", ids = {}, by = {}, last = 0 }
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

local ACTIONS = {
    order = function(player, s, key)
        local n, why = orders.order(s, select(2, network.stock(network.scan(s, true)))[key], s.amount)
        if n == 0 then say(player, "wait_" .. (WAIT[why] and why or "other"))
        else tnx.play_sound("nordic_logistics:order", s.x + 0.5, s.y + 0.5, s.z + 0.5) end
    end,
    active = function(_, _, id) tnx.transport.cancel_order(tonumber(id)) end,
    take = function(player, s, key)
        for _, w in ipairs(orders.waiting(s)) do
            if w.key == key then
                local n = tnx.transport.extract(s.x, s.y, s.z, key, w.count)
                if n > 0 then tnx.inventory.give(player, w.item, n, w.data) end
            end
        end
    end,
    keep = function(player, s, item) if not orders.set_keep(s, item, s.amount) then say(player, "keep_full") end end,
    kept = function(_, s, item) orders.set_keep(s, item, 0) end,
    route = function(player, s, key)
        for _, n in ipairs(s.nodes) do
            if n.x .. "," .. n.y .. "," .. n.z == key then
                if tnx.areas.can("player:" .. player, "use", { x = n.x, y = n.y, z = n.z }).allowed then s.route = n else say(player, "protected") end
            end
        end
    end,
    filter = function(player, s, item) if s.route and not toggle_filter(s.route, item) then say(player, "filter_full") end end,
}

for id, f in pairs(craft.ACTIONS) do ACTIONS[id] = f end

tnx.on("ui_action", function(e)
    local s = sessions[e.player]
    if not s or e.window ~= WINDOW then return end
    if not can_use(e.player, s) then return close(e.player) end
    if e.button == "back" then s.route, s.nodes = nil, nil
    elseif e.button == "craft_back" then s.craft = nil
    elseif e.button == "craft_start" then if s.craft then craft.start(e.player, s) end
    elseif e.button == "keep_held" then ACTIONS.keep(e.player, s, s.held)
    elseif ACTIONS[e.button] and s.ids[e.row] then ACTIONS[e.button](e.player, s, s.ids[e.row]) end
    render(e.player)
end)

tnx.on("ui_changed", function(e)
    local s = sessions[e.player]
    if not s or e.window ~= WINDOW then return end
    if not can_use(e.player, s) then return close(e.player) end
    if e.field == "page" and PAGES[e.value] then s.page, s.route, s.nodes, s.craft = e.value, nil, nil, nil
    elseif e.field == "amount" then s.amount = tonumber(e.value) or 16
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
tnx.on("ui_closed", function(e) if e.window == WINDOW then sessions[e.player] = nil end end)
tnx.on("player_left", function(e) sessions[e.id] = nil end)
tnx.on("world_stopping", function() sessions = {} end)
