-- The arc furnace: industrial melting on 200 kW at 22 kV. 9 crushed or washed ore and one graphite electrode give 1 m3
-- of molten metal (9 ingots), and alloys are mixed from the tank. Metal comes in and goes out through valves (pipes,
-- also to and from Nordic Smithing), or is cast into bars from the window or into the item output hatch.
local base = require("machine_base")
local metals = require("metals")
local PREFIX = "nordic_ores:"
local ID = PREFIX .. "arc_furnace"
local CTRL = PREFIX .. "arc_controller"
local VALVE_IN, VALVE_OUT = PREFIX .. "metal_inlet_valve", PREFIX .. "metal_outlet_valve"
local STATE = PREFIX .. "arc_settings"
local TEXT = "nordic_ores.arc."
local GRAPHITE, COAL, MELT = PREFIX .. "graphite", "base:coal", PREFIX .. "melt"
local CRUSHED, WASHED = "#" .. PREFIX .. "crushed_materials", "#" .. PREFIX .. "washed_materials"
local TANK, BARS = 8, metals.BARS

tnx.register_component_type({ id = STATE, fields = {
    program = { type = "enum", values = { "pure", "bronze", "brass", "steel", "stainless_steel" }, default = "pure" },
    cast = { type = "boolean", default = false },
} })
tnx.set_components(CTRL, { components = { [STATE] = {} } })

