-- Skjermen: en enhet på bussen med linjer, stolper, graf og knapper. Programmet styrer den som alt annet på bussen
-- (`out.io.screen1.line1 = "Trykk"`), siden feltene er vanlige I/O-funksjoner. Kjernen skriver feltene; her tegnes de.
local U = require("util")
local M = U.M
local SCREEN = M .. "screen" -- blokka og komponenttypen
local T = "mod.nordic_circuits.plc.screen."
local LINES, BARS, BUTTONS = 6, 2, 4
local POINTS = 60 -- grafen: ett punkt i sekundet
local MAX = 512   -- så mange skjermer kan en addon ha (docs/Effekter-fra-addons.md)
local SIZE, EDGE = 256, 10

tnx.register_block({ id = SCREEN, category = M .. "plc", hardness = 1.5, sound = "metal", tool = "pickaxe", rotates = true, interact = "mod",
  textures = { all = M .. "plc_side", front = M .. "screen_front" } })

local fields, functions = {}, {}
local function field(name, text, def, read_only)
  fields[name] = def
  functions[#functions + 1] = { name = name, component = SCREEN, field = name, write = not read_only, text = T .. text }
end
for i = 1, LINES do field("line" .. i, "line", { type = "string", default = "" }) end
for i = 1, BARS do field("bar" .. i, "bar", { type = "number", unit = "1", min = -1, max = 1, default = -1 }) end
field("graph", "graph", { type = "number", unit = "1", default = 0 })
for i = 1, BUTTONS do
  field("button" .. i, "button", { type = "string", default = "" })
  field("on" .. i, "on", { type = "boolean", default = false })
  field("press" .. i, "press", { type = "integer", unit = "1", default = 0 }, true)
end
tnx.register_component_type({ id = SCREEN, fields = fields })
tnx.set_components(SCREEN, { components = { [SCREEN] = {} } })
tnx.register_io({ block = SCREEN, functions = functions })
tnx.register_bus_node({ block = SCREEN, role = "device" })

local screens = {} -- "x,y,z" -> { x, y, z, face, graph, history, dirty }. Stedene ligger i tnx.data ("screens"), for hendelser kommer bare ved endring.

local function key_of(e) return e.x .. "," .. e.y .. "," .. e.z end
local function fx_id(k) return "s" .. k:gsub("-", "m"):gsub(",", "_") end -- bare små bokstaver, tall og _
local function save()
  local list = {}
  for _, s in U.sorted(screens) do list[#list + 1] = { s.x, s.y, s.z } end
  tnx.data.set("screens", list)
end

local function cut(text, n) local at = utf8.len(text) and utf8.offset(text, n + 1) return at and text:sub(1, at - 1) or text end
local function text(x, y, value, size, color) return { kind = "text", x = x, y = y, text = "{t}", args = { t = value }, size = size, color = color } end
local function box(x, y, w, h, color, fill, id) return { kind = "rect", id = id, x = x, y = y, w = w, h = h, color = color, fill = fill } end

-- Ovenfra og ned: linjene, stolpene, grafen (det som er igjen av plassen) og knappene nederst. Det som ikke er satt, tar ingen plass.
local function shapes(v, history)
  local out, y, wide = {}, EDGE, SIZE - 2 * EDGE
  local function add(s) out[#out + 1] = s end
  local last = 0
  for i = 1, LINES do if v["line" .. i] ~= "" then last = i end end
  for i = 1, last do
    if v["line" .. i] ~= "" then add(text(EDGE, y, cut(v["line" .. i], 28), 18, i == 1 and "#ffffff" or "#c8d4e0")) end
    y = y + 25
  end
  for i = 1, BARS do
    local x = v["bar" .. i]
    if x >= 0 then
      add(box(EDGE, y + 3, wide, 16, "#5a6672"))
      if x > 0.005 then add({ kind = "rect", x = EDGE + 2, y = y + 5, w = (wide - 4) * x, h = 12, width = 0, fill = i == 1 and "#4fa3ff" or "#f0b040" }) end
      y = y + 25
    end
  end
  local buttons = {}
  for i = 1, BUTTONS do if v["button" .. i] ~= "" then buttons[#buttons + 1] = i end end
  local rows = math.ceil(#buttons / 2)
  local bottom = SIZE - EDGE - rows * 36
  local low, high = math.huge, -math.huge
  for _, n in ipairs(history) do low, high = math.min(low, n), math.max(high, n) end
  if #history > 1 and (low ~= 0 or high ~= 0) and bottom - y >= 40 then
    local top, h = y + 2, bottom - y - 8
    local span = high > low and high - low or 1
    local points = {}
    for i, n in ipairs(history) do
      points[#points + 1] = EDGE + 2 + (i - 1) * (wide - 4) / (POINTS - 1)
      points[#points + 1] = top + h - 3 - (high > low and (n - low) / span or 0.5) * (h - 6)
    end
    add(box(EDGE, top, wide, h, "#5a6672"))
    add({ kind = "line", points = points, color = "#5fd07f" })
    add(text(EDGE + 4, top + 2, string.format("%.4g", high), 12, "#8a98a8"))
    add(text(EDGE + 4, top + h - 17, string.format("%.4g", low), 12, "#8a98a8"))
  end
  for n, i in ipairs(buttons) do
    local x, w = EDGE, wide
    if #buttons > 1 and not (n == #buttons and n % 2 == 1) then w = wide / 2 - 4 end
    if n % 2 == 0 then x = EDGE + wide / 2 + 4 end
    local at = bottom + 4 + (math.ceil(n / 2) - 1) * 36
    add(box(x, at, w, 32, "#0a0d10", v["on" .. i] and "#2f7a4a" or "#3a4652", "b" .. i))
    add(text(x + 10, at + 7, cut(v["button" .. i], w > 150 and 26 or 11), 16))
  end
  if #out == 0 then add(text(EDGE, EDGE, "–", 18, "#5a6672")) end
  return out
end

local function draw(k, s)
  local v = tnx.components.get_block(s.x, s.y, s.z, SCREEN)
  if not v then return end -- chunken er ikke lastet: prøves igjen
  s.dirty = nil
  local ok, err = pcall(tnx.fx.set, fx_id(k), s.x, s.y, s.z,
    { screen = { face = s.face, width = 0.88, height = 0.88, pixels = 292, press = true, shapes = shapes(v, s.history) } })
  if not ok then tnx.log("warn", "skjerm " .. k .. ": " .. tostring(err)) end
end

local function put(x, y, z)
  local base, suffix = U.split(U.block(x, y, z))
  local k = x .. "," .. y .. "," .. z
  local old = screens[k]
  screens[k] = { x = x, y = y, z = z, face = base == SCREEN and U.FACES[suffix].front or nil, graph = 0, history = old and old.history or {}, dirty = true }
end

tnx.on("block_changed", function(e)
  if (e.frame or 0) ~= 0 then return end
  local new, old = U.split(e.new or "") == SCREEN, U.split(e.old or "") == SCREEN
  if new then
    local count = 0
    for _ in pairs(screens) do count = count + 1 end
    if count < MAX or screens[key_of(e)] then put(e.x, e.y, e.z) save() end
  elseif old then
    screens[key_of(e)] = nil
    tnx.fx.remove(fx_id(key_of(e)))
    save()
  end
end, { blocks = { "nordic_circuits:*" } })

tnx.on("component_changed", function(e)
  local s = e.type == SCREEN and screens[key_of(e)]
  if not s or (e.frame or 0) ~= 0 or not e.new then return end
  s.graph, s.dirty = e.new.graph or 0, true
end)

tnx.on("fx_pressed", function(e)
  local s = screens[key_of(e.pos)]
  local n = (e.shape or ""):match("^b(%d)$")
  if not s or not n or not tnx.areas.can("player:" .. e.player, "use", { x = s.x, y = s.y, z = s.z }).allowed then return end
  local v = tnx.components.get_block(s.x, s.y, s.z, SCREEN)
  if v then tnx.components.set_block(s.x, s.y, s.z, SCREEN, { ["on" .. n] = not v["on" .. n], ["press" .. n] = (v["press" .. n] + 1) % 1000000 }) end
end)

local fast, slow = 0, 0
tnx.on("tick", function(e)
  fast, slow = fast + e.dt, slow + e.dt
  if slow >= 1 then
    slow = 0
    for _, s in pairs(screens) do
      local h = s.history
      if s.graph ~= 0 or #h > 0 then
        local flat = #h == POINTS
        for i = 1, flat and POINTS or 0 do if h[i] ~= s.graph then flat = false break end end
        if not flat then
          h[#h + 1] = s.graph
          if #h > POINTS then table.remove(h, 1) end
          s.dirty = true
        end
      end
    end
  end
  if fast >= 0.25 then
    fast = 0
    for k, s in pairs(screens) do
      if s.dirty then
        if not s.face then put(s.x, s.y, s.z) s = screens[k] end
        if s.face then draw(k, s) end
      end
    end
  end
end)

tnx.on("world_started", function()
  screens = {}
  for _, p in ipairs(tnx.data.get("screens") or {}) do put(p[1], p[2], p[3]) end
end)
tnx.on("world_stopping", function() screens = {} end)
