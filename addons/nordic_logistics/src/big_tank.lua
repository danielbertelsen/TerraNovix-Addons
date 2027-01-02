-- The big tank: a closed box of tank walls (1 to 7 blocks inside each way) with a controller and any number of ports in the walls.
-- It holds one liquid, 64 m3 for each block of room inside, and shows it through glass walls (multiblock.set_fill, core 848). The amount is
-- kept on the controller, so a broken wall or port loses nothing, and the ports are small storages in the pipe network that are held half full: a network that takes from a port gets more,
-- one that fills it gets room. To the pipes a port is therefore an ordinary tank, both ways.
local box = require("box")
local network = require("network")
local P = "nordic_logistics:"
local TEXT = "nordic_logistics.big_tank."
local M = { ID = P .. "big_tank", CTRL = P .. "tank_controller", WALL = P .. "tank_wall", PORT = P .. "tank_port", STATE = P .. "tank_contents",
            PER_BLOCK = 64, PORT_SIZE = 8, MAX = 7 }
local WINDOW, GHOST, EPS = "big_tank", "big_tank", 1e-6

tnx.register_grid_node({ block = M.PORT, resource = "tnx:fluid", role = "storage", rate = 4, capacity = M.PORT_SIZE })
tnx.register_component_type({ id = M.STATE, fields = {
    fluid = { type = "string", default = "" },
    amount = { type = "number", unit = "m3", min = 0, default = 0 },
    held = { type = "number", unit = "m3", min = 0, default = 0 }, full = { type = "number", unit = "1", min = 0, max = 1, default = 0 }, -- with the ports, as the gauge shows it
} })
tnx.set_components(M.CTRL, { components = { [M.STATE] = {} } })
tnx.register_io({ block = M.CTRL, functions = { -- for a PLC or a control hatch in the wall
    { name = "full", component = M.STATE, field = "full", text = TEXT .. "io.full" },
    { name = "amount", component = M.STATE, field = "held", text = TEXT .. "io.amount" },
    { name = "fluid", component = M.STATE, field = "fluid", text = TEXT .. "io.fluid" },
} })
tnx.register_multiblock({
    id = M.ID, controller = M.CTRL,
    frame = { walls = { M.WALL, M.PORT, "base:glass", "#tnx:control_hatch" }, corners = M.WALL, inside = { "base:air" },
              min = { x = 1, y = 1, z = 1 }, max = { x = M.MAX, y = M.MAX, z = M.MAX } },
    hatches = { { block = M.PORT } }, -- only so multiblock.info lists where the ports are
})

local function key(p) return p.x .. "," .. p.y .. "," .. p.z end
local function round(n) return math.floor(n * 10 + 0.5) / 10 end

function M.get(c)
    local s = tnx.components.get_block(c.x, c.y, c.z, M.STATE) or {}
    return s.fluid or "", s.amount or 0
end

local function set(c, fluid, amount)
    if amount <= EPS then fluid, amount = "", 0 end
    tnx.components.set_block(c.x, c.y, c.z, M.STATE, { fluid = fluid, amount = amount })
end

-- Ports let in only what the tank holds; an empty tank takes anything.
local locked = {} -- port -> the fluid it was last set to
local function lock(p, fluid)
    if locked[key(p)] == fluid then return end
    tnx.transport.set_filter(p.x, p.y, p.z, fluid ~= "" and { allow = { fluid } } or nil)
    locked[key(p)] = fluid
end

-- What stands in a port: its fluid and amount.
local function in_port(p)
    local held = tnx.transport.contents(p.x, p.y, p.z)
    local id, n = next(held and held.items or {})
    return id or "", n or 0, held ~= nil
end

-- All that is in the tank, its ports too.
local function total(c, info)
    local fluid, sum = M.get(c)
    for _, p in ipairs(info.hatches or {}) do
        local id, n = in_port(p)
        if n > 0 and fluid == "" then fluid = id end
        if id == fluid then sum = sum + n end
    end
    return fluid, math.min(sum, info.volume * M.PER_BLOCK)
end

