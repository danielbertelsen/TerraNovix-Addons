-- The racks in a data hall: four places each, for disks (storage) or processors (computing). A disk rack is a storage of 64 kinds as large as
-- its disks; it is switched on by the hall (hall.lua) and answers nobody while the power is out, but keeps what it has.
local rules = require("rules")
local P, L = rules.P, rules.L .. "rack."
local M = { DISK = P .. "disk_rack", CPU = P .. "compute_rack", COMP = P .. "cards", changed = {} }
local KIND = { [M.DISK] = rules.DISKS, [M.CPU] = rules.CPUS }
local MOST = 0
for _, d in pairs(rules.DISKS) do MOST = math.max(MOST, d.size * rules.CARDS) end

-- The data resource is for things, so a hall is a chest to everyone else. Nothing may flow by itself, though (a machine beside a cable would be
-- filled with ore): so next to nothing a second is let through, and Lua moves things straight in and out. So little that it never adds up to what
-- the engine counts as something (1e-9): then it would look through every kind in every rack in each step, for nothing.
M.NO_FLOW = 1e-30
tnx.register_resource({ id = rules.DATA, kind = "item", unit = "1/s", typed = true })
tnx.register_grid_node({ block = M.DISK, resource = rules.DATA, role = "storage", rate = M.NO_FLOW, rotates = true, capacity = 1, slots = rules.KINDS,
                         gather = true, ranges = { capacity = { min = 1, max = MOST } } })
tnx.register_grid_node({ block = M.CPU, resource = rules.DATA, role = "conductor", rate = M.NO_FLOW, rotates = true })

local fields = {}
for i = 1, rules.CARDS do fields["c" .. i] = { type = "string", default = "" } end
tnx.register_component_type({ id = M.COMP, fields = fields })
for block in pairs(KIND) do
    for _, id in ipairs(rules.turned(block)) do tnx.set_components(id, { components = { [M.COMP] = {} } }) end
end

-- The cards in a rack: { [place] = item }.
function M.cards(pos)
    local c, list = tnx.components.get_block(pos.x, pos.y, pos.z, M.COMP) or {}, {}
    for i = 1, rules.CARDS do if (c["c" .. i] or "") ~= "" then list[i] = c["c" .. i] end end
    return list
end
local function room_of(cards)
    local n = 0
    for _, id in pairs(cards) do n = n + rules.DISKS[id].size end
    return n
end
function M.held(pos)
    local c = tnx.transport.contents(pos.x, pos.y, pos.z)
    local stacks, sum = c and c.stacks or {}, 0
    for _, s in ipairs(stacks) do sum = sum + s.count end
    return stacks, math.floor(sum + 0.0001)
end

local function write(pos, block, cards)
    local values = {}
    for i = 1, rules.CARDS do values["c" .. i] = cards[i] or "" end
    tnx.components.set_block(pos.x, pos.y, pos.z, M.COMP, values)
    if block == M.DISK then tnx.grid.set(pos.x, pos.y, pos.z, { capacity = math.max(1, room_of(cards)) }) end
    for _, fn in ipairs(M.changed) do fn(pos) end
end

local function insert(player, pos, block, item)
    local cards = M.cards(pos)
    for i = 1, rules.CARDS do
        if not cards[i] then
            local bag = tnx.inventory.list(player)
            local hand = bag and bag.slots[bag.selected]
            if not hand or hand.item ~= item or tnx.inventory.take_slot(player, bag.selected, 1) < 1 then return end
            cards[i] = item
            return write(pos, block, cards)
        end
    end
    rules.say(player, "rack.full")
end

local function remove(player, pos, block, i)
    local cards = M.cards(pos)
    local id = cards[i]
    if not id then return end
    cards[i] = nil
    if block == M.DISK and select(2, M.held(pos)) > room_of(cards) then return rules.say(player, "rack.in_use") end
    write(pos, block, cards)
    tnx.inventory.give(player, id, 1)
end

-- ---- The window ----------------------------------------------------------------------------------------------------------------
local window = rules.window("rack", {
    ok = function(player, s) return rules.can_use(player, s, s.block) end,
    draw = function(_, s)
        local cards, rows, widgets = M.cards(s), {}, {}
        for i = 1, rules.CARDS do
            local c = cards[i] and KIND[s.block][cards[i]]
            if c then
                rows[#rows + 1] = { id = "c" .. i, item = c.id, note = L .. (c.size and "disk_note" or "cpu_note"),
                    args = { n = c.size or c.jobs, speed = c.speed, watts = c.watts, work = c.work and c.watts + c.work } }
            end
        end
        widgets[1] = { type = "label", text = L .. (s.block == M.DISK and "disk_help" or "cpu_help"), args = { n = #rows, max = rules.CARDS }, size = 15, color = rules.DIM }
        if #rows > 0 then widgets[2] = { type = "list", id = "take", rows = rows, height = 180, press = true } end
        if s.block == M.DISK then
            local stacks, sum = M.held(s)
            widgets[#widgets + 1] = { type = "label", text = L .. "holds", args = { n = sum, max = room_of(cards), kinds = #stacks, most = rules.KINDS } }
            if sum > 0 then widgets[#widgets + 1] = { type = "button", id = "empty", text = L .. "empty" } end
        end
        return { title = "block.nordic_bifrost." .. s.block:sub(#P + 1), width = 460, widgets = widgets }
    end,
    press = function(player, s, e)
        if e.button == "take" then remove(player, s, s.block, tonumber((e.row or ""):match("^c(%d)$")))
        elseif e.button == "empty" and s.block == M.DISK then
            local left = M.move_out(s)
            rules.say(player, left == 0 and "rack.emptied" or "rack.no_room")
        end
    end,
})

tnx.on("block_used", function(e)
    local block = rules.base_id(e.block)
    if not KIND[block] or (e.frame or 0) ~= 0 then return end
    if not rules.can_use(e.player, e, block) then return rules.tell(e.player, e) end
    if KIND[block][e.item] then return insert(e.player, e, block, e.item) end
    window.open(e.player, { x = e.x, y = e.y, z = e.z, block = block })
end)

-- A rack with things in it stays. Its cards come out with it.
tnx.on("before_block_change", function(e)
    local block = rules.base_id(e.old)
    if not KIND[block] or rules.base_id(e.new) == block or (e.frame or 0) ~= 0 then return end
    if block == M.DISK and #M.held(e) > 0 then return { cancel = true, reason = L .. "not_empty" } end
    local cards = M.cards(e)
    if not next(cards) then return end
    tnx.components.set_block(e.x, e.y, e.z, M.COMP, { c1 = "", c2 = "", c3 = "", c4 = "" }) -- never twice, should another addon stop the change
    for _, id in pairs(cards) do tnx.drops.spawn(id, 1, e.x + 0.5, e.y + 0.5, e.z + 0.5) end
end)

return M
