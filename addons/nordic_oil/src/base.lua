-- Shared by the pumpjack, the rigs, the refinery and the engines: registration, the controller window with its build
-- hologram, and filling or emptying a jerry can or bucket on a hatch.
local TEXT = "nordic_oil.machine."
local PREVIEW, REACH2 = "oil_machine", 36
local WINDOW = "oil_machine"

local M = { list = {}, CONTROL = "#tnx:control_hatch" } -- the control hatches of Nordic Circuits, when it is there
local sessions, previews = {}, {} -- player -> { def, x, y, z, orientation }

local function can_use(player, s)
    for _, p in ipairs(tnx.players.list()) do
        if p.id == player and (p.frame or 0) == 0 then
            local dx, dy, dz = p.x - s.x - 0.5, p.y - s.y - 0.5, p.z - s.z - 0.5
            local pos = { x = s.x, y = s.y, z = s.z }
            return dx * dx + dy * dy + dz * dz <= REACH2 and tnx.world.get_block(pos) == s.def.controller
                and tnx.areas.can("player:" .. player, "use", pos).allowed
        end
    end
    return false
end

local function close(player)
    if not sessions[player] then return end
    sessions[player] = nil
    tnx.ui.close(player, WINDOW)
end

local function show_preview(player, s)
    local plan = tnx.multiblock.plan(s.def.id, s.x, s.y, s.z, { orientation = s.orientation })
    if not plan then return end
    local cells = {}
    for i, c in ipairs(plan.cells) do
        cells[i] = { x = c.x, y = c.y, z = c.z, optional = c.optional, block = c.state == "ok" and c.found or c.block }
    end
    tnx.build.preview(player, PREVIEW, cells, { seconds = 0 })
    previews[player] = { def = s.def, x = s.x, y = s.y, z = s.z, orientation = s.orientation }
end

local function hide_preview(player)
    if previews[player] then tnx.build.clear_preview(player, PREVIEW) end
    previews[player] = nil
end

