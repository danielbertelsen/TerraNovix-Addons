-- Blokkene i FBD-editoren (elementet `nodes`, docs/Nodeeditor.md i spillet). Hva hver blokk gjør, står i fbd_compile.lua.
-- Valgene i «inn» og «ut» er det som finnes på bussen nå: «mill.run», «module1.signal.up».
local T = "mod.nordic_circuits.fbd."
local BIT, NUM = "bool", "number"
local FACES = { "north", "south", "east", "west", "up", "down" }
local K = { NONE = "none", TYPES = { [BIT] = "#5fd07f", [NUM] = "#f0b040" }, COLORS = {}, FACES = FACES }

for c in require("util").sorted(WIRE_COLORS) do K.COLORS[#K.COLORS + 1] = c end -- wires.lua

local function port(id, type) return { id = id, text = T .. "port." .. id, type = type } end
local function bits(...)
  local l = {}
  for _, id in ipairs({ ... }) do l[#l + 1] = port(id, BIT) end
  return l
end
local function nums(...)
  local l = {}
  for _, id in ipairs({ ... }) do l[#l + 1] = port(id, NUM) end
  return l
end
local function number(id, value, min, max) return { id = id, text = T .. "param." .. id, type = "number", value = value, min = min or -1e6, max = max or 1e6 } end
local function choice(id, options) return { id = id, text = T .. "param." .. id, type = "choice", options = options } end
local function named(prefix, ids)
  local l = {}
  for _, id in ipairs(ids) do l[#l + 1] = { id = id, text = T .. prefix .. "." .. id } end
  return l
end

-- Funksjonene på bussen som valglister: { bit_in, num_in, text_in, sig, content, bundle, press, bit_out, num_out, text_out }.
local function sources(devices)
  local s = {}
  for _, k in ipairs({ "bit_in", "num_in", "text_in", "sig", "content", "bundle", "press", "bit_out", "num_out", "text_out" }) do s[k] = { { id = K.NONE, text = T .. "none" } } end
  local function add(list, id) if #s[list] < 256 then s[list][#s[list] + 1] = { id = id, text = id } end end
  for _, d in ipairs(devices or {}) do
    if d.name ~= "" and not d.duplicate then
      for _, f in ipairs(d.functions) do
        local id = d.name .. "." .. f.name
        if f.name == "signal" then for _, face in ipairs(FACES) do add("sig", id .. "." .. face) end
        elseif f.name == "bundle" then add("bundle", d.name)
        elseif f.name == "contents" then add("content", d.name)
        elseif f.name == "fill" then add("content", d.name .. ".fill")
        elseif f.name:match("^press%d$") then add("press", id)
        elseif f.type == "boolean" then add("bit_in", id); if f.write then add("bit_out", id) end
        elseif f.type == "number" or f.type == "integer" then add("num_in", id); if f.write then add("num_out", id) end
        elseif f.type ~= "table" then add("text_in", id); if f.write then add("text_out", id) end end
      end
    end
  end
  return s
end

-- Slagene til editoren, med det som finnes på bussen i valgene.
function K.kinds(devices)
  local s = sources(devices)
  local list = {}
  local group, color
  local function kind(id, inputs, outputs, params)
    list[#list + 1] = { id = id, text = T .. "kind." .. id, tip = T .. "tip." .. id, group = T .. "group." .. group, color = color,
      inputs = inputs or {}, outputs = outputs or {}, params = params or {} }
  end
  group, color = "input", "#2f7a4a"
  kind("in_signal", nil, { port("q", BIT), port("n", NUM) }, { choice("source", s.sig) })
  kind("in_bundle", nil, { port("q", BIT), port("n", NUM) }, { choice("source", s.bundle), choice("face", named("face", FACES)), choice("color", named("color", K.COLORS)) })
  kind("in_bit", nil, bits("q"), { choice("source", s.bit_in) })
  kind("in_num", nil, nums("n"), { choice("source", s.num_in) })
  kind("in_text", nil, bits("q"), { choice("source", s.text_in), { id = "is", text = T .. "param.is", type = "text", value = "working" } })
  kind("in_content", nil, nums("n"), { choice("source", s.content), { id = "item", text = T .. "param.item", type = "text", value = "base:coal" } })
  kind("in_button", nil, bits("q"), { choice("source", s.press) })
  kind("const_bit", nil, bits("q"), { { id = "on", text = T .. "param.on", type = "toggle" } })
  kind("const_num", nil, nums("n"), { number("value", 0) })
  group, color = "logic", "#3a5f8a"
  kind("and_", bits("a", "b", "c", "d"), bits("q"))
  kind("or_", bits("a", "b", "c", "d"), bits("q"))
  kind("not_", bits("a"), bits("q"))
  kind("rs", bits("s", "r"), bits("q"))
  kind("edge", bits("a"), bits("q"), { choice("dir", named("dir", { "rise", "fall" })) })
  group, color = "time", "#7a5a2a"
  kind("ton", bits("a"), { port("q", BIT), port("n", NUM) }, { number("time", 5, 0, 86400) })
  kind("tof", bits("a"), { port("q", BIT), port("n", NUM) }, { number("time", 5, 0, 86400) })
  kind("count", bits("up", "down", "r"), { port("q", BIT), port("n", NUM) }, { number("limit", 10) })
  group, color = "math", "#5a3a8a"
  kind("compare", nums("x", "y"), bits("q"), { choice("cmp", named("cmp", { "gt", "ge", "lt", "le", "eq", "ne" })), number("y", 0) })
  kind("math", nums("x", "y"), nums("n"), { choice("op", named("op", { "add", "sub", "mul", "div", "min", "max" })), number("y", 0) })
  kind("scale", nums("x"), nums("n"), { number("from_min", 0), number("from_max", 15), number("to_min", 0), number("to_max", 1) })
  kind("pid", { port("x", NUM), port("sp", NUM), port("on", BIT) }, nums("n"),
    { number("sp", 0), number("kp", 1), number("ti", 10, 0), number("td", 0, 0), number("to_min", 0), number("to_max", 1) })
  group, color = "code", "#444c56"
  kind("lua", { { id = "a", text = "a" }, { id = "b", text = "b" }, { id = "c", text = "c" }, { id = "d", text = "d" } }, { { id = "q", text = "q" }, { id = "r", text = "r" } },
    { { id = "code", text = T .. "param.code", type = "text", lines = 5, max_length = 1000, value = "q = a" } })
  group, color = "output", "#8a3a3a"
  kind("out_signal", { { id = "a", text = T .. "port.a" } }, nil, { choice("target", s.sig) })
  kind("out_bundle", { { id = "a", text = T .. "port.a" } }, nil, { choice("target", s.bundle), choice("face", named("face", FACES)), choice("color", named("color", K.COLORS)) })
  kind("out_bit", bits("a"), nil, { choice("target", s.bit_out) })
  kind("out_num", nums("x"), nil, { choice("target", s.num_out) })
  kind("out_text", { { id = "a", text = T .. "port.a" } }, nil, { choice("target", s.text_out),
    { id = "label", text = T .. "param.label", type = "text", value = "" }, { id = "unit", text = T .. "param.unit", type = "text", value = "", max_length = 12 } })
  return list
end

return K
