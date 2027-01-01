-- Test av hatch_program.lua: oppsettet til signalluka blir et program som kjøres som i kjernen. Trenger ikke spillet:
--   lua5.4 tests/test_hatch.lua        (fra addons/nordic_circuits)
package.path = "src/?.lua;" .. package.path
local C = require("hatch_program")
local failures = 0
local function check(what, ok) print((ok and "  ok   " or "  FEIL ") .. what); if not ok then failures = failures + 1 end end
local function row(dir, fn, type, how, value, more)
  local r = { dir = dir, fn = fn, item = "", kind = type, how = how, value = value or "" }
  for k, v in pairs(more or {}) do r[k] = v end
  return r
end

-- Kjører programmet med { farge = nivå } inn; gir maskinens `out` og { farge = nivå } ut. `out` og `mem` lever mellom kjøringene.
local function hatch(rows, mem)
  local src = C.compile(rows)
  local out = { io = { machine = {} }, bundle = { up = {}, down = {} } }
  local env = { mem = mem or {}, out = out, type = type, tostring = tostring, math = math, string = string, pairs = pairs, next = next }
  local f = assert(load(src, "=program", "t", env))
  return function(levels, machine)
    local up = {}
    for c, l in pairs(levels) do up["nordic_circuits:" .. c] = l end
    env.inp = { io = { machine = machine }, bundle = { up = up, down = {} } }
    f()
    local seen = {}
    for c, l in pairs(out.bundle.down) do seen[c:gsub("^.*:", "")] = l end
    return out.io.machine, seen
  end, src, env.mem
end
local M = { run = true, fill = { ["tnx:water"] = .5 }, temperature = 400, state = "working" }

local rows = { red = row("in", "run", "boolean", "follow"), green = row("in", "run", "boolean", "inverse"),
  blue = row("out", "fill", "number", "above", "90%", { item = "tnx:water", max = 1 }), white = row("out", "temperature", "number", "scale", "1000"),
  pink = row("out", "state", "text", "is", "working"), lime = row("out", "run", "boolean", "false"), black = row("out", "temperature", "number", "below", "") }
local run, src = hatch(rows)
local o, s = run({}, M)
check("uten signal står maskinen", o.run == false)
check("utgangene: under 90 %, fart etter temperatur, tekst, av", s.blue == 0 and s.white == 6 and s.pink == 15 and s.lime == 0)
check("en rad uten verdi gjør ingenting, men blir husket", s.black == nil and C.read(src).black.how == "below")
check("rød starter", run({ red = 3 }, M).run == true)
check("grønn stopper selv om rød er på", run({ red = 15, green = 15 }, M).run == false)
o, s = run({ red = 15 }, { run = false, fill = { ["tnx:water"] = .95 }, temperature = 2000, state = "idle" })
check("over 90 %, full styrke, feil tekst, av", s.blue == 15 and s.white == 15 and s.pink == 0 and s.lime == 15)
o, s = run({ red = 15 }, {})
check("uten maskin er alle utgangene 0", s.blue == 0 and s.white == 0 and s.lime == 0)
local again = C.read(src)
check("oppsettet leses tilbake fra programmet", C.compile(again) == src and again.blue.item == "tnx:water" and again.blue.max == 1)
check("ingen rader gir ikke noe program", C.compile({}) == "")

run = hatch({ red = row("in", "run", "boolean", "pulse_on"), green = row("in", "run", "boolean", "pulse_off") })
check("knapper: går av seg selv til noen trykker", run({}, M).run == nil)
check("stoppknappen", run({ green = 15 }, M).run == false and run({}, M).run == false)
check("startknappen", run({ red = 15 }, M).run == true and run({}, M).run == true)

local mem
run, src, mem = hatch({ red = row("in", "scram", "boolean", "follow"), blue = row("in", "rods", "number", "scale", "", { min = 0, max = 100 }) })
o = run({}, M)
check("en spak som er av, slipper ikke nødstoppen ved start", o.scram == nil and o.rods == 0)
check("på: nødstopp, stavene følger styrken", run({ red = 15, blue = 15 }, M).scram == true and o.rods == nil or o.rods == 100)
check("bare skrevet når det endrer seg", run({ red = 15, blue = 15 }, M).scram == nil)
check("av igjen: slippes", run({}, M).scram == false)
run({ red = 15 }, M)
local later = hatch(C.read(src), mem)
check("etter omstart skrives ingenting på nytt", later({ red = 15 }, M).scram == nil)

run = hatch({ red = row("in", "speed", "number", "set", "0,5"), blue = row("in", "speed", "number", "set", "1"), pink = row("in", "select_recipe", "text", "set", "a:b"), lime = row("in", "select_recipe", "text", "set", 'c:"d') })
check("ingen av fargene på: farten slippes", run({}, M).speed == nil)
check("satt fart, høyeste gjelder", run({ red = 15 }, M).speed == .5 and run({ red = 15, blue = 15 }, M).speed == 1)
check("oppskrift per farge", run({ lime = 15 }, M).select_recipe == 'c:"d' and run({ pink = 15 }, M).select_recipe == "a:b" and run({}, M).select_recipe == nil)
check("tall: 90%, 0,5 og tull", C.number("90%") == .9 and C.number("0,5") == .5 and C.number("x") == nil and C.number("nan") == nil)
local full = {}
for _, c in ipairs({ "white", "light_gray", "gray", "black", "brown", "red", "orange", "yellow", "lime", "green", "cyan", "light_blue", "blue", "purple", "magenta", "pink" }) do
  full[c] = row("out", ("f"):rep(32), "number", "scale", ("9"):rep(12), { item = "nordic_" .. ("x"):rep(57) })
end
check("16 farger med lange navn får plass", #C.compile(full) < 16000)
print(failures == 0 and "ALT OK" or failures .. " FEIL")
os.exit(failures == 0)
