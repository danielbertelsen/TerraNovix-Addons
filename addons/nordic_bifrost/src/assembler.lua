-- The assembler: does the recipes on the cards in it, with the speed of the processors in the network. Beside a machine or a furnace it can
-- also hold what that one makes: then it hands the ingredients over and takes the result back (crafting.lua).
local rules = require("rules")
local hall = require("hall")
local nets = require("net")
local P, L = rules.P, rules.L .. "assembler."
local M = { BLOCK = P .. "assembler", CARD = P .. "recipe_card", COMP = P .. "recipes", MAX = 9, FURNACE = "furnace" }
hall.endpoint(M.BLOCK)

-- r = the recipe, i = what it makes, m = the machine it needs beside the assembler ("" = none)
local fields = {}
for i = 1, M.MAX do
    for _, k in ipairs({ "r", "i", "m" }) do fields[k .. i] = { type = "string", default = "" } end
end
tnx.register_component_type({ id = M.COMP, fields = fields })
tnx.set_components(M.BLOCK, { components = { [M.COMP] = {} } })

-- What it can: { { recipe, item, machine } }.
function M.learned(b)
    local c, list = tnx.components.get_block(b.x, b.y, b.z, M.COMP) or {}, {}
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
    tnx.components.set_block(b.x, b.y, b.z, M.COMP, values)
end

