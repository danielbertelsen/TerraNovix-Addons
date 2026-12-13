-- The smelter: a box of smelter bricks (glass windows allowed) of any size from 1x1x1 to 3x3x3 inside (API 1.124), with
-- the controller in one of the walls. Coal or logs heat it (fuel drive, API 1.125); below 700 C it waits, from 1100 C it
-- works at full speed. A bigger box works faster: speed 1 at 1 cell inside, 3 at 27 cells.
--
-- Raw ore: 2 in, 3 ingots out (1.5x). Crushed ore from Nordic Ores already got its bonus in the crusher: 1 in, 1 out.
-- The buffers are #tags (API 1.98), so another addon adds a metal with tnx.add_to_tag and a recipe on
-- "nordic_smithing:smelter" (docs/Utvide-smelteverket.md).
local metals = require("metals")

local P = "nordic_smithing:"
local ID = P .. "smelter"
local CTRL = P .. "smelter_controller"
local BRICKS = P .. "smelter_bricks"
local IN, OUT, FUEL = "#" .. P .. "smeltable", "#" .. P .. "ingots", P .. "fuel"
local TEXT = "nordic_smithing.smelter."
local WINDOW = "nordic_smithing_smelter"
local REACH2 = 36

local M = { ID = ID, MIN_TEMP = 700, FULL_TEMP = 1100, MAX_TEMP = 1300, MAX_SPEED = 3 }

