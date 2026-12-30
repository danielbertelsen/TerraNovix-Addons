local defs = require("port_defs")
local smelter = require("smelter")
local liquid = require("liquid")
local tank = require("tank")

local P = "nordic_smithing:"
local TEXT = "nordic_smithing.port."
local WINDOW = "configure_hatch"
local EPS = 1e-8
local NODE = "tnx:grid_node"
local EMPTY_FILTER = { allow = { "#" .. P .. "closed_hatch" } }
local faces = {
    { id = "east",  opposite = "west",  x = 1,  y = 0,  z = 0 },
    { id = "west",  opposite = "east",  x = -1, y = 0,  z = 0 },
    { id = "up",    opposite = "down",  x = 0,  y = 1,  z = 0 },
    { id = "down",  opposite = "up",    x = 0,  y = -1, z = 0 },
    { id = "south", opposite = "north", x = 0,  y = 0,  z = 1 },
    { id = "north", opposite = "south", x = 0,  y = 0,  z = -1 },
}
local valid_targets = {
    liquid_fuel = true, metal = true, charge = true, solid_fuel = true,
}
local sessions, active = {}, {}

local function key(pos)
    return pos.x .. "," .. pos.y .. "," .. pos.z
end

local function grid_enabled(pos, enabled)
    local state = tnx.components.get_block(pos, NODE)
    if state and state.enabled ~= enabled then
        tnx.components.set_block(pos, NODE, { enabled = enabled })
    end
end

local function disable(pos)
    grid_enabled(pos, false)
    tnx.transport.set_filter(pos.x, pos.y, pos.z, EMPTY_FILTER)
end

