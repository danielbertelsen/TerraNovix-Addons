-- The crafting bench: a machine on the pipe network that has learned up to nine recipes. What it needs comes through the pipes and what it
-- makes goes out the same way (crafting.lua runs it). Next to a machine or a furnace it can also learn what that one makes: then the bench
-- hands the things over and takes the result back.
local network = require("network")
local P = "nordic_logistics:"
local M = { BLOCK = P .. "crafting_bench", KNOWS = P .. "bench_recipes", MAX = 9, FURNACE = "furnace" }

-- Slots like in the order terminal: only what is sent here comes in.
local slots = {}
for i = 1, 8 do slots["s" .. i] = { capacity = 64, port = "none" } end
tnx.register_machine({ id = M.BLOCK, block = M.BLOCK, screen = false, buffers = { [P .. "none"] = { capacity = 1, port = "none" } }, slots = slots })

-- r = the recipe, i = what it makes, m = the machine it needs next to the bench ("" = the bench itself)
local fields = {}
for i = 1, M.MAX do
    for _, k in ipairs({ "r", "i", "m" }) do fields[k .. i] = { type = "string", default = "" } end
end
tnx.register_component_type({ id = M.KNOWS, fields = fields })
tnx.set_components(M.BLOCK, { components = { [M.KNOWS] = {} } })

