-- Shared base for every Nordic Ores multiblock machine.
--
-- A machine is a multiblock with a controller in the middle, a panel next to the controller (the front) and optional
-- item hatches in the structure. The base registers the multiblock, the machine and its recipes, gives it a shaft and
-- an electric drive, moves items between hatches and the machine, and draws the standard window:
--   state, a power zone (RPM / Nm / W for a shaft, V / A / W for electricity), progress,
--   input slots, output slots and the player's inventory (drag items between them), Auto/Off.
--
-- local base = require("machine_base")
-- base.define({ id, text, controller, panel, pattern, key, inputs, outputs, input_tag, output_tag, recipes,
--               shaft = { rpm, torque, min_rpm }, electric = { rate, voltage }, fx, capacity_in, capacity_out })
local PREFIX = "nordic_ores:"
local POWER = PREFIX .. "power"
local ITEMS = PREFIX .. "items"
local INPUT_HATCH = PREFIX .. "item_input_hatch"
local OUTPUT_HATCH = PREFIX .. "item_output_hatch"
local REACH2 = 36

local M = { machines = {}, by_id = {}, POWER = POWER, ITEMS = ITEMS, INPUT_HATCH = INPUT_HATCH, OUTPUT_HATCH = OUTPUT_HATCH }

-- Shared resources and hatches. A hatch is a small item store; next to a chest it pulls (input) or pushes (output).
tnx.register_resource({ id = POWER, unit = "W" })
tnx.register_resource({ id = ITEMS, kind = "item", unit = "1/s", typed = true })
tnx.register_grid_node({ block = INPUT_HATCH, resource = ITEMS, role = "storage", rate = 8, capacity = 32, slots = 8,
    container = "in" })
tnx.register_grid_node({ block = OUTPUT_HATCH, resource = ITEMS, role = "storage", rate = 8, capacity = 64, slots = 8,
    container = "out" })

local fronts = { { x = 0, z = -1 }, { x = 1, z = 0 }, { x = 0, z = 1 }, { x = -1, z = 0 } }
local sessions = {}   -- player -> { def, x, y, z, orientation, signature }
local filtered = {}   -- hatch position -> the filter set on it

local function key(x, y, z) return x .. "," .. y .. "," .. z end

local function panel_position(pos)
    local front = fronts[pos.orientation + 1]
    return { x = pos.x + front.x, y = pos.y, z = pos.z + front.z }
end

-- The controller this panel belongs to: a formed one whose front faces the panel, else an unfinished one next to it.
local function find_controller(def, panel)
    local unfinished
    for i, front in ipairs(fronts) do
        local pos = { x = panel.x - front.x, y = panel.y, z = panel.z - front.z, orientation = i - 1 }
        if tnx.world.get_block(pos) == def.controller then
            local info = tnx.machines.info(pos.x, pos.y, pos.z)
            local structure = tnx.multiblock.info(pos.x, pos.y, pos.z)
            if info and info.formed and structure and structure.orientation == pos.orientation then
                return pos
            elseif info and not info.formed and not unfinished then
                unfinished = pos
            end
        end
    end
    return unfinished
end

local function can_use(def, player, pos)
    for _, p in ipairs(tnx.players.list()) do
        if p.id == player and (p.frame or 0) == 0 then
            local panel = panel_position(pos)
            local dx, dy, dz = p.x - panel.x - 0.5, p.y - panel.y - 0.5, p.z - panel.z - 0.5
            if dx * dx + dy * dy + dz * dz > REACH2 then return false end
            local ref = "player:" .. player
            return tnx.world.get_block(panel) == def.panel
                and tnx.areas.can(ref, "use", panel).allowed
                and tnx.areas.can(ref, "use", pos).allowed
        end
    end
    return false
end

local function online(player)
    for _, p in ipairs(tnx.players.list()) do
        if p.id == player then return true end
    end
    return false
end

-- Give items to a player, or drop them at the panel when that fails.
local function hand_back(player, pos, item, count)
    if count <= 0 then return end
    if online(player) then
        tnx.inventory.give(player, item, count)
    else
        local panel = panel_position(pos)
        tnx.items.drop(item, count, panel.x + 0.5, panel.y + 1, panel.z + 0.5)
    end
