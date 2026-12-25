-- Test av fbd_compile.lua: skjemaer gjøres om til Lua og kjøres som i PLS-en. Trenger ikke spillet:
--   lua5.4 tests/test_fbd.lua        (fra addons/nordic_circuits)
package.path = "src/?.lua;" .. package.path
local C = require("fbd_compile")
local failures = 0
local function check(what, ok) print((ok and "  ok   " or "  FEIL ") .. what); if not ok then failures = failures + 1 end end

-- skjema("n1:in_signal source=m.signal.up", .., "n1.q>n2.a")
local function diagram(...)
  local d = { nodes = {}, wires = {} }
  for _, s in ipairs({ ... }) do
    local a, b = s:match("^(%S+)>(%S+)$")
    if a then d.wires[#d.wires + 1] = { from = a, to = b } else
      local id, kind, rest = s:match("^(%w+):([%w_]+)%s*(.*)$")
      local p = {}
      for k, v in rest:gmatch("([%w_]+)=(%S*)") do p[k] = tonumber(v) or v end
      d.nodes[#d.nodes + 1] = { id = id, kind = kind, params = p }
    end
  end
  return d
end

local function plc(d)
  local src, errors = C.compile(d)
  local mem = {}
  return function(io, dt)
    local out = { io = {} }
    for name in pairs(io) do out.io[name] = { signal = {}, bundle = { up = {} } } end
    local env = { mem = mem, inp = { io = io, dt = dt or 0.2 }, out = out, type = type, tostring = tostring, math = math, string = string, print = print }
    assert(load(src, "=program", "t", env))()
    return out.v, out.io
  end, errors, src
end

local function sig(x) return { m = { signal = { up = x }, bundle = { up = { ["nordic_circuits:red"] = x } }, contents = { ["base:coal"] = x }, state = "working", progress = x, run = x > 0 } } end

local run, errors = plc(diagram("n1:in_signal source=m.signal.up", "n2:not_", "n3:out_signal target=m.signal.south", "n4:out_bit target=m.run", "n1.q>n2.a", "n2.q>n3.a", "n1.q>n4.a"))
local v, io = run(sig(0))
check("signal, IKKE og utganger", v["n2.q"] == true and io.m.signal.south == 15 and io.m.run == false and next(errors) == nil)
v, io = run(sig(9))
check("med signal", v["n1.n"] == 9 and io.m.signal.south == 0 and io.m.run == true)

run = plc(diagram("n1:in_num source=m.progress", "n2:in_text source=m.state is=working", "n3:in_content source=m item=base:coal", "n4:in_bundle source=m face=up color=red",
  "n5:out_bundle target=m face=up color=blue", "n6:out_num target=m.speed", "n7:math op=div y=0", "n3.n>n7.x", "n1.n>n6.x", "n4.n>n5.a"))
v, io = run(sig(3))
check("tall, tekst, innhold og buntkabel", v["n1.n"] == 3 and v["n2.q"] and v["n3.n"] == 3 and io.m.bundle.up["nordic_circuits:blue"] == 3 and io.m.speed == 3)
check("deling på null gir 0", v["n7.n"] == 0)
v = run({})
check("en enhet som er borte fra bussen gir av og 0", v["n1.n"] == 0 and v["n2.q"] == false and v["n4.q"] == false)

run = plc(diagram("a:in_signal source=m.signal.up", "b:in_bit source=m.x", "c:rs", "a.q>c.s", "b.q>c.r"))
local function rs(s, r) return run({ m = { signal = { up = s }, x = r } })["c.q"] end
check("RS-lås", not rs(0) and rs(15) and rs(0) and not rs(15, true) and not rs(0))

run = plc(diagram("a:in_signal source=m.signal.up", "t:ton time=1", "f:tof time=1", "e:edge dir=rise", "g:edge dir=fall", "c:count limit=2",
  "a.q>t.a", "a.q>f.a", "a.q>e.a", "a.q>g.a", "a.q>c.up"))
v = run(sig(0)); check("første kjøring er ingen flanke", not v["e.q"] and not v["g.q"] and not v["f.q"])
v = run(sig(9), 0.5); check("stigende flanke, og TON venter", v["e.q"] and not v["g.q"] and not v["t.q"] and v["t.n"] == 0.5 and v["f.q"])
v = run(sig(9), 0.5); check("TON etter 1 s", v["t.q"] and not v["e.q"] and v["c.n"] == 1 and not v["c.q"])
v = run(sig(0), 0.5); check("fallende flanke, TON av, TOF holder", v["g.q"] and not v["t.q"] and v["f.q"])
v = run(sig(0), 0.5); check("TOF av etter 1 s", not v["f.q"])
v = run(sig(9)); check("telleren når grensa", v["c.n"] == 2 and v["c.q"])

run = plc(diagram("a:in_signal source=m.signal.up", "k:scale from_min=0 from_max=15 to_min=0 to_max=100", "s:compare cmp=ge y=50", "o:or_", "x:and_", "a.n>k.x", "k.n>s.x", "s.q>o.b", "s.q>x.a", "a.q>x.d"))
v = run(sig(15)); check("skalering, sammenligning og porter", v["k.n"] == 100 and v["s.q"] and v["o.q"] and v["x.q"])
v = run(sig(3)); check("under grensa", v["k.n"] == 20 and not v["s.q"] and not v["o.q"] and not v["x.q"])

run = plc(diagram("a:in_num source=m.progress", "p:pid sp=10 kp=0.05 ti=2 td=0 to_min=0 to_max=1", "a.n>p.x"))
local temp = 0
for _ = 1, 600 do temp = temp + (run({ m = { progress = temp } })["p.n"] * 20 - temp) * 0.05 end
check("PID holder ønsket verdi (" .. string.format("%.2f", temp) .. ")", math.abs(temp - 10) < 0.1)

run = plc(diagram("a:not_", "b:or_", "a.q>b.a", "b.q>a.a"))
local first, second = run({})["b.q"], run({})["b.q"]
check("en ring bruker forrige verdi og bytter hver gang", first ~= second)

run = plc(diagram("a:in_button source=m.press1", "r:rs", "a.q>r.s", "t:out_text target=m.line1 label=Fart unit=%", "u:out_text target=m.button1 label=START unit=", "n:in_num source=m.progress", "n.n>t.a"))
run({ m = { press1 = 4, progress = 1 } })
v, io = run({ m = { press1 = 4, progress = 12.346 } })
check("tekst med verdi og enhet, og fast tekst", io.m.line1 == "Fart 12.35 %" and io.m.button1 == "START" and not v["r.q"])
v, io = run({ m = { press1 = 5, progress = 1234567 } })
check("et trykk er på i én kjøring", v["a.q"] and v["r.q"] and io.m.line1 == "Fart 1234567 %" and not run({ m = { press1 = 5 } })["a.q"])

local d = diagram("a:const_num value=4", "l:lua", "a.n>l.b", "z:not_", "y:in_bit source=none", "o:out_bit target=none", "a.n>o.a")
d.nodes[2].params.code = "if b > 3 then return b * 2, 'x' end"
run, errors = plc(d)
v = run({})
check("Lua-blokk med return", v["l.q"] == 8 and v["l.r"] == "x")
check("feil på blokker uten ledning eller valg", errors.z:match("no_wire") and errors.y:match("no_source") and errors.o:match("no_target") and not errors.l)
d.nodes[2].params.code = "q = 1\nq = = 2"
local src, _, lines = C.compile(d)
local _, message = load(src, "=program")
check("en feil i koden peker på blokka (" .. message .. ")", C.find_error(lines, message) == "l")
local again = diagram("l:lua", "a:const_num value=4", "z:not_", "a.n>l.b", "a.n>o.a", "o:out_bit target=none", "y:in_bit source=none")
again.nodes[1].params.code = d.nodes[2].params.code
check("rekkefølgen i skjemaet endrer ikke programmet", C.compile(again) == src)
print(failures == 0 and "ALT OK" or failures .. " FEIL")
os.exit(failures == 0 and 0 or 1)