local function filter_for(settings)
    if settings.target == "metal" then return { "metal:*" } end
    if settings.target == "liquid_fuel" then
        -- Machine buffers also expand tags declared on fluids. The transport index uses
        -- item tags, so include fluid IDs declared by other addons as well.
        local allow = { liquid.GROUP }
        for _, fluid in ipairs(tnx.fluids.list()) do
            if #allow == 24 then break end -- native network filter limit
            if liquid.burn(fluid.id) then allow[#allow+1] = fluid.id end
        end
        return allow
    end
    if settings.filter ~= "" then return { settings.filter } end
    if settings.target == "solid_fuel" then return smelter.FUEL_IDS end
    return { smelter.IN }
end

local function outward(pos, structure)
    for _, face in ipairs(faces) do
        local x, y, z = pos.x - face.x, pos.y - face.y, pos.z - face.z
        if x >= structure.min.x and x <= structure.max.x and y >= structure.min.y and y <= structure.max.y
            and z >= structure.min.z and z <= structure.max.z then
            return face
        end
    end
end

local function activate(pos, settings, face)
    local opposite = settings.direction == "in" and "out" or "in"
    tnx.grid.set_ports(pos.x, pos.y, pos.z, { [face.id] = settings.direction, [face.opposite] = opposite })
    tnx.transport.set_filter(pos.x, pos.y, pos.z, { allow = filter_for(settings) })
    grid_enabled(pos, true)
end

local function metal_for(id)
    local name = id:match("^metal:([a-z0-9_]+)$")
    return name and smelter.metal(name) and name
end

local function item_allowed(info, settings, id)
    if settings.filter ~= "" and id ~= settings.filter then return false end
    local buffer = info and info.buffers and info.buffers[id]
    if not buffer then return false end
    if settings.target == "solid_fuel" then return smelter.FUEL[id] ~= nil end
    return buffer.group == smelter.IN
end

-- The network counts metal in m3, the tank in units (one ingot's worth): 1 m3 = tank.BUCKET units, as for buckets.
local function input_amount(ctrl, settings, id, amount)
    if settings.target == "metal" then
        local metal = metal_for(id)
        if not metal then return 0 end
        local free = smelter.capacity(ctrl.x, ctrl.y, ctrl.z) - tank.total(ctrl.x, ctrl.y, ctrl.z)
        return math.max(0, math.min(amount, free / tank.BUCKET))
    end
    local info = tnx.machines.info(ctrl.x, ctrl.y, ctrl.z)
    if not info then return 0 end
    local buffer = info.buffers and info.buffers[id]
    if not buffer then return 0 end
    if settings.target == "liquid_fuel" then
        if buffer.group ~= liquid.GROUP or not liquid.burn(id) then return 0 end
    elseif not item_allowed(info, settings, id) then
        return 0
    end
    local group = info.groups and info.groups[buffer.group]
    local free = buffer.capacity - buffer.amount
    if group then free = math.min(free, group.capacity - group.amount) end
    local available = math.max(0, math.min(amount, free))
    return settings.target == "liquid_fuel" and available or math.floor(available + EPS)
end

local function accept(ctrl, settings, id, amount)
    if settings.target == "metal" then
        tank.add(ctrl.x, ctrl.y, ctrl.z, metal_for(id), amount * tank.BUCKET)
        return amount
    end
    if settings.target == "liquid_fuel" then return liquid.add(ctrl.x, ctrl.y, ctrl.z, id, amount) end
    return tnx.transport.insert(ctrl.x, ctrl.y, ctrl.z, id, amount)
end

local function to_controller(pos, ctrl, settings, stacks)
    for id, amount in pairs(stacks) do
        local move = input_amount(ctrl, settings, id, amount)
        if move > EPS then
            local taken = tnx.transport.extract(pos.x, pos.y, pos.z, id, move)
            if taken > EPS then
                local added = accept(ctrl, settings, id, taken)
                if added + EPS < taken then tnx.transport.insert(pos.x, pos.y, pos.z, id, taken - added) end
            end
        end
    end
end

local function greatest(list)
    local best, count = nil, EPS
    for id, amount in pairs(list) do
        if amount > count or (best and amount == count and id < best) then best, count = id, amount end
    end
    return best, count
end

local function output_stock(ctrl, settings)
    if settings.target == "metal" then
        local fluids = {}
        for metal, amount in pairs(tank.get(ctrl.x, ctrl.y, ctrl.z)) do
            local id = "metal:" .. metal
            if tnx.fluids.get(id) then fluids[id] = amount / tank.BUCKET end
        end
        return fluids
    end
    if settings.target == "liquid_fuel" then return liquid.get(ctrl.x, ctrl.y, ctrl.z) end
    local info = tnx.machines.info(ctrl.x, ctrl.y, ctrl.z)
    local result = {}
    for id, buffer in pairs(info and info.buffers or {}) do
        if item_allowed(info, settings, id) then result[id] = buffer.amount end
    end
    return result
end

local function withdraw(ctrl, settings, id, amount)
    if settings.target == "metal" then
        return tank.take_fluid(ctrl.x, ctrl.y, ctrl.z, metal_for(id), amount * tank.BUCKET) / tank.BUCKET
    end
    if settings.target == "liquid_fuel" then return liquid.take(ctrl.x, ctrl.y, ctrl.z, id, amount) end
    return tnx.transport.extract(ctrl.x, ctrl.y, ctrl.z, id, amount)
end

local function to_network(pos, ctrl, settings, storage, face, kind)
    local room = storage.capacity - storage.total - (storage.room_reserved or 0)
    if room <= EPS then return end
    local neighbor = tnx.grid.info(pos.x + face.x, pos.y + face.y, pos.z + face.z)
    if not neighbor or neighbor.resource ~= kind.resource or not neighbor.enabled or neighbor.role == "valve" then return end
    local stock = output_stock(ctrl, settings)
    local id, amount = greatest(stock)
    local continuing = kind.fluid and greatest(storage.items)
    if continuing then id, amount = continuing, stock[continuing] or 0 end
    if not id or amount <= EPS then return end
    local taken = withdraw(ctrl, settings, id, math.min(room, amount))
    if taken > EPS then
        local moved = tnx.transport.insert(pos.x, pos.y, pos.z, id, taken)
        if moved + EPS < taken then accept(ctrl, settings, id, taken - moved) end
        if settings.target == "metal" and moved > EPS then smelter.gate(ctrl.x, ctrl.y, ctrl.z) end
    end
end

local function step()
    local next_active = {}
    for _, ctrl in ipairs(tnx.multiblock.list(smelter.ID)) do
        local structure = tnx.multiblock.info(ctrl.x, ctrl.y, ctrl.z)
        for _, pos in ipairs(structure and structure.formed and structure.hatches or {}) do
            local id = tnx.world.get_block(pos)
            local kind = defs.kinds[id]
            if kind then
                local face = outward(pos, structure)
                local settings = tnx.components.get_block(pos, defs.STATE)
                if face and settings then
                    local k = key(pos)
                    local signature = table.concat({id, face.id, settings.direction, settings.target, settings.filter}, "|")
                    local last = active[k]
                    if not last or last.signature ~= signature then activate(pos, settings, face) end
                    next_active[k] = { pos = pos, ctrl = ctrl, signature = signature }
                    local storage = tnx.transport.contents(pos.x,pos.y,pos.z)
                    if storage then
                        if settings.direction == "in" then
                            to_controller(pos, ctrl, settings, storage.items)
                        else
                            to_network(pos, ctrl, settings, storage, face, kind)
                        end
                    end
                end
            end
        end
    end
    for k, last in pairs(active) do
        if not next_active[k] then
            local block = tnx.world.get_block(last.pos)
            if defs.kinds[block] then disable(last.pos)
            elseif block == nil then next_active[k] = last end
        end
    end
    active = next_active
end

local function can_use(player, pos)
    if tnx.world.get_block(pos) ~= pos.block or not tnx.areas.can("player:" .. player, "use", pos).allowed then return false end
    for _, p in ipairs(tnx.players.list()) do
        if p.id == player and (p.frame or 0) == 0 then
            local x,y,z = p.x - pos.x - 0.5, p.y - pos.y - 0.5, p.z - pos.z - 0.5
            return x*x + y*y + z*z <= 36
        end
    end
    return false
end

local function choice(id, current, a, b)
    return { type = "choice", id = id, value = current, notify = true, inline = true,
        options = { { id = a, text = TEXT .. a }, { id = b, text = TEXT .. b } } }
end

local function render(player, pos)
    local settings = tnx.components.get_block(pos, defs.STATE)
    if not settings then return end
    local fluid = defs.kinds[pos.block].fluid
    local a, b = "charge", "solid_fuel"
    if fluid then a, b = "liquid_fuel", "metal" end
    local widgets = {
        { type = "label", text = TEXT .. "direction" },
        choice("direction", settings.direction, "in", "out"),
        { type = "label", text = TEXT .. (fluid and "tank" or "buffer") },
        choice("target", settings.target, a, b),
    }
    if not fluid then
        widgets[#widgets+1] = { type = "label", text = TEXT .. "filter" }
        widgets[#widgets+1] = { type = "text", id = "filter", value = settings.filter, max_length = 64,
            placeholder = "base:copper_ore", notify = true }
    end
    if not active[key(pos)] then
        widgets[#widgets+1] = { type = "label", text = TEXT .. "unformed", size = 14 }
    end
    tnx.ui.open(player, WINDOW, { title = TEXT .. (fluid and "fluid_title" or "item_title"), width = 390, widgets = widgets })
end

tnx.on("block_used", function(e)
    if not defs.kinds[e.block] or (e.frame or 0) ~= 0 then return end
    if not can_use(e.player, e) then return end
    sessions[e.player] = { x = e.x, y = e.y, z = e.z, block = e.block }
    render(e.player, sessions[e.player])
end)

local function reject(player, pos, reason)
    tnx.players.message(player, TEXT .. reason)
    tnx.ui.close(player, WINDOW)
    render(player, pos)
end

tnx.on("ui_changed", function(e)
    local pos = sessions[e.player]
    if not pos or e.window ~= WINDOW or not can_use(e.player, pos) then return end
    local fluid = defs.kinds[pos.block].fluid
    local field, value = e.field, e.value
    if field == "filter" and not fluid then
        value = type(value) == "string" and value:match("^%s*(.-)%s*$") or ""
        if value ~= "" and not tnx.items.exists(value) then reject(e.player, pos, "bad_filter"); return end
    elseif field == "target" then
        if not valid_targets[value] or fluid ~= (value == "metal" or value == "liquid_fuel") then return end
    elseif field ~= "direction" or (value ~= "in" and value ~= "out") then
        return
    end
    local current = tnx.components.get_block(pos, defs.STATE)
    if not current or current[field] == value then return end
    local contents = tnx.transport.contents(pos.x, pos.y, pos.z)
    if field ~= "direction" and contents and contents.total > EPS then
        reject(e.player, pos, "not_empty")
        return
    end
    local changes = { [field] = value }
    if field == "target" then changes.filter = "" end
    if field == "filter" and value ~= "" then
        local link = active[key(pos)]
        local ctrl = link and link.ctrl
        if ctrl and not item_allowed(tnx.machines.info(ctrl.x,ctrl.y,ctrl.z), { target = current.target, filter = value }, value) then
            reject(e.player, pos, "bad_filter")
            return
        end
    end
    tnx.components.set_block(pos, defs.STATE, changes)
    local link = active[key(pos)]
    if link then link.signature = nil end
    render(e.player, pos)
end)

tnx.on("ui_closed", function(e) if e.window == WINDOW then sessions[e.player] = nil end end)
tnx.on("player_left", function(e) sessions[e.id] = nil end)

tnx.on("block_changed", function(e)
    if (e.frame or 0) ~= 0 then return end
    if defs.kinds[e.old] then active[key(e)] = nil end
    if defs.kinds[e.new] then disable(e) end
end, { blocks = { "nordic_smithing:*" } })

tnx.on("before_block_change", function(e)
    if (e.frame or 0) ~= 0 or not defs.kinds[e.old] or e.old == e.new then return end
    local contents = tnx.transport.contents(e.x, e.y, e.z)
    if contents and contents.total > EPS then return { cancel = true, reason = TEXT .. "not_empty" } end
end)

local elapsed = 0
tnx.on("tick", function(e)
    elapsed = elapsed + e.dt
    if elapsed < 0.5 then return end
    elapsed = 0
    step()
end)
tnx.on("world_stopping", function() sessions, active, elapsed = {}, {}, 0 end)
