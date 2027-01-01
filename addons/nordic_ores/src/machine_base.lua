-- Shared multiblock machine registration, item hatches and controller window.
local PREFIX = "nordic_ores:"
local SHAFT = "tnx:shaft"
local ITEMS = "tnx:items" -- the shared item resource, so belts and pipes from Nordic Logistics connect to the hatches
local WATER = "tnx:water"
local INPUT_HATCH = PREFIX .. "item_input_hatch"
local OUTPUT_HATCH = PREFIX .. "item_output_hatch"
local REACH2 = 36

local M = { machines = {}, INPUT_HATCH = INPUT_HATCH, OUTPUT_HATCH = OUTPUT_HATCH,
    CONTROL = "#tnx:control_hatch" } -- the control hatches of Nordic Circuits, when it is there
local sessions, filtered, inlets = {}, {}, {}
local previews = {} -- player -> { def, x, y, z, orientation }: the one hologram a player has up
local TEXT = "nordic_ores.machine."
local PREVIEW = "machine"

-- Hatches. A hatch is a small item store; next to a chest it pulls (input) or pushes (output). In a net of belts or pipes
-- the priorities decide: the input is filled from it and the output is emptied into it.
tnx.register_grid_node({ block = INPUT_HATCH, resource = ITEMS, role = "storage", rate = 8, capacity = 32, slots = 8,
    container = "in", priority = 10 })
tnx.register_grid_node({ block = OUTPUT_HATCH, resource = ITEMS, role = "storage", rate = 8, capacity = 64, slots = 8,
    container = "out", priority = -10 })


local function key(x, y, z) return x .. "," .. y .. "," .. z end

local function can_use(def, player, at)
    -- a plain position: a session also carries its def, and functions cannot be given to the game
    local pos = { x = at.x, y = at.y, z = at.z }
    for _, p in ipairs(tnx.players.list()) do
        if p.id == player and (p.frame or 0) == 0 then
            local dx, dy, dz = p.x - pos.x - 0.5, p.y - pos.y - 0.5, p.z - pos.z - 0.5
            return dx * dx + dy * dy + dz * dz <= REACH2
                and tnx.world.get_block(pos) == def.controller
                and tnx.areas.can("player:" .. player, "use", pos).allowed
        end
    end
    return false
end

local function close(player)
    local s = sessions[player]
    if not s then return end
    sessions[player] = nil
    tnx.ui.close(player, s.def.window)
end

-- The hologram outlives the window: it stays until the machine is built, the controller is gone or the player hides it.
local function hide_preview(player)
    if previews[player] then tnx.build.clear_preview(player, PREVIEW) end
    previews[player] = nil
end

local function preview_of(player, s)
    local p = previews[player]
    return p and p.x == s.x and p.y == s.y and p.z == s.z and p or nil
end

-- Sent again while the player builds; the game drops a picture that is the same.
local function show_preview(player, p)
    local plan = tnx.multiblock.plan(p.def.id, p.x, p.y, p.z, { orientation = p.orientation })
    if not plan then return end
    local cells = {}
    for i, c in ipairs(plan.cells) do -- a hatch that stands where a frame is drawn is right, not in the way
        cells[i] = { x = c.x, y = c.y, z = c.z, optional = c.optional, block = c.state == "ok" and c.found or c.block }
    end
    tnx.build.preview(player, PREVIEW, cells, { seconds = 0 })
    previews[player] = { def = p.def, x = p.x, y = p.y, z = p.z, orientation = p.orientation }
end

local function check_previews()
    for player, p in pairs(previews) do
        local block = tnx.world.get_block({ x = p.x, y = p.y, z = p.z })
        local info = block == p.def.controller and tnx.machines.info(p.x, p.y, p.z)
        if info and not info.formed then
            show_preview(player, p)
        elseif block and (info or block ~= p.def.controller) then
            hide_preview(player)
        end
    end
end

local function panel(width, height)
    return { kind = "rect", x = 1, y = 1, w = width - 2, h = height - 2,
        fill = "#231e1a", color = "#6b5a48", width = 1 }
end

