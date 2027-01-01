-- The small window over the terminal: how many of a thing the player wants. What is in the racks is taken, and the assemblers make the rest;
-- the window shows what that takes and what is missing before anything is asked for.
local rules = require("rules")
local nets = require("net")
local crafting = require("crafting")
local assembler = require("assembler")
local TEXT = rules.L .. "pick."
local M = { MAX = 9999, STEPS = { -64, -10, -1, 1, 10, 64 } }

local function sorted(bag)
    local list = {}
    for item, n in pairs(bag) do list[#list + 1] = { item = item, n = n } end
    table.sort(list, function(a, b) return a.item < b.item end)
    return list
end

-- What the network can do about it: how many come from the racks, how many must be made, and the plan for those.
local function check(net, p)
    local entry = select(2, nets.stock(net))[p.key]
    local have = entry and entry.count or 0
    local c = { have = have, fetch = math.min(have, p.n), make = 0 }
    c.makes = not p.data and select(2, assembler.recipes(net))[p.item] or false
    if c.makes and p.n > have then
        c.make = p.n - have
        c.plan = crafting.plan(net, p.item, c.make, c.fetch)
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
        row(m.item, m.n, "missing", rules.WARN, { have = have, need = have + math.ceil(m.n) })
    end
    if c.fetch > 0 then row(p.item, c.fetch, "from_storage") end
    for _, m in ipairs(sorted(c.plan.used)) do
        if not c.plan.missing[m.item] then row(m.item, m.n, "from_storage") end
    end
    for _, st in ipairs(c.plan.steps) do
        for _, g in ipairs(sorted(st.gives)) do row(g.item, math.floor(g.n), g.item == p.item and "result" or "on_the_way", rules.GREEN) end
    end
    return rows
end

function M.draw(net, p)
    local c = check(net, p)
    local widgets = {}
    local function add(w) widgets[#widgets + 1] = w end
    add({ type = "image", item = p.item, width = 48 })
    add({ type = "label", inline = true, text = TEXT .. (c.makes and "stock_and_make" or "stock"), args = { n = c.have } })
    for i, d in ipairs(M.STEPS) do
        if d == 1 then add({ type = "text", id = "amount", inline = true, value = tostring(p.n), max_length = 4, notify = true }) end
        add({ type = "button", id = "step" .. i, text = d > 0 and "+" .. d or tostring(d), inline = i > 1 })
    end
    local short = not c.makes and p.n > c.have
    local text = short and "short" or c.make == 0 and "fetch" or not c.plan and "no_assembler" or c.plan.ok and "plan_ok" or "plan_missing"
    add({ type = "label", text = TEXT .. text, args = { n = c.have }, color = (short or not c.ok) and rules.WARN or rules.GREEN })
    if c.make > 0 and net.jobs < 1 then add({ type = "label", text = TEXT .. "no_processor", color = rules.WARN }) end
    local rows = rows_of(p, c)
    if #rows > 0 then add({ type = "list", id = "plan", rows = rows, height = 260 }) end
    -- never turned off: a number just typed is checked when the button is pressed
    add({ type = "button", id = "go", text = TEXT .. (c.make > 0 and "make" or "take") })
    add({ type = "button", id = "back", text = TEXT .. "back", inline = true })
    return { title = TEXT .. "title", width = 560, widgets = widgets }
end

-- The number the player has typed, or what it was.
function M.read(p, typed)
    local n = tonumber(typed)
    if n and n == n then p.n = math.floor(math.max(1, math.min(M.MAX, n))) end
end

function M.step(p, i)
    local d = M.STEPS[i]
    if d then p.n = p.n == 1 and d > 1 and d or math.max(1, math.min(M.MAX, p.n + d)) end -- from 1 to 10 and 64, not 11 and 65
end

-- Takes what there is into the player's bag and starts a job for the rest. Gives false and why when it cannot; then nothing has happened.
function M.go(net, p, player)
    local c = check(net, p)
    if not c.ok then return false, c.make > 0 and "plan_missing" or "gone" end
    if c.make > 0 then
        local ok, why = crafting.start(net, p.item, c.make, player, c.fetch)
        if not ok then return false, why end
    end
    local n = math.min(c.fetch, rules.bag_room(player, p.key))
    if n > 0 then
        n = nets.take(net, p.key, n)
        if n > 0 then tnx.inventory.give(player, p.item, n, p.data) end
    end
    if n < c.fetch then rules.say(player, "pick.bag_full") end
    return true
end

return M
