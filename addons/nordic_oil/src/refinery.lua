-- The refinery: a distillation tower. Crude in at the bottom; heavy oil leaves low, diesel in the middle and petrol at the
-- top. It runs on power, or without it on its own heavy oil (the fuel drive burns items, so liquid is first turned into one).
local base = require("base")
local P = "nordic_oil:"
local ID, CTRL = P .. "refinery", P .. "refinery_controller"
local CASING, TOWER = P .. "refinery_casing", P .. "tower_casing"
local IN, HEAVY_OUT, DIESEL_OUT, PETROL_OUT = P .. "crude_hatch", P .. "heavy_hatch", P .. "diesel_hatch", P .. "petrol_hatch"
local OIL, DIESEL, PETROL, HEAVY = "tnx:oil", P .. "diesel", P .. "petrol", P .. "heavy_oil"
local CHARGE, BURNER = P .. "burner_charge", P .. "burner"
local TEXT = "nordic_oil.refinery."
local PER_CHARGE = 0.5 -- m3 of heavy oil behind 10 seconds of burning

tnx.register_grid_node({ block = CTRL, resource = "tnx:power", role = "consumer", rate = 10000, accepts = { min = 200, max = 1100 } })

local function step(_, x, y, z)
    local info = tnx.machines.info(x, y, z)
    if not info or not info.formed or info.manual == "off" then return end
    local heavy, charge = info.buffers[HEAVY], info.buffers[CHARGE]
    if info.state == "unpowered" and charge.amount < 1 and heavy.amount >= PER_CHARGE then
        if (tnx.machines.insert(x, y, z, CHARGE, 1) or 0) >= 1 then tnx.machines.extract(x, y, z, HEAVY, PER_CHARGE) end
    end
end

local function status(add, _, info)
    add({ type = "label", id = "state", text = TEXT .. "state." .. info.state, size = 18,
        color = info.state == "working" and "#8fc27a" or "#dbc6a9" })
    if info.drive and info.drive.active == "burner" then add({ type = "label", id = "burner", text = TEXT .. "burner" }) end
    for _, fluid in ipairs({ OIL, PETROL, DIESEL, HEAVY }) do base.tank(add, info, fluid) end
end

base.define({
    id = ID, controller = CTRL,
    pattern = {
        { "FIF", "FFF", "FCF" }, { "FBF", "F F", "FFF" }, { "TTT", "T T", "TTT" },
        { "TDT", "T T", "TTT" }, { "TTT", "T T", "TTT" }, { "TPT", "TTT", "TTT" },
    },
    key = { C = CTRL, I = IN, B = HEAVY_OUT, D = DIESEL_OUT, P = PETROL_OUT, F = { CASING, base.CONTROL }, T = TOWER },
    buffers = {
        [OIL] = { capacity = 40, port = "in" }, [DIESEL] = { capacity = 20, port = "out" },
        [PETROL] = { capacity = 16, port = "out" }, [HEAVY] = { capacity = 16, port = "out" },
        [CHARGE] = { capacity = 2, port = "none", group = BURNER },
    },
    groups = { [BURNER] = 2 },
    hatches = {
        { block = IN, buffers = { OIL }, mode = "in" }, { block = HEAVY_OUT, buffers = { HEAVY }, mode = "out" },
        { block = DIESEL_OUT, buffers = { DIESEL }, mode = "out" }, { block = PETROL_OUT, buffers = { PETROL }, mode = "out" },
    },
    drives = {
        { id = "burner", kind = "fuel", group = BURNER, fuel = { [CHARGE] = 10 }, min_temp = 100, full_temp = 200, max_temp = 300,
            heat_time = 10, cool_time = 20, power = 10000 },
        { id = "electric", kind = "grid", resource = "tnx:power" }, -- last: the engine always counts a grid as able to give
    },
    recipes = { { id = P .. "distil", time = 20, inputs = { [OIL] = 10 }, outputs = { [DIESEL] = 4, [PETROL] = 3, [HEAVY] = 2 },
        pollution = { ["tnx:smoke"] = 5, ["tnx:sour_gas"] = 5 } } },
    step = step, status = status,
    fx = { working = { sound = P .. "refinery", range = 32 } },
})
