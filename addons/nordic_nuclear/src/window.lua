-- The window of the two reactors: measurements, rods, scram and relief valve. Size and build plan are in builder.lua.
local rules = require("rules")
local reactor = require("reactor")
local builder = require("builder")
local generator = require("steam_generator")
local may_use = require("slots").may_use
local P, L = "nordic_nuclear:", "nordic_nuclear.reactor."
local SPENT, WATER = P .. "spent_fuel_rod", "tnx:water"
local label, button, BAD, GOOD = builder.label, builder.button, builder.BAD, builder.GOOD

-- A core that works in every size: each fuel column touches a rod, another fuel column, and graphite and water or water twice.
local CORE = { [0] = "control_rod", "fuel_column", "graphite_moderator", "water_channel", "fuel_column" }

local function dress(light_water)
  return function(put, beside, s, plan)
    local a, b, along = plan.min, plan.max, s.along
    beside(-1, 0, P .. "fuel_port")
    beside(1, 0, P .. "water_port")
    beside(1, 1, P .. "scram_button")
    beside(-1, 1, P .. "gauge")
    beside(0, 1, P .. "reactor_glass")
    local cx, cz, top = (a.x + b.x) // 2, (a.z + b.z) // 2, b.y + 1
    local core_heat = s.size.x * s.size.y * s.size.z * .4 * (light_water and 110e3 or 60e3)  -- of the ready-made core: two fifths are fuel
    if light_water then
      put(cx - 1, top, cz - 1, P .. "hot_port")  -- corner to corner, so the pipes do not touch
      put(cx + 1, top, cz + 1, P .. "return_port")
    else  -- a gas pipe carries 1 MW, so a big core gets more steam ports
      local roof = builder.roof(plan)
      for i = 1, math.min(#roof, math.ceil(core_heat / 1e6)) do put(roof[i].x, top, roof[i].z, P .. "steam_port") end
    end
    put(cx + 1, top, cz, P .. "relief_valve")
    -- pumps in the two walls beside the control, enough for the ready-made core
    local need = math.ceil((core_heat - rules.cooling({ contact = 1e6 }, 0)) / 1e6)
    local n = 0
    for depth = 0, 6 do
      for _, edge in ipairs({ 1, 2 }) do
        local x = along[1] == 1 and (edge == 1 and a.x - 1 or b.x + 1) or a.x + depth
        local z = along[1] == 1 and a.z + depth or (edge == 1 and a.z - 1 or b.z + 1)
        if n < need and x <= b.x + 1 and z <= b.z + 1 and depth < (along[1] == 1 and s.size.z or s.size.x) then
          put(x, a.y, z, P .. "coolant_pump")
          n = n + 1
        end
      end
    end
  end
end

local function kw(watts) return ("%.0f"):format(watts / 1000) end

local function status(r)
  local s = reactor.state(r.pos)
  local water, steam, fresh, spent = reactor.amounts(r)
  local t, layout = s.temperature, r.layout
  local state = t >= 900 and "danger" or t >= rules.GLOW and "hot" or s.position < 99 and fresh >= 1 and "running" or t > 60 and "stopped" or "cold"
  local w = { label("state." .. state, nil, t >= rules.GLOW and BAD or GOOD),
    label("temperature", { t = ("%.0f"):format(t) }, t >= rules.RED and BAD or nil),
    label("power", { kw = kw(s.heat), max = kw(layout.heat[math.min(layout.fuel, math.floor(fresh))]) }),
    label("cooling", { kw = kw(r.cooled or 0), pumps = ("%.0f"):format(r.pumps or 0), all = #r.by[P .. "coolant_pump"] }),
    label("water", { n = ("%.1f"):format(water), max = ("%.0f"):format(r.water_room) }, water < 1 and BAD or nil),
    label(r.type.light_water and "hot" or "steam", { n = ("%.1f"):format(steam), max = ("%.0f"):format(r.steam_room) }, steam > r.steam_room * .95 and BAD or nil),
    label("fuel", { n = math.floor(fresh), max = layout.fuel, spent = math.floor(spent) }) }
  if s.heat > 1000 then w[#w + 1] = label("burn", { hours = ("%.1f"):format((r.type.rod_heat - s.burned) / s.heat / 3600) }) end
  w[#w + 1] = label("position", { n = ("%.0f"):format(s.position) })
  if s.scram then
    w[#w + 1] = label("scrammed", nil, BAD)
    w[#w + 1] = button("reset")
  else
    w[#w + 1] = { type = "slider", id = "rods", text = L .. "rods", min = 0, max = 100, step = 1, value = s.rods }
    w[#w + 1] = button("set")
    w[#w + 1] = button("scram", true)
  end
  if #r.by[P .. "relief_valve"] > 0 then w[#w + 1] = button(s.vent and "vent_close" or "vent_open", true) end
  if r.venting then w[#w + 1] = label("vented") end
  if spent >= 1 then w[#w + 1] = button("take_spent") end
  if fresh >= 1 and s.position > 99 then w[#w + 1] = button("take_fresh", spent >= 1) end
  if layout.fuel == 0 then w[#w + 1] = label("no_core", nil, BAD)
  elseif layout.held < 1 then w[#w + 1] = label("few_rods", { percent = ("%.0f"):format(layout.held * 100) }, BAD) end
  for _, port in ipairs(r.type.ports) do
    if #r.by[port] == 0 then w[#w + 1] = label("no_" .. port:sub(#P + 1), nil, BAD) end
  end
  if #r.by[P .. "relief_valve"] == 0 then w[#w + 1] = label("no_relief_valve", nil, BAD) end
  if #r.by[P .. "scram_button"] == 0 then w[#w + 1] = label("no_scram") end
  return w
end

local function take(player, r, item)
  local n = tnx.machines.extract(r.pos, item, math.floor(select(item == SPENT and 4 or 3, reactor.amounts(r))))
  if n >= 1 then tnx.inventory.give(player, item, math.floor(n)) end
end

local function action(player, pos, pressed, v)
  local r = reactor.at(pos)
  if pressed == "set" then reactor.change(pos, { rods = math.max(0, math.min(100, math.floor(tonumber(v.rods) or 100))) })
  elseif pressed == "scram" then reactor.scram(r)
  elseif pressed == "reset" then reactor.change(pos, { scram = false, rods = 100 })  -- the rods stay down until somebody lifts them
  elseif pressed == "vent_open" or pressed == "vent_close" then reactor.change(pos, { vent = pressed == "vent_open" })
  elseif pressed == "take_spent" then take(player, r, SPENT)
  elseif pressed == "take_fresh" then take(player, r, r.type.fresh) end
end

for control, t in pairs(reactor.TYPES) do
  builder.add(control, { size = { { "x", 3, 7, 5 }, { "y", 2, 6, 3 }, { "z", 3, 7, 5 } }, dress = dress(t.light_water), action = action,
    inside = function(x, _, z, min)
      local block = CORE[(x - min.x + 2 * (z - min.z)) % 5]
      return P .. (t.light_water and block == "graphite_moderator" and "water_channel" or block)
    end,
    status = function(pos)
      local r = reactor.at(pos)
      return r and r.formed and status(r) or nil
    end })
end

-- Rods and water by hand in the ports, and the scram button in the wall.
local function fill_by_hand(e, r)
  local held = tnx.inventory.held(e.player)
  local item = held and held.item or ""
  local function say(text) tnx.players.message(e.player, L .. text) end
  if e.block == P .. "fuel_port" then
    if item ~= r.type.fresh then return say(r.type.light_water and "need_enriched" or "need_fuel") end
    local put = math.floor(tnx.machines.insert(r.pos, r.type.fresh, held.count))
    if put < 1 then return say("full") end
    return tnx.inventory.take(e.player, r.type.fresh, put)
  end
  local fluid = item ~= "" and tnx.items.fluid(item)
  if not fluid or fluid.fluid ~= WATER then return say("need_water") end
  if r.water_room - reactor.amounts(r) < fluid.amount then return say("full") end
  local got = tnx.inventory.empty_held(e.player, WATER)
  if got then tnx.machines.insert(r.pos, WATER, got.amount) end
end

tnx.on("block_used", function(e)
  if (e.frame or 0) ~= 0 or (e.block ~= P .. "fuel_port" and e.block ~= P .. "water_port" and e.block ~= P .. "scram_button") then return end
  local pos = { x = e.x, y = e.y, z = e.z }
  if not may_use(e.player, pos) then return end
  local r = reactor.containing(pos)
  if r and r.formed then
    if e.block == P .. "scram_button" then return reactor.scram(r, e.player) end
    return fill_by_hand(e, r)
  end
  local held = e.block == P .. "water_port" and tnx.inventory.held(e.player)
  local fluid = held and tnx.items.fluid(held.item)
  local said = generator.fill(e.player, pos, fluid and fluid.fluid == WATER and fluid.amount)
  if said ~= "done" then tnx.players.message(e.player, L .. (said or "not_built")) end
end)
