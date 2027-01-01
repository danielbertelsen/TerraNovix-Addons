-- The chemical plant: petrol and coal become rubber, petrol alone becomes plastic, and heavy oil and gravel become asphalt.
-- What lies in it decides, so there is nothing to choose: the engine starts the first recipe that has its inputs.
local base = require("base")
local P = "nordic_oil:"
local ID, CTRL, CASING = P .. "chemical_plant", P .. "chemical_controller", P .. "refinery_casing"
local FLUID_IN, ITEM_IN, ITEM_OUT = P .. "chemical_hatch", P .. "item_input_hatch", P .. "item_output_hatch"
local PETROL, HEAVY, COAL, GRAVEL = P .. "petrol", P .. "heavy_oil", "base:coal", "base:gravel"
local RUBBER, PLASTIC, ASPHALT = P .. "rubber", P .. "plastic", P .. "asphalt"
local TEXT = "nordic_oil.chemical."
local FUMES = { ["tnx:smoke"] = 1 / 3, ["tnx:sour_gas"] = 4 / 3 } -- per run

tnx.register_grid_node({ block = CTRL, resource = "tnx:power", role = "consumer", rate = 10000, accepts = { min = 200, max = 1100 } })

local function status(add, s, info)
    add({ type = "label", id = "state", text = TEXT .. "state." .. info.state, size = 18,
        color = info.state == "working" and "#8fc27a" or "#dbc6a9" })
    for _, fluid in ipairs({ PETROL, HEAVY }) do base.tank(add, info, fluid) end
    local function slots(id, buffers, can_put)
        add({ type = "label", id = "lab_" .. id, text = TEXT .. id, color = "#dbc6a9" })
        add({ type = "slots", id = id, size = #buffers, can_put = can_put,
            machine = { x = s.x, y = s.y, z = s.z, buffers = buffers } })
    end
    slots("input", { COAL, GRAVEL }, true)
    slots("output", { RUBBER, PLASTIC, ASPHALT }, false)
    add({ type = "slots", id = "bag", inventory = "all", columns = 9 })
end

local function item(port) return { capacity = 64, port = port } end
base.define({
    id = ID, controller = CTRL,
    pattern = { { "FLF", "FFF", "FCF" }, { "FFF", "F F", "FFF" }, { "TTT", "TTT", "TTT" } },
    key = { C = CTRL, L = FLUID_IN, F = { CASING, ITEM_IN, ITEM_OUT, base.CONTROL }, T = P .. "tower_casing" },
    buffers = {
        [PETROL] = { capacity = 8, port = "in" }, [HEAVY] = { capacity = 8, port = "in" },
        [COAL] = item("in"), [GRAVEL] = item("in"),
        [RUBBER] = item("out"), [PLASTIC] = item("out"), [ASPHALT] = item("out"),
    },
    hatches = {
        { block = FLUID_IN, buffers = { PETROL, HEAVY }, mode = "in" },
        { block = ITEM_IN, buffers = { COAL, GRAVEL }, mode = "in" },
        { block = ITEM_OUT, buffers = { RUBBER, PLASTIC, ASPHALT }, mode = "out" },
    },
    drives = { { id = "electric", kind = "grid", resource = "tnx:power" } },
    recipes = {
        { id = P .. "make_rubber", time = 10, inputs = { [PETROL] = 1, [COAL] = 1 }, outputs = { [RUBBER] = 8 }, pollution = FUMES },
        { id = P .. "make_plastic", time = 10, inputs = { [PETROL] = 1 }, outputs = { [PLASTIC] = 8 }, pollution = FUMES },
        { id = P .. "make_asphalt", time = 10, inputs = { [HEAVY] = 1, [GRAVEL] = 16 }, outputs = { [ASPHALT] = 16 }, pollution = FUMES },
    },
    status = status,
    fx = { working = { sound = P .. "chemical_plant", range = 32 } },
})

tnx.on("before_machine_remove", function(e)
    if e.machine ~= ID then return end
    for id, n in pairs(tnx.machines.drain(e.x, e.y, e.z).items) do
        if id ~= PETROL and id ~= HEAVY and n >= 1 then tnx.items.drop(id, n, e.x + 0.5, e.y + 0.5, e.z + 0.5) end
    end
end)