local function step(c, info)
    local fluid, amount = M.get(c)
    local was, had = fluid, amount
    local ports, sum = {}, amount
    for _, p in ipairs(info.hatches or {}) do
        local id, n, loaded = in_port(p)
        if id ~= "" and fluid == "" then fluid = id end
        if loaded and (id == "" or id == fluid) then -- a port with another liquid from before it was built in waits until the pipes empty it
            ports[#ports + 1] = { p = p, n = n }
            sum = sum + n
        end
    end
    -- half full in every port, or an even share when there is less: the last of it can then leave by any port
    local want = math.min(M.PORT_SIZE / 2, sum / math.max(1, #ports))
    local room = math.max(0, info.volume * M.PER_BLOCK - #ports * M.PORT_SIZE / 2)
    for _, q in ipairs(ports) do
        if q.n - want > EPS and amount < room then
            amount = amount + tnx.transport.extract(q.p.x, q.p.y, q.p.z, fluid, math.min(q.n - want, room - amount))
        end
    end
    for _, q in ipairs(ports) do
        if want - q.n > EPS and amount > EPS then
            lock(q.p, fluid)
            amount = amount - tnx.transport.insert(q.p.x, q.p.y, q.p.z, fluid, math.min(want - q.n, amount))
        end
    end
    if sum <= EPS then fluid = "" end
    for _, p in ipairs(info.hatches or {}) do lock(p, fluid) end
    if amount <= EPS then fluid = "" end
    if fluid ~= was or math.abs(amount - had) > EPS then set(c, fluid, amount) end
end

local function drain(c)
    set(c, "", 0)
    local info = tnx.multiblock.info(c.x, c.y, c.z)
    for _, p in ipairs(info and info.formed and info.hatches or {}) do
        local id, n = in_port(p)
        if n > 0 then tnx.transport.extract(p.x, p.y, p.z, id, n) end
    end
end

-- The gauge on the outside of the controller: what it holds and how full it is.
local gauges = {}
local function fluid_name(id)
    if id == "" then return TEXT .. "empty" end
    local f = tnx.fluids.get(id)
    local name = f and f.block and "block." .. f.block or "fluid." .. id -- water, lava and metals are named as blocks
    return (name:gsub(":", "."))
end
local function gauge_id(c) return box.gauge_id("g_", c) end
local function show_gauge(c, info)
    local fluid, amount = total(c, info)
    local capacity = info.volume * M.PER_BLOCK
    local held, full = math.floor(amount), math.floor(math.min(1, amount / capacity) * 100 + 0.5) / 100
    local now = tnx.components.get_block(c.x, c.y, c.z, M.STATE) or {}
    if now.held ~= held or now.full ~= full then tnx.components.set_block(c.x, c.y, c.z, M.STATE, { held = held, full = full }) end
    tnx.multiblock.set_fill(c.x, c.y, c.z, amount > EPS and { item = fluid, level = math.min(1, amount / capacity) } or nil)
    local kind = fluid ~= "" and tnx.fluids.get(fluid)
    local h = math.max(1, math.floor(200 * math.min(1, amount / capacity) + 0.5))
    tnx.fx.set(gauge_id(c), c.x, c.y, c.z, { screen = { face = box.outside(c, info), width = 0.8, height = 0.9, shapes = {
        { kind = "rect", x = 12, y = 14, w = 46, h = 204, color = "#8a929a", fill = "#1a2026" },
        { kind = "rect", x = 14, y = 216 - h, w = 42, h = h, width = 0, fill = kind and kind.color and kind.color:sub(1, 7) or "#3a7bd5" },
        { kind = "text", x = 70, y = 80, size = 24, text = TEXT .. "gauge", args = { amount = math.floor(amount), capacity = capacity } },
    } } })
end

-- The window: what it holds, or what is missing, with a hologram to build by.
local sessions = {} -- player -> { x, y, z, size }

local function can_use(player, s) return box.can_use(player, s, M.CTRL) end
local function close(player)
    if sessions[player] then tnx.ui.close(player, WINDOW) end
    sessions[player] = nil
end

local function render(player)
    local s = sessions[player]
    if not s then return end
    if not can_use(player, s) then return close(player) end
    local info = tnx.multiblock.info(s.x, s.y, s.z)
    local fluid, amount = M.get(s)
    if info and info.formed then fluid, amount = total(s, info) end
    local widgets = {}
    local function add(w) widgets[#widgets + 1] = w end
    if info and info.formed then
        add({ type = "label", text = fluid_name(fluid), size = 20 })
        add({ type = "label", text = TEXT .. "amount", args = { amount = round(amount), capacity = info.volume * M.PER_BLOCK } })
        add({ type = "label", text = TEXT .. "ports", args = { n = #(info.hatches or {}) } })
    else
        add({ type = "label", text = TEXT .. "unformed", color = "#ec957d" })
        if amount > 0 then add({ type = "label", text = TEXT .. "kept", args = { amount = round(amount) } }) end
        add({ type = "slider", id = "size", text = TEXT .. "size", min = 1, max = M.MAX, step = 1, value = s.size, notify = true })
        add({ type = "label", text = TEXT .. "will_hold", args = { capacity = s.size * s.size * s.size * M.PER_BLOCK } })
        add({ type = "button", id = "preview", text = TEXT .. "preview" })
    end
    if amount > 0 then add({ type = "button", id = "drain", text = TEXT .. "drain" }) end
    tnx.ui.open(player, WINDOW, { title = "block.nordic_logistics.tank_controller", width = 420, widgets = widgets })
end

tnx.on("block_used", function(e)
    if e.block ~= M.CTRL or (e.frame or 0) ~= 0 then return end
    local s = { x = e.x, y = e.y, z = e.z, size = 3 }
    if not network.may_use(e.player, s) then return end
    if not can_use(e.player, s) then return end
    close(e.player)
    sessions[e.player] = s
    render(e.player)
end)
tnx.on("ui_changed", function(e)
    local s = sessions[e.player]
    if not s or e.window ~= WINDOW or e.field ~= "size" then return end
    s.size = math.floor(e.value)
    render(e.player)
end)
tnx.on("ui_action", function(e)
    local s = sessions[e.player]
    if not s or e.window ~= WINDOW then return end
    if not can_use(e.player, s) then return close(e.player) end
    if e.button == "preview" then box.preview(e.player, s, M.ID, GHOST) elseif e.button == "drain" then drain(s) end
    render(e.player)
end)
tnx.on("ui_closed", function(e) if e.window == WINDOW then sessions[e.player] = nil end end)
tnx.on("player_left", function(e) sessions[e.id] = nil end)

-- The contents live on the controller, so it cannot be broken with something in it (a wall can: the contents wait for the repair).
tnx.on("before_block_change", function(e)
    if e.old ~= M.CTRL or e.new == M.CTRL or (e.frame or 0) ~= 0 then return end
    local _, amount = M.get(e)
    if amount > 0 then return { cancel = true, reason = TEXT .. "not_empty" } end
end)
tnx.on("block_changed", function(e)
    if e.new == M.PORT or e.old == M.PORT then locked[key(e)] = nil end
end, { blocks = { M.PORT } })

local elapsed = 0
tnx.on("tick", function(e)
    elapsed = elapsed + e.dt
    if elapsed < 0.5 then return end
    elapsed = 0
    local now = {}
    for _, c in ipairs(tnx.multiblock.list(M.ID)) do
        local info = tnx.multiblock.info(c.x, c.y, c.z)
        if info and info.formed then
            step(c, info)
            show_gauge(c, info)
            now[gauge_id(c)] = true
        end
    end
    for id in pairs(gauges) do if not now[id] then tnx.fx.remove(id) end end
    gauges = now
    for player in pairs(sessions) do render(player) end
end)
tnx.on("multiblock_formed", function(e)
    if e.multiblock == M.ID then tnx.play_sound("nordic_logistics:tank_clank", e.x + 0.5, e.y + 0.5, e.z + 0.5) end
end)
tnx.on("world_stopping", function() sessions, locked, gauges, elapsed = {}, {}, {}, 0 end)
return M
