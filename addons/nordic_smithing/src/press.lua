-- The trip hammer (0.18.0): a metal press that beats ingots into the shared parts of Nordic Machines (plates, rods, wire, bolts),
-- 1.5 times as many as by hand. A gate three wide and three high; the anvil block in the middle at the bottom is the
-- controller. It runs on a shaft from below (Nordic Power) and else on the fire from solid fuel. The player picks what it
-- makes in the window. Without Nordic Machines there is nothing to press, so the blocks do not exist either.
if not tnx.mods.is_loaded("nordic_machines") then return end
local alloys = require("alloys")
local smelter = require("smelter")
local can_use = require("smelter_window").can_use

local P, N = "nordic_smithing:", "nordic_machines:"
local TEXT, WINDOW = "nordic_smithing.press.", "nordic_smithing_press"
local ID, CTRL, FRAME, HAMMER, FUEL = P .. "press", P .. "press_anvil", P .. "press_frame", P .. "press_hammer", P .. "press_fuel"

local function block(id, color, side, top, out)
    tnx.register_block({ id = id, shape = "cube", hardness = 3, tool = "pickaxe", tier = 0, category = P .. "smithing", sound = "stone", color = color,
        textures = { side = P .. side, top = P .. (top or side), bottom = P .. "press_frame",
            south = out and P .. out, east = out and P .. out } })
end
block(CTRL, "#5b5f68", "press_anvil", "press_anvil_top", "press_anvil_out")
block(FRAME, "#6a4a30", "press_frame")
block(HAMMER, "#4a4e57", "press_hammer")

local function craft(id, ingredients, count)
    tnx.register_recipe({ id = id, type = "process", station = "base:workbench", ingredients = ingredients, result = { item = id, count = count } })
end
craft(FRAME, { { item = "#base:logs", count = 1 }, { item = "base:iron_ingot", count = 1 } }, 2)
craft(HAMMER, { { item = FRAME, count = 1 }, { item = "base:iron_ingot", count = 5 } }, 1)
craft(CTRL, { { item = P .. "smelter_bricks", count = 4 }, { item = "base:iron_ingot", count = 6 } }, 1)

