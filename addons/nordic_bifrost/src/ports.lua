-- The ways in and out. An importer takes from the chests, furnaces and machines beside it, an exporter keeps them supplied with what it is set
-- to, and the pipe dock is a small store on tnx:items: beside a port it joins the pipes of Nordic Logistics. The goods hatch is the chest that
-- townsfolk fetch from and put in.
local rules = require("rules")
local hall = require("hall")
local nets = require("net")
local P, L = rules.P, rules.L .. "port."
local M = { IN = P .. "importer", OUT = P .. "exporter", HATCH = P .. "goods_hatch", DOCK = P .. "pipe_dock", COMP = P .. "port", MAX = 9, SLOWEST = 4 }

for _, id in ipairs({ M.IN, M.OUT, M.HATCH }) do hall.endpoint(id) end
tnx.add_to_tag("tnx:chest", { M.HATCH }) -- only the hatch: whoever counts chests would count every terminal too
tnx.register_grid_node({ block = M.DOCK, resource = "tnx:items", role = "storage", rate = 64, capacity = 1024, slots = 16, slot_capacity = 256, gather = true })

local fields = { keep = { type = "integer", unit = "1", min = 1, max = 4096, default = 64 } }
for i = 1, M.MAX do fields["i" .. i] = { type = "string", default = "" } end
tnx.register_component_type({ id = M.COMP, fields = fields })
for _, id in ipairs({ M.IN, M.OUT }) do tnx.set_components(id, { components = { [M.COMP] = {} } }) end