local buffers = {
    [CRUSHED] = { capacity = 64, port = "in" }, [WASHED] = { capacity = 64, port = "in" },
    [GRAPHITE] = { capacity = 64, port = "in" }, [COAL] = { capacity = 64, port = "in" },
}
local fluids = {}
local ingots = {}
for _, m in ipairs(metals.list) do
    buffers[m.fluid] = { capacity = TANK, group = MELT, port = "none" }
    fluids[#fluids + 1] = m.fluid
    ingots[#ingots + 1] = m.ingot
end

-- A valve is a small tank of its own (1 m3) that the step empties into or fills from the furnace. The inlet's priority
-- is above an ordinary tank's, so it draws from tanks; the outlet's is below, so tanks draw from it.
for block, priority in pairs({ [VALVE_IN] = 10, [VALVE_OUT] = -10 }) do
    tnx.register_grid_node({ block = block, resource = "tnx:fluid", role = "storage", capacity = 1, rate = 4,
        priority = priority, filter = { allow = fluids } })
end

-- Pure melts first, then the alloys (m3 of the parts; the numbers are exact in binary).
local recipes, melts = {}, {}
for _, ore in ipairs(require("catalog").ores) do
    if ore.kind == "metal" then
        for _, kind in ipairs({ "washed", "crushed" }) do
            local r = { id = PREFIX .. "arc_melt_" .. kind .. "_" .. ore.id, time = 4, metal = ore.id,
                item = PREFIX .. kind .. "_" .. ore.id }
            r.inputs = { [r.item] = BARS, [GRAPHITE] = 1 }
            r.outputs = { ["metal:" .. ore.id] = 1 }
            recipes[#recipes + 1] = r
            melts[#melts + 1] = r
        end
    end
end
local ALLOYS = {
    bronze = { parts = { copper = 0.75, tin = 0.25 }, units = 1 },
    brass = { parts = { copper = 0.75, zinc = 0.25 }, units = 1 },
    steel = { parts = { iron = 1 }, coal = 4, units = 1 },
    stainless_steel = { parts = { iron = 1.5, chromium = 0.25, nickel = 0.25 }, units = 2 },
}
for _, name in ipairs({ "bronze", "brass", "steel", "stainless_steel" }) do
    local a = ALLOYS[name]
    local inputs = { [COAL] = a.coal }
    for metal, m3 in pairs(a.parts) do inputs["metal:" .. metal] = m3 end
    a.recipe = PREFIX .. "arc_mix_" .. name
    recipes[#recipes + 1] = { id = a.recipe, time = 4, inputs = inputs, outputs = { ["metal:" .. name] = a.units } }
end

local function amount(info, id)
    local b = info.buffers[id]
    return b and b.amount or 0
end

local by_id = {}
for _, r in ipairs(recipes) do by_id[r.id] = r end

-- A running cycle has already taken its inputs: count them as still there, or a mix would cancel itself.
local function with_running(info)
    local r = by_id[info.recipe or ""]
    for id, n in pairs(r and r.inputs or {}) do
        for buffer, b in pairs(info.buffers) do
            if buffer == id then b.amount = b.amount + n end
        end
    end
    return info
end

-- Which recipe the program wants now: mix when the tank holds the parts, else melt a part that is short.
local function wanted(info, program)
    local alloy = ALLOYS[program]
    local short
    if alloy then
        short = {}
        local ready = amount(info, COAL) >= (alloy.coal or 0)
        for metal, m3 in pairs(alloy.parts) do
            if amount(info, "metal:" .. metal) < m3 - 1e-6 then short[metal], ready = true, false end
        end
        if ready then return alloy.recipe end
    end
    for _, r in ipairs(melts) do
        if (not short or short[r.metal]) and amount(info, r.item) >= BARS then return r.id end
    end
    -- nothing to do: a pure furnace must not be left on an alloy, or it would mix by itself
    return alloy and alloy.recipe or melts[1].id
end

local function parts_of(x, y, z)
    local s = tnx.multiblock.info(x, y, z)
    local found = {}
    for _, b in ipairs(s and s.formed and s.blocks or {}) do
        local id = tnx.world.get_block(b)
        found[id] = found[id] or {}
        table.insert(found[id], b)
    end
    return found
end

-- Is there a pipe or a tank on the valve? Without one the metal stays in the furnace.
local SIDES = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }
local function piped(v)
    for _, d in ipairs(SIDES) do
        local x, y, z = v.x + d[1], v.y + d[2], v.z + d[3]
        local node = tnx.grid.info(x, y, z)
        local id = node and node.resource == "tnx:fluid" and tnx.world.get_block({ x = x, y = y, z = z })
        if id and id ~= VALVE_IN and id ~= VALVE_OUT then return true end
    end
    return false
end

-- Molten metal between the valves and the tank. An alloy keeps its parts in the furnace.
local owner = {} -- outlet valve position -> its furnace, filled by run_valves (again after a restart)
local function key(p) return p.x .. "," .. p.y .. "," .. p.z end
tnx.on("before_block_change", function(e)
    local c = e.old == VALVE_OUT and owner[key(e)]
    if not c then return end
    for id, n in pairs((tnx.transport.contents(e.x, e.y, e.z) or {}).items or {}) do
        local put = tnx.machines.insert(c.x, c.y, c.z, id, n) or 0
        if put > 0 then tnx.transport.extract(e.x, e.y, e.z, id, put) end
    end
end)

-- An alloy keeps its parts in the furnace: neither the valves nor the automatic casting take them.
local function parts_kept(program) return ALLOYS[program] and ALLOYS[program].parts or {} end

local function run_valves(parts, x, y, z, program)
    for _, v in ipairs(parts[VALVE_IN] or {}) do
        for id, n in pairs((tnx.transport.contents(v.x, v.y, v.z) or {}).items or {}) do
            local put = tnx.machines.insert(x, y, z, id, n) or 0
            if put > 0 then tnx.transport.extract(v.x, v.y, v.z, id, put) end
        end
    end
    local keep = parts_kept(program)
    for _, v in ipairs(parts[VALVE_OUT] or {}) do
        owner[key(v)] = { x = x, y = y, z = z }
        local info = tnx.machines.info(x, y, z)
        for _, m in ipairs(piped(v) and metals.list or {}) do
            local n = not keep[m.id] and amount(info, m.fluid) or 0
            if n > 0 then
                local put = tnx.transport.insert(v.x, v.y, v.z, m.fluid, math.min(n, 1)) or 0
                if put > 0 then tnx.machines.extract(x, y, z, m.fluid, put) end
            end
        end
    end
end

local function whole_bars(info, m) return math.floor(amount(info, m.fluid) * BARS + 1e-6) end

local function cast_to_hatch(hatch, x, y, z, program)
    local keep = parts_kept(program)
    local info = tnx.machines.info(x, y, z)
    for _, m in ipairs(metals.list) do
        local n = m.ingot and not keep[m.id] and math.min(whole_bars(info, m), 16) or 0
        if n > 0 then
            local put = tnx.transport.insert(hatch.x, hatch.y, hatch.z, m.ingot, n) or 0
            if put > 0 then tnx.machines.extract(x, y, z, m.fluid, put / BARS) end
        end
    end
end

local function step(_, x, y, z)
    local info = tnx.machines.info(x, y, z)
    local set = tnx.components.get_block({ x = x, y = y, z = z }, STATE)
    if not info or not info.formed or not set then return end
    -- A furnace that keeps working never goes idle between cycles, so the choice is made while it runs too: changing
    -- it puts the inputs back.
    local recipe = wanted(with_running(tnx.machines.info(x, y, z)), set.program)
    if info.selected ~= recipe then tnx.machines.configure(x, y, z, { recipe = recipe }) end
    local parts = parts_of(x, y, z)
    run_valves(parts, x, y, z, set.program)
    local hatch = set.cast and (parts[base.OUTPUT_HATCH] or {})[1]
    if hatch then cast_to_hatch(hatch, x, y, z, set.program) end
end

local function settings(s) return tnx.components.get_block({ x = s.x, y = s.y, z = s.z }, STATE) or {} end

local function signature(s, info)
    local set = settings(s)
    local parts = { set.program or "", tostring(set.cast), math.floor((info.drive and info.drive.power or 0) / 1000) }
    for id, b in pairs(info.buffers) do
        if id:match("^metal:") and b.amount > 0 then parts[#parts + 1] = id .. "=" .. math.floor(b.amount * BARS + 1e-6) end
    end
    table.sort(parts, function(a, b) return tostring(a) < tostring(b) end)
    return table.concat(parts, ",")
end

local function formed_widgets(widgets, s, info)
    local set = settings(s)
    local function add(w) widgets[#widgets + 1] = w end
    local options = {}
    for _, p in ipairs({ "pure", "bronze", "brass", "steel", "stainless_steel" }) do
        options[#options + 1] = { id = p, text = TEXT .. "program." .. p }
    end
    add({ type = "label", id = "lab_program", text = TEXT .. "program", color = "#dbc6a9" })
    add({ type = "choice", id = "program", value = set.program or "pure", options = options, notify = true })
    for _, slot in ipairs({ { "crushed", CRUSHED }, { "washed", WASHED }, { "graphite", GRAPHITE }, { "coal", COAL } }) do
        add({ type = "label", id = "lab_" .. slot[1], text = TEXT .. slot[1], color = "#dbc6a9" })
        add(base.slot(s, slot[1], slot[2], true))
    end
    add({ type = "label", id = "power", text = TEXT .. "power", color = "#e7b36a",
        args = { kw = math.floor((info.drive and info.drive.power or 0) / 1000 + 0.5) } })
    -- one scrolling list, so the window keeps its height however many metals are in the tank
    local total, rows = 0, {}
    for _, m in ipairs(metals.list) do
        local bars = whole_bars(info, m)
        total = total + amount(info, m.fluid)
        if bars > 0 then
            rows[#rows + 1] = { id = m.id, text = TEXT .. (m.ingot and "metal_row" or "metal_row_molten"),
                args = { name = "nordic_ores.metal." .. m.id, bars = bars }, color = m.color, enabled = m.ingot ~= nil }
        end
    end
    add({ type = "list", id = "metals", rows = rows, height = 100, press = true })
    add({ type = "label", id = "tank", text = TEXT .. "tank", color = "#a99d8d",
        args = { bars = math.floor(total * BARS + 1e-6), capacity = TANK * BARS } })
    add({ type = "button", id = "autocast", text = TEXT .. (set.cast and "autocast_on" or "autocast_off") })
end

local function set_state(s, values) tnx.components.set_block({ x = s.x, y = s.y, z = s.z }, STATE, values) end

local function on_action(s, event, info)
    if event.button == "autocast" then set_state(s, { cast = not settings(s).cast }); return end
    local m = event.button == "metals" and metals.by_id[event.row or ""]
    if not m or not m.ingot then return end
    local n = math.min(whole_bars(info, m), 64)
    if n < 1 then return end
    local took = tnx.machines.extract(s.x, s.y, s.z, m.fluid, n / BARS) or 0
    local bars = math.floor(took * BARS + 1e-6)
    if bars > 0 then tnx.inventory.give(event.player, m.ingot, bars) end
end

local function on_change(s, event)
    if event.field == "program" and (event.value == "pure" or ALLOYS[event.value]) then set_state(s, { program = event.value }) end
end

local frame = PREFIX .. "machine_frame"
local shell = { "FFFFF", "F   F", "F   F", "F   F", "FFFFF" }
base.define({
    id = ID,
    window = "arc_furnace",
    text = TEXT,
    controller = CTRL,
    power = { watts = 200000, accepts = { min = 20000, max = 24000 } },
    pattern = {
        { "FFFFF", "FFFFF", "FFFFF", "FFFFF", "FFFFF" },
        { "FFCFF", "F   F", "F   F", "F   F", "FFFFF" },
        shell,
        { "FFFFF", "FFFFF", "FEEEF", "FFFFF", "FFFFF" },
    },
    key = {
        C = CTRL, E = PREFIX .. "electrode_holder",
        F = { frame, base.INPUT_HATCH, base.OUTPUT_HATCH, VALVE_IN, VALVE_OUT },
    },
    buffers = buffers,
    groups = { [MELT] = TANK },
    input_tag = CRUSHED,
    input_filter = { CRUSHED, WASHED, GRAPHITE, COAL },
    output_tag = MELT,
    output_filter = ingots,
    recipes = recipes,
    step = step,
    signature = signature,
    formed_widgets = formed_widgets,
    on_action = on_action,
    on_change = on_change,
    drop_as = function(item, n)
        local id = item:match("^metal:(.+)$")
        if not id then return item, n end
        local m = metals.by_id[id]
        return m and m.ingot, math.floor(n * BARS + 1e-6)
    end,
    fx = { working = { effect = "sparks", amount = 8, color = "#ffd27a", lifetime = 0.5, offset = { y = 3.6 } } },
})
