-- Vinduene til PLS-en: editoren på CPU-en (FBD eller Lua, med alt som finnes på bussen), navnet på en I/O-port, I/O-modul eller
-- skjerm, og kanalen til en bussradio.
-- FBD-skjemaet gjøres om til Lua når det lastes ned (fbd_compile.lua), så det som kjører, er alltid Lua.
local U = require("util")
local fbd = require("fbd_compile")
local fbd_kinds = require("fbd_kinds")
local M = U.M
local T = "mod.nordic_circuits.plc."
local CPU = M .. "plc_cpu"
local RADIO = M .. "bus_radio"
local NAMED = { [M .. "io_port"] = true, [M .. "io_module"] = true, [M .. "screen"] = true, [RADIO] = true }
local REACH2 = 64
local MAX_CODE = 16000
-- spiller -> { x, y, z, block, window, tab, code, diagram, shown (skjemaet vinduet ble åpnet med), message, args, bad, snippets }
local sessions = {}

local function draft_key(s) return "draft:" .. s.x .. "," .. s.y .. "," .. s.z end
local function fbd_key(s) return "fbd:" .. s.x .. "," .. s.y .. "," .. s.z end
local function is_fbd(code) return code ~= nil and code:sub(1, #fbd.MARK) == fbd.MARK end

local function can_use(player, s, right)
  if U.split(U.block(s.x, s.y, s.z)) ~= s.block then return false end
  for _, p in ipairs(tnx.players.list()) do
    if p.id == player and (p.frame or 0) == 0 then
      local dx, dy, dz = p.x - s.x - 0.5, p.y - s.y - 0.5, p.z - s.z - 0.5
      return dx * dx + dy * dy + dz * dz <= REACH2 and tnx.areas.can("player:" .. player, right, { x = s.x, y = s.y, z = s.z }).allowed
    end
  end
  return false
end

-- En verdi som kort tekst: tabeller (innhold, signaler) som «navn 3, navn 4», uten det som er 0.
local function show(v)
  if type(v) == "number" then return (string.format("%.2f", v):gsub("%.?0+$", "")) end
  if type(v) ~= "table" then return v == nil and "-" or tostring(v) end
  local parts = {}
  for k, x in U.sorted(v) do
    local text = show(x)
    if text ~= "0" and text ~= "-" then parts[#parts + 1] = tostring(k):gsub("^.*:", "") .. " " .. (type(x) == "table" and "(" .. text .. ")" or text) end
  end
  return #parts == 0 and "-" or table.concat(parts, ", ")
end

local function cut(s, n) return #s <= n and s or s:sub(1, utf8.offset(s, 0, n) - 1) .. "…" end

-- Radene med enheter og funksjoner. `snippets` er det et klikk legger nederst i programmet.
local function device_rows(s)
  local rows, snippets = {}, {}
  for _, d in ipairs(tnx.bus.devices(s.x, s.y, s.z) or {}) do
    if #rows >= 199 then break end
    local target = d.target and "block." .. U.split(d.target.block):gsub(":", ".")
    rows[#rows + 1] = { id = "d" .. #rows, text = d.name ~= "" and d.name or T .. "no_name", item = d.target and U.split(d.target.block) or nil,
      note = d.duplicate and T .. "duplicate" or target or T .. "nothing", enabled = false, color = "#ffd27f" }
    if d.name ~= "" and not d.duplicate then
      local values = tnx.io.read(d.target and d.target.x or d.x, d.target and d.target.y or d.y, d.target and d.target.z or d.z) or {}
      for _, f in ipairs(d.functions) do
        if #rows >= 199 then break end
        local id = "f" .. #rows
        rows[#rows + 1] = { id = id, text = T .. (f.write and "fn_write" or "fn_read"),
          args = { name = d.name .. "." .. f.name, value = cut(show(values[f.name]), 80), unit = f.unit and f.unit ~= "1" and f.unit or "" },
          note = f.text ~= "" and f.text or T .. "fn." .. f.name }
        snippets[id] = f.write and "out.io." .. d.name .. "." .. f.name .. " = " or "local " .. f.name .. " = inp.io." .. d.name .. "." .. f.name
      end
    end
  end
  return rows, snippets
end

local function program_state(s)
  local st = tnx.plc.status(s.x, s.y, s.z)
  return st, st and st.state or "empty"
end

local function lua_page(s, w, st, state)
  local rows, snippets = device_rows(s)
  s.snippets = snippets
  local lines = {}
  for _, l in ipairs(st and st.io_errors or {}) do lines[#lines + 1] = "! " .. cut(l, 90) end
  local log = st and st.log or {}
  for i = math.max(1, #log - 1), #log do lines[#lines + 1] = "> " .. cut(log[i], 90) end
  w[#w + 1] = { type = "text", id = "code", lines = 14, mono = true, max_length = MAX_CODE, value = s.code, placeholder = T .. "placeholder" }
  w[#w + 1] = { type = "list", id = "io", rows = rows, height = 360, search = true, placeholder = T .. "search", press = true, inline = true }
  w[#w + 1] = { type = "label", id = "message", text = s.message or (state == "error" and "{error}" or T .. "help"),
    args = s.message and s.args or { error = cut(st and st.error or "", 180) }, size = 14, color = (s.bad or not s.message and state == "error") and "#ff7a6a" or "#aab4c0" }
  w[#w + 1] = { type = "label", id = "log", text = "{log}", args = { log = cut(table.concat(lines, "\n", 1, math.min(3, #lines)), 190) }, size = 14 }
end

local function cpu_window(s)
  local st, state = program_state(s)
  local running = state == "running" or state == "unpowered"
  local w = {
    { type = "tabs", id = "tab", tabs = { { id = "fbd", text = T .. "tab_fbd" }, { id = "lua", text = T .. "tab_lua" } }, value = s.tab, notify = true },
    { type = "label", id = "state", text = T .. "state." .. state, size = 18,
      color = state == "running" and "#7fe07f" or state == "error" and "#ff7a6a" or "#e8d060" },
  }
  if s.tab == "lua" then
    lua_page(s, w, st, state)
  else
    w[#w + 1] = { type = "nodes", id = "diagram", height = 400, notify = true, types = fbd_kinds.TYPES,
      kinds = fbd_kinds.kinds(tnx.bus.devices(s.x, s.y, s.z)), value = s.shown }
    w[#w + 1] = { type = "label", id = "message", text = s.message or T .. "help_fbd", args = s.args, size = 14, color = s.bad and "#ff7a6a" or "#aab4c0" }
  end
  w[#w + 1] = { type = "button", id = "download", text = T .. "download" }
  w[#w + 1] = { type = "button", id = "run", text = T .. (running and "stop" or "start"), enabled = st ~= nil, inline = true }
  w[#w + 1] = { type = "button", id = "close", text = T .. "close", close = true, inline = true }
  return { title = "block.nordic_circuits.plc_cpu", width = s.tab == "lua" and 1200 or 1400, widgets = w }
end

-- Verdiene på ledningene og feilene på blokkene, uten å bygge vinduet på nytt.
local function show_live(player, s)
  if not s.compiled or s.compiled.from ~= s.diagram then
    local source, errors, lines = fbd.compile(s.diagram)
    s.compiled = { from = s.diagram, source = source, errors = errors, lines = lines }
  end
  local source, lines, errors = s.compiled.source, s.compiled.lines, {}
  for node, text in pairs(s.compiled.errors) do errors[node] = text end
  local st, values = tnx.plc.status(s.x, s.y, s.z), nil
  if st and tnx.plc.program(s.x, s.y, s.z) == source then
    values = st.state == "running" and st.out and st.out.v or nil
    local node = st.state == "error" and fbd.find_error(lines, st.error)
    if node then errors[node] = cut(st.error, 180) end
  end
  if s.fault then errors[s.fault.node] = errors[s.fault.node] or s.fault.text end
  tnx.ui.live(player, s.window, "diagram", { values = values or {}, errors = errors })
end

local function name_window(s)
  local radio = s.block == RADIO
  local w = {
    { type = "text", id = "name", text = T .. (radio and "channel" or "name"), max_length = 32, value = s.code },
    { type = "label", id = "message", text = s.message or T .. (radio and "channel_help" or "name_help"), size = 14, color = s.bad and "#ff7a6a" or "#aab4c0" },
  }
  if radio then
    w[#w + 1] = { type = "label", id = "heard", text = T .. "heard", args = { n = (tnx.wireless.info(s.x, s.y, s.z) or {}).heard or 0 } }
  end
  for _, d in ipairs(tnx.bus.devices(s.x, s.y, s.z) or {}) do
    if d.x == s.x and d.y == s.y and d.z == s.z then
      local names = {}
      for _, f in ipairs(d.functions) do names[#names + 1] = f.name end
      if d.target then w[#w + 1] = { type = "item", id = "target", item = U.split(d.target.block) } end
      w[#w + 1] = { type = "label", id = "functions", text = d.target and "{list}" or T .. "nothing", args = { list = cut(table.concat(names, ", "), 180) } }
      if d.duplicate then w[#w + 1] = { type = "label", id = "duplicate", text = T .. "duplicate", color = "#ff7a6a" } end
    end
  end
  w[#w + 1] = { type = "button", id = "save", text = T .. "save" }
  w[#w + 1] = { type = "button", id = "close", text = T .. "close", close = true, inline = true }
  return { title = "block." .. s.block:gsub(":", "."), width = 420, widgets = w }
end

local function render(player)
  local s = sessions[player]
  if not s then return end
  if not can_use(player, s, "use") then
    sessions[player] = nil
    tnx.ui.close(player, s.window)
    return
  end
  tnx.ui.open(player, s.window, s.block == CPU and cpu_window(s) or name_window(s)) -- likt innhold sendes ikke på nytt av motoren
  if s.tab == "fbd" then show_live(player, s) end
end

tnx.on("block_used", function(e)
  local base = U.split(e.block)
  if (base ~= CPU and not NAMED[base]) or (e.frame or 0) ~= 0 then return end
  local s = { x = e.x, y = e.y, z = e.z, block = base, window = base == CPU and "plc" or "plc_name" }
  if not can_use(e.player, s, "use") then return end
  if base == CPU then
    local program, draft = tnx.plc.program(s.x, s.y, s.z), tnx.data.get(draft_key(s))
    s.code = draft or program or ""
    s.diagram = tnx.data.get(fbd_key(s)) or { nodes = {}, wires = {} }
    s.shown = s.diagram
    s.tab = (draft or program and not is_fbd(program)) and "lua" or "fbd"
  elseif base == RADIO then
    s.code = (tnx.wireless.info(s.x, s.y, s.z) or {}).channel or ""
  else
    s.code = (tnx.components.get_block(s.x, s.y, s.z, "tnx:bus_node") or {}).name or ""
  end
  sessions[e.player] = s
  render(e.player)
end)

-- Tekst som ikke er lagt i CPU-en (en feil i den, eller vinduet ble lukket), ligger som kladd til den er det.
local function keep_draft(s, code)
  if code == (tnx.plc.program(s.x, s.y, s.z) or "") then tnx.data.remove(draft_key(s)) else tnx.data.set(draft_key(s), code) end
end

local function download_fbd(s)
  local source, errors, lines = fbd.compile(s.diagram)
  s.args, s.bad = nil, true
  if #s.diagram.nodes == 0 then s.message = T .. "fbd_empty" return end
  if next(errors) then s.message = T .. "fbd_errors" return end
  local r = tnx.plc.set_program(s.x, s.y, s.z, source)
  if r.ok then
    s.message, s.bad, s.code = T .. "downloaded", false, source
    tnx.data.remove(draft_key(s))
    return
  end
  local node = fbd.find_error(lines, r.error)
  if node then s.fault = { node = node, text = cut(r.error, 180) } end
  s.message, s.args = node and T .. "fbd_errors" or "{error}", { error = cut(r.error or "", 180) }
end

local function cpu_action(s, e)
  local code = e.values.code or s.code
  s.code, s.message, s.args, s.bad, s.fault = code, nil, nil, nil, nil
  if e.button == "download" and s.tab == "fbd" then
    s.diagram = e.values.diagram or s.diagram
    download_fbd(s)
  elseif e.button == "download" then
    local r = tnx.plc.set_program(s.x, s.y, s.z, code)
    s.message, s.args, s.bad = r.ok and T .. "downloaded" or "{error}", { error = cut(r.error or "", 180) }, not r.ok
    keep_draft(s, code)
  elseif e.button == "run" then
    local st = tnx.plc.status(s.x, s.y, s.z)
    if st then tnx.plc[(st.state == "running" or st.state == "unpowered") and "stop" or "start"](s.x, s.y, s.z) end
  elseif e.button == "io" and s.snippets[e.row] then
    code = code .. ((code == "" or code:sub(-1) == "\n") and "" or "\n") .. s.snippets[e.row]
    if #code <= MAX_CODE then s.code = code end
  end
end

local function name_action(s, e)
  if e.button ~= "save" then return end
  local name = e.values.name or ""
  if s.block == RADIO then
    s.code, s.bad = name, not name:match("^[a-z0-9_:%-]+$")
    s.message = T .. (s.bad and "channel_bad" or "channel_saved")
    if not s.bad then tnx.wireless.set_channel(s.x, s.y, s.z, name) end
    return
  end
  s.code, s.bad = name, not (name == "" or name:match("^[%a_][%w_]*$"))
  s.message = T .. (s.bad and "name_bad" or "name_saved")
  if not s.bad then tnx.bus.set_name(s.x, s.y, s.z, name) end
end

tnx.on("ui_action", function(e)
  local s = sessions[e.player]
  if not s or e.window ~= s.window then return end
  if can_use(e.player, s, "build") then
    (s.block == CPU and cpu_action or name_action)(s, e)
  else
    s.message, s.bad = T .. "protected", true
  end
  if e.closed then
    if s.block == CPU and not s.bad then keep_draft(s, s.code) end
    sessions[e.player] = nil
  else
    render(e.player)
  end
end)

tnx.on("ui_changed", function(e)
  local s = sessions[e.player]
  if not s or e.window ~= s.window or s.block ~= CPU then return end
  if e.field == "tab" then
    if e.values.code then s.code = e.values.code end
    s.tab, s.shown, s.message, s.args, s.bad = e.value, s.diagram, nil, nil, nil
    render(e.player)
  elseif e.field == "diagram" and can_use(e.player, s, "build") then
    s.diagram, s.fault = e.value, nil
    if not tnx.data.set(fbd_key(s), s.diagram).ok then -- 256 KiB per addon i verdenen
      s.message, s.args, s.bad = T .. "fbd_full", nil, true
      render(e.player)
    else
      show_live(e.player, s)
    end
  end
end)

tnx.on("ui_closed", function(e)
  local s = sessions[e.player]
  if not s or e.window ~= s.window then return end
  sessions[e.player] = nil
  if s.block == CPU and can_use(e.player, s, "build") then keep_draft(s, e.values and e.values.code or s.code) end
end)

local elapsed, live = 0, 0
tnx.on("tick", function(e)
  elapsed, live = elapsed + e.dt, live + e.dt
  if elapsed >= 1 then
    elapsed, live = 0, 0
    for player in pairs(sessions) do render(player) end
  elseif live >= 0.25 then
    live = 0
    for player, s in pairs(sessions) do if s.tab == "fbd" then show_live(player, s) end end
  end
end)

tnx.on("block_changed", function(e)
  if U.split(e.old or "") == CPU and U.split(e.new or "") ~= CPU then
    tnx.data.remove(draft_key(e))
    tnx.data.remove(fbd_key(e))
  end
end, { blocks = { "nordic_circuits:*" } })
tnx.on("player_left", function(e) sessions[e.id] = nil end)
tnx.on("world_stopping", function() sessions = {} end)
