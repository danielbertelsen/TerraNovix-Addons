-- The page "Craft" of the order terminal: what the benches on the network can make, the plan for it (every step, what comes from the
-- storages and what is missing), and what is being made now.
local crafting = require("crafting")
local TEXT = "nordic_logistics.craft."
local WARN = "#ec957d"
local M = { ACTIONS = {} }

local function sorted(bag)
    local list = {}
    for item, n in pairs(bag) do list[#list + 1] = { item = item, n = n } end
    table.sort(list, function(a, b) return a.item < b.item end)
    return list
end

local function plan_page(add, s, h)
    h.amounts(add, s)
    local p = crafting.plan(s, s.craft, s.amount)
    add({ type = "item", id = "craft_item", item = s.craft, count = s.amount, enabled = false })
    if not p then add({ type = "label", text = TEXT .. "no_bench", color = WARN })
    else
        local rows = {}
        for _, m in ipairs(sorted(p.missing)) do rows[#rows + 1] = { id = "m" .. #rows, item = m.item, count = math.ceil(m.n), note = TEXT .. "missing", color = WARN } end
        for _, m in ipairs(sorted(p.used)) do rows[#rows + 1] = { id = "u" .. #rows, item = m.item, count = math.ceil(m.n), note = TEXT .. "from_storage" } end
        for _, st in ipairs(p.steps) do
            for _, g in ipairs(sorted(st.gives)) do
                rows[#rows + 1] = { id = "s" .. #rows, item = g.item, count = math.floor(g.n), note = TEXT .. (g.item == s.craft and "result" or "on_the_way"), color = "#9fd48a" }
            end
        end
        for i = #rows, 121, -1 do rows[i] = nil end
        add({ type = "label", text = TEXT .. (p.ok and "plan_ok" or "plan_missing"), size = 15, color = not p.ok and WARN or nil })
        if #rows > 0 then add({ type = "list", id = "plan", rows = rows, height = 260 }) end
    end
    add({ type = "button", id = "craft_start", text = TEXT .. "start", args = { n = s.amount }, enabled = p ~= nil and p.ok })
    add({ type = "button", id = "craft_back", text = "nordic_logistics.terminal.back", inline = true })
end

-- The things the benches can make, as rows for a list. Used by "Keep stocked" too.
function M.rows(s, h, skip)
    local rows = {}
    for _, m in ipairs(sorted(select(2, crafting.recipes(s)))) do
        if #rows == 120 then break end
        if not (skip and skip[m.item]) then rows[#rows + 1] = { id = h.row_id(s, "stock", m.item), item = m.item, note = TEXT .. "can_make" } end
    end
    return rows
end

function M.page(add, s, h)
    if s.craft then return plan_page(add, s, h) end
    h.amounts(add, s)
    local rows = M.rows(s, h)
    if #rows == 0 then add({ type = "label", text = TEXT .. "none", color = WARN })
    else
        h.heading(add, "craft_help")
        add({ type = "list", id = "craft", rows = rows, height = 240, search = true, press = true, placeholder = "nordic_logistics.terminal.search" })
    end
    rows = {}
    for _, j in ipairs(crafting.jobs(s)) do
        local left, all = 0, 0
        for _, st in ipairs(j.steps) do left, all = left + st.left, all + st.runs end
        rows[#rows + 1] = { id = h.row_id(s, "job", tostring(j.id)), item = j.item, count = j.count, color = j.lacks and WARN or nil,
            note = j.lacks and TEXT .. "waits" or TEXT .. (left == all and "fetching" or left > 0 and "working" or "coming") }
    end
    if #rows > 0 then
        h.heading(add, "jobs")
        add({ type = "list", id = "job", rows = rows, height = 120, press = true })
    end
end

function M.ACTIONS.craft(_, s, item) s.craft = item end
function M.ACTIONS.job(_, _, id) crafting.cancel(tonumber(id)) end
function M.start(player, s)
    if crafting.start(s, s.craft, s.amount, "order") then
        s.craft = nil
        tnx.play_sound("nordic_logistics:order", s.x + 0.5, s.y + 0.5, s.z + 0.5)
    else tnx.players.message(player, TEXT .. "plan_missing") end
end

return M