-- Seconds one unit burns. Coal is the real fuel; a log only keeps the fire going. The fuel drive checks its buffers when
-- the machine is registered, before #tags are filled in, so the fuels are plain buffers in a group (not a #tag).
M.FUEL = { ["base:coal"] = 40, ["base:oak_log"] = 8, ["base:spruce_log"] = 8, ["base:birch_log"] = 8, ["base:pine_log"] = 8 }
M.FUEL_IDS = {}
for id in pairs(M.FUEL) do M.FUEL_IDS[#M.FUEL_IDS + 1] = id end
table.sort(M.FUEL_IDS)

local buffers = {
    [IN] = { capacity = 32, port = "in" },
    [OUT] = { capacity = 64, port = "out" },
}
for _, id in ipairs(M.FUEL_IDS) do buffers[id] = { capacity = 16, group = FUEL, port = "in" } end

tnx.register_multiblock({
    id = ID, controller = CTRL,
    frame = { walls = { BRICKS, "base:glass" }, corners = BRICKS, inside = { "base:air" },
              min = { x = 1, y = 1, z = 1 }, max = { x = 3, y = 3, z = 3 } },
})

tnx.register_machine({
    id = ID, block = CTRL, multiblock = ID,
    buffers = buffers,
    groups = { [FUEL] = 16 },
    drives = { { id = "fire", kind = "fuel", group = FUEL, fuel = M.FUEL,
                 min_temp = M.MIN_TEMP, full_temp = M.FULL_TEMP, max_temp = M.MAX_TEMP,
                 heat_time = 20, cool_time = 90, power = 20000 } },
    fx = { working = { effect = "flame", amount = 3, color = "#ff8a3a", lifetime = 0.6, offset = { y = 0.9 } } },
})

M.recipes = {}
for _, m in ipairs(metals.list) do
    local r = { id = P .. "smelt_" .. m.id, time = 8, inputs = { [m.raw] = 2 }, outputs = { [m.ingot] = 3 } }
    M.recipes[#M.recipes + 1] = r
    if m.crushed then
        M.recipes[#M.recipes + 1] = { id = P .. "smelt_crushed_" .. m.id, time = 4,
            inputs = { [m.crushed] = 1 }, outputs = { [m.ingot] = 1 } }
    end
end
for _, r in ipairs(M.recipes) do
    tnx.register_machine_recipe({ id = r.id, machine = ID, time = r.time, inputs = r.inputs, outputs = r.outputs })
end

-- Speed from the size of the box: 1 cell inside = 1, 27 cells = 3.
function M.speed_for(volume)
    volume = math.max(1, math.min(volume or 1, 27))
    return 1 + (M.MAX_SPEED - 1) * (volume - 1) / 26
end

local function apply_size(x, y, z)
    local s = tnx.multiblock.info(x, y, z)
    if s and s.formed and s.volume then
        tnx.machines.configure(x, y, z, { speed = M.speed_for(s.volume) })
    end
end

tnx.on("multiblock_formed", function(e) if e.multiblock == ID then apply_size(e.x, e.y, e.z) end end)
tnx.on("multiblock_resized", function(e) if e.multiblock == ID then apply_size(e.x, e.y, e.z) end end)

-- Structures already in a world that was loaded give no formed event: size them once the world is running.
local sized = false
local function size_all()
    for _, m in ipairs(tnx.multiblock.list(ID)) do apply_size(m.x, m.y, m.z) end
end

------------------------------------------------------------------------------------------------------------------------
-- The window: state, temperature, size, fuel, input, output and the player's inventory.

local sessions = {} -- player -> { x, y, z, signature }

local function can_use(player, s)
    for _, p in ipairs(tnx.players.list()) do
        if p.id == player and (p.frame or 0) == 0 then
            local dx, dy, dz = p.x - s.x - 0.5, p.y - s.y - 0.5, p.z - s.z - 0.5
            if dx * dx + dy * dy + dz * dz > REACH2 then return false end
            return tnx.world.get_block(s) == CTRL and tnx.areas.can("player:" .. player, "use", s).allowed
        end
    end
    return false
end

local function close(player)
    if sessions[player] then tnx.ui.close(player, WINDOW) end
    sessions[player] = nil
end

local function ids_with(info, group)
    local list = {}
    for id, b in pairs(info.buffers or {}) do
        if b.group == group then list[#list + 1] = id end
    end
    table.sort(list)
    return list
end

-- At most 32 ids in an inventory slot list (engine limit): what the player carries first.
local function bag_ids(player, lists)
    local out, seen = {}, {}
    local function add(id) if #out < 32 and not seen[id] then seen[id] = true; out[#out + 1] = id end end
    for _, l in ipairs(lists) do for _, id in ipairs(l) do if (tnx.inventory.count(player, id) or 0) > 0 then add(id) end end end
    for _, l in ipairs(lists) do for _, id in ipairs(l) do add(id) end end
    return out
end

-- Why it stands still, as a text key.
function M.reason_key(info)
    if info.manual == "off" then return "manual_off" end
    if not info.formed then return "unformed" end
    local reason = info.reason or ""
    if info.state == "working" then return "working" end
    if reason == "no_fuel" or reason == "cold" or reason == "output_full" or reason == "no_input" then return reason end
    return info.state or "idle"
end

local function render(player, force)
    local s = sessions[player]
    if not s then return end
    local info = tnx.machines.info(s.x, s.y, s.z)
    if not info or info.machine ~= ID then close(player); return end
    local structure = tnx.multiblock.info(s.x, s.y, s.z) or {}
    local drive = info.drive or {}
    local temp = math.floor((drive.temperature or 20) + 0.5)
    local key = M.reason_key(info)
    local progress = math.floor((info.progress or 0) * 100 + 0.5)
    local inputs, outputs, fuels = ids_with(info, IN), ids_with(info, OUT), ids_with(info, FUEL)
    local parts = { key, temp, progress, tostring(structure.formed), structure.volume or 0, info.manual or "" }
    for _, l in ipairs({ inputs, outputs, fuels }) do
        for _, id in ipairs(l) do
            parts[#parts + 1] = math.floor(info.buffers[id].amount)
            parts[#parts + 1] = tnx.inventory.count(player, id) or 0
        end
    end
    local signature = table.concat(parts, "/")
    if not force and signature == s.signature then return end
    s.signature = signature

    local tone = key == "working" and "#e7b36a" or (key == "no_fuel" or key == "output_full" or key == "unformed") and "#ec957d" or "#dbc6a9"
    local widgets = { { type = "label", text = TEXT .. "state." .. key, color = tone, size = 21 } }
    if structure.formed and structure.size then
        widgets[#widgets + 1] = { type = "label", text = TEXT .. "size", color = "#a99d8d",
            args = { x = structure.size.x, y = structure.size.y, z = structure.size.z,
                     speed = string.format("%.1f", M.speed_for(structure.volume)) } }
    else
        widgets[#widgets + 1] = { type = "label", text = TEXT .. "how_to_build", color = "#a99d8d" }
    end
    local heat = math.max(0, math.min(10, math.floor((temp - 20) / (M.MAX_TEMP - 20) * 10 + 0.5)))
    widgets[#widgets + 1] = { type = "label", text = TEXT .. "temperature", args = { temp = temp, min = M.MIN_TEMP, full = M.FULL_TEMP } }
    widgets[#widgets + 1] = { type = "label", text = string.rep("■", heat) .. string.rep("□", 10 - heat), color = "#e0602a", size = 20 }
    widgets[#widgets + 1] = { type = "label", text = TEXT .. "progress", args = { percent = progress } }
    widgets[#widgets + 1] = { type = "label", text = TEXT .. "fuel", size = 15, color = "#a99d8d" }
    widgets[#widgets + 1] = { type = "slots", id = "fuel", size = math.max(1, math.min(#fuels, 8)), columns = 8,
        machine = { x = s.x, y = s.y, z = s.z, buffers = M.FUEL_IDS } }
    widgets[#widgets + 1] = { type = "label", text = TEXT .. "input", size = 15, color = "#a99d8d" }
    widgets[#widgets + 1] = { type = "slots", id = "input", size = math.max(1, math.min(#inputs, 8)), columns = 8,
        machine = { x = s.x, y = s.y, z = s.z, buffers = { IN } } }
    widgets[#widgets + 1] = { type = "label", text = TEXT .. "output", size = 15, color = "#a99d8d" }
    widgets[#widgets + 1] = { type = "slots", id = "output", size = math.max(1, math.min(#outputs, 8)), columns = 8, can_put = false,
        machine = { x = s.x, y = s.y, z = s.z, buffers = { OUT } } }
    widgets[#widgets + 1] = { type = "label", text = TEXT .. "inventory", size = 15, color = "#a99d8d" }
    local bag = bag_ids(player, { fuels, inputs, outputs })
    widgets[#widgets + 1] = { type = "slots", id = "bag", size = math.max(8, math.min(#bag, 24)), columns = 8,
        inventory = true, accepts = bag }
    widgets[#widgets + 1] = { type = "button", id = "auto", text = TEXT .. "auto", enabled = info.manual == "off" }
    widgets[#widgets + 1] = { type = "button", id = "off", text = TEXT .. "off", inline = true, enabled = info.manual ~= "off" }
    tnx.ui.open(player, WINDOW, { title = TEXT .. "title", width = 600, widgets = widgets })
end

tnx.on("block_used", function(e)
    if (e.frame or 0) ~= 0 or e.block ~= CTRL then return end
    local s = { x = e.x, y = e.y, z = e.z }
    if not can_use(e.player, s) then return end
    close(e.player)
    sessions[e.player] = s
    render(e.player, true)
end)

tnx.on("ui_action", function(e)
    local s = sessions[e.player]
    if not s or e.window ~= WINDOW then return end
    if not can_use(e.player, s) then close(e.player); return end
    if e.button == "off" or e.button == "auto" then tnx.machines.configure(s.x, s.y, s.z, { manual = e.button }) end
    render(e.player, true)
end)

tnx.on("ui_move", function(e)
    local s = sessions[e.player]
    if not s or e.window ~= WINDOW then return end
    if can_use(e.player, s) then render(e.player, true) else close(e.player) end
end)

local elapsed = 0
tnx.on("tick", function(e)
    if not sized then sized = true; size_all() end
    elapsed = elapsed + e.dt
    if elapsed < 0.5 then return end
    elapsed = 0
    for player, s in pairs(sessions) do
        if can_use(player, s) then render(player) else close(player) end
    end
end)

tnx.on("ui_closed", function(e) if e.window == WINDOW then sessions[e.player] = nil end end)
tnx.on("player_left", function(e) sessions[e.id] = nil end)
tnx.on("world_stopping", function() sessions = {}; sized = false end)

-- Breaking the controller drops what was inside instead of losing it.
tnx.on("before_machine_remove", function(e)
    if e.machine ~= ID then return end
    local drained = tnx.machines.drain(e.x, e.y, e.z)
    for item, amount in pairs(drained.items or {}) do
        local n = math.floor(amount)
        if n > 0 then
            if (e.player or 0) > 0 then tnx.inventory.give(e.player, item, n) else tnx.items.drop(item, n, e.x + 0.5, e.y + 1.5, e.z + 0.5) end
        end
    end
end)

return M
