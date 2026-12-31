-- The window of the reactor control: size and build plan until it stands, then measurements, rods, scram and relief valve.
local rules = require("rules")
local reactor = require("reactor")
local P, L, WINDOW = "nordic_nuclear:", "nordic_nuclear.reactor.", "reactor"
local SIZE = { { "x", 3, 7, 5 }, { "y", 2, 6, 3 }, { "z", 3, 7, 5 } }
local FRESH, SPENT, WATER = P .. "fuel_rod", P .. "spent_fuel_rod", "tnx:water"
local sessions = {}

local function may_use(player, pos)
  for _, p in ipairs(tnx.players.list()) do
    if p.id == player and not p.dead and (p.frame or 0) == 0 then
      local x, y, z = p.x - pos.x - .5, p.y - pos.y - .5, p.z - pos.z - .5
      return x * x + y * y + z * z <= 64 and tnx.areas.can("player:" .. player, "use", pos).allowed, x, z
    end
  end
  return false
end

-- The inside lies on the other side of the control from the player.
local function side_for(x, z)
  if math.abs(z) >= math.abs(x) then return z >= 0 and "north" or "south" end
  return x < 0 and "east" or "west"
end

-- A core that works in every size: each fuel column touches graphite, water, a rod and another fuel column.
local CORE = { [0] = "control_rod", "fuel_column", "graphite_moderator", "water_channel", "fuel_column" }

