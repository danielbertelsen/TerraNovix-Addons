-- Nordic Smithing: the smelter window and the size/speed logic in plain Lua 5.4 with a stub tnx (no engine).
--   <lua> tests/test_window.lua <addon src folder>
-- kjor_tester.sh builds a Lua 5.4 host from the TerraNovix checkout and runs this.
local SRC = arg[1] or "src"
local fails = 0
local function check(ok, msg) if not ok then fails = fails + 1; print("FEIL: " .. msg) end end

local handlers, opened, configured, given, closed = {}, {}, {}, {}, {}
local CTRL = "nordic_smithing:smelter_controller"
local machine = {
    machine = "nordic_smithing:smelter", state = "unpowered", reason = "cold", formed = true, progress = 0.4, manual = "auto",
    drive = { temperature = 512 },
    buffers = {
        ["base:iron_ore"] = { amount = 4, capacity = 32, group = "#nordic_smithing:smeltable" },
        ["base:iron_ingot"] = { amount = 3, capacity = 64, group = "#nordic_smithing:ingots" },
        ["base:coal"] = { amount = 2, capacity = 16, group = "nordic_smithing:fuel" },
        ["base:oak_log"] = { amount = 0, capacity = 16, group = "nordic_smithing:fuel" },
    },
}
local structure = { formed = true, volume = 8, size = { x = 2, y = 2, z = 2 } }
tnx = {
    register_multiblock = function() end, register_machine = function(d) tnx.machine_def = d end,
    register_machine_recipe = function(r) tnx.recipes = (tnx.recipes or 0) + 1 end, register_fluid = function() end,
    add_to_tag = function() end, log = function() end,
    mods = { is_loaded = function() return false end }, extensions = { list = function() return {} end },
    on = function(name, fn) handlers[name] = handlers[name] or {}; table.insert(handlers[name], fn) end,
    machines = {
        info = function() return machine end,
        configure = function(x, y, z, v) configured[#configured + 1] = v end,
        drain = function() return { items = { ["base:iron_ore"] = 4, ["base:coal"] = 2 } } end,
    },
    multiblock = { info = function() return structure end, list = function() return { { x = 1, y = 2, z = 3 } } end },
    players = { list = function() return { { id = 7, x = 1.5, y = 2.5, z = 4.5, frame = 0 } } end, message = function() end },
    world = { get_block = function() return CTRL end },
    areas = { can = function() return { allowed = true } end },
    inventory = { count = function(p, id) return id == "base:iron_ore" and 5 or 0 end, give = function(p, id, n) given[id] = n end },
    items = { drop = function() end },
    ui = { open = function(p, w, def) opened[#opened + 1] = { player = p, window = w, def = def } end,
           close = function(p, w) closed[#closed + 1] = w end },
}
local modules = {}
function require(name)
    if modules[name] == nil then modules[name] = assert(loadfile(SRC .. "/" .. name .. ".lua"))() or true end
    return modules[name]
end
local function fire(name, e) for _, fn in ipairs(handlers[name] or {}) do fn(e) end end

local smelter = require("smelter")
check(tnx.recipes == 3, "tre oppskrifter uten Ores (jern, kobber, gull), fikk " .. tostring(tnx.recipes))
check(tnx.machine_def.drives[1].kind == "fuel" and tnx.machine_def.groups["nordic_smithing:fuel"] == 16, "brenseldrift og brenselgruppe")

-- speed from volume
check(smelter.speed_for(1) == 1 and smelter.speed_for(27) == 3 and math.abs(smelter.speed_for(14) - 2) < 1e-9, "fart 1..3 etter volum")
check(smelter.speed_for(100) == 3 and smelter.speed_for(nil) == 1, "fart holdes innenfor 1..3")

-- the first tick sizes the smelters already in the world
fire("tick", { dt = 0.1 })
check(#configured == 1 and math.abs(configured[1].speed - smelter.speed_for(8)) < 1e-9, "første tikk setter farten på smelteverk som finnes")

-- formed / resized events
fire("multiblock_resized", { multiblock = "nordic_smithing:smelter", x = 1, y = 2, z = 3 })
check(#configured == 2, "resized setter farten på nytt")
fire("multiblock_formed", { multiblock = "other:thing", x = 1, y = 2, z = 3 })
check(#configured == 2, "andre multiblokker røres ikke")

-- opening the window
fire("block_used", { player = 7, block = CTRL, x = 1, y = 2, z = 3, frame = 0, item = "" })
check(#opened == 1, "høyreklikk åpner vinduet")
local w = opened[1].def.widgets
local texts, slots = {}, {}
for _, x in ipairs(w) do
    if x.type == "label" then texts[#texts + 1] = x.text end
    if x.type == "slots" then slots[x.id] = x end
end
check(texts[1] == "nordic_smithing.smelter.state.cold", "tilstanden varmes opp, fikk " .. tostring(texts[1]))
check(slots.fuel and #slots.fuel.machine.buffers == 5, "brenselplassene er bundet til de fem brenselbufferne")
check(slots.input and slots.input.machine.buffers[1] == "#nordic_smithing:smeltable", "malmplassene bundet til merkelappen")
check(slots.output and slots.output.can_put == false, "spilleren kan ikke legge i utgangen")
check(slots.bag and slots.bag.inventory and slots.bag.accepts[1] == "base:iron_ore", "inventaret viser først det spilleren bærer")

-- nothing changed: no redraw; a change redraws
fire("tick", { dt = 0.6 })
check(#opened == 1, "uendret vindu tegnes ikke på nytt")
machine.state, machine.reason = "working", "running"
fire("tick", { dt = 0.6 })
check(#opened == 2 and opened[2].def.widgets[1].text == "nordic_smithing.smelter.state.working", "endret tilstand tegnes på nytt")

-- reason keys
check(smelter.reason_key({ manual = "off" }) == "manual_off", "håndbryter av")
check(smelter.reason_key({ formed = false }) == "unformed", "ikke bygget")
check(smelter.reason_key({ formed = true, state = "unpowered", reason = "no_fuel" }) == "no_fuel", "uten brensel")
check(smelter.reason_key({ formed = true, state = "blocked", reason = "output_full" }) == "output_full", "full utgang")

-- the off button
fire("ui_action", { player = 7, window = "nordic_smithing_smelter", button = "off" })
check(configured[#configured].manual == "off", "Av-knappen slår av for hånd")

-- unformed: the build hint instead of the size
structure.formed = false
machine.formed = false
fire("ui_action", { player = 7, window = "nordic_smithing_smelter", button = "auto" })
local last = opened[#opened].def.widgets
check(last[1].text == "nordic_smithing.smelter.state.unformed" and last[2].text == "nordic_smithing.smelter.how_to_build", "uformet viser byggehjelp")

-- breaking it gives the contents to the player
fire("before_machine_remove", { machine = "nordic_smithing:smelter", x = 1, y = 2, z = 3, player = 7 })
check(given["base:iron_ore"] == 4 and given["base:coal"] == 2, "innholdet gis til spilleren")

-- walking away closes it
tnx.players.list = function() return { { id = 7, x = 40, y = 2, z = 3, frame = 0 } } end
fire("tick", { dt = 0.6 })
check(#closed >= 1, "vinduet lukkes når spilleren går")

print(fails == 0 and "test_window: alt ok" or ("test_window: " .. fails .. " feil"))
if fails > 0 then error("test_window feilet") end
