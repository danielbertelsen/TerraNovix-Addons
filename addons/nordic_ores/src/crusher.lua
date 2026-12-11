local PREFIX = "nordic_ores:"
local TEXT = "nordic_ores.crusher."
local MACHINE = PREFIX .. "crusher"
local CONTROLLER = PREFIX .. "crusher_controller"
local PANEL = PREFIX .. "crusher_panel"
local FRAME = PREFIX .. "machine_frame"
-- One crusher for every metal in the catalog (16 inputs + 16 outputs = the engine's 32-buffer limit).
-- Ores from other addons cannot be added at runtime yet: buffers are fixed when the machine registers.
local metals = {}
for _, ore in ipairs(require("catalog").ores) do
    if ore.kind == "metal" then
        metals[#metals + 1] = { id = ore.id, input = ore.raw, output = PREFIX .. "crushed_" .. ore.id }
    end
end
local WINDOW = "crusher"
local INTAKE = PREFIX .. "crusher_intake"
local POWER = PREFIX .. "power"
local CRANK_SECONDS = 12
local CRANK_RPM, CRANK_TORQUE = 60, 100
local fronts = {
    { x = 0, z = -1 }, { x = 1, z = 0 }, { x = 0, z = 1 }, { x = -1, z = 0 },
}

tnx.register_group({ id = INTAKE, kind = "guild", name_key = TEXT .. "title" })

tnx.register_multiblock({
    id = MACHINE,
    controller = CONTROLLER,
    pattern = {
        { "FFF", "FFF", "FFF" },
        { "FPF", "FCF", "FFF" },
        { "FFF", "FFF", "FFF" },
    },
    key = { C = CONTROLLER, P = PANEL, F = FRAME },
    rotate = true,
    mirror = false,
})

local buffers = {}
for _, m in ipairs(metals) do
    buffers[m.input] = { capacity = 16, port = "in" }
    buffers[m.output] = { capacity = 32, port = "out" }
end

-- Power: a mechanical shaft (hand crank now, shafts and water wheels later) and an electric grid connection as the reserve.
tnx.register_resource({ id = POWER, unit = "W" })
tnx.register_grid_node({ block = CONTROLLER, resource = POWER, role = "consumer", rate = 630 })

tnx.register_machine({
    id = MACHINE,
    block = CONTROLLER,
    multiblock = MACHINE,
    buffers = buffers,
    drives = {
        { id = "shaft", kind = "shaft", rpm = CRANK_RPM, torque = CRANK_TORQUE, min_rpm = 20 },
        { id = "electric", kind = "grid", resource = POWER },
    },
    fx = { working = { effect = "dust", amount = 5, color = "#ab7047",
        lifetime = 0.6, offset = { y = 1.8 } } },
})

for _, m in ipairs(metals) do
    tnx.register_machine_recipe({
        id = PREFIX .. "crush_" .. m.id,
        machine = MACHINE,
        time = 4,
        inputs = { [m.input] = 1 },
        outputs = { [m.output] = 2 },
    })
end

local sessions = {}
local cranks, now, swept = {}, 0, false
local transfers = {}
local pending = {}

local function panel_position(pos)
    local front = fronts[pos.orientation + 1]
    return { x = pos.x + front.x, y = pos.y, z = pos.z + front.z }
end

local function find_controller(panel)
    local unfinished, unfinished_info
    for i, front in ipairs(fronts) do
        local pos = { x = panel.x - front.x, y = panel.y, z = panel.z - front.z, orientation = i - 1 }
        if tnx.world.get_block(pos) == CONTROLLER then
            local info = tnx.machines.info(pos.x, pos.y, pos.z)
            local structure = tnx.multiblock.info(pos.x, pos.y, pos.z)
            if info and info.formed and structure and structure.orientation == pos.orientation then
                return pos, info
            elseif info and not info.formed and not unfinished then
                unfinished, unfinished_info = pos, info
            end
        end
    end
    return unfinished, unfinished_info
end

local function can_use(player, pos)
    for _, p in ipairs(tnx.players.list()) do
        if p.id == player and (p.frame or 0) == 0 then
            local panel = panel_position(pos)
            local dx, dy, dz = p.x - panel.x - 0.5, p.y - panel.y - 0.5, p.z - panel.z - 0.5
            if dx * dx + dy * dy + dz * dz > 36 then return false end
            local ref = "player:" .. player
            return tnx.world.get_block(panel) == PANEL
                and tnx.areas.can(ref, "use", panel).allowed
                and tnx.areas.can(ref, "use", pos).allowed
        end
    end
    return false
end

local function close(player)
    sessions[player] = nil
    tnx.ui.close(player, WINDOW)
    tnx.build.clear_preview(player, WINDOW)
end

local function button(id, inline, enabled)
    return { type = "button", id = id, text = TEXT .. id, inline = inline, enabled = enabled }
end

local function plan_for(pos)
    return tnx.multiblock.plan(MACHINE, pos.x, pos.y, pos.z, { orientation = pos.orientation })
end

local function pos_key(pos) return pos.x .. "," .. pos.y .. "," .. pos.z end

local function set_shaft(x, y, z, rpm, torque)
    pcall(tnx.machines.configure, x, y, z, { rpm = rpm, torque = torque })
end

local function render(player, pos, info)
    local progress = math.floor((info.progress or 0) * 100 + 0.5)
    local rows, sig = {}, {}
    for _, m in ipairs(metals) do
        local i, o = info.buffers[m.input], info.buffers[m.output]
        if i.amount > 0 or o.amount > 0 then
            rows[#rows + 1] = { m = m, i = i, o = o }
            sig[#sig + 1] = m.id .. ":" .. i.amount .. ":" .. o.amount
        end
    end
    local state = info.manual == "off" and "manual_off" or info.state
    local plan
    if not info.formed then plan = plan_for(pos) end
    local waiting = pending[player] ~= nil
    local cranking = cranks[pos_key(pos)] ~= nil
    local drive = info.drive or {}
    local active = drive.active or "none"
    local watts = math.floor((drive.power or 0) + 0.5)
    local signature = table.concat({ state, progress, table.concat(sig, ","), tostring(info.formed), tostring(waiting), active, watts, tostring(cranking),
        plan and plan.missing or 0, plan and plan.wrong or 0, plan and plan.unloaded or 0 }, "/")
    if signature == pos.signature then return end

    local tone = state == "working" and "#e7b36a" or state == "blocked" and "#ec957d" or "#dbc6a9"
    local widgets = { { type = "label", text = TEXT .. "state." .. state, color = tone, size = 21 } }
    if plan then
        widgets[#widgets + 1] = { type = "label", text = TEXT .. "missing",
            args = { missing = plan.missing, wrong = plan.wrong, unloaded = plan.unloaded } }
        widgets[#widgets + 1] = button("preview")
    else
        if pos.preview then
            tnx.build.clear_preview(player, WINDOW)
            pos.preview = nil
        end
        local filled = math.floor(progress / 10)
        widgets[#widgets + 1] = { type = "label", text = string.rep("■", filled) .. string.rep("□", 10 - filled),
            color = "#e7b36a", size = 24 }
        widgets[#widgets + 1] = { type = "label", text = TEXT .. "progress", inline = true, args = { percent = progress } }
        widgets[#widgets + 1] = { type = "label", text = TEXT .. "drive_" .. active, args = { power = watts }, color = "#dbc6a9" }
        widgets[#widgets + 1] = button("crank", false, not cranking)
        local any_in, any_out, room = false, false, false
        for _, m in ipairs(metals) do
            local i, o = info.buffers[m.input], info.buffers[m.output]
            any_in = any_in or i.amount > 0
            any_out = any_out or o.amount > 0
            room = room or i.amount < i.capacity
        end
        for _, row in ipairs(rows) do
            widgets[#widgets + 1] = { type = "image", item = row.m.input, width = 32, height = 32 }
            widgets[#widgets + 1] = { type = "label", text = TEXT .. "input", inline = true,
                args = { amount = row.i.amount, capacity = row.i.capacity } }
            widgets[#widgets + 1] = { type = "image", item = row.m.output, width = 32, height = 32, inline = true }
            widgets[#widgets + 1] = { type = "label", text = TEXT .. "output", inline = true,
                args = { amount = row.o.amount, capacity = row.o.capacity } }
        end
        widgets[#widgets + 1] = button(waiting and "loading" or "load_ore", false, not waiting and room)
        widgets[#widgets + 1] = button("unload_ore", true, any_in)
        widgets[#widgets + 1] = button("take_output", false, any_out)
        widgets[#widgets + 1] = button("auto", false, info.manual == "off")
        widgets[#widgets + 1] = button("off", true, info.manual ~= "off")
    end
    tnx.ui.open(player, WINDOW, { title = TEXT .. "title", width = 530, widgets = widgets })
    pos.signature = signature
end

tnx.on("block_used", function(event)
    if event.block ~= PANEL or (event.frame or 0) ~= 0 or (event.item or "") ~= "" then return end
    local pos, info = find_controller(event)
    if not pos then
        tnx.players.message(event.player, TEXT .. "place_front")
        return
    end
    if not can_use(event.player, pos) then return end
    if sessions[event.player] then close(event.player) end
    sessions[event.player] = pos
    render(event.player, pos, info)
end)

tnx.on("ui_action", function(event)
    if event.window ~= WINDOW then return end
    local player = event.player
    local pos = sessions[player]
    if not pos then return end
    if not can_use(player, pos) then close(player); return end

    local x, y, z = pos.x, pos.y, pos.z
    local info = tnx.machines.info(x, y, z)
    if not info or info.machine ~= MACHINE then close(player); return end

    if event.button == "off" or event.button == "auto" then
        tnx.machines.configure(x, y, z, { manual = event.button })
    elseif event.button == "crank" and info.formed then
        cranks[pos_key(pos)] = { x = x, y = y, z = z, expires = now + CRANK_SECONDS }
        set_shaft(x, y, z, CRANK_RPM, CRANK_TORQUE)
    elseif event.button == "preview" and not info.formed then
        local plan = plan_for(pos)
        tnx.build.preview(player, WINDOW, plan.cells, { seconds = 45 })
        pos.preview = true
    elseif event.button == "load_ore" and info.formed and not pending[player] then
        local items, any = {}, false
        for _, m in ipairs(metals) do
            local buffer = info.buffers[m.input]
            local amount = math.min(8, buffer.capacity - buffer.amount, tnx.inventory.count(player, m.input) or 0)
            if amount > 0 then items[m.input] = amount; any = true end
        end
        if any then
            local id = tnx.trade.request("player:" .. player, "group:" .. INTAKE,
                { give = { items = items } }, MACHINE)
            if id then
                transfers[id] = { player = player, pos = pos, items = items }
                pending[player] = id
            end
        else
            tnx.players.message(player, TEXT .. "nothing_to_load")
        end
    elseif event.button == "take_output" or event.button == "unload_ore" then
        for _, m in ipairs(metals) do
            local item = event.button == "take_output" and m.output or m.input
            local available = info.buffers[item].amount
            if available > 0 then
                local amount = tnx.machines.extract(x, y, z, item, available)
                if amount > 0 then tnx.inventory.give(player, item, amount) end
            end
        end
    end
    info = tnx.machines.info(x, y, z)
    if info then render(player, pos, info) end
end)

local function finish_transfer(event, accepted)
    if event.mod ~= "nordic_ores" then return end
    local transfer = transfers[event.id]
    if not transfer then return end
    transfers[event.id] = nil
    local player, pos = transfer.player, transfer.pos
    pending[player] = nil
    if not accepted then
        tnx.players.message(player, TEXT .. "transfer_failed")
        return
    end
    local remaining = {}
    for item, amount in pairs(transfer.items) do remaining[item] = amount end
    if can_use(player, pos) and tnx.world.get_block(pos) == CONTROLLER then
        local info = tnx.machines.info(pos.x, pos.y, pos.z)
        if info and info.formed then
            for item, amount in pairs(remaining) do
                remaining[item] = amount - (tnx.machines.insert(pos.x, pos.y, pos.z, item, amount) or 0)
            end
        end
    end
    local online = false
    for _, p in ipairs(tnx.players.list()) do
        if p.id == player then online = true end
    end
    local panel = panel_position(pos)
    for item, left in pairs(remaining) do
        if left > 0 then
            if online then
                tnx.inventory.give(player, item, left)
            else
                tnx.items.drop(item, left, panel.x + 0.5, panel.y + 1, panel.z + 0.5)
            end
        end
    end
end

tnx.on("trade_done", function(event) finish_transfer(event, true) end)
tnx.on("trade_failed", function(event) finish_transfer(event, false) end)

local elapsed = 0
tnx.on("tick", function(event)
    elapsed = elapsed + event.dt
    now = now + event.dt
    if elapsed < 0.5 then return end
    elapsed = 0
    -- The shaft speed is saved with the block, so a crank that was running when the world stopped is released here.
    if not swept then
        swept = true
        for _, m in ipairs(tnx.machines.list(MACHINE)) do set_shaft(m.x, m.y, m.z, 0, 0) end
    end
    for key, crank in pairs(cranks) do
        if now >= crank.expires then
            cranks[key] = nil
            set_shaft(crank.x, crank.y, crank.z, 0, 0)
        end
    end
    for player, pos in pairs(sessions) do
        local info = tnx.machines.info(pos.x, pos.y, pos.z)
        if info and info.machine == MACHINE and can_use(player, pos) then
            render(player, pos, info)
        else
            close(player)
        end
    end
end)

tnx.on("ui_closed", function(event)
    if event.window == WINDOW then sessions[event.player] = nil end
end)

tnx.on("player_left", function(event) sessions[event.id] = nil end)
tnx.on("world_stopping", function()
    for _, crank in pairs(cranks) do set_shaft(crank.x, crank.y, crank.z, 0, 0) end
    sessions, transfers, pending, cranks = {}, {}, {}, {}
end)

tnx.on("before_machine_remove", function(event)
    if event.machine ~= MACHINE then return end
    local drained = tnx.machines.drain(event.x, event.y, event.z)
    for item, amount in pairs(drained.items) do
        tnx.items.drop(item, amount, event.x + 0.5, event.y + 1.5, event.z + 0.5)
    end
end)