local function plan_for(s)
  local pos = s.pos
  local plan = tnx.multiblock.plan(reactor.CONTROL, pos, { size = { x = s.size.x, y = s.size.y, z = s.size.z }, side = s.side })
  local a, b = plan.min, plan.max
  local along = (s.side == "north" or s.side == "south") and { 1, 0 } or { 0, 1 }
  local wanted = {}
  local function put(x, y, z, block) wanted[rules.key(x, y, z)] = P .. block end
  local function beside(n, y, block) put(pos.x + along[1] * n, y, pos.z + along[2] * n, block) end
  beside(-1, pos.y, "fuel_port")
  beside(1, pos.y, "water_port")
  beside(1, pos.y + 1, "scram_button")
  beside(-1, pos.y + 1, "gauge")
  beside(0, pos.y + 1, "reactor_glass")
  local cx, cz, top = (a.x + b.x) // 2, (a.z + b.z) // 2, b.y + 1
  -- a gas pipe carries 1 MW, so a big core gets more steam ports; every other cell, so the pipes stay apart
  local core_heat = s.size.x * s.size.y * s.size.z * .4 * 60e3  -- of the ready-made core: two fifths fuel of 60 kW each
  local roof = {}
  for x = a.x, b.x do
    for z = a.z, b.z do
      if (x - cx + z - cz) % 2 == 0 then roof[#roof + 1] = { x = x, z = z, d = (x - cx) ^ 2 + (z - cz) ^ 2 } end
    end
  end
  table.sort(roof, function(p, q) return p.d < q.d or (p.d == q.d and (p.x < q.x or (p.x == q.x and p.z < q.z))) end)
  for i = 1, math.min(#roof, math.ceil(core_heat / 1e6)) do put(roof[i].x, top, roof[i].z, "steam_port") end
  put(cx + 1, top, cz, "relief_valve")
  -- pumps in the two walls beside the control, enough for the ready-made core
  local need = math.ceil((core_heat - rules.cooling({ contact = 1e6 }, 0)) / 1e6)
  local n = 0
  for depth = 0, 6 do
    for _, edge in ipairs({ 1, 2 }) do
      local x = along[1] == 1 and (edge == 1 and a.x - 1 or b.x + 1) or a.x + depth
      local z = along[1] == 1 and a.z + depth or (edge == 1 and a.z - 1 or b.z + 1)
      if n < need and x <= b.x + 1 and z <= b.z + 1 and depth < (along[1] == 1 and s.size.z or s.size.x) then
        put(x, a.y, z, "coolant_pump")
        n = n + 1
      end
    end
  end
  for _, c in ipairs(plan.cells) do
    local id = wanted[rules.key(c.x, c.y, c.z)]
    if id and c.state == "missing" then c.block = id end
  end
  if s.core then
    for x = a.x, b.x do
      for y = a.y, b.y do
        for z = a.z, b.z do
          if tnx.world.get_block(x, y, z) == "base:air" then
            plan.cells[#plan.cells + 1] = { x = x, y = y, z = z, block = P .. CORE[(x - a.x + 2 * (z - a.z)) % 5], state = "missing" }
            plan.missing = plan.missing + 1
          end
        end
      end
    end
  end
  return plan
end

local function build(player, cells)
  if tnx.rules.get("mode") ~= "creative" then
    -- 256 is the most one call sets; press again for the rest of a big one
    return tnx.build.place(cells, { from = "player:" .. player, max = 256 }).done
  end
  local done = true
  for _, c in ipairs(cells) do
    if c.state == "missing" and tnx.areas.can("player:" .. player, "build", c).allowed then tnx.world.set_block({ x = c.x, y = c.y, z = c.z }, c.block)
    elseif c.state ~= "ok" then done = false end
  end
  return done
end

local BAD, GOOD = "#ec957d", "#8fc27a"
local function label(name, args, color) return { type = "label", text = L .. name, args = args, color = color } end
local function button(id, inline, close) return { type = "button", id = id, text = L .. id, inline = inline, close = close } end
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
    label("steam", { n = ("%.1f"):format(steam), max = ("%.0f"):format(r.steam_room) }, steam > r.steam_room * .95 and BAD or nil),
    label("fuel", { n = math.floor(fresh), max = layout.fuel, spent = math.floor(spent) }) }
  if s.heat > 1000 then w[#w + 1] = label("burn", { hours = ("%.1f"):format((rules.ROD_HEAT - s.burned) / s.heat / 3600) }) end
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
  for _, port in ipairs({ "steam_port", "water_port", "fuel_port", "relief_valve" }) do
    if #r.by[P .. port] == 0 then w[#w + 1] = label("no_" .. port, nil, BAD) end
  end
  if #r.by[P .. "scram_button"] == 0 then w[#w + 1] = label("no_scram") end
  return w
end

local function show(player, s)
  local r = reactor.at(s.pos)
  local widgets
  if r and r.formed then
    s.live, widgets = true, status(r)
  else
    s.live, widgets = false, { label("unformed") }
    for _, a in ipairs(SIZE) do
      widgets[#widgets + 1] = { type = "slider", id = a[1], text = L .. "size_" .. a[1], min = a[2], max = a[3], step = 1, value = s.size[a[1]] }
    end
    widgets[#widgets + 1] = { type = "toggle", id = "core", text = L .. "core", value = s.core }
    widgets[#widgets + 1] = button("show", false, true)
    widgets[#widgets + 1] = button("build", true, true)
  end
  tnx.ui.open(player, WINDOW, { title = "block.nordic_nuclear.reactor_control", width = 460, widgets = widgets })
  sessions[player] = s
end

function reactor.refresh_windows()
  for player, s in pairs(sessions) do
    if s.live then
      if tnx.world.get_block(s.pos) == reactor.CONTROL and may_use(player, s.pos) then show(player, s)
      else
        sessions[player] = nil
        tnx.ui.close(player, WINDOW)
      end
    end
  end
end

local function take(player, r, item)
  local n = tnx.machines.extract(r.pos, item, math.floor(select(item == SPENT and 4 or 3, reactor.amounts(r))))
  if n >= 1 then tnx.inventory.give(player, item, math.floor(n)) end
end

tnx.on("ui_action", function(e)
  local s = e.window == WINDOW and sessions[e.player]
  if not s then return end
  if e.closed then sessions[e.player] = nil end
  if tnx.world.get_block(s.pos) ~= reactor.CONTROL or not may_use(e.player, s.pos) then return end
  local v, r = e.values or {}, reactor.at(s.pos)
  if not (r and r.formed) then
    for _, a in ipairs(SIZE) do
      local n = tonumber(v[a[1]])
      if n then s.size[a[1]] = math.max(a[2], math.min(a[3], math.floor(n))) end
    end
    if v.core ~= nil then s.core = v.core == true end
    if e.button ~= "show" and e.button ~= "build" then return end
    local plan = plan_for(s)
    if e.button == "build" and build(e.player, plan.cells) then return tnx.build.clear_preview(e.player, WINDOW) end
    if e.button == "build" then plan = plan_for(s) end
    tnx.build.preview(e.player, WINDOW, plan.cells, { seconds = 90 })
    return tnx.players.message(e.player, L .. "plan", { missing = plan.missing, wrong = plan.wrong })
  end
  if e.button == "set" then reactor.change(s.pos, { rods = math.max(0, math.min(100, math.floor(tonumber(v.rods) or 100))) })
  elseif e.button == "scram" then reactor.scram(r)
  elseif e.button == "reset" then reactor.change(s.pos, { scram = false, rods = 100 })  -- the rods stay down until somebody lifts them
  elseif e.button == "vent_open" or e.button == "vent_close" then reactor.change(s.pos, { vent = e.button == "vent_open" })
  elseif e.button == "take_spent" then take(e.player, r, SPENT)
  elseif e.button == "take_fresh" then take(e.player, r, FRESH) end
  if not e.closed then show(e.player, s) end
end)
tnx.on("ui_closed", function(e) if e.window == WINDOW then sessions[e.player] = nil end end)
tnx.on("player_left", function(e) sessions[e.id] = nil end)

-- Rods and water by hand in the ports, and the scram button in the wall.
local function fill_by_hand(e, r)
  local held = tnx.inventory.held(e.player)
  local item = held and held.item or ""
  local function say(text) tnx.players.message(e.player, L .. text) end
  if e.block == P .. "fuel_port" then
    if item ~= FRESH then return say("need_fuel") end
    local put = math.floor(tnx.machines.insert(r.pos, FRESH, held.count))
    if put < 1 then return say("full") end
    return tnx.inventory.take(e.player, FRESH, put)
  end
  local fluid = item ~= "" and tnx.items.fluid(item)
  if not fluid or fluid.fluid ~= WATER then return say("need_water") end
  if r.water_room - reactor.amounts(r) < fluid.amount then return say("full") end
  local got = tnx.inventory.empty_held(e.player, WATER)
  if got then tnx.machines.insert(r.pos, WATER, got.amount) end
end

tnx.on("block_used", function(e)
  if (e.frame or 0) ~= 0 then return end
  local pos = { x = e.x, y = e.y, z = e.z }
  if e.block == reactor.CONTROL then
    local ok, x, z = may_use(e.player, pos)
    if ok then show(e.player, { pos = pos, side = side_for(x, z), size = { x = 5, y = 3, z = 5 }, core = true }) end
  elseif e.block == P .. "fuel_port" or e.block == P .. "water_port" or e.block == P .. "scram_button" then
    if not may_use(e.player, pos) then return end
    local r = reactor.containing(pos)
    if not (r and r.formed) then return tnx.players.message(e.player, L .. "not_built") end
    if e.block == P .. "scram_button" then reactor.scram(r, e.player) else fill_by_hand(e, r) end
  end
end)