-- The machines and furnaces beside it: { { x, y, z, machine } }.
function M.beside(b)
    local found = {}
    for _, d in ipairs(rules.DIRS) do
        local x, y, z = b.x + d[1], b.y + d[2], b.z + d[3]
        local m = tnx.machines.info(x, y, z)
        if m then found[#found + 1] = { x = x, y = y, z = z, machine = m.machine }
        elseif not tostring(tnx.world.get_block(x, y, z)):find(P, 1, true) then
            local c = tnx.containers.list(x, y, z)
            if c.ok and c.kind == "furnace" then found[#found + 1] = { x = x, y = y, z = z, machine = M.FURNACE } end
        end
    end
    return found
end

-- ---- The window ----------------------------------------------------------------------------------------------------------------

-- The recipes it can do by itself, by the addon they come from (read once: they do not change while the world runs).
local book
local function by_hand()
    if book then return book end
    book = { mods = {}, item = {}, of = {} }
    for _, r in ipairs(tnx.recipes.list()) do
        if (r.station == "hand" or r.station == "base:workbench") and #(r.needs or {}) == 0 and not r.locked then
            local k = { recipe = r.id, item = r.result.item, count = r.result.count, machine = "" }
            if not book.of[r.mod] then
                book.of[r.mod] = {}
                book.mods[#book.mods + 1] = r.mod
            end
            table.insert(book.of[r.mod], k)
            book.item[k.item] = book.item[k.item] or {}
            table.insert(book.item[k.item], k)
        end
    end
    table.sort(book.mods)
    return book
end
tnx.on("world_stopping", function() book = nil end)

local function by_machine(machine)
    local found = {}
    if machine == M.FURNACE then
        for _, r in ipairs(tnx.recipes.list({ type = "smelting" })) do
            if not r.locked then found[#found + 1] = { recipe = r.id, item = r.result.item, count = r.result.count, machine = machine } end
        end
        return found
    end
    for _, r in ipairs(tnx.production.recipes({ machine = machine })) do
        local item, things = nil, true
        for id in pairs(r.inputs or {}) do things = things and (id:sub(1, 1) == "#" or tnx.items.exists(id)) end -- liquids are not ours
        for id, n in pairs(r.outputs or {}) do
            things = things and tnx.items.exists(id)
            if not item or n > r.outputs[item] then item = id end
        end
        if item and things then found[#found + 1] = { recipe = r.id, item = item, count = r.outputs[item], machine = machine } end
    end
    return found
end

-- Where the recipes in the list come from: what the player held, the machines beside it, or an addon.
local function choices(s)
    local all, options, lists, seen = by_hand(), {}, {}, {}
    local function add(id, text, l, args)
        if l and #l > 0 then options[#options + 1], lists[id] = { id = id, text = text, args = args }, l end
    end
    add("held", L .. "held", all.item[s.held])
    for _, m in ipairs(M.beside(s)) do
        if not seen[m.machine] then
            seen[m.machine] = true
            add("m" .. #options, m.machine == M.FURNACE and L .. "furnace" or "block." .. m.machine:gsub(":", "."), by_machine(m.machine))
        end
    end
    for i, mod in ipairs(all.mods) do add("a" .. i, mod == "base" and L .. "base" or mod, all.of[mod]) end
    return options, lists
end

local window = rules.window("assembler", {
    ok = function(player, s) return rules.can_use(player, s, M.BLOCK) end,
    draw = function(_, s)
        local options, lists = choices(s)
        if not lists[s.from] then s.from = options[1] and options[1].id end
        s.rows = {}
        local known, rows, more = {}, {}, {}
        for i, k in ipairs(M.learned(s)) do
            known[k.recipe] = true
            s.rows["k" .. i] = k
            rows[i] = { id = "k" .. i, item = k.item, note = k.recipe:match(":(.*)") }
        end
        local widgets = { { type = "label", text = L .. (#rows > 0 and "knows" or "knows_none"), args = { n = #rows, max = M.MAX }, size = 15, color = rules.DIM } }
        if #rows > 0 then widgets[2] = { type = "list", id = "forget", rows = rows, height = 150, press = true } end
        if #options > 0 then
            widgets[#widgets + 1] = { type = "choice", id = "from", text = L .. "from", options = options, value = s.from, notify = true }
            for i, k in ipairs(lists[s.from]) do
                if #more == 200 then break end
                if not known[k.recipe] then
                    s.rows["r" .. i] = k
                    more[#more + 1] = { id = "r" .. i, item = k.item, count = math.floor(k.count), note = k.recipe:match(":(.*)") }
                end
            end
            if #more > 0 then widgets[#widgets + 1] = { type = "list", id = "learn", rows = more, height = 260, search = true, press = true, placeholder = rules.L .. "terminal.search" } end
        end
        return { title = "block.nordic_bifrost.assembler", width = 480, widgets = widgets }
    end,
    press = function(player, s, e)
        local k = s.rows[e.row or ""]
        if not k then return end
        local list, had = M.learned(s), false
        for i = #list, 1, -1 do
            if list[i].recipe == k.recipe then table.remove(list, i) had = true end
        end
        if e.button == "learn" and not had then -- a blank card from the bag, or else from the network
            if #list == M.MAX then return rules.say(player, "assembler.full", { max = M.MAX }) end
            if tnx.recipes.locked(player, k.recipe) then return rules.say(player, "assembler.locked") end
            local net = nets.of(s)
            if tnx.inventory.count(player, M.CARD) > 0 then tnx.inventory.take(player, M.CARD, 1)
            elseif not net or nets.take(net, M.CARD, 1) < 1 then return rules.say(player, "assembler.no_card") end
            list[#list + 1] = k
        elseif e.button == "forget" and had then tnx.inventory.give(player, M.CARD, 1)
        else return end
        write(s, list)
        if nets.of(s) then nets.of(s).recipes = nil end
    end,
    change = function(_, s, e) if e.field == "from" then s.from = e.value end end,
})
tnx.on("block_used", function(e)
    if e.block == M.BLOCK and (e.frame or 0) == 0 then window.open(e.player, { x = e.x, y = e.y, z = e.z, held = e.item or "", rows = {} }) end
end)

tnx.on("before_block_change", function(e)
    if e.old ~= M.BLOCK or e.new == M.BLOCK or (e.frame or 0) ~= 0 then return end
    local n = #M.learned(e)
    if n == 0 then return end
    write(e, {}) -- never twice, should another addon stop the change
    tnx.drops.spawn(M.CARD, n, e.x + 0.5, e.y + 0.5, e.z + 0.5)
end)

-- The assemblers in a network by what they know: { [recipe] = { { x, y, z, machine } } }, and the things they make. Kept until the network is found anew.
function M.recipes(net)
    if net.recipes then return net.recipes, net.makes end
    local by, makes = {}, {}
    for _, b in ipairs(net.ends[M.BLOCK] or {}) do
        for _, k in ipairs(M.learned(b)) do
            by[k.recipe] = by[k.recipe] or {}
            table.insert(by[k.recipe], { x = b.x, y = b.y, z = b.z, machine = k.machine })
            makes[k.item] = true
        end
    end
    net.recipes, net.makes = by, makes
    return by, makes
end

return M
