-- The big storage: a closed box of storage walls (1 to 7 blocks inside each way) with a controller. It holds 64 kinds and 4096 things for each
-- block of room inside, and no kind takes more than a quarter of it. The walls carry things (tnx:items), so a pipe joins it anywhere.
-- The controller is the storage itself: to the network, the terminal and NPCs the whole box is one chest.
local box = require("box")
local network = require("network")
local drawers = require("drawers")
local P = "nordic_logistics:"
local TEXT = "nordic_logistics.big_storage."
local M = { ID = P .. "big_storage", CTRL = P .. "storage_controller", WALL = P .. "storage_wall", PER_BLOCK = 4096, KINDS = 64, MAX = 7 }
local WINDOW, GHOST = "big_storage", "big_storage"

tnx.register_grid_node({ block = M.WALL, resource = "tnx:items", role = "conductor", rate = 64 })
tnx.register_grid_node({ block = M.CTRL, resource = "tnx:items", role = "storage", rate = 64, slots = M.KINDS, capacity = M.PER_BLOCK,
                         slot_capacity = M.PER_BLOCK / 4, gather = true, ranges = { capacity = { min = M.PER_BLOCK, max = M.PER_BLOCK * M.MAX ^ 3 } } })
tnx.register_multiblock({
    id = M.ID, controller = M.CTRL,
    frame = { walls = { M.WALL, "base:glass", "#tnx:control_hatch" }, corners = M.WALL, inside = { "base:air" },
              min = { x = 1, y = 1, z = 1 }, max = { x = M.MAX, y = M.MAX, z = M.MAX } },
})

local function contents(c)
    local held = tnx.transport.contents(c.x, c.y, c.z)
    local list, sum = held and held.stacks or {}, 0
    for _, s in ipairs(list) do sum = sum + s.count end
    table.sort(list, function(a, b) return a.count > b.count or a.count == b.count and a.key < b.key end)
    return list, math.floor(sum)
end

-- Only a whole box is part of the network, with the room it has inside. What is in it stays when a wall is gone.
local set = {} -- gauge id -> the volume it was last set to, 0 = off
local function apply(c, volume)
    local id = box.gauge_id("s_", c)
    if set[id] == volume then return end
    local r = tnx.grid.set(c.x, c.y, c.z, volume > 0 and { enabled = true, capacity = volume * M.PER_BLOCK } or { enabled = false })
    if r.ok then set[id] = volume end
end

local gauges = {}
local function show_gauge(c, info)
    local list, sum = contents(c)
    tnx.fx.set(box.gauge_id("s_", c), c.x, c.y, c.z, { screen = { face = box.outside(c, info), width = 0.8, height = 0.9, shapes = {
        { kind = "text", x = 16, y = 30, size = 40, text = TEXT .. "gauge", args = { percent = math.floor(100 * sum / (info.volume * M.PER_BLOCK)), amount = sum, kinds = #list } },
    } } })
end

local sessions = {} -- player -> { x, y, z, size, ids = { [row] = key } }
local function close(player)
    if sessions[player] then tnx.ui.close(player, WINDOW) end
    sessions[player] = nil
end

local function render(player)
    local s = sessions[player]
    if not s then return end
    if not box.can_use(player, s, M.CTRL) then return close(player) end
    local info, widgets = tnx.multiblock.info(s.x, s.y, s.z), {}
    local list, sum = contents(s)
    local function add(w) widgets[#widgets + 1] = w end
    local whole = info and info.formed
    if whole then
        add({ type = "label", text = TEXT .. "amount", args = { amount = sum, capacity = info.volume * M.PER_BLOCK } })
        add({ type = "label", text = TEXT .. "kinds", args = { n = #list, max = M.KINDS } })
        add({ type = "button", id = "put", text = TEXT .. "put" })
    else
        add({ type = "label", text = TEXT .. "unformed", color = "#ec957d" })
        add({ type = "slider", id = "size", text = TEXT .. "size", min = 1, max = M.MAX, step = 1, value = s.size, notify = true })
        add({ type = "label", text = TEXT .. "will_hold", args = { capacity = s.size ^ 3 * M.PER_BLOCK // 1 } })
        add({ type = "button", id = "preview", text = TEXT .. "preview" })
    end
    if #list > 0 then
        local rows = {}
        for i, e in ipairs(list) do
            local id = s.by[e.key]
            if not id then
                s.last = s.last + 1
                id = "r" .. s.last
                s.by[e.key], s.ids[id] = id, e.key
            end
            rows[i] = { id = id, item = e.item, count = math.floor(e.count) }
        end
        add({ type = "label", text = TEXT .. "take", size = 15, color = "#a99d8d" })
        add({ type = "list", id = "take", rows = rows, height = 300, search = true, press = true, placeholder = "nordic_logistics.terminal.search" })
    end
    tnx.ui.open(player, WINDOW, { title = "block.nordic_logistics.storage_controller", width = 460, widgets = widgets })
end

tnx.on("block_used", function(e)
    if e.block ~= M.CTRL or (e.frame or 0) ~= 0 then return end
    local s = { x = e.x, y = e.y, z = e.z, size = 3, ids = {}, by = {}, last = 0 }
    if not network.may_use(e.player, s) then return end
    if not box.can_use(e.player, s, M.CTRL) then return end
    local info = tnx.multiblock.info(e.x, e.y, e.z)
    if (e.item or "") ~= "" and info and info.formed then return drawers.put(e.player, s) end -- as on a drawer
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
    if not box.can_use(e.player, s, M.CTRL) then return close(e.player) end
    if e.button == "preview" then box.preview(e.player, s, M.ID, GHOST)
    elseif e.button == "put" then drawers.put_known(e.player, s)
    elseif e.button == "take" and s.ids[e.row] then
        local key = s.ids[e.row]
        drawers.take(e.player, s, key, drawers.stack(tnx.items.split_key(key).item))
    end
    render(e.player)
end)
tnx.on("ui_closed", function(e) if e.window == WINDOW then sessions[e.player] = nil end end)
tnx.on("player_left", function(e) sessions[e.id] = nil end)

tnx.on("before_block_change", function(e)
    if e.old ~= M.CTRL or e.new == M.CTRL or (e.frame or 0) ~= 0 then return end
    if #contents(e) > 0 then return { cancel = true, reason = TEXT .. "not_empty" } end
end)
tnx.on("block_changed", function(e)
    set[box.gauge_id("s_", e)] = nil
    if e.new == M.CTRL then apply(e, 0) end
end, { blocks = { M.CTRL } })
tnx.on("multiblock_broken", function(e) if e.multiblock == M.ID and e.reason ~= "removed" then apply(e, 0) end end)
tnx.on("multiblock_formed", function(e)
    if e.multiblock == M.ID then tnx.play_sound("nordic_logistics:tank_clank", e.x + 0.5, e.y + 0.5, e.z + 0.5) end
end)

local elapsed = 0
tnx.on("tick", function(e)
    elapsed = elapsed + e.dt
    if elapsed < 0.5 then return end
    elapsed = 0
    local now = {}
    for _, c in ipairs(tnx.multiblock.list(M.ID)) do
        local info = tnx.multiblock.info(c.x, c.y, c.z)
        if info and info.formed then
            apply(c, info.volume)
            show_gauge(c, info)
            now[box.gauge_id("s_", c)] = true
        end
    end
    for id in pairs(gauges) do if not now[id] then tnx.fx.remove(id) end end
    gauges = now
    for player in pairs(sessions) do render(player) end
end)
tnx.on("world_stopping", function() sessions, set, gauges, elapsed = {}, {}, {}, 0 end)
return M
