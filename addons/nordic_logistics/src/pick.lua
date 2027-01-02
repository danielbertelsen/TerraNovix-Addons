-- The small window over the order terminal: how many of a thing the player wants. What is in the storages is fetched, and the benches make the
-- rest; the window shows what that takes and what is missing before anything is ordered. With `keep` it sets how many to keep stocked.
local network = require("network")
local orders = require("orders")
local crafting = require("crafting")
local TEXT = "nordic_logistics.pick."
local GREEN, WARN = "#9fd48a", "#ec957d"
local M = { WINDOW = "order_amount", MAX = 9999, STEPS = { -64, -10, -1, 1, 10, 64 }, GREEN = GREEN }

local function sorted(bag)
    local list = {}
    for item, n in pairs(bag) do list[#list + 1] = { item = item, n = n } end
    table.sort(list, function(a, b) return a.item < b.item end)
    return list
end

-- What the network can do about it: the entry of the storages, how many come from there, how many must be made, and the plan for those.
local function check(s)
    local p = s.pick
    local entry = select(2, network.stock(s.nodes))[p.key]
    local have = entry and entry.count or 0
    local c = { entry = entry, have = have, fetch = math.min(have, p.n), make = 0 }
    c.makes = not p.data and select(2, crafting.recipes(s))[p.item] or false
    if c.makes and p.n > have then
        c.make = p.n - have
        c.plan = crafting.plan(s, p.item, c.make, c.fetch)
    end
    c.ok = c.make > 0 and c.plan ~= nil and c.plan.ok or c.make == 0 and c.fetch > 0
    return c
end

local function rows_of(p, c)
    local rows = {}
    local function row(item, n, note, color, args)
        if #rows < 200 then rows[#rows + 1] = { id = "r" .. #rows, item = item, count = math.ceil(n), note = TEXT .. note, args = args, color = color } end
    end
    if not c.plan then return rows end
    for _, m in ipairs(sorted(c.plan.missing)) do
        local have = math.floor(c.plan.used[m.item] or 0)
        row(m.item, m.n, "missing", WARN, { have = have, need = have + math.ceil(m.n) })
    end
    if c.fetch > 0 then row(p.item, c.fetch, "from_storage") end
    for _, m in ipairs(sorted(c.plan.used)) do
        if not c.plan.missing[m.item] then row(m.item, m.n, "from_storage") end
    end
    for _, st in ipairs(c.plan.steps) do
        for _, g in ipairs(sorted(st.gives)) do row(g.item, math.floor(g.n), g.item == p.item and "result" or "on_the_way", GREEN) end
    end
    return rows
end

function M.render(player, s)
    local p = s.pick
    local c = check(s)
    local widgets = {}
    local function add(w) widgets[#widgets + 1] = w end
    add({ type = "image", item = p.item, width = 48 })
    add({ type = "label", inline = true, text = TEXT .. (c.makes and "stock_and_make" or "stock"), args = { n = c.have } })
    for i, d in ipairs(M.STEPS) do
        if d == 1 then add({ type = "text", id = "amount", inline = true, value = tostring(p.n), max_length = 4, notify = true }) end
        add({ type = "button", id = "step" .. i, text = d > 0 and "+" .. d or tostring(d), inline = i > 1 })
    end
    if p.keep then add({ type = "label", text = TEXT .. "keep_help", size = 15 })
    else
        local short = not c.makes and p.n > c.have
        local text = short and "short" or c.make == 0 and "fetch" or not c.plan and "no_bench" or c.plan.ok and "plan_ok" or "plan_missing"
        add({ type = "label", text = TEXT .. text, args = { n = c.have }, color = (short or not c.ok) and WARN or GREEN })
        local rows = rows_of(p, c)
        if #rows > 0 then add({ type = "list", id = "plan", rows = rows, height = 260 }) end
    end
    -- never turned off: a number just typed is checked when the button is pressed
    add({ type = "button", id = "go", text = TEXT .. (p.keep and "keep" or "order") })
    add({ type = "button", id = "back", text = "nordic_logistics.terminal.back", inline = true })
    tnx.ui.open(player, M.WINDOW, { title = TEXT .. (p.keep and "keep_title" or "title"), width = 560, widgets = widgets })
end

-- The number the player has typed, or what it was.
function M.read(p, typed)
    local n = tonumber(typed)
    if n and n == n then p.n = math.floor(math.max(1, math.min(M.MAX, n))) end
end

function M.step(p, i)
    local d = M.STEPS[i]
    p.n = p.n == 1 and d > 1 and d or math.max(1, math.min(M.MAX, p.n + d)) -- from 1 to 10 and 64, not 11 and 65
end

-- Orders it. Gives false and why when it cannot be done; then nothing has been ordered.
function M.order(s, player)
    local p, c = s.pick, check(s)
    if not c.ok then return false, c.make > 0 and "pick.plan_missing" or "terminal.wait_no_stock" end
    local who = orders.player_name(player)
    orders.remember_ready(s, p.item, who)
    if c.make > 0 and not crafting.start(s, p.item, c.make, "order", c.fetch, who) then return false, "pick.busy" end
    local n, why = 0, nil
    if c.fetch > 0 then n, why = orders.order_all(s, c.entry, c.fetch, orders.order_by(who)) end
    if n == 0 and c.make == 0 then return false, "terminal.wait_" .. tostring(why) end
    return true
end

return M