-- ingot, what it becomes, and how many of 2 ingots
local WORK = {
    { "base:iron_ingot", "plate_iron", 3 }, { "base:iron_ingot", "rod_iron", 6 }, { "base:iron_ingot", "bolts", 24 },
    { "base:copper_ingot", "plate_copper", 3 }, { "base:copper_ingot", "wire_copper", 12 }, { "base:gold_ingot", "wire_gold", 12 },
    { alloys.STEEL, "plate_steel", 3 }, { alloys.STEEL, "rod_steel", 6 },
}
if tnx.mods.is_loaded("nordic_ores") then
    for _, m in ipairs({ "aluminium", "titanium", "tungsten" }) do WORK[#WORK + 1] = { "nordic_ores:" .. m .. "_ingot", "plate_" .. m, 3 } end
end

-- Pipes feed the sides with the fire and empty the sides with the chute, so the parts never run back into the feeding pipe.
-- A multiblock does not turn its machine: front is south and right is east. The gate leaves two opposite sides open, one of each.
local IN, OUT = { "back", "left" }, { "front", "right" }
local buffers, fuel, fuels, inputs, outputs = {}, { [alloys.COKE] = 80 }, {}, {}, {}
for id, seconds in pairs(smelter.FUEL) do fuel[id] = seconds end
for id in pairs(fuel) do fuels[#fuels + 1] = id; buffers[id] = { capacity = 16, group = FUEL, port = "in", sides = IN } end
table.sort(fuels)
for _, w in ipairs(WORK) do
    if not buffers[w[1]] then inputs[#inputs + 1] = w[1]; buffers[w[1]] = { capacity = 32, port = "in", sides = IN } end
    outputs[#outputs + 1] = N .. w[2]
    buffers[N .. w[2]] = { capacity = 64, port = "out", sides = OUT }
end

tnx.register_multiblock({ id = ID, controller = CTRL, pattern = { { "FCF" }, { "FAF" }, { "FHF" } },
    key = { F = FRAME, C = CTRL, H = HAMMER, A = "base:air" } })
tnx.register_grid_node({ block = CTRL, resource = "tnx:shaft", role = "consumer", torque = 100, ports = { down = "both" } })
tnx.register_machine({ id = ID, block = CTRL, multiblock = ID, screen = false, buffers = buffers, groups = { [FUEL] = 16 },
    drives = {
        { id = "shaft", kind = "shaft", rpm = 60, torque = 100, min_rpm = 20 },
        { id = "fire", kind = "fuel", group = FUEL, fuel = fuel, min_temp = 200, full_temp = 400, max_temp = 500, heat_time = 15, cool_time = 60, power = 5000 },
    },
    fx = { working = { effect = "sparks", amount = 6, color = "#ffb45a", lifetime = 0.4, offset = { y = 1.05 } } } })
for _, w in ipairs(WORK) do
    tnx.register_machine_recipe({ id = P .. "press_" .. w[2], machine = ID, time = 4, inputs = { [w[1]] = 2 }, outputs = { [N .. w[2]] = w[3] } })
end

local sessions = {} -- player -> { x, y, z, signature }

local function close(player)
    if sessions[player] then sessions[player] = nil; tnx.ui.close(player, WINDOW) end
end

local function slots(s, id, list, size, put)
    return { type = "slots", id = id, size = size, inline = true, can_put = put, machine = { x = s.x, y = s.y, z = s.z, buffers = list } }
end

local function render(player, force)
    local s = sessions[player]
    local info = tnx.machines.info(s.x, s.y, s.z)
    if not info or info.machine ~= ID then close(player); return end
    local d = info.drive or {}
    local state = not info.formed and "unformed" or info.state == "working" and "working" or info.state == "blocked" and "blocked"
        or info.reason == "no_input" and "no_input" or info.state == "idle" and "no_input" or info.reason == "cold" and "cold" or "no_drive"
    local rpm, progress = math.floor((d.rpm or 0) + 0.5), math.floor((info.progress or 0) * 10) * 10
    local signature = table.concat({ state, rpm, progress, tostring(info.selected) }, "/")
    if not force and signature == s.signature then return end
    s.signature = signature

    local w = { { type = "label", text = TEXT .. "state." .. state, size = 17, color = state == "working" and "#e7b36a" or "#dbc6a9", args = { percent = progress } } }
    if info.formed then
        w[#w + 1] = { type = "label", text = TEXT .. (rpm > 0 and "shaft" or "fire"), args = { rpm = rpm }, size = 14, color = "#a99d8d" }
    else
        w[#w + 1] = { type = "button", id = "preview", text = TEXT .. "preview" }
    end
    local rows = {}
    for i, r in ipairs(WORK) do rows[i] = { id = r[2], item = N .. r[2], count = r[3], color = info.selected == P .. "press_" .. r[2] and "#e7b36a" or nil } end
    w[#w + 1] = { type = "label", text = TEXT .. "pick", size = 15, color = "#a99d8d" }
    w[#w + 1] = { type = "list", id = "work", rows = rows, height = 160, press = true }
    w[#w + 1] = { type = "label", text = TEXT .. "input", size = 15, color = "#a99d8d" }
    w[#w + 1] = slots(s, "input", inputs, 2)
    w[#w + 1] = { type = "label", text = TEXT .. "fuel", size = 15, color = "#a99d8d", inline = true }
    w[#w + 1] = slots(s, "fuel", fuels, 1)
    w[#w + 1] = { type = "label", text = TEXT .. "output", size = 15, color = "#a99d8d", inline = true }
    w[#w + 1] = slots(s, "output", outputs, 3, false)
    w[#w + 1] = { type = "slots", id = "bag", inventory = "all", columns = 9 }
    tnx.ui.open(player, WINDOW, { title = TEXT .. "title", width = 520, widgets = w })
end

tnx.on("block_used", function(e)
    if (e.frame or 0) ~= 0 or e.block ~= CTRL then return end
    local s = { x = e.x, y = e.y, z = e.z }
    if not can_use(e.player, s, CTRL) then return end
    sessions[e.player] = s
    render(e.player, true)
end)

tnx.on("ui_action", function(e)
    local s = sessions[e.player]
    if not s or e.window ~= WINDOW then return end
    if not can_use(e.player, { x = s.x, y = s.y, z = s.z }, CTRL) then close(e.player); return end
    if e.button == "preview" then
        local plan = tnx.multiblock.plan(ID, s.x, s.y, s.z)
        if plan then tnx.build.preview(e.player, "press", plan.cells, { seconds = 60 }) end
    elseif e.button == "work" then
        for _, r in ipairs(WORK) do
            if r[2] == e.row then tnx.machines.configure(s.x, s.y, s.z, { recipe = P .. "press_" .. r[2] }) end
        end
    end
    render(e.player, true)
end)

local elapsed = 0
tnx.on("tick", function(e)
    elapsed = elapsed + e.dt
    if elapsed < 0.5 then return end
    elapsed = 0
    for player, s in pairs(sessions) do
        if can_use(player, { x = s.x, y = s.y, z = s.z }, CTRL) then render(player) else close(player) end
    end
end)
tnx.on("ui_closed", function(e) if e.window == WINDOW then sessions[e.player] = nil end end)
tnx.on("player_left", function(e) sessions[e.id] = nil end)
tnx.on("world_stopping", function() sessions = {} end)

tnx.on("multiblock_formed", function(e)
    if e.multiblock ~= ID then return end
    for _, p in ipairs(tnx.players.list()) do tnx.build.clear_preview(p.id, "press") end
end)
tnx.on("machine_done", function(e)
    if e.machine == ID then tnx.play_sound("base:block_break_stone", e.x + 0.5, e.y + 1, e.z + 0.5, 0.6, 0.6) end
end)

-- Breaking the anvil gives back what was in it.
tnx.on("before_machine_remove", function(e)
    if e.machine ~= ID then return end
    for item, amount in pairs(tnx.machines.drain(e.x, e.y, e.z).items or {}) do
        local n = math.floor(amount)
        if n > 0 then
            if (e.player or 0) > 0 then tnx.inventory.give(e.player, item, n) else tnx.items.drop(item, n, e.x + 0.5, e.y + 0.5, e.z + 0.5) end
        end
    end
end)
