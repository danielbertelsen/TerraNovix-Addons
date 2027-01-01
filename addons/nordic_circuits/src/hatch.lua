-- Styringsluker på maskiner og multiblokker. PLS-luka er I/O-porten (plc.lua). Signalluka kobler maskinen den står på til en buntkabel:
-- spilleren velger hva hver av de 16 fargene gjør. Den er en port med sitt eget program og er ikke på noen buss, så kjernen gjør alt som
-- skjer hvert steg. Merkelappen `tnx:control_hatch` lar andre addoner ta imot begge i veggene sine uten å kreve denne addonen.
local U = require("util")
local program = require("hatch_program")
local M = U.M
local T, P = "mod.nordic_circuits.hatch.", "mod.nordic_circuits.plc."
local HATCH = M .. "signal_hatch"
local WINDOW = "hatch"

tnx.register_block({ id = HATCH, category = M .. "plc", hardness = 1.5, sound = "metal", tool = "pickaxe", interact = "mod", textures = { all = HATCH } })
local channels, colors = {}, {}
for c in U.sorted(WIRE_COLORS) do channels[#channels + 1], colors[#colors + 1] = M .. c, c end -- wires.lua
tnx.register_signal_node({ block = HATCH, role = "io", bundle = channels })
tnx.register_plc({ block = HATCH, period = 0.2, steps = 20000, max_source = 16000 })
tnx.register_bus_node({ block = HATCH, role = "port", ports = {} })
tnx.add_to_tag("tnx:control_hatch", { M .. "io_port", HATCH })

local sessions = {} -- spiller -> { x, y, z, block, color, rows, found (rad-id -> funksjon), message, bad }

-- Det maskinen kan, som rader i lista: først det et signal kan styre, så det den melder fra om. Tabeller (fill, contents) gir en rad per ting.
local function machine_rows(s)
  local rows, found = {}, {}
  local d = (tnx.bus.devices(s.x, s.y, s.z) or {})[1]
  if not d or not d.target then return rows, found end
  local values = tnx.io.read(d.target.x, d.target.y, d.target.z) or {}
  local function add(dir, f, item, value)
    if #rows >= 199 then return end
    local id = dir .. "_" .. #rows
    rows[#rows + 1] = { id = id, text = P .. "fn_read", item = item ~= "" and item or nil, note = f.text ~= "" and f.text or P .. "fn." .. f.name,
      args = { name = f.name .. (item ~= "" and " " .. item:gsub("^.*:", "") or ""), value = U.cut(U.show(value), 60), unit = f.unit and f.unit ~= "1" and f.unit or "" } }
    found[id] = { dir = dir, fn = f.name, item = item, kind = item ~= "" and "number" or program.kind(f.type), min = f.min, max = f.name == "fill" and 1 or f.max }
  end
  for _, dir in ipairs({ "in", "out" }) do
    rows[#rows + 1] = { id = "head_" .. dir, text = T .. "head_" .. dir, enabled = false, color = "#ffd27f" }
    for _, f in ipairs(d.functions) do
      if f.type == "table" then
        for item, value in U.sorted(dir == "out" and (f.name == "fill" or f.name == "contents") and values[f.name] or {}) do add(dir, f, item, value) end
      elseif dir == "out" or f.write then add(dir, f, "", values[f.name]) end
    end
  end
  return rows, found, d.target.block
end

local function color_rows(s)
  local rows = {}
  for _, c in ipairs(colors) do
    local r = s.rows[c]
    local missing = r and not program.complete(r)
    rows[#rows + 1] = { id = c, item = M .. "insulated_" .. c, text = T .. (r and "row_" .. r.dir or "row_free"), color = missing and "#ff7a6a" or not r and "#8a939e" or nil,
      args = { color = "mod.nordic_circuits.fbd.color." .. c, fn = r and r.fn .. (r.item ~= "" and " " .. r.item:gsub("^.*:", "") or ""),
        how = r and T .. "how." .. r.how, value = r and program.uses_value(r) and (missing and "?" or r.value) or "" } }
  end
  return rows
end

local function render(player)
  local s = sessions[player]
  if not s then return end
  if not U.can_use(player, s, "use") then
    sessions[player] = nil
    return tnx.ui.close(player, WINDOW)
  end
  s.rows = program.read(tnx.plc.program(s.x, s.y, s.z)) -- en annen spiller kan ha endret den
  local rows, found, target = machine_rows(s)
  s.found = found
  local r = s.rows[s.color]
  local w = {
    { type = "label", id = "machine", text = target and "block." .. U.split(target):gsub(":", ".") or P .. "nothing", size = 18, color = target and "#7fe07f" or "#ff7a6a" },
    { type = "list", id = "colors", rows = color_rows(s), height = 420, press = true, value = s.color },
    { type = "list", id = "functions", rows = rows, height = 420, search = true, placeholder = P .. "search", press = true, inline = true },
  }
  if r then -- egne id-er per farge, så feltene ikke tar med seg det som sto på den forrige
    local options = {}
    for _, h in ipairs(program.HOW[r.dir][r.kind]) do options[#options + 1] = { id = h, text = T .. "how." .. h } end
    w[#w + 1] = { type = "choice", id = "how_" .. s.color, text = "mod.nordic_circuits.fbd.color." .. s.color, options = options, value = r.how, notify = true }
    if program.uses_value(r) then
      w[#w + 1] = { type = "text", id = "value_" .. s.color, text = T .. "value", value = r.value, max_length = 64, inline = true }
      w[#w + 1] = { type = "button", id = "apply", text = P .. "save", inline = true }
    end
    w[#w + 1] = { type = "button", id = "clear", text = T .. "clear", inline = true }
  end
  local st = tnx.plc.status(s.x, s.y, s.z)
  local fault = st and st.error or st and target and st.io_errors and st.io_errors[1]
  w[#w + 1] = { type = "label", id = "message", text = s.message or fault and "{error}" or T .. (r and "help_" .. r.dir or "help"),
    args = { error = U.cut(fault or "", 180) }, size = 14, color = (s.bad or fault and not s.message) and "#ff7a6a" or "#aab4c0" }
  w[#w + 1] = { type = "button", id = "close", text = P .. "close", close = true }
  tnx.ui.open(player, WINDOW, { title = "block.nordic_circuits.signal_hatch", width = 1100, widgets = w })
end

-- Det som står i feltene til fargen som er valgt.
local function take_fields(s, values)
  local r = s.rows[s.color]
  if not r then return end
  local how, value = values["how_" .. s.color], values["value_" .. s.color]
  for _, h in ipairs(program.HOW[r.dir][r.kind]) do if h == how then r.how = h end end
  if type(value) == "string" then r.value = program.clean(value) end
end

local function save(s)
  local source = program.compile(s.rows)
  if source == (tnx.plc.program(s.x, s.y, s.z) or "") then return end
  local res = tnx.plc.set_program(s.x, s.y, s.z, source)
  if not res.ok then s.message, s.bad = U.cut(res.error or "", 180), true end
end

tnx.on("block_used", function(e)
  if e.block ~= HATCH or (e.frame or 0) ~= 0 then return end
  local s = { x = e.x, y = e.y, z = e.z, block = HATCH, color = colors[1] }
  if not U.can_use(e.player, s, "use") then return end
  sessions[e.player] = s
  s.rows = program.read(tnx.plc.program(s.x, s.y, s.z))
  render(e.player)
end)

local function change(e)
  local s = sessions[e.player]
  if not s or e.window ~= WINDOW then return end
  s.message, s.bad = nil, nil
  if U.can_use(e.player, s, "build") then
    s.rows = program.read(tnx.plc.program(s.x, s.y, s.z)) -- en annen spiller kan ha endret den
    take_fields(s, e.values or {})
    if e.button == "colors" and WIRE_COLORS[e.row] then s.color = e.row
    elseif e.button == "clear" then s.rows[s.color] = nil
    elseif e.button == "functions" and s.found[e.row] then
      local f, old = s.found[e.row], s.rows[s.color]
      local same = old and old.dir == f.dir and old.kind == f.kind
      s.rows[s.color] = { dir = f.dir, fn = f.fn, item = f.item, kind = f.kind, min = f.min, max = f.max,
        how = same and old.how or program.HOW[f.dir][f.kind][1], value = same and old.value or "" }
    end
    save(s)
  else
    s.message, s.bad = P .. "protected", true
  end
  if e.closed then sessions[e.player] = nil end
  for player, o in pairs(sessions) do -- alle som har denne luka åpen, ser endringen med en gang
    if o.x == s.x and o.y == s.y and o.z == s.z then render(player) end
  end
end
tnx.on("ui_action", change)
tnx.on("ui_changed", change)
tnx.on("ui_closed", function(e) if e.window == WINDOW then sessions[e.player] = nil end end)
tnx.on("player_left", function(e) sessions[e.id] = nil end)
tnx.on("world_stopping", function() sessions = {} end)

local elapsed = 0
tnx.on("tick", function(e) -- verdiene i lista
  elapsed = elapsed + e.dt
  if elapsed < 1 then return end
  elapsed = 0
  for player in pairs(sessions) do render(player) end
end)

-- Programmet kjenner maskinen som «machine». Luka er på ingen buss, så navnet er det samme på alle.
tnx.on("block_changed", function(e)
  if e.new == HATCH and (e.frame or 0) == 0 then tnx.bus.set_name(e.x, e.y, e.z, "machine") end
end, { blocks = { HATCH } })