local function render(player, force)
    local s = sessions[player]
    if not s then return end
    local def = s.def
    local info = tnx.machines.info(s.x, s.y, s.z)
    if not info or info.machine ~= def.id then close(player) return end
    local widgets = {}
    local function add(w) widgets[#widgets + 1] = w end
    if not info.formed then
        local plan = tnx.multiblock.plan(def.id, s.x, s.y, s.z, { orientation = s.orientation })
        add({ type = "label", id = "state", text = TEXT .. "unformed", color = "#ec957d", size = 18 })
        if plan then
            add({ type = "label", id = "missing", text = TEXT .. "missing",
                args = { missing = plan.missing, wrong = plan.wrong, unloaded = plan.unloaded } })
        end
        add({ type = "button", id = "preview", text = TEXT .. (previews[player] and "hide_preview" or "preview") })
        add({ type = "button", id = "rotate", text = TEXT .. "rotate" })
    else
        def.status(add, s, info)
        add({ type = "button", id = "auto", text = TEXT .. "auto", enabled = info.manual == "off" })
        add({ type = "button", id = "off", text = TEXT .. "off", enabled = info.manual ~= "off" })
    end
    -- send again only when something shown has changed
    local parts = { s.orientation, info.manual or "", tostring(info.formed) }
    for _, w in ipairs(widgets) do
        parts[#parts + 1] = tostring(w.text) .. tostring(w.enabled)
        for k, v in pairs(w.args or {}) do parts[#parts + 1] = k .. "=" .. tostring(v) end
    end
    table.sort(parts, function(a, b) return tostring(a) < tostring(b) end)
    local signature = table.concat(parts, "/")
    if not force and signature == s.signature then return end
    s.signature = signature
    tnx.ui.open(player, WINDOW, { title = "block." .. def.controller:gsub(":", "."), width = 460, widgets = widgets })
end

-- A tank line: how much of a fluid the machine holds.
function M.tank(add, info, fluid)
    local b = info.buffers[fluid]
    if not b then return end
    local name = fluid:match(":(.+)$")
    add({ type = "label", id = "tank_" .. name, text = TEXT .. "tank." .. name, color = "#e7b36a",
        args = { amount = math.floor(b.amount * 10) / 10, capacity = math.floor(b.capacity) } })
end

-- The positions of the blocks of a formed machine, by block id. Kept until the machine is built or broken again.
local parts = {}
local function key(p) return p.x .. "," .. p.y .. "," .. p.z end
M.key = key
function M.parts(x, y, z)
    local k = key({ x = x, y = y, z = z })
    if parts[k] then return parts[k] end
    local s = tnx.multiblock.info(x, y, z)
    local found = {}
    if not (s and s.formed and s.blocks) then return found end
    for _, b in ipairs(s.blocks) do
        local id = tnx.world.get_block(b)
        if id then
            found[id] = found[id] or {}
            table.insert(found[id], b)
        end
    end
    parts[k] = found
    return found
end
for _, name in ipairs({ "multiblock_formed", "multiblock_broken" }) do
    tnx.on(name, function(e) parts[key(e)] = nil end)
end

-- def: id, controller, pattern, key, buffers, groups, hatches ({ block, buffers, mode }), drives, recipes,
-- status(add, s, info), step(def, x, y, z, dt) or nil, states, fx (the looped sound of each machine state)
function M.define(def)
    -- the engine refuses key letters the pattern does not use
    local drawn, key = {}, {}
    for _, layer in ipairs(def.pattern) do for _, row in ipairs(layer) do for c in row:gmatch(".") do drawn[c] = true end end end
    for c, block in pairs(def.key) do if drawn[c] then key[c] = block end end
    tnx.register_multiblock({ id = def.id, controller = def.controller, pattern = def.pattern, key = key,
        rotate = true, mirror = false, hatches = def.hatches })
    tnx.register_machine({ id = def.id, block = def.controller, multiblock = def.id, screen = false,
        buffers = def.buffers, groups = def.groups, drives = def.drives, states = def.states, fx = def.fx })
    for _, r in ipairs(def.recipes or {}) do
        r.machine = def.id
        tnx.register_machine_recipe(r)
    end
    M.list[#M.list + 1] = def
end

-- A hatch takes a full can and fills an empty one. The hatch says which buffers it opens.
local function use_hatch(player, block, pos)
    for _, def in ipairs(M.list) do
        for _, h in ipairs(def.hatches or {}) do
            if h.block == block then
                for _, m in ipairs(tnx.machines.list(def.id)) do
                    for _, b in ipairs(M.parts(m.x, m.y, m.z)[block] or {}) do
                        if b.x == pos.x and b.y == pos.y and b.z == pos.z then
                            if not tnx.areas.can("player:" .. player, "use", pos).allowed then return end
                            local info = tnx.machines.info(m.x, m.y, m.z)
                            for _, fluid in ipairs(h.buffers) do
                                local tank = info.buffers[fluid]
                                if h.mode ~= "out" then
                                    local held = tank.capacity - tank.amount >= 1 and tnx.inventory.empty_held(player, fluid)
                                    if held then tnx.machines.insert(m.x, m.y, m.z, fluid, held.amount) return end
                                end
                                if h.mode ~= "in" then
                                    local took = tnx.inventory.fill_held(player, fluid, tank.amount)
                                    if took > 0 then tnx.machines.extract(m.x, m.y, m.z, fluid, took) return end
                                end
                            end
                            return
                        end
                    end
                end
            end
        end
    end
end

tnx.on("block_used", function(e)
    if (e.frame or 0) ~= 0 then return end
    local pos = { x = e.x, y = e.y, z = e.z }
    for _, def in ipairs(M.list) do
        if e.block == def.controller then
            local s = { def = def, x = e.x, y = e.y, z = e.z }
            if not can_use(e.player, s) then return end
            close(e.player)
            local structure = tnx.multiblock.info(e.x, e.y, e.z)
            local checked = structure and structure.formed and structure or tnx.multiblock.plan(def.id, e.x, e.y, e.z)
            s.orientation = previews[e.player] and previews[e.player].orientation or checked and checked.orientation or 0
            sessions[e.player] = s
            render(e.player, true)
            return
        end
    end
    use_hatch(e.player, e.block, pos)
end)

tnx.on("ui_action", function(e)
    local s = sessions[e.player]
    if not s or e.window ~= WINDOW then return end
    if not can_use(e.player, s) then close(e.player) return end
    if e.button == "off" or e.button == "auto" then
        tnx.machines.configure(s.x, s.y, s.z, { manual = e.button })
    elseif e.button == "rotate" then
        s.orientation = (s.orientation + 1) % 4
        show_preview(e.player, s)
    elseif e.button == "preview" then
        if previews[e.player] then hide_preview(e.player) else show_preview(e.player, s) end
    elseif s.def.on_action then
        s.def.on_action(s, e)
    end
    render(e.player, true)
end)

-- Every machine takes one step per half second. They are spread over the ticks in it, so many rigs do not all work in one.
local PERIOD = 0.5
local elapsed, span = 0, PERIOD
local queue, at = {}, 0
local function run_steps(upto)
    while at < upto do
        at = at + 1
        local q = queue[at]
        q.def.step(q.def, q.x, q.y, q.z, span)
    end
end
tnx.on("tick", function(e)
    elapsed = elapsed + e.dt
    if elapsed < PERIOD then return run_steps(math.min(#queue, math.ceil(#queue * elapsed / PERIOD))) end
    run_steps(#queue)
    queue, at, span, elapsed = {}, 0, elapsed, 0
    for _, def in ipairs(M.list) do
        for _, m in ipairs(def.step and tnx.machines.list(def.id) or {}) do queue[#queue + 1] = { def = def, x = m.x, y = m.y, z = m.z } end
    end
    for player, p in pairs(previews) do
        local info = tnx.world.get_block({ x = p.x, y = p.y, z = p.z }) == p.def.controller and tnx.machines.info(p.x, p.y, p.z)
        if info and not info.formed then show_preview(player, p) else hide_preview(player) end
    end
    for player, s in pairs(sessions) do
        if can_use(player, s) then render(player) else close(player) end
    end
end)

tnx.on("ui_closed", function(e) if e.window == WINDOW then sessions[e.player] = nil end end)
tnx.on("player_left", function(e) sessions[e.id], previews[e.id] = nil, nil end)
tnx.on("world_stopping", function() sessions, previews, parts, elapsed, queue, at = {}, {}, {}, 0, {}, 0 end)

return M