local function meter(id, value, nominal, unit, color)
    local height = math.floor(86 * math.min(math.abs(value) / nominal, 1) + 0.5)
    local shapes = {
        panel(80, 150),
        { kind = "rect", x = 28, y = 28, w = 24, h = 88, fill = "#1a1410", color = "#6b5a48", width = 1 },
        { kind = "text", x = 20, y = 7, size = 14, text = unit, color = "#dbc6a9" },
        { kind = "text", x = 20, y = 123, size = 17, text = tostring(value), color = color },
    }
    if height > 0 then
        shapes[#shapes + 1] = { kind = "rect", x = 30, y = 115 - height, w = 20, h = height, fill = color, width = 0 }
    end
    for i = 1, 3 do
        local y = 115 - i * 22
        shapes[#shapes + 1] = { kind = "line", points = { 53, y, 59, y }, color = "#a99d8d", width = 1 }
    end
    return { type = "canvas", id = id, width = 80, height = 150, shapes = shapes }
end

local function progress_bar(progress)
    local shapes = {
        panel(128, 64),
        { kind = "rect", x = 10, y = 15, w = 108, h = 14, fill = "#1a1410", color = "#6b5a48", width = 1 },
        { kind = "text", x = 44, y = 37, text = progress .. " %", size = 15, color = "#dbc6a9" },
    }
    local width = math.floor(106 * progress / 100 + 0.5)
    if width > 0 then
        shapes[#shapes + 1] = { kind = "rect", x = 11, y = 16, w = width, h = 12, fill = "#e7b36a", width = 0 }
    end
    return { type = "canvas", id = "progress", width = 128, height = 64, shapes = shapes }
end

local function slot(s, id, group, can_put)
    return { type = "slots", id = id, size = 1, can_put = can_put,
        machine = { x = s.x, y = s.y, z = s.z, buffers = { group } } }
end

local function render(player, force)
    local s = sessions[player]
    if not s then return end
    local def = s.def
    local info = tnx.machines.info(s.x, s.y, s.z)
    if not info or info.machine ~= def.id then close(player); return end

    local state = info.manual == "off" and "manual_off" or info.state
    local plan
    if not info.formed then
        plan = tnx.multiblock.plan(def.id, s.x, s.y, s.z, { orientation = s.orientation })
    end
    local shown = preview_of(player, s) ~= nil

    local drive = info.drive or {}
    local rpm = math.floor((drive.rpm or 0) + 0.5)
    local torque = math.floor((drive.torque or 0) + 0.5)
    local progress = math.floor(math.max(0, math.min(info.progress or 0, 1)) * 100 + 0.5)
    local tank = def.water and info.buffers and info.buffers[WATER]
    local water = tank and math.floor(tank.amount * 1000 + 0.5) or ""
    local signature = table.concat({ state, tostring(info.formed), rpm, torque, progress, info.manual or "", water,
        plan and plan.missing or 0, plan and plan.wrong or 0, plan and plan.unloaded or 0,
        s.orientation, tostring(shown), def.signature and def.signature(s, info) or "" }, "/")
    if not force and signature == s.signature then return end
    s.signature = signature

    local tone = state == "working" and "#e7b36a"
        or (state == "blocked" or state == "unpowered") and "#ec957d" or "#dbc6a9"
    -- a shaft that turns below min_rpm gives nothing: say how fast it must go
    local slow = def.shaft and state == "unpowered" and rpm > 0 and rpm < def.shaft.min_rpm
    local widgets = { { type = "label", id = "state", text = slow and TEXT .. "slow" or def.text .. "state." .. state,
        args = slow and { rpm = rpm, min = def.shaft.min_rpm, full = def.shaft.rpm } or nil, color = tone, size = 18 } }
    if not info.formed then
        if plan then
            widgets[#widgets + 1] = { type = "label", id = "missing", text = TEXT .. "missing",
                args = { missing = plan.missing, wrong = plan.wrong, unloaded = plan.unloaded } }
        end
        widgets[#widgets + 1] = { type = "button", id = "preview", text = TEXT .. (shown and "hide_preview" or "preview") }
        widgets[#widgets + 1] = { type = "button", id = "rotate", text = TEXT .. "rotate" }
    elseif def.formed_widgets then
        def.formed_widgets(widgets, s, info)
    else
        if def.water then
            widgets[#widgets + 1] = { type = "label", id = "water", text = TEXT .. "water",
                args = { amount = water, capacity = def.water.capacity * 1000 }, color = "#7fb8e8" }
        end
        widgets[#widgets + 1] = meter("rpm", rpm, def.shaft.rpm, "RPM", "#e7b36a")
        widgets[#widgets + 1] = { type = "label", id = "lab_in", text = TEXT .. "input", color = "#dbc6a9" }
        widgets[#widgets + 1] = slot(s, "input", def.input_tag, true)
        widgets[#widgets + 1] = progress_bar(progress)
        widgets[#widgets + 1] = { type = "label", id = "lab_out", text = TEXT .. "output", color = "#dbc6a9" }
        widgets[#widgets + 1] = slot(s, "output", def.output_tag, false)
        widgets[#widgets + 1] = meter("torque", torque, def.shaft.torque, "Nm", "#e28755")
    end
    if info.formed then
        widgets[#widgets + 1] = { type = "button", id = "auto", text = TEXT .. "auto", enabled = info.manual == "off" }
        widgets[#widgets + 1] = { type = "button", id = "off", text = TEXT .. "off", enabled = info.manual ~= "off" }
    end
    if def.input_tag then -- nothing to put into a drill
        widgets[#widgets + 1] = { type = "label", id = "lab_bag", text = TEXT .. "inventory", color = "#a99d8d" }
        widgets[#widgets + 1] = { type = "slots", id = "bag", inventory = "all", columns = 9 }
    end
    tnx.ui.open(player, def.window, { title = def.text .. "title", width = 520, widgets = widgets })
end

local function is_role(buffer, role)
    return buffer.role == role or buffer.role == "both"
end

-- The water inlet draws from water that touches it (a river, the sea, a bucket poured next to it). Like Nordic Power's
-- water wheel it does not use the water up. Pipes fill the same tank through the hatch (core).
local SIDES = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }

local function draw_water(def, x, y, z, inlet)
    for _, d in ipairs(SIDES) do
        local fluid = tnx.fluids.at(inlet.x + d[1], inlet.y + d[2], inlet.z + d[3])
        if fluid and fluid.fluid == WATER then
            local info = tnx.machines.info(x, y, z)
            local tank = info and info.buffers and info.buffers[WATER]
            local room = tank and math.min(def.water.intake, tank.capacity - tank.amount) or 0
            if room > 0 then tnx.machines.insert(x, y, z, WATER, room) end
            return
        end
    end
end

-- Items between hatches and the machine, every half second.
local function run_hatches(def, x, y, z)
    local structure = tnx.multiblock.info(x, y, z)
    if not structure or not structure.formed or not structure.blocks then return end
    for _, b in ipairs(structure.blocks) do
        local block = tnx.world.get_block(b)
        local k = key(b.x, b.y, b.z)
        if def.water and block == def.water.hatch then draw_water(def, x, y, z, b) end
        local tag = block == INPUT_HATCH and def.input_tag or block == OUTPUT_HATCH and def.output_tag
        local allow = tag and (block == INPUT_HATCH and def.input_filter or { tag })
        if allow and filtered[k] ~= table.concat(allow, ",")
            and pcall(tnx.transport.set_filter, b.x, b.y, b.z, { allow = allow }) then
            filtered[k] = table.concat(allow, ",")
        end
        if block == INPUT_HATCH then
            local contents = tnx.transport.contents(b.x, b.y, b.z)
            local info = tnx.machines.info(x, y, z)
            local buffers = info and info.buffers or {}
            for item, amount in pairs(contents and contents.items or {}) do
                if buffers[item] and is_role(buffers[item], "input") and amount > 0 then
                    local took = tnx.transport.extract(b.x, b.y, b.z, item, amount) or 0
                    if took > 0 then
                        local put = tnx.machines.insert(x, y, z, item, took) or 0
                        if put < took then tnx.transport.insert(b.x, b.y, b.z, item, took - put) end
                    end
                end
            end
        elseif block == OUTPUT_HATCH then
            local info = tnx.machines.info(x, y, z)
            for item, buffer in pairs(info and info.buffers or {}) do
                -- molten metal leaves through the outlet valve, never as items
                if is_role(buffer, "output") and buffer.amount >= 1 and not item:match("^metal:") then
                    local took = tnx.machines.extract(x, y, z, item, math.floor(buffer.amount)) or 0
                    if took > 0 then
                        local put = tnx.transport.insert(b.x, b.y, b.z, item, took) or 0
                        if put < took then tnx.machines.insert(x, y, z, item, took - put) end
                    end
                end
            end
        end
    end
end

M.slot, M.meter = slot, meter

function M.define(def)
    local buffers = def.buffers or {
        [def.input_tag] = { capacity = 64, port = "in" },
        [def.output_tag] = { capacity = 64, port = "out" },
    }
    local hatches = def.hatches
    if def.water then
        buffers[WATER] = { capacity = def.water.capacity, port = "in" }
        hatches = { { block = def.water.hatch, buffers = { WATER }, mode = "in" } }
    end
    tnx.register_multiblock({ id = def.id, controller = def.controller, pattern = def.pattern, key = def.key,
        rotate = true, mirror = false, formed_model = def.formed_model, hatches = hatches })

    -- A shaft machine's only network connection is downwards, through the required shaft inlet.
    if not def.shaft then -- electric: the controller is the consumer, a cable or a line terminal touches it
        tnx.register_grid_node({ block = def.controller, resource = "tnx:power", role = "consumer",
            rate = def.power.watts, accepts = def.power.accepts })
    elseif not inlets[def.shaft_inlet] then -- the machines share one shaft inlet block
        inlets[def.shaft_inlet] = true
        tnx.register_grid_node({ block = def.shaft_inlet, resource = SHAFT, role = "conductor", max_torque = 1000 })
    end
    if def.shaft then
        tnx.register_grid_node({ block = def.controller, resource = SHAFT, role = "consumer",
            torque = def.shaft.torque, ports = { down = "both" } })
    end
    tnx.register_machine({
        id = def.id, block = def.controller, multiblock = def.id, fx = def.fx, screen = false,
        buffers = buffers, groups = def.groups,
        power = def.power and { resource = "tnx:power" } or nil,
        drives = def.shaft and { { id = "shaft", kind = "shaft", rpm = def.shaft.rpm,
            torque = def.shaft.torque, min_rpm = def.shaft.min_rpm } } or nil,
    })
    for _, recipe in ipairs(def.recipes) do
        tnx.register_machine_recipe({ id = recipe.id, machine = def.id, time = recipe.time,
            inputs = recipe.inputs, outputs = recipe.outputs })
    end
    M.machines[#M.machines + 1] = def
end

tnx.on("block_used", function(event)
    if (event.frame or 0) ~= 0 then return end
    for _, def in ipairs(M.machines) do
        if event.block == def.controller then
            local pos = { x = event.x, y = event.y, z = event.z }
            if not can_use(def, event.player, pos) then return end
            close(event.player)
            local structure = tnx.multiblock.info(pos.x, pos.y, pos.z)
            local checked = structure and structure.formed and structure
                or tnx.multiblock.plan(def.id, pos.x, pos.y, pos.z)
            pos.def = def
            local up = preview_of(event.player, pos)
            pos.orientation = up and up.orientation or checked and checked.orientation or 0
            sessions[event.player] = pos
            render(event.player, true)
            return
        end
    end
end)

tnx.on("ui_action", function(event)
    local s = sessions[event.player]
    if not s or event.window ~= s.def.window then return end
    if not can_use(s.def, event.player, s) then close(event.player); return end
    local info = tnx.machines.info(s.x, s.y, s.z)
    if not info then close(event.player); return end
    if info.formed and (event.button == "off" or event.button == "auto") then
        tnx.machines.configure(s.x, s.y, s.z, { manual = event.button })
    elseif not info.formed and (event.button == "preview" or event.button == "rotate") then
        if event.button == "rotate" then
            s.orientation = (s.orientation + 1) % 4
            show_preview(event.player, s)
        elseif preview_of(event.player, s) then
            hide_preview(event.player)
        else
            show_preview(event.player, s)
        end
    elseif info.formed and s.def.on_action then
        s.def.on_action(s, event, info)
    end
    render(event.player, true)
end)

tnx.on("ui_changed", function(event)
    local s = sessions[event.player]
    if not s or event.window ~= s.def.window or not s.def.on_change then return end
    if not can_use(s.def, event.player, s) then close(event.player); return end
    s.def.on_change(s, event)
    render(event.player, true)
end)

local elapsed = 0
tnx.on("tick", function(event)
    elapsed = elapsed + event.dt
    if elapsed < 0.5 then return end
    elapsed = 0
    for _, def in ipairs(M.machines) do
        for _, m in ipairs(tnx.machines.list(def.id)) do
            run_hatches(def, m.x, m.y, m.z)
            if def.step then def.step(def, m.x, m.y, m.z) end
        end
    end
    check_previews()
    for player, s in pairs(sessions) do
        if can_use(s.def, player, s) then render(player) else close(player) end
    end
end)

tnx.on("ui_closed", function(event)
    local s = sessions[event.player]
    if s and event.window == s.def.window then
        sessions[event.player] = nil
    end
end)
tnx.on("player_left", function(event) sessions[event.id], previews[event.id] = nil, nil end)
tnx.on("world_stopping", function() sessions, previews, filtered, elapsed = {}, {}, {}, 0 end)

tnx.on("before_machine_remove", function(event)
    for _, def in ipairs(M.machines) do
        if def.id == event.machine then
            local drained = tnx.machines.drain(event.x, event.y, event.z)
            for item, amount in pairs(drained.items) do
                local what, n = item, amount
                if def.drop_as then what, n = def.drop_as(item, amount) end
                if what and what ~= WATER and n >= 1 then -- water and molten metal without a bar just run out
                    tnx.items.drop(what, n, event.x + 0.5, event.y + 0.5, event.z + 0.5)
                end
            end
            return
        end
    end
end)

return M