end

local function close(player)
    local s = sessions[player]
    sessions[player] = nil
    if s then
        tnx.ui.close(player, s.def.window)
        tnx.build.clear_preview(player, s.def.window)
    end
end

-- Power zone: what drives the machine right now.
local function power_widgets(def, s, info)
    local drive = info.drive or {}
    local active = drive.active
    local watts = drive.power or 0
    local label, args
    if active == "shaft" and (drive.rpm or 0) > 0 then
        label, args = "shaft", { rpm = math.floor((drive.rpm or 0) + 0.5), torque = math.floor((drive.torque or 0) + 0.5),
            power = math.floor(watts + 0.5) }
    elseif active == "electric" and info.state ~= "unpowered" then
        local grid = tnx.grid.info(s.x, s.y, s.z) or {}
        local volts = grid.voltage or 0
        if volts <= 0 then volts = def.electric.voltage end
        label, args = "electric", { volts = volts, amps = string.format("%.1f", watts / volts), power = math.floor(watts + 0.5) }
    else
        label, args = "none", {}
    end
    local tone = label == "none" and "#ec957d" or "#e7b36a"
    return {
        { type = "label", text = M.TEXT .. "power_title", size = 15, color = "#a99d8d" },
        { type = "label", text = M.TEXT .. "power_" .. label, args = args, color = tone, size = 17 },
    }, label .. ":" .. (args.power or 0)
end

