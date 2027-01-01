-- Hjelperen til machines_spill_test.gd: bygger hver maskin med en signalluke i veggen (eller inntil) og prøver luka. Skriver «  ok» og «  FEIL» i loggen.
local HATCH = "nordic_circuits:signal_hatch"
local Y = 8
local FRAME = { x = 1, y = 2, z = 1 }
-- id, kontroller (når den heter noe annet), størrelse inni for en boks, `beside`: ingen vegg, luka står foran kontrolleren
local LIST = {
  { "nordic_ores:crusher", "nordic_ores:crusher_controller" }, { "nordic_ores:washer", "nordic_ores:washer_controller" },
  { "nordic_ores:drill_1", "nordic_ores:drill_controller_1" }, { "nordic_ores:drill_3", "nordic_ores:drill_controller_3" },
  { "nordic_ores:arc_furnace", "nordic_ores:arc_controller" },
  { "nordic_oil:chemical_plant", "nordic_oil:chemical_controller" }, { "nordic_oil:refinery", "nordic_oil:refinery_controller" },
  { "nordic_oil:pumpjack", "nordic_oil:pumpjack_controller" }, { "nordic_oil:rig_large", "nordic_oil:rig_large_controller" },
  { "nordic_oil:diesel_engine", "nordic_oil:diesel_engine_controller" }, { "nordic_oil:petrol_engine", "nordic_oil:petrol_engine_controller", beside = true },
  { "nordic_power:boiler", size = FRAME }, { "nordic_power:steam_engine" }, { "nordic_power:steam_turbine" }, { "nordic_power:steam_turbine_huge" },
  { "nordic_power:water_intake" }, { "nordic_power:water_turbine" }, { "nordic_power:generator_1000" }, { "nordic_power:generator_22000" },
  { "nordic_power:generator_132000" }, { "nordic_power:motor_1000" }, { "nordic_power:motor_22000" }, { "nordic_power:gearbox" },
  { "nordic_power:battery_bank", beside = true }, { "nordic_power:transformer_1_22" }, { "nordic_power:transformer_22_132" }, { "nordic_power:transformer_1_22_station_cabinet" },
  { "nordic_power:windmill", "nordic_power:windmill_base" }, { "nordic_power:wind_turbine" }, { "nordic_power:water_wheel_large", "nordic_power:water_wheel_hub", beside = true, high = 3 },
  { "nordic_nuclear:steam_generator", size = FRAME }, { "nordic_logistics:big_tank", "nordic_logistics:tank_controller", size = { x = 2, y = 2, z = 2 } },
  { "nordic_logistics:big_storage", "nordic_logistics:storage_controller", size = { x = 2, y = 2, z = 2 } }, { "nordic_rails:feeder_cabinet" },
}
-- Motor -> generator -> forbruker, for å se at luka virkelig tar maskinen ut av nettet.
tnx.register_block({ id = "machines_probe:load", color = "#ff00ff" })
tnx.register_grid_node({ block = "machines_probe:load", resource = "tnx:power", role = "consumer", rate = 5000 })
tnx.register_block({ id = "machines_probe:mill", color = "#ff00ff" })
tnx.register_grid_node({ block = "machines_probe:mill", resource = "tnx:shaft", role = "consumer", torque = 200 })

local at = {} -- maskinnavn -> { x, y, z, hatch }
local function check(what, ok, more) tnx.log("info", (ok and "  ok   " or "  FEIL ") .. what .. (ok and "" or ": " .. tostring(more))) end
local function place(p, id) return tnx.world.set_block({ x = p.x, y = p.y, z = p.z }, id) end

local function build(m, c, orientation)
  local id, controller = m[1], m[2] or m[1]
  place(c, controller)
  local plan = tnx.multiblock.plan(id, c.x, c.y, c.z, m.size and { size = m.size, side = "north" } or { orientation = orientation or 0 })
  if not plan then return check(id .. " har en plan", false, "ingen") end
  local best, near
  for _, cell in ipairs(plan.cells) do
    if not cell.controller and cell.block and not (cell.optional and cell.state == "ok") then place(cell, cell.block) end
    for _, b in ipairs(cell.blocks or {}) do
      -- helst i forsiden, nær kontrolleren
      local d = math.abs(cell.x - c.x) + math.abs(cell.y - c.y) + math.abs(cell.z - c.z) * 10
      if b == HATCH and not cell.controller and (not near or d < near) then best, near = cell, d end
    end
  end
  if m.beside then best = { x = c.x, y = c.y, z = c.z + 1 } end
  if not best then return check(id .. " tar en luke i veggen", false, "ingen celle") end
  place(best, HATCH)
  at[id] = { x = c.x, y = c.y, z = c.z, hatch = { x = best.x, y = best.y, z = best.z }, name = id }
  return at[id]
end

local function program(h, source)
  local r = tnx.plc.set_program(h.x, h.y, h.z, source)
  if not r.ok then check("programmet", false, r.error) end
end
local function target(h) return ((tnx.bus.devices(h.x, h.y, h.z) or {})[1] or {}) end
local function port(h) return target(h).name or "machine" end
local function read(m, f) return tnx.io.read(m.x, m.y, m.z, f) end
local function run(m, on) program(m.hatch, ("out.io[%q].run = %s"):format(port(m.hatch), tostring(on))) end

