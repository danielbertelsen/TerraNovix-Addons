-- Nordic Smithing: the smelter window, the tank and the build help in plain Lua 5.4 with a stub tnx (no engine).
--   <lua> tests/test_window.lua <addon src folder>
-- kjor_tester.sh builds a Lua 5.4 host from the TerraNovix checkout and runs this.
local SRC = arg[1] or "src"
local fails = 0
local function check(ok, msg) if not ok then fails = fails + 1; print("FEIL: " .. msg) end end

local handlers, opened, configured, given, closed, previews, placed, cleared = {}, {}, {}, {}, {}, {}, {}, {}
local data = {}
local CTRL = "nordic_smithing:smelter_controller"
local BRICKS = "nordic_smithing:smelter_bricks"
local machine = {
    machine = "nordic_smithing:smelter", state = "unpowered", reason = "cold", formed = true, progress = 0.4, manual = "auto",
    drive = { temperature = 512 },
    buffers = {
        ["base:iron_ore"] = { amount = 4, capacity = 32, group = "#nordic_smithing:smeltable" },
        ["base:iron_ingot"] = { amount = 0, capacity = 32, group = "#nordic_smithing:smeltable" },
        ["base:coal"] = { amount = 2, capacity = 16, group = "nordic_smithing:fuel" },
        ["base:oak_log"] = { amount = 0, capacity = 16, group = "nordic_smithing:fuel" },
    },
}
local structure = { formed = true, volume = 8, size = { x = 2, y = 2, z = 2 } }
local blocks = {}
tnx = {
    register_multiblock = function() end, register_machine = function(d) tnx.machine_def = d end,
    register_machine_recipe = function(r) tnx.recipes = tnx.recipes or {}; tnx.recipes[#tnx.recipes + 1] = r end,
    register_recipe = function() end,
    register_fluid = function() end, register_item = function() end, register_extension_point = function() end,
    register_component_type = function() end, register_grid_node = function() end, set_components = function() end,
    add_to_tag = function() end, log = function() end,
    mods = { is_loaded = function() return false end }, extensions = { list = function() return {} end },
    on = function(name, fn) handlers[name] = handlers[name] or {}; table.insert(handlers[name], fn) end,
    data = { get = function(k) return data[k] end, set = function(k, v) data[k] = v end },
    machines = {
        info = function() return machine end,
        configure = function(x, y, z, v) configured[#configured + 1] = v end,
        drain = function() return { items = { ["base:iron_ore"] = 4, ["base:coal"] = 2 } } end,
    },
    multiblock = { info = function() return structure end, list = function() return { { x = 1, y = 2, z = 3 } } end },
    players = { list = function() return { { id = 7, x = -1.5, y = 2, z = 3.5, frame = 0 } } end, message = function() end },
    world = { has_tag = function(id, tag) return tag == "#base:logs" and id:match("_log$") ~= nil end, get_block = function(p, y, z) if type(p) == "number" then p = { x = p, y = y, z = z } end return blocks[p.x .. "," .. p.y .. "," .. p.z] or (p.x == 1 and p.y == 2 and p.z == 3 and CTRL) or "base:air" end },
    areas = { can = function() return { allowed = true } end },
    inventory = { count = function(p, id) return id == "base:iron_ore" and 5 or 0 end,
                  give = function(p, id, n) given[id] = (given[id] or 0) + n end },
    items = { drop = function() end },
    build = { preview = function(p, id, cells) previews[#previews + 1] = { player = p, id = id, cells = cells } end,
              clear_preview = function(p, id) cleared[#cleared + 1] = id end,
              place = function(cells, o) placed[#placed + 1] = { cells = cells, from = o.from }; return { placed = 0, missing = { [BRICKS] = #cells } } end },
    ui = { open = function(p, w, def) opened[#opened + 1] = { player = p, window = w, def = def } end,
           close = function(p, w) closed[#closed + 1] = w end },
}
local modules = {}
function require(name)
    if modules[name] == nil then modules[name] = assert(loadfile(SRC .. "/" .. name .. ".lua"))() or true end
    return modules[name]
end
local function fire(name, e) for _, fn in ipairs(handlers[name] or {}) do fn(e) end end
local function find(widgets, pred) for _, w in ipairs(widgets) do if pred(w) then return w end end end
local function last() return opened[#opened].def.widgets end

local smelter = require("smelter")
local window = require("smelter_window")
local build = require("smelter_build")
local tank = require("tank")

-- recipes: raw 2 -> 3, ingot 1 -> 1, only inputs (the tank is the output)
check(#tnx.recipes == 9, "ni oppskrifter uten Ores (malm og barre for jern, kobber, gull, pluss barrene til bronse, messing og stål), fikk " .. #tnx.recipes)
for _, r in ipairs(tnx.recipes) do check(r.outputs == nil, r.id .. " har bare inputs") end
check(smelter.melts["nordic_smithing:smelt_iron"].units == 3 and smelter.melts["nordic_smithing:smelt_ingot_iron"].units == 1, "malm gir 3, barre 1")
check(tnx.machine_def.drives[1].kind == "fuel" and tnx.machine_def.groups["nordic_smithing:fuel"] == 16, "brenseldrift og brenselgruppe")
check(tnx.machine_def.buffers["#nordic_smithing:ingots"] == nil, "ingen utgangsbuffer for barrer")

-- speed from volume
check(smelter.speed_for(1) == 1 and smelter.speed_for(27) == 3 and math.abs(smelter.speed_for(14) - 2) < 1e-9, "fart 1..3 etter volum")
check(smelter.speed_for(100) == 3 and smelter.speed_for(nil) == 1, "fart holdes innenfor 1..3")

-- the first tick sizes the smelters already in the world
fire("tick", { dt = 0.1 })
check(configured[1] and math.abs(configured[1].speed - smelter.speed_for(8)) < 1e-9, "første tikk setter farten på smelteverk som finnes")
check(configured[2] and configured[2].enabled == true, "tom tank: maskinen går")

-- the tank fills from machine_done and stops the machine when it has no room for one more melt
check(smelter.capacity(1, 2, 3) == 128, "8 celler inni gir 128 i tanken")
fire("machine_done", { machine = "nordic_smithing:smelter", recipe = "nordic_smithing:smelt_iron", count = 2, x = 1, y = 2, z = 3 })
check(tank.get(1, 2, 3).iron == 6, "to smeltinger av malm gir 6")
fire("machine_done", { machine = "nordic_smithing:smelter", recipe = "nordic_smithing:smelt_ingot_copper", x = 1, y = 2, z = 3 })
check(tank.get(1, 2, 3).copper == 1, "en barre gir 1")
check(data.tanks["1,2,3"].iron == 6, "tanken lagres i verdensdata")
tank.add(1, 2, 3, "iron", 120)
fire("machine_done", { machine = "nordic_smithing:smelter", recipe = "nordic_smithing:smelt_ingot_iron", x = 1, y = 2, z = 3 })
check(configured[#configured].enabled == false and smelter.tank_full(1, 2, 3), "full tank stopper maskinen")

-- the window: built, state, tank drawing, one input slot, one fuel slot, what the player carries
fire("block_used", { player = 7, block = CTRL, x = 1, y = 2, z = 3, frame = 0, item = "" })
check(#opened == 1, "høyreklikk åpner vinduet")
local w = last()
check(find(w, function(x) return x.id == "structure" end) == nil, "et ferdig smelteverk har ingen byggehjelp")
check(#previews == 0, "et ferdig smelteverk viser ingen byggetegning")
check(find(w, function(x) return x.text == "nordic_smithing.smelter.state.tank_full" end), "tilstanden sier at tanken er full")
local input = find(w, function(x) return x.id == "input" end)
local fuel = find(w, function(x) return x.id == "fuel" end)
check(input and input.size == 1 and input.machine.buffers[1] == "#nordic_smithing:smeltable", "én inngangsplass bundet til merkelappen")
check(fuel and fuel.size == 1 and #fuel.machine.buffers == 2, "én brenselplass bundet til maskinens brenselbuffere (kull og stokk)")
check(find(w, function(x) return x.id == "output" end) == nil, "ingen utgangsplasser")
local bag = find(w, function(x) return x.id == "bag" end)
check(bag and bag.inventory == "all" and bag.size == nil and bag.accepts == nil, "hele hotbaren og sekken vises (inventory = \"all\")")
local canvas = find(w, function(x) return x.type == "canvas" end)
check(canvas and canvas.press, "tanken er en tegning som kan klikkes")
local layer = canvas and find(canvas.shapes, function(sh) return sh.id == "m_iron" end)
check(layer and layer.tip == "nordic_smithing.smelter.tip_iron" and layer.tip_args.units and layer.tip_args.percent, "hover over jernlaget viser hva og hvor mye (API 1.164)")
check(canvas and canvas.shapes[1].tip == "nordic_smithing.smelter.tip_room" and canvas.shapes[1].tip_args.free ~= nil, "hover over tom del av tanken viser ledig plass")
check(layer ~= nil, "jern er et lag i tanken")

-- casting: clicking the tank does nothing (0.8.2); everything with the button; the machine starts again
fire("ui_action", { player = 7, window = "nordic_smithing_smelter", button = "tank", shape = "m_iron" })
check(given["base:iron_ingot"] == nil and tank.get(1, 2, 3).iron == 127, "klikk på tanken støper ingenting")
check(configured[#configured].enabled == false, "fortsatt ikke plass til en smelting (3)")
-- 0.9.0: a click on a layer picks what the faucet pours; steel is mixed from 4 iron and 1 coal
fire("ui_action", { player = 7, window = "nordic_smithing_smelter", button = "tank", shape = "m_copper" })
check(tank.preferred(1, 2, 3) == "copper" and given["base:copper_ingot"] == nil and tank.get(1, 2, 3).copper == 1, "klikk på et lag velger metallet kranen heller (støper ingenting)")
check(require("casting").pick(tank.get(1, 2, 3), "copper") == "copper" and require("casting").pick(tank.get(1, 2, 3), "tin") == "iron", "valgt metall brukes når tanken har det, ellers mest av")
tnx.machines.extract = function(x, y, z, id, n) machine.buffers[id].amount = machine.buffers[id].amount - n; return n end
local smelter = require("smelter")
check(smelter.mix(1, 2, 3) == 0 and tank.get(1, 2, 3).steel == nil, "uten koks blir jern ikke til stål")
machine.buffers["nordic_smithing:coke"] = { amount = 1, capacity = 16, group = "#nordic_smithing:smeltable" }
tank.add(1, 2, 3, "copper", 2)
tank.add(1, 2, 3, "tin", 1)
check(smelter.mix(1, 2, 3) == 2 and tank.get(1, 2, 3).bronze == 4 and tank.get(1, 2, 3).copper == nil, "3 kobber + 1 tinn blandes til 4 bronse av seg selv")
check(tank.get(1, 2, 3).steel == 4 and tank.get(1, 2, 3).iron == 123 and machine.buffers["nordic_smithing:coke"].amount == 0, "med koks i inngangen: 4 jern + 1 koks gir 4 stål")
tank.clear(1, 2, 3) -- the window has no «cast all» any more: metal leaves through the faucet
fire("tick", { dt = 0.6 })

-- nothing changed: no redraw; a change redraws
local n = #opened
fire("tick", { dt = 0.6 })
check(#opened == n, "uendret vindu tegnes ikke på nytt")
machine.state, machine.reason = "working", "running"
fire("tick", { dt = 0.6 })
check(#opened == n + 1 and find(last(), function(x) return x.text == "nordic_smithing.smelter.state.working" end), "endret tilstand tegnes på nytt")

-- reason keys
check(window.reason_key({ manual = "off" }, 1, 2, 3) == "manual_off", "håndbryter av")
check(window.reason_key({ formed = false }, 1, 2, 3) == "unformed", "ikke bygget")
check(window.reason_key({ formed = true, state = "unpowered", reason = "no_fuel" }, 1, 2, 3) == "no_fuel", "uten brensel")


-- the box, as ghost cells: the player stands west of the controller, so the box goes east
local cells = build.cells({ x = 1, y = 2, z = 3 }, 1, 1, 0)
check(#cells == 16, "1x1x1 uten tak: 26 celler i skallet, minus taket (9) og kontrollen = 16, fikk " .. #cells)
local lo, hi = build.inside({ x = 1, y = 2, z = 3 }, 3, 1, 0)
check(lo.x == 2 and hi.x == 4 and lo.z == 2 and hi.z == 4 and lo.y == 2 and hi.y == 4, "3x3x3 ligger bak kontrollen, midt på")
check(#build.cells({ x = 1, y = 2, z = 3 }, 3, 1, 0) == 72, "3x3x3 uten tak: 125 - 27 inni - taket (25) - kontrollen = 72 murstein")
local dx, dz = build.direction({ x = 1, y = 2, z = 3 }, -1.5, 3.5)
check(dx == 1 and dz == 0, "spilleren vest for kontrollen: boksen går østover")
dx, dz = build.direction({ x = 1, y = 2, z = 3 }, 1.5, 9)
check(dx == 0 and dz == -1, "spilleren sør: boksen går nordover")

-- not built: a cross at the top; a click on it shows the build help and the smallest box
structure.formed = false
machine.formed = false
fire("ui_closed", { player = 7, window = "nordic_smithing_smelter" })
fire("block_used", { player = 7, block = CTRL, x = 1, y = 2, z = 3, frame = 0, item = "" })
w = last()
check(w[1].id == "structure" and #previews == 0, "ikke ferdig bygget: krysset står øverst, uten byggetegning")
fire("ui_action", { player = 7, window = "nordic_smithing_smelter", button = "structure" })
w = last()
check(#previews == 1 and #previews[1].cells == 16, "et klikk på krysset viser byggetegningen for 1x1x1")
local missing = find(w, function(x) return x.text == "nordic_smithing.smelter.ghost_missing" end)
check(missing and missing.args.missing == 16 and missing.args.n == 1, "vinduet sier hvor mange murstein som mangler")
blocks["2,1,3"] = BRICKS
fire("ui_action", { player = 7, window = "nordic_smithing_smelter", button = "show_3" })
check(#previews == 2 and #previews[2].cells == #build.cells({ x = 1, y = 2, z = 3 }, 3, 1, 0) - 1, "knappen 3x3x3 viser den store boksen, uten murstein som allerede står")
missing = find(last(), function(x) return x.text == "nordic_smithing.smelter.ghost_missing" end)
check(missing.args.n == 3, "teksten følger størrelsen")
fire("ui_action", { player = 7, window = "nordic_smithing_smelter", button = "build" })
check(#placed == 1 and placed[1].from == "player:7" and #placed[1].cells == #previews[2].cells, "bygg-knappen bygger boksen fra sekken")
fire("ui_action", { player = 7, window = "nordic_smithing_smelter", button = "hide" })
check(cleared[#cleared] == "smelter" and build.current(7, { x = 1, y = 2, z = 3 }) == nil, "skjul fjerner tegningen")
fire("ui_action", { player = 7, window = "nordic_smithing_smelter", button = "show_2" })
structure.formed, machine.formed = true, true
fire("multiblock_formed", { multiblock = "nordic_smithing:smelter", x = 1, y = 2, z = 3 })
check(build.current(7, { x = 1, y = 2, z = 3 }) == nil and find(last(), function(x) return x.id == "structure" end) == nil, "ferdig bygget: tegningen og byggehjelpen forsvinner")

-- breaking it gives the buffers and the tank (as ingots) to the player
tank.add(1, 2, 3, "gold", 4)
given = {}
fire("before_machine_remove", { machine = "nordic_smithing:smelter", x = 1, y = 2, z = 3, player = 7 })
check(given["base:iron_ore"] == 4 and given["base:coal"] == 2 and given["base:gold_ingot"] == 4 and next(tank.get(1, 2, 3)) == nil, "innholdet og tanken gis til spilleren")

-- a ghost whose controller is gone disappears (broken without the event too)
structure.formed, machine.formed = false, false
fire("ui_action", { player = 7, window = "nordic_smithing_smelter", button = "show_1" })
check(build.current(7, { x = 1, y = 2, z = 3 }) ~= nil, "tegningen vises igjen")
local real_get = tnx.world.get_block
tnx.world.get_block = function() return "base:air" end
fire("tick", { dt = 0.6 })
check(build.current(7, { x = 1, y = 2, z = 3 }) == nil and cleared[#cleared] == "smelter", "kontrollen er borte: tegningen forsvinner")
tnx.world.get_block = real_get
fire("ui_action", { player = 7, window = "nordic_smithing_smelter", button = "show_1" })
fire("before_machine_remove", { machine = "nordic_smithing:smelter", x = 1, y = 2, z = 3, player = 7 })
check(build.current(7, { x = 1, y = 2, z = 3 }) == nil, "kontrollen brytes: tegningen forsvinner med en gang")

structure.formed, machine.formed = true, true

-- 0.7.0: the hatches and the liquid fuel (API 1.167)
local messages, inserted, emptied = {}, {}, {}
tnx.players.message = function(p, key) messages[#messages + 1] = key end
tnx.fluids = { get = function(id)
    if id == "tnx:lava" then return { id = id, color = "#ff6a1a", properties = {} } end
    if id == "mymod:petrol" then return { id = id, color = "#202020", properties = { fuel = 120 } } end
    return { id = id, properties = {} }
end }
local buckets = { ["base:bucket_lava"] = "tnx:lava", ["base:bucket_water"] = "tnx:water", ["base:bucket_mymod_petrol"] = "mymod:petrol" }
tnx.items.fluid = function(item) return buckets[item] and { fluid = buckets[item], amount = 1, leftover = "base:bucket" } or nil end
tnx.inventory.empty_held = function(p, f) emptied[#emptied + 1] = f; return { fluid = f, amount = 1 } end
tnx.inventory.held = function() return { item = "base:coal", count = 3 } end
tnx.inventory.take = function() end
-- the liquid fuel tank is a machine buffer group: lava and petrol share 16 m3
machine.buffers["tnx:lava"] = { amount = 0, capacity = 16, group = "#tnx:fuel" }
machine.buffers["mymod:petrol"] = { amount = 0, capacity = 16, group = "#tnx:fuel" }
local function fuel_total() return machine.buffers["tnx:lava"].amount + machine.buffers["mymod:petrol"].amount end
tnx.machines.insert = function(x, y, z, id, n)
    if id == "base:stone" then error("no buffer") end
    local b = machine.buffers[id]
    if b and b.group == "#tnx:fuel" then
        local did = math.max(0, math.min(n, 16 - fuel_total()))
        b.amount = b.amount + did
        return did
    end
    inserted[#inserted + 1] = { id = id, n = n }
    if id == "nordic_smithing:liquid_fuel" then machine.buffers[id] = machine.buffers[id] or { amount = 0, capacity = 16, group = "nordic_smithing:fuel" }; machine.buffers[id].amount = machine.buffers[id].amount + n end
    return n
end
tnx.machines.extract = function(x, y, z, id, n)
    local b = machine.buffers[id]
    local took = math.min(n, b and b.amount or 0)
    if b then b.amount = b.amount - took end
    return took
end
machine.groups = { ["nordic_smithing:fuel"] = { amount = 2, capacity = 16 } }
structure.hatches = { { x = 5, y = 2, z = 3, block = "nordic_smithing:item_hatch" }, { x = 6, y = 2, z = 3, block = "nordic_smithing:fuel_hatch" },
                      { x = 7, y = 2, z = 3, block = "nordic_smithing:liquid_fuel_hatch" } }
local hatches = require("hatches")
local liquid = require("liquid")
check(hatches.controller(7, 2, 3) and hatches.controller(7, 2, 3).x == 1 and hatches.controller(9, 9, 9) == nil, "luka finner kontrolleren sin")
check(tnx.machine_def.buffers["nordic_smithing:liquid_fuel"].port == "none", "den skjulte brenselbufferen er intern")
check(tnx.machine_def.buffers["#tnx:fuel"].port == "in" and tnx.machine_def.buffers["#tnx:fuel"].capacity == 2, "tanken for flytende brensel er en #tnx:fuel-buffer")
check(tnx.machine_def.drives[1].fuel["nordic_smithing:liquid_fuel"] == 10, "flytende brensel brenner 10 sekunder per enhet")
fire("block_used", { player = 7, block = "nordic_smithing:fuel_hatch", x = 6, y = 2, z = 3, frame = 0, item = "base:coal" })
check(inserted[1] and inserted[1].id == "base:coal" and inserted[1].n == 3, "kull i hånda går inn gjennom brenselluka")
fire("block_used", { player = 7, block = "nordic_smithing:item_hatch", x = 5, y = 2, z = 3, frame = 0, item = "base:coal" })
check(inserted[2] and inserted[2].id == "base:coal", "varelukka tar det buffrene tar")
tnx.inventory.held = function() return { item = "base:stone", count = 2 } end
fire("block_used", { player = 7, block = "nordic_smithing:item_hatch", x = 5, y = 2, z = 3, frame = 0, item = "base:stone" })
check(messages[#messages] == "nordic_smithing.smelter.hatch_not_smeltable", "stein nektes (feil fra maskinen blir en melding)")
fire("block_used", { player = 7, block = "nordic_smithing:fuel_hatch", x = 6, y = 2, z = 3, frame = 0, item = "base:stone" })
check(messages[#messages] == "nordic_smithing.smelter.hatch_not_fuel", "fuel hatch: stein er ikke brensel")
fire("block_used", { player = 7, block = "nordic_smithing:liquid_fuel_hatch", x = 7, y = 2, z = 3, frame = 0, item = "base:bucket_water" })
check(messages[#messages] == "nordic_smithing.smelter.hatch_not_fuel_fluid" and #emptied == 0, "vannbøtte nektes")
fire("block_used", { player = 7, block = "nordic_smithing:liquid_fuel_hatch", x = 7, y = 2, z = 3, frame = 0, item = "base:coal" })
check(messages[#messages] == "nordic_smithing.smelter.hatch_need_bucket", "uten bøtte")
fire("block_used", { player = 7, block = "nordic_smithing:liquid_fuel_hatch", x = 7, y = 2, z = 3, frame = 0, item = "base:bucket_lava" })
check(#emptied == 1 and machine.buffers["tnx:lava"].amount == 1, "lavabøtta helles i brenseltanken (maskinbufferen)")
fire("block_used", { player = 7, block = "nordic_smithing:liquid_fuel_hatch", x = 7, y = 2, z = 3, frame = 0, item = "base:bucket_mymod_petrol" })
check(machine.buffers["mymod:petrol"].amount == 1, "en annen addons væske med properties.fuel godtas")
check(liquid.capacity(8) == 16 and liquid.burn("tnx:lava") == 60 and liquid.burn("mymod:petrol") == 120 and liquid.burn("tnx:water") == nil, "kapasitet og brenntid")
machine.buffers["tnx:lava"].amount = 15
fire("block_used", { player = 7, block = "nordic_smithing:liquid_fuel_hatch", x = 7, y = 2, z = 3, frame = 0, item = "base:bucket_lava" })
check(messages[#messages] == "nordic_smithing.smelter.hatch_fuel_tank_full" and #emptied == 2, "full brenseltank tar ikke imot mer, og bøtta beholdes")
-- the tank feeds the hidden buffer: 4 units at once (it keeps at most 4); petrol (120 s/m3) first, sorted on id
inserted = {}
fire("tick", { dt = 1.1 })
check(inserted[1] and inserted[1].id == "nordic_smithing:liquid_fuel" and inserted[1].n == 4, "tanken mater den skjulte bufferen med fire enheter")
check(math.abs(machine.buffers["mymod:petrol"].amount - (1 - 4 * 10 / 120)) < 1e-6 and machine.buffers["tnx:lava"].amount == 15, "væsken går ut av tanken i takt med enhetene")
-- the window draws the tank as layers with hover text
fire("ui_closed", { player = 7, window = "nordic_smithing_smelter" })
tnx.players.list = function() return { { id = 7, x = -1.5, y = 2, z = 3.5, frame = 0 } } end
fire("block_used", { player = 7, block = CTRL, x = 1, y = 2, z = 3, frame = 0, item = "" })
local fcanvas = find(last(), function(x) return x.type == "canvas" end)
local lava = find(fcanvas.shapes, function(sh) return sh.id == "f_tnx_lava" end)
check(lava and lava.tip == "nordic_smithing.smelter.tip_fuel" and lava.tip_args.capacity == 16 and lava.fill == "#ff6a1a", "brenseltanken har et lag for lava med tooltip")
local bad_ids = 0
for _, sh in ipairs(fcanvas.shapes) do if sh.id and not sh.id:match("^[a-z0-9_]+$") or (sh.id and #sh.id > 32) then bad_ids = bad_ids + 1 end end
check(bad_ids == 0, "alle form-id-er er gyldige (a-z, 0-9, _, høyst 32), også med lava i tanken (bug 343)")
check(find(fcanvas.shapes, function(sh) return sh.tip == "nordic_smithing.smelter.tip_fuel_room" and sh.tip_args.free ~= nil end), "hover på tom del viser ledig plass")
-- breaking it: the liquid fuel in the drained buffers comes back as filled buckets (the stub has no items.filled: nothing given)
tnx.machines.drain = function() return { items = { ["tnx:lava"] = 13, ["nordic_smithing:liquid_fuel"] = 2, ["base:coal"] = 1 } } end
given = {}
fire("before_machine_remove", { machine = "nordic_smithing:smelter", x = 1, y = 2, z = 3, player = 7 })
check(given["tnx:lava"] == nil and given["nordic_smithing:liquid_fuel"] == nil and given["base:coal"] == 1, "væske og den skjulte gjenstanden gis aldri som gjenstander")

-- walking away closes it
tnx.players.list = function() return { { id = 7, x = 40, y = 2, z = 3, frame = 0 } } end
fire("tick", { dt = 0.6 })
check(#closed >= 1, "vinduet lukkes når spilleren går")


-- 0.8.2: in creative nothing is used up (bucket and stacks stay in the hand)
tnx.rules = { get = function(name) return name == "mode" and "creative" or nil end }
local took = 0
tnx.inventory.take = function() took = took + 1 end
tnx.inventory.held = function() return { item = "base:coal", count = 3 } end
local before = #emptied
machine.buffers["tnx:lava"].amount = 0
fire("block_used", { player = 7, block = "nordic_smithing:liquid_fuel_hatch", x = 7, y = 2, z = 3, frame = 0, item = "base:bucket_lava" })
check(#emptied == before and machine.buffers["tnx:lava"].amount == 1, "kreativ: lavabøtta beholdes, tanken fylles")
fire("block_used", { player = 7, block = "nordic_smithing:fuel_hatch", x = 6, y = 2, z = 3, frame = 0, item = "base:coal" })
check(took == 0, "kreativ: kull og malm brukes ikke opp i luka")
tnx.rules = { get = function() return "survival" end }
fire("block_used", { player = 7, block = "nordic_smithing:fuel_hatch", x = 6, y = 2, z = 3, frame = 0, item = "base:coal" })
check(took == 1, "survival: stabelen tas fra hånda")

-- 0.11.0: one bucket of molten metal is 9 ingots, both ways
local casting = require("casting")
tank.clear(1, 2, 3)
buckets["base:bucket_metal_iron"] = "metal:iron"
tnx.items.filled = function(item, fluid) return item == "base:bucket" and "base:bucket_" .. fluid:gsub(":", "_") or nil end
fire("block_used", { player = 7, block = "nordic_smithing:item_hatch", x = 5, y = 2, z = 3, frame = 0, item = "base:bucket_metal_iron" })
check(tank.get(1, 2, 3).iron == 9, "en bøtte jern gir 9 barrer i tanken")
local filled
tnx.inventory.fill_held = function(p, f, available) if available < 1 then return 0 end filled = f; return 1 end
casting.source = function() return { x = 1, y = 2, z = 3 } end
check(casting.fill(7, 0, 0, 0) == "filled" and filled == "metal:iron" and tank.total(1, 2, 3) == 0, "en tom bøtte tar 9 barrer ut")
tank.add(1, 2, 3, "iron", 8)
check(casting.fill(7, 0, 0, 0) == "bucket_low" and tank.total(1, 2, 3) == 8, "8 barrer fyller ikke en bøtte")

-- the repair bench gives a quarter of the life back for one ingot of the tool's metal
local said
tnx.players.message = function(p, k) said = k end
tnx.play_sound = function() end
local held, ingots, setdata, taken = { item = "nordic_smithing:steel_axe", count = 1, data = { wear = 300, handle = "x" } }, 0, nil, 0
tnx.inventory.list = function() return { selected = 1 } end
tnx.inventory.get = function(p, slot) return slot == 1 and held or nil end
tnx.inventory.count = function(p, id) return id == "nordic_smithing:steel_ingot" and ingots or 0 end
tnx.inventory.take = function() taken = taken + 1 end
tnx.inventory.set_slot_data = function(p, slot, d) setdata = d end
require("repair_bench")
local function repair() fire("block_used", { player = 7, block = "nordic_smithing:repair_bench", item = held.item, x = 0, y = 0, z = 0, frame = 0 }) return said end
check(repair() == "nordic_smithing.repair.no_material" and setdata == nil, "uten barre repareres ingenting")
ingots = 2
check(repair() == "nordic_smithing.repair.repaired" and taken == 1 and setdata.wear == 175 and setdata.handle == "x", "en barre gir en fjerdedel av levetiden tilbake og beholder resten av dataene")
held.data = { wear = 0 }
check(repair() == "nordic_smithing.repair.fine", "et uslitt verktøy repareres ikke")
held = { item = "nordic_smithing:steel_chestplate", count = 1, data = { wear = 200 } }
check(repair() == "nordic_smithing.repair.repaired" and setdata.wear == 75, "rustning repareres som verktøy")
held = { item = "base:stone", count = 1 }
check(repair() == "nordic_smithing.repair.unsupported", "andre ting repareres ikke")

print(fails == 0 and "test_window: alt ok" or ("test_window: " .. fails .. " feil"))
if fails > 0 then error("test_window feilet") end