local function slot_items(list, buffers)
    local items = {}
    for i, entry in ipairs(list) do
        local b = buffers[entry]
        if b and b.amount > 0 then items[#items + 1] = { slot = i, item = entry, count = math.floor(b.amount) } end
    end
    return items
end

local function render(player, force)
    local s = sessions[player]
    if not s then return end
    local def = s.def
    local info = tnx.machines.info(s.x, s.y, s.z)
    if not info or info.machine ~= def.id then close(player); return end

    local state = info.manual == "off" and "manual_off" or info.state
    local progress = math.floor((info.progress or 0) * 100 + 0.5)
    local plan
    if not info.formed then plan = tnx.multiblock.plan(def.id, s.x, s.y, s.z, { orientation = s.orientation }) end
    local power, power_sig = power_widgets(def, s, info)
    local parts = { state, progress, tostring(info.formed), power_sig, info.manual or "",
        plan and plan.missing or 0, plan and plan.wrong or 0, plan and plan.unloaded or 0 }
    for _, id in ipairs(def.all_items) do
        local b = info.buffers[id]
        parts[#parts + 1] = b and b.amount or 0
    end
    for _, id in ipairs(def.all_items) do parts[#parts + 1] = tnx.inventory.count(player, id) or 0 end
    local signature = table.concat(parts, "/")
    if not force and signature == s.signature then return end
    s.signature = signature

    local tone = state == "working" and "#e7b36a" or (state == "blocked" or state == "unpowered") and "#ec957d" or "#dbc6a9"
    local widgets = { { type = "label", text = def.text .. "state." .. state, color = tone, size = 21 } }
    if plan then
        widgets[#widgets + 1] = { type = "label", text = M.TEXT .. "missing",
            args = { missing = plan.missing, wrong = plan.wrong, unloaded = plan.unloaded } }
        widgets[#widgets + 1] = { type = "button", id = "preview", text = M.TEXT .. "preview" }
    else
        if s.preview then
            tnx.build.clear_preview(player, def.window)
            s.preview = nil
        end
        for _, w in ipairs(power) do widgets[#widgets + 1] = w end
        local filled = math.floor(progress / 10)
        widgets[#widgets + 1] = { type = "label", text = string.rep("■", filled) .. string.rep("□", 10 - filled),
            color = "#e7b36a", size = 24 }
        widgets[#widgets + 1] = { type = "label", text = M.TEXT .. "progress", inline = true, args = { percent = progress } }
        widgets[#widgets + 1] = { type = "label", text = M.TEXT .. "input", size = 15, color = "#a99d8d" }
        widgets[#widgets + 1] = { type = "slots", id = "input", size = #def.inputs, columns = 8, max = def.capacity_in,
            accepts = def.inputs, items = slot_items(def.inputs, info.buffers) }
        widgets[#widgets + 1] = { type = "label", text = M.TEXT .. "output", size = 15, color = "#a99d8d" }
        widgets[#widgets + 1] = { type = "slots", id = "output", size = #def.outputs, columns = 8, max = def.capacity_out,
            can_put = false, items = slot_items(def.outputs, info.buffers) }
        widgets[#widgets + 1] = { type = "label", text = M.TEXT .. "inventory", size = 15, color = "#a99d8d" }
        widgets[#widgets + 1] = { type = "slots", id = "bag", size = #def.all_items, columns = 8, inventory = true,
            accepts = def.all_items }
        widgets[#widgets + 1] = { type = "button", id = "auto", text = M.TEXT .. "auto", enabled = info.manual == "off" }
        widgets[#widgets + 1] = { type = "button", id = "off", text = M.TEXT .. "off", inline = true,
            enabled = info.manual ~= "off" }
    end
    tnx.ui.open(player, def.window, { title = def.text .. "title", width = 600, widgets = widgets })
end

-- A drag in the window. The engine has already moved the items in or out of the player's inventory when the bag is
-- involved; here the machine's buffers follow. Whatever the machine cannot take or give is evened out with the player.
local function on_move(def, s, e)
    local from, to = e.from.field, e.to.field
    local item, count = e.item, e.count or 0
    if from == "bag" and to == "input" then
        local put = tnx.machines.insert(s.x, s.y, s.z, item, count) or 0
        hand_back(e.player, s, item, count - put)
    elseif from == "input" and to == "bag" or from == "output" and to == "bag" then
        local got = tnx.machines.extract(s.x, s.y, s.z, item, count) or 0
        if got < count then
            -- The machine used or passed on some of it meanwhile: take back what the player got too much.
            tnx.inventory.take(e.player, item, count - got)
        end
    end
    render(e.player, true)
end

-- Items between hatches and the machine, every half second.
local function run_hatches(def, x, y, z)
    local structure = tnx.multiblock.info(x, y, z)
    if not structure or not structure.formed or not structure.blocks then return end
    for _, b in ipairs(structure.blocks) do
        local block = tnx.world.get_block(b)
        local k = key(b.x, b.y, b.z)
        local tag = block == INPUT_HATCH and def.input_tag or block == OUTPUT_HATCH and def.output_tag
        if tag and filtered[k] ~= tag and pcall(tnx.transport.set_filter, b.x, b.y, b.z, { allow = { tag } }) then
            filtered[k] = tag
        end
        if block == INPUT_HATCH then
            local contents = tnx.transport.contents(b.x, b.y, b.z)
            for item, amount in pairs(contents and contents.items or {}) do
                if def.is_input[item] and amount > 0 then
                    local took = tnx.transport.extract(b.x, b.y, b.z, item, amount) or 0
                    if took > 0 then
                        local put = tnx.machines.insert(x, y, z, item, took) or 0
                        if put < took then tnx.transport.insert(b.x, b.y, b.z, item, took - put) end
                    end
                end
            end
        elseif block == OUTPUT_HATCH then
            local info = tnx.machines.info(x, y, z)
            for _, item in ipairs(def.outputs) do
                local buffer = info and info.buffers[item]
                if buffer and buffer.amount > 0 then
                    local took = tnx.machines.extract(x, y, z, item, buffer.amount) or 0
                    if took > 0 then
                        local put = tnx.transport.insert(b.x, b.y, b.z, item, took) or 0
                        if put < took then tnx.machines.insert(x, y, z, item, took - put) end
                    end
                end
            end
        end
    end
end

function M.define(def)
    def.window = def.window or def.id:gsub(":", "_")
    def.capacity_in = def.capacity_in or 16
    def.capacity_out = def.capacity_out or 32
    def.shaft = def.shaft or { rpm = 60, torque = 100, min_rpm = 20 }
    def.electric = def.electric or { rate = 630, voltage = 230 }
    def.all_items, def.is_input = {}, {}
    for _, id in ipairs(def.inputs) do def.all_items[#def.all_items + 1] = id; def.is_input[id] = true end
    for _, id in ipairs(def.outputs) do def.all_items[#def.all_items + 1] = id end

    tnx.register_multiblock({ id = def.id, controller = def.controller, pattern = def.pattern, key = def.key,
        optional = def.optional, rotate = true, mirror = false })
    local buffers = {}
    for _, id in ipairs(def.inputs) do buffers[id] = { capacity = def.capacity_in, port = "in" } end
    for _, id in ipairs(def.outputs) do buffers[id] = { capacity = def.capacity_out, port = "out" } end
    tnx.register_grid_node({ block = def.controller, resource = POWER, role = "consumer", rate = def.electric.rate,
        voltage = def.electric.voltage })
    tnx.register_machine({
        id = def.id, block = def.controller, multiblock = def.id, buffers = buffers, fx = def.fx,
        drives = {
            { id = "shaft", kind = "shaft", rpm = def.shaft.rpm, torque = def.shaft.torque, min_rpm = def.shaft.min_rpm },
            { id = "electric", kind = "grid", resource = POWER },
        },
    })
    for _, r in ipairs(def.recipes) do
        tnx.register_machine_recipe({ id = r.id, machine = def.id, time = r.time, inputs = r.inputs, outputs = r.outputs })
    end
    M.machines[#M.machines + 1] = def
    M.by_id[def.id] = def
    return def
end

M.TEXT = "nordic_ores.machine."

tnx.on("block_used", function(event)
    if (event.frame or 0) ~= 0 or (event.item or "") ~= "" then return end
    for _, def in ipairs(M.machines) do
        if event.block == def.panel then
            local pos = find_controller(def, event)
            if not pos then
                tnx.players.message(event.player, M.TEXT .. "place_front")
                return
            end
            if not can_use(def, event.player, pos) then return end
            if sessions[event.player] then close(event.player) end
            sessions[event.player] = { def = def, x = pos.x, y = pos.y, z = pos.z, orientation = pos.orientation }
            render(event.player, true)
            return
        end
    end
end)

tnx.on("ui_action", function(event)
    local s = sessions[event.player]
    if not s or event.window ~= s.def.window then return end
    if not can_use(s.def, event.player, s) then close(event.player); return end
    if event.button == "off" or event.button == "auto" then
        tnx.machines.configure(s.x, s.y, s.z, { manual = event.button })
    elseif event.button == "preview" then
        local plan = tnx.multiblock.plan(s.def.id, s.x, s.y, s.z, { orientation = s.orientation })
        tnx.build.preview(event.player, s.def.window, plan.cells, { seconds = 45 })
        s.preview = true
    end
    render(event.player, true)
end)

tnx.on("ui_move", function(event)
    local s = sessions[event.player]
    if not s or event.window ~= s.def.window then return end
    if not can_use(s.def, event.player, s) then
        -- Out of reach: undo what the engine already moved from the bag.
        if event.from.field == "bag" then hand_back(event.player, s, event.item, event.count or 0) end
        close(event.player)
        return
    end
    on_move(s.def, s, event)
end)

local elapsed = 0
tnx.on("tick", function(event)
    elapsed = elapsed + event.dt
    if elapsed < 0.5 then return end
    elapsed = 0
    for _, def in ipairs(M.machines) do
        for _, m in ipairs(tnx.machines.list(def.id)) do run_hatches(def, m.x, m.y, m.z) end
    end
    for player, s in pairs(sessions) do
        if can_use(s.def, player, s) then render(player) else close(player) end
    end
end)

tnx.on("ui_closed", function(event)
    local s = sessions[event.player]
    if s and event.window == s.def.window then sessions[event.player] = nil end
end)
tnx.on("player_left", function(event) sessions[event.id] = nil end)
tnx.on("world_stopping", function() sessions, filtered = {}, {} end)

tnx.on("before_machine_remove", function(event)
    if not M.by_id[event.machine] then return end
    local drained = tnx.machines.drain(event.x, event.y, event.z)
    for item, amount in pairs(drained.items) do
        tnx.items.drop(item, amount, event.x + 0.5, event.y + 1.5, event.z + 0.5)
    end
end)

M.key = key
return M