-- What the bench has learned: { { recipe, item, machine } }.
function M.learned(b)
    local c, list = tnx.components.get_block(b.x, b.y, b.z, M.KNOWS) or {}, {}
    for i = 1, M.MAX do
        if (c["r" .. i] or "") ~= "" then list[#list + 1] = { recipe = c["r" .. i], item = c["i" .. i], machine = c["m" .. i] } end
    end
    return list
end

local function write(b, list)
    local values = {}
    for i = 1, M.MAX do
        local k = list[i] or { recipe = "", item = "", machine = "" }
        values["r" .. i], values["i" .. i], values["m" .. i] = k.recipe, k.item, k.machine
    end
    tnx.components.set_block(b.x, b.y, b.z, M.KNOWS, values)
    network.forget()
end

-- The machines and furnaces next to the bench: { { x, y, z, machine } }.
function M.beside(b)
    local list = {}
    for _, d in ipairs(network.DIRS) do
        local x, y, z = b.x + d[1], b.y + d[2], b.z + d[3]
        local m = tnx.machines.info(x, y, z)
        if m and m.machine:sub(1, #P) ~= P then list[#list + 1] = { x = x, y = y, z = z, machine = m.machine }
        elseif not m then
            local c = tnx.containers.list(x, y, z)
            if c.ok and c.kind == "furnace" then list[#list + 1] = { x = x, y = y, z = z, machine = M.FURNACE } end
        end
    end
    return list
end

-- ---- The window ----------------------------------------------------------------------------------------------------------------
local TEXT, WINDOW, REACH2 = P:gsub(":", ".") .. "bench.", "crafting_bench", 36
local sessions = {} -- player -> { x, y, z, held, from, rows = { [row id] = recipe } }

-- The recipes a bench can do by itself, by the addon they come from (read once: they do not change while the world runs).
local book
local function by_hand()
    if book then return book end
    book = { mods = {}, item = {} }
    for _, r in ipairs(tnx.recipes.list()) do
        if (r.station == "hand" or r.station == "base:workbench") and #(r.needs or {}) == 0 and not r.locked then
            local k = { recipe = r.id, item = r.result.item, count = r.result.count, machine = "" }
            if not book[r.mod] then
                book[r.mod] = {}
                book.mods[#book.mods + 1] = r.mod
            end
            table.insert(book[r.mod], k)
            book.item[k.item] = book.item[k.item] or {}
            table.insert(book.item[k.item], k)
        end
    end
    table.sort(book.mods)
    return book
end

local function by_machine(machine)
    local list = {}
    if machine == M.FURNACE then
        for _, r in ipairs(tnx.recipes.list({ type = "smelting" })) do
            if not r.locked then list[#list + 1] = { recipe = r.id, item = r.result.item, count = r.result.count, machine = machine } end
        end
        return list
    end
    for _, r in ipairs(tnx.production.recipes({ machine = machine })) do
        local item, things = nil, true
        for id in pairs(r.inputs or {}) do things = things and (id:sub(1, 1) == "#" or tnx.items.exists(id)) end -- pipes for liquids are not ours
        for id, n in pairs(r.outputs or {}) do
            things = things and tnx.items.exists(id)
            if not item or n > r.outputs[item] then item = id end
        end
        if item and things then list[#list + 1] = { recipe = r.id, item = item, count = r.outputs[item], machine = machine } end
    end
    return list
end

local function can_use(player, s)
    if tnx.world.get_block(s.x, s.y, s.z) ~= M.BLOCK then return false end
    for _, p in ipairs(tnx.players.list()) do
        if p.id == player and (p.frame or 0) == 0 then
            local dx, dy, dz = p.x - s.x - 0.5, p.y - s.y - 0.5, p.z - s.z - 0.5
            return dx * dx + dy * dy + dz * dz <= REACH2 and tnx.areas.can("player:" .. player, "use", { x = s.x, y = s.y, z = s.z }).allowed
        end
    end
    return false
end

local function choices(s)
    local all, options, list = by_hand(), {}, {}
    local function add(id, text, recipes)
        if #options == 32 then return end
        options[#options + 1], list[id] = { id = id, text = text }, recipes
    end
    if all.item[s.held] then add("held", TEXT .. "held", all.item[s.held]) end
    local seen = {}
    for _, m in ipairs(M.beside(s)) do
        if not seen[m.machine] then
            seen[m.machine] = true
            add("m" .. #options, m.machine == M.FURNACE and TEXT .. "furnace" or "block." .. m.machine:gsub(":", "."), by_machine(m.machine))
        end
    end
    for i, mod in ipairs(all.mods) do add("a" .. i, mod == "base" and TEXT .. "base" or mod, all[mod]) end
    return options, list
end

local function render(player)
    local s = sessions[player]
    if not can_use(player, s) then
        sessions[player] = nil
        return tnx.ui.close(player, WINDOW)
    end
    local options, lists = choices(s)
    if not lists[s.from] then s.from = options[1] and options[1].id end
    s.rows = {}
    local known, rows, more = {}, {}, {}
    for i, k in ipairs(M.learned(s)) do
        known[k.recipe] = true
        s.rows["k" .. i] = k
        rows[i] = { id = "k" .. i, item = k.item, note = k.recipe:match(":(.*)") }
    end
    local widgets = { { type = "label", text = TEXT .. (#rows > 0 and "knows" or "knows_none"), args = { n = #rows, max = M.MAX }, size = 15, color = "#a99d8d" } }
    if #rows > 0 then widgets[2] = { type = "list", id = "forget", rows = rows, height = 150, press = true } end
    if #options > 0 then
        widgets[#widgets + 1] = { type = "choice", id = "from", text = TEXT .. "from", options = options, value = s.from, notify = true }
        for i, k in ipairs(lists[s.from]) do
            if #more == 200 then break end
            if not known[k.recipe] then
                s.rows["r" .. i] = k
                more[#more + 1] = { id = "r" .. i, item = k.item, count = math.floor(k.count), note = k.recipe:match(":(.*)") }
            end
        end
        if #more > 0 then widgets[#widgets + 1] = { type = "list", id = "learn", rows = more, height = 260, search = true, press = true, placeholder = "nordic_logistics.terminal.search" } end
    end
    tnx.ui.open(player, WINDOW, { title = "block.nordic_logistics.crafting_bench", width = 480, widgets = widgets })
end

tnx.on("block_used", function(e)
    if e.block ~= M.BLOCK or (e.frame or 0) ~= 0 then return end
    local s = { x = e.x, y = e.y, z = e.z, held = e.item or "" }
    if not network.may_use(e.player, s) then return end
    if not can_use(e.player, s) then return end
    sessions[e.player] = s
    render(e.player)
end)

tnx.on("ui_action", function(e)
    local s = sessions[e.player]
    if not s or e.window ~= WINDOW then return end
    local k = s.rows[e.row or ""]
    if k and can_use(e.player, s) then
        local list = M.learned(s)
        for i = #list, 1, -1 do
            if list[i].recipe == k.recipe then table.remove(list, i) end
        end
        if e.button == "learn" then
            if #list == M.MAX then return tnx.players.message(e.player, TEXT .. "full", { max = M.MAX }) end
            if tnx.recipes.locked(e.player, k.recipe) then return tnx.players.message(e.player, TEXT .. "locked") end
            list[#list + 1] = k
        end
        write(s, list)
    end
    render(e.player)
end)

tnx.on("ui_changed", function(e)
    local s = sessions[e.player]
    if not s or e.window ~= WINDOW or e.field ~= "from" then return end
    s.from = e.value
    render(e.player)
end)
tnx.on("ui_closed", function(e) if e.window == WINDOW then sessions[e.player] = nil end end)
tnx.on("player_left", function(e) sessions[e.id] = nil end)
tnx.on("world_stopping", function() sessions, book = {}, nil end)

return M