local steps = {}
function steps.build(from, to)
  for i = from, math.min(to, #LIST) do
    local c = { x = ((i - 1) % 7 - 3) * 14, y = Y + (LIST[i].high or 1), z = -12 - (i - 1) // 7 * 14 }
    build(LIST[i], c)
  end
end
function steps.look()
  for _, m in ipairs(LIST) do
    local a = at[m[1]]
    if a then
      local info = tnx.multiblock.info(a.x, a.y, a.z)
      check(m[1] .. " står ferdig med luka", info and info.formed, tnx.world.get_block(a.hatch))
      local d, names = target(a.hatch), {}
      for _, f in ipairs(d.functions or {}) do names[#names + 1] = f.name .. (f.write and "*" or "") end
      check(m[1] .. " luka ser maskinen", d.target and d.target.x == a.x and d.target.y == a.y and d.target.z == a.z, d.target and d.target.block)
      tnx.log("info", "  kan  " .. m[1] .. ": " .. table.concat(names, " "))
      a.can_run = false
      for _, n in ipairs(names) do a.can_run = a.can_run or n == "run*" end
      if a.can_run then run(a, false) end
    end
  end
end
function steps.held()
  for id, a in pairs(at) do
    if a.can_run then check(id .. " er stoppet av luka", read(a, "run") == false, read(a, "state")) end
  end
  for _, id in ipairs({ "nordic_power:windmill", "nordic_power:wind_turbine" }) do
    check(id .. " står stille", read(at[id], "state") ~= "cw" and read(at[id], "state") ~= "idle" and read(at[id], "flow") == 0, read(at[id], "state"))
  end
  for _, a in pairs(at) do if a.can_run then program(a.hatch, "") end end
end
function steps.free()
  for id, a in pairs(at) do if a.can_run then check(id .. " er fri igjen", read(a, "run") == true, read(a, "reason")) end end
end
function steps.chain()
  local y, z = Y + 1, 10
  at.engine = build({ "nordic_oil:petrol_engine", "nordic_oil:petrol_engine_controller", beside = true }, { x = -5, y = y, z = z })
  -- akselen ut av motoren (x - 4) står mot akselinntaket til generatoren (S), ett skritt inn og ett til venstre for styringen
  at.generator = build({ "nordic_power:generator_1000" }, { x = -2, y = y, z = z + 1 })
  place({ x = 0, y = y, z = z }, "machines_probe:load")
end
function steps.fuel() tnx.machines.insert(-5, Y + 1, 10, "nordic_oil:petrol", 4) end
local function shows(what, engine, power, rpm)
  local g, e = at.generator, at.engine
  local got = ("motor %s W %s o/min, generator %s W %s V %s o/min"):format(read(e, "power"), read(e, "rpm"), read(g, "power"), read(g, "voltage"), read(g, "rpm"))
  check(what, (read(g, "power") > 4000) == power and (read(e, "power") > 4000) == engine and (read(e, "rpm") == 600) == rpm, got)
  tnx.log("info", "  kan  " .. what .. ": " .. got)
end
function steps.running() shows("motoren driver generatoren", true, true, true) run(at.generator, false) end
function steps.generator_off() shows("generatoren er koblet ut, motoren går", false, false, true) program(at.generator.hatch, "") end
function steps.both() shows("begge går igjen", true, true, true) run(at.engine, false) end
function steps.engine_off() shows("motoren er stoppet", false, false, false) program(at.engine.hatch, "") end
function steps.again() shows("motoren går igjen", true, true, true) end

-- Et basseng med ekte vann 12 blokker over vannturbinen, og rør rett ned.
function steps.hydro()
  local x, z = 30, 20
  at.turbine = build({ "nordic_power:water_turbine" }, { x = x, y = Y + 1, z = z })
  place({ x = x + 3, y = Y + 1, z = z - 1 }, "machines_probe:mill")
  local top, back = Y + 14, z - 4
  for y = Y + 1, top - 2 do place({ x = x, y = y, z = back }, "nordic_power:penstock") end
  for dx = -4, 4 do for dy = -3, 0 do for dz = -10, -1 do
    local shell = dy == -3 or math.abs(dx) == 4 or dz == -10 or dz == -1
    place({ x = x + dx, y = top + dy, z = back + dz }, shell and "base:stone" or "base:air")
  end end end
  at.intake = build({ "nordic_power:water_intake" }, { x = x, y = top, z = back })
  for dx = -3, 3 do for dy = -2, 0 do for dz = -9, -2 do place({ x = x + dx, y = top + dy, z = back + dz }, "base:water") end end end
end
local function turns(what, on)
  local t, i = at.turbine, at.intake
  local got = ("inntak %s m3/s, turbin %s m3/s %s W %s o/min"):format(read(i, "water"), read(t, "water"), read(t, "power"), read(t, "rpm"))
  check(what, (read(t, "power") > 10000) == on and (read(t, "rpm") == 600) == on, got)
  tnx.log("info", "  kan  " .. what .. ": " .. got)
end
function steps.water_on() turns("vannturbinen går på ekte vann", true) run(at.intake, false) end
function steps.gate_shut() turns("stengt vanninntak stopper turbinen", false) program(at.intake.hatch, "") end
function steps.gate_open() turns("åpnet inntak: turbinen går igjen", true) run(at.turbine, false) end
function steps.turbine_held() turns("luka på turbinen stopper den", false) program(at.turbine.hatch, "") end
function steps.turbine_free() turns("sluppet: turbinen går igjen", true) end

tnx.on("command", function(e)
  if e.name ~= "probe" then return end
  steps[e.args[1]](tonumber(e.args[2]), tonumber(e.args[3]))
  tnx.log("info", "  ferdig " .. e.args[1] .. " " .. (e.args[2] or ""))
end)