local function read(pos)
    local c, items = tnx.components.get_block(pos.x, pos.y, pos.z, M.COMP) or {}, {}
    for i = 1, M.MAX do if (c["i" .. i] or "") ~= "" then items[#items + 1] = c["i" .. i] end end
    return items, c.keep or 64
end
local function write(pos, items, keep)
    local values = { keep = keep }
    for i = 1, M.MAX do values["i" .. i] = items[i] or "" end
    tnx.components.set_block(pos.x, pos.y, pos.z, M.COMP, values)
end

-- ---- Moving --------------------------------------------------------------------------------------------------------------------
-- What stands beside a port: { x, y, z, machine = info } or { x, y, z, chest = containers.list }.
local function beside(port)
    local found = {}
    for _, d in ipairs(rules.DIRS) do
        local p = { x = port.x + d[1], y = port.y + d[2], z = port.z + d[3] }
        local block = tostring(tnx.world.get_block(p.x, p.y, p.z))
        if block ~= "base:air" and (block == M.DOCK or block:sub(1, #P) ~= P) then
            p.machine = tnx.machines.info(p.x, p.y, p.z)
            if not p.machine then
                local c = tnx.containers.list(p.x, p.y, p.z)
                p.chest = c.ok and c or nil
            end
            if p.machine or p.chest then found[#found + 1] = p end
        end
    end
    return found
end

local function import(net, port, most)
    local items, moved = read(port), 0
    local only
    for _, i in ipairs(items) do only = only or {} only[i] = true end
    local function put(from, item, n, data, slot) -- first into the racks, then out of the chest: never more than there was room for
        if moved >= most or only and not only[item] then return end
        n = math.floor(math.min(n, most - moved))
        if n < 1 then return end
        local put_in = nets.put(net, item, n, data)
        if put_in < 1 then return end
        local got
        if from.machine then got = tnx.machines.extract(from.x, from.y, from.z, item, put_in)
        else got = tnx.containers.extract(from.x, from.y, from.z, item, put_in, { slot = slot, as = rules.land(port) }).moved or 0 end
        if got < put_in then nets.take(net, data and tnx.items.key(item, data) or item, put_in - got) end -- someone else was there first
        moved = moved + got
    end
    for _, b in ipairs(beside(port)) do
        if b.machine then
            for id, buffer in pairs(b.machine.buffers or {}) do
                if buffer.role == "output" and tnx.items.exists(id) then put(b, id, buffer.amount) end
            end
        else
            for i = #b.chest.slots, 1, -1 do -- from the end, so the numbers of the others stand when one is emptied
                local s = b.chest.slots[i]
                if b.chest.kind ~= "furnace" or s.slot == 3 then put(b, s.item, s.count, s.data, s.slot) end
            end
        end
    end
    return moved
end

-- What a furnace melts goes in its first place, all else in the one for fuel (the furnace itself says no to what does not burn).
local melts
local function furnace_slot(item)
    if not melts then
        melts = {}
        for _, r in ipairs(tnx.recipes.list({ type = "smelting" })) do
            for _, i in ipairs(r.ingredients or {}) do
                for _, id in ipairs(i.items or { i.item }) do melts[id] = true end
            end
        end
    end
    return melts[item] and 1 or 2
end
tnx.on("world_stopping", function() melts = nil end)

local function export(net, port, most)
    local items, keep = read(port)
    local moved = 0
    for _, b in ipairs(#items > 0 and beside(port) or {}) do
        for _, item in ipairs(items) do
            local slot, have = nil, 0
            if b.machine then have = (b.machine.buffers and b.machine.buffers[item] or {}).amount or 0
            elseif b.chest.kind == "furnace" then
                slot = furnace_slot(item)
                for _, s in ipairs(b.chest.slots) do if s.slot == slot then have = s.count end end
            else have = b.chest.items[item] or 0 end
            local want = math.floor(math.min(keep - have, most - moved))
            local got = want > 0 and nets.take(net, item, want) or 0
            if got > 0 then
                local put = b.machine and tnx.machines.insert(b.x, b.y, b.z, item, got)
                    or not b.machine and tnx.containers.insert(b.x, b.y, b.z, item, got, { slot = slot, as = rules.land(port) }).moved or 0
                if put < got then nets.put(net, item, got - put) end
                moved = moved + put
            end
        end
    end
    return moved
end

-- A port with nothing to do looks less and less often, down to every fourth second.
local rest = {} -- key -> { wait, left }
rules.every(0.5, function(dt)
    local seen = {}
    for _, net in ipairs(nets.all) do
        for block, fn in pairs(net.on and { [M.IN] = import, [M.OUT] = export } or {}) do
            for _, port in ipairs(net.ends[block] or {}) do
                local k = rules.key(port)
                local r = rest[k] or { wait = 0.5, left = 0 }
                seen[k], r.left = r, r.left - dt
                if r.left <= 0.01 then
                    r.wait = fn(net, port, math.floor(rules.PORT_RATE[net.tier] * 0.5)) > 0 and 0.5 or math.min(M.SLOWEST, r.wait * 2)
                    r.left = r.wait
                end
            end
        end
    end
    rest = seen
end)

-- ---- The window ----------------------------------------------------------------------------------------------------------------
local function toggle(player, s, item)
    local items, keep = read(s)
    for i, id in ipairs(items) do
        if id == item then
            table.remove(items, i)
            return write(s, items, keep)
        end
    end
    if #items == M.MAX then return rules.say(player, "port.full", { max = M.MAX }) end
    items[#items + 1] = item
    write(s, items, keep)
    rest[rules.key(s)] = nil
end

local window = rules.window("port", {
    ok = function(player, s) return rules.can_use(player, s, s.block) end,
    draw = function(_, s)
        local items, keep = read(s)
        local out = s.block == M.OUT
        local widgets, rows, chosen = { { type = "label", text = L .. (out and "out_help" or "in_help"), size = 15, color = rules.DIM } }, {}, {}
        for _, i in ipairs(items) do
            chosen[i] = true
            rows[#rows + 1] = { id = rules.row_id(s, "item", i), item = i }
        end
        if #rows > 0 then widgets[#widgets + 1] = { type = "list", id = "chosen", rows = rows, cell = 52, height = 120, press = true }
        elseif not out then widgets[#widgets + 1] = { type = "label", text = L .. "everything" } end
        if out then widgets[#widgets + 1] = { type = "slider", id = "keep", text = L .. "keep", min = 1, max = 256, step = 1, value = keep, notify = true } end
        if s.held ~= "" and not chosen[s.held] then widgets[#widgets + 1] = { type = "button", id = "held", text = L .. "held" } end
        local net = nets.of(s)
        if not net then widgets[#widgets + 1] = { type = "label", text = rules.L .. "terminal.no_network", color = rules.WARN }
        else
            local more, done = {}, {}
            for _, e in ipairs((nets.stock(net))) do
                if not chosen[e.item] and not done[e.item] then
                    done[e.item] = true
                    more[#more + 1] = { id = rules.row_id(s, "item", e.item), item = e.item }
                end
            end
            if #more + #rows > 1000 then widgets[#widgets + 1] = { type = "catalog", id = "all", rows = 4, cell = 52 } -- too many for a window: any item in the game
            elseif #more > 0 then
                widgets[#widgets + 1] = { type = "list", id = "more", rows = more, cell = 52, height = 220, search = true, press = true, placeholder = rules.L .. "terminal.search" }
            end
        end
        return { title = "block.nordic_bifrost." .. s.block:sub(#P + 1), width = 520, widgets = widgets }
    end,
    press = function(player, s, e)
        local item = e.button == "held" and s.held or e.button == "all" and e.item or s.ids and s.ids[e.row]
        if item then toggle(player, s, item) end
    end,
    change = function(_, s, e) if e.field == "keep" then write(s, read(s), math.floor(e.value)) end end,
})
tnx.on("block_used", function(e)
    if (e.block == M.IN or e.block == M.OUT) and (e.frame or 0) == 0 then
        window.open(e.player, { x = e.x, y = e.y, z = e.z, block = e.block, held = e.item or "" })
    end
end)

-- What lies in a dock falls out with it.
tnx.on("before_block_change", function(e)
    if e.old ~= M.DOCK or e.new == M.DOCK or (e.frame or 0) ~= 0 then return end
    for _, s in ipairs((tnx.transport.contents(e.x, e.y, e.z) or {}).stacks or {}) do
        local n = math.floor(tnx.transport.extract(e.x, e.y, e.z, s.key, s.count))
        if n > 0 then tnx.drops.spawn(s.item, n, e.x + 0.5, e.y + 0.5, e.z + 0.5, { data = s.data }) end
    end
end)

return M
