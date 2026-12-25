-- Vinduene til PLS-en: Lua-editoren på CPU-en med alt som finnes på bussen, og navnet på en I/O-port eller I/O-modul.
local U = require("util")
local M = U.M
local T = "mod.nordic_circuits.plc."
local CPU = M .. "plc_cpu"
local NAMED = { [M .. "io_port"] = true, [M .. "io_module"] = true }
local REACH2 = 64
local MAX_CODE = 16000
local sessions = {} -- spiller -> { x, y, z, block, window, code, message, args, rows }

local function draft_key(s) return "draft:" .. s.x .. "," .. s.y .. "," .. s.z end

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

local function cpu_window(s)
  local st = tnx.plc.status(s.x, s.y, s.z)
  local state = st and st.state or "empty"
  local rows, snippets = device_rows(s)
  s.snippets = snippets
  local lines = {}
  for _, l in ipairs(st and st.io_errors or {}) do lines[#lines + 1] = "! " .. cut(l, 90) end
  local log = st and st.log or {}
  for i = math.max(1, #log - 1), #log do lines[#lines + 1] = "> " .. cut(log[i], 90) end
  local running = state == "running" or state == "unpowered"
  local w = {
    { type = "label", id = "state", text = T .. "state." .. state, size = 18,
      color = state == "running" and "#7fe07f" or state == "error" and "#ff7a6a" or "#e8d060" },
    { type = "text", id = "code", lines = 14, mono = true, max_length = MAX_CODE, value = s.code, placeholder = T .. "placeholder" },
    { type = "list", id = "io", rows = rows, height = 360, search = true, placeholder = T .. "search", press = true, inline = true },
    { type = "label", id = "message", text = s.message or (state == "error" and "{error}" or T .. "help"),
      args = s.message and s.args or { error = cut(st and st.error or "", 180) }, size = 14, color = (s.bad or not s.message and state == "error") and "#ff7a6a" or "#aab4c0" },
    { type = "label", id = "log", text = "{log}", args = { log = cut(table.concat(lines, "\n", 1, math.min(3, #lines)), 190) }, size = 14 },
    { type = "button", id = "download", text = T .. "download" },
    { type = "button", id = "run", text = T .. (running and "stop" or "start"), enabled = st ~= nil, inline = true },
    { type = "button", id = "close", text = T .. "close", close = true, inline = true },
  }
  return { title = "block.nordic_circuits.plc_cpu", width = 1200, widgets = w }
end

local function name_window(s)
  local w = {
    { type = "text", id = "name", text = T .. "name", max_length = 32, value = s.code },
    { type = "label", id = "message", text = s.message or T .. "name_help", size = 14, color = s.bad and "#ff7a6a" or "#aab4c0" },
  }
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
end

tnx.on("block_used", function(e)
  local base = U.split(e.block)
  if (base ~= CPU and not NAMED[base]) or (e.frame or 0) ~= 0 then return end
  local s = { x = e.x, y = e.y, z = e.z, block = base, window = base == CPU and "plc" or "plc_name" }
  if not can_use(e.player, s, "use") then return end
  if base == CPU then
    s.code = tnx.data.get(draft_key(s)) or tnx.plc.program(s.x, s.y, s.z) or ""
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

local function cpu_action(s, e)
  local code = e.values.code or s.code
  s.code, s.message, s.bad = code, nil, nil
  if e.button == "download" then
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

tnx.on("ui_closed", function(e)
  local s = sessions[e.player]
  if not s or e.window ~= s.window then return end
  sessions[e.player] = nil
  if s.block == CPU and e.values and e.values.code and can_use(e.player, s, "build") then keep_draft(s, e.values.code) end
end)

local elapsed = 0
tnx.on("tick", function(e)
  elapsed = elapsed + e.dt
  if elapsed < 1 then return end
  elapsed = 0
  for player in pairs(sessions) do render(player) end
end)

tnx.on("block_changed", function(e)
  if U.split(e.old or "") == CPU and U.split(e.new or "") ~= CPU then tnx.data.remove("draft:" .. e.x .. "," .. e.y .. "," .. e.z) end
end)
tnx.on("player_left", function(e) sessions[e.id] = nil end)
tnx.on("world_stopping", function() sessions = {} end)
