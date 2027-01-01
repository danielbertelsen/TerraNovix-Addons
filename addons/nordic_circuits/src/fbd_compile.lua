-- FBD-skjemaet om til Lua for PLS-en. Hver blokk blir én linje (Lua-blokka flere), i den rekkefølgen verdiene trengs. En ledning
-- som går i ring, bruker verdien fra forrige kjøring. Verdiene legges i out.v, så editoren kan vise dem på ledningene.
-- compile(skjema) -> kildekode, feil { [node] = språknøkkel }, linjer { { første, siste, node } }
local T = "mod.nordic_circuits.fbd.error."
local C = { MARK = "-- FBD\n" }

-- s: tilstanden til blokka id (lagres i mem). b/n: hvilken som helst verdi som av/på og som tall. g: les en funksjon på bussen.
local PRELUDE = C.MARK .. [[
local v,S,O,dt={},mem.s or {},mem.o or {},inp.dt
mem.s=S
local function s(id) local t=S[id] if not t then t={} S[id]=t end return t end
local function b(x) return x==true or type(x)=="number" and x~=0 end
local function n(x) return type(x)=="number" and x==x and x>-1e300 and x<1e300 and x or x==true and 1 or 0 end
local function g(d,f) local t=inp.io[d] return t and t[f] end
local function lv(x) if type(x)=="number" then return math.floor(math.max(0,math.min(255,n(x)))+0.5) end return x==true and 15 or 0 end
local function rs(id,a,r) local t=s(id) t.q=not r and (a or t.q==true) return t.q end
local function rise(t,k,x) local was=t[k] t[k]=x return x and was==false end
local function edge(id,x,up) if not up then x=not x end return rise(s(id),"p",x) end
local function ton(id,x,T) local t=s(id) t.t=x and math.min(T,(t.t or 0)+dt) or 0 return x and t.t>=T,t.t end
local function tof(id,x,T) local t=s(id) if x then t.t=0 elseif t.t then t.t=t.t+dt if t.t>=T then t.t=nil end end return t.t~=nil,t.t or 0 end
local function count(id,u,d,r,L) local t=s(id) local c=t.n or 0 if rise(t,"u",u) then c=c+1 end if rise(t,"d",d) then c=c-1 end if r then c=0 end t.n=c return c>=L,c end
local function scale(x,a,c,d,e) local k=c==a and 0 or math.max(0,math.min(1,(x-a)/(c-a))) return d+k*(e-d) end
local function pid(id,x,sp,on,kp,ti,td,lo,hi)
 local t=s(id) if not on then S[id]=nil return lo end
 local e=sp-x local i=(t.i or 0)+(ti>0 and kp*e*dt/ti or 0) local d=t.x and dt>0 and kp*td*(t.x-x)/dt or 0
 t.x=x t.i=math.max(lo,math.min(hi,i)) return math.max(lo,math.min(hi,kp*e+t.i+d)) end
local function press(id,x) local t=s(id) local was=t.p t.p=x return was~=nil and was~=x end
local function tx(l,x,u)
 if type(x)=="number" then x=math.floor(n(x)*100+0.5)/100 x=math.abs(x)<1e15 and x==math.floor(x) and string.format("%d",x) or tostring(x) elseif type(x)=="boolean" then x=x and "1" or "0" end
 return x==nil and l or l..(l~="" and " " or "")..x..(u~="" and " " or "")..u end
local function pure(x) if type(x)=="number" then return n(x) end if type(x)=="boolean" or type(x)=="string" and #x<=40 then return x end end
]]

local CMP = { gt = ">", ge = ">=", lt = "<", le = "<=", eq = "==", ne = "~=" }
local OP = { add = "%s+%s", sub = "%s-%s", mul = "%s*%s", div = "n(%s/%s)", min = "math.min(%s,%s)", max = "math.max(%s,%s)" }

local function q(s) return (string.format("%q", s):gsub("\\\n", "\\n")) end
local function num(x) return string.format("(%.10g)", x) end

-- Hver blokk: funksjon(node, bit, tall, rå) -> uttrykk per utgang i rekkefølgen under, eller en hel setning for en utgangsblokk.
-- bit("a") og tall("x") er uttrykket for inngangen, eller nil uten ledning.
local OUT = { in_signal = { "q", "n" }, in_bundle = { "q", "n" }, ton = { "q", "n" }, tof = { "q", "n" }, count = { "q", "n" }, lua = { "q", "r" },
  in_num = { "n" }, in_content = { "n" }, const_num = { "n" }, math = { "n" }, scale = { "n" }, pid = { "n" } }

local function source(p, key)
  local id = p[key]
  if type(id) ~= "string" or id == "none" then return nil end
  local parts = {}
  for part in id:gmatch("[^.]+") do parts[#parts + 1] = part end
  return parts
end
local function level(expr) return "lv(" .. expr .. ")>0,lv(" .. expr .. ")" end
local function all(op)
  return function(_, bit)
    local l = {}
    for _, id in ipairs({ "a", "b", "c", "d" }) do l[#l + 1] = bit(id) end
    return l[1] and table.concat(l, op), "no_wire"
  end
end

local MAKE = {
  in_signal = function(p) local d = source(p, "source") return d and level("(g(" .. q(d[1]) .. ",'signal')or{})." .. d[3]), "no_source" end,
  in_bundle = function(p) local d = source(p, "source")
    return d and level("((g(" .. q(d[1]) .. ",'bundle')or{})." .. p.face .. " or{})[" .. q("nordic_circuits:" .. p.color) .. "]"), "no_source" end,
  in_bit = function(p) local d = source(p, "source") return d and "b(g(" .. q(d[1]) .. "," .. q(d[2]) .. "))", "no_source" end,
  in_num = function(p) local d = source(p, "source") return d and "n(g(" .. q(d[1]) .. "," .. q(d[2]) .. "))", "no_source" end,
  in_text = function(p) local d = source(p, "source") return d and "g(" .. q(d[1]) .. "," .. q(d[2]) .. ")==" .. q(p.is), "no_source" end,
  in_content = function(p) local d = source(p, "source") return d and "n((g(" .. q(d[1]) .. "," .. q(d[2] or "contents") .. ")or{})[" .. q(p.item) .. "])", "no_source" end,
  in_button = function(p, _, _, id) local d = source(p, "source") return d and "press(" .. id .. ",n(g(" .. q(d[1]) .. "," .. q(d[2]) .. ")))", "no_source" end,
  const_bit = function(p) return tostring(p.on == true) end,
  const_num = function(p) return num(p.value) end,
  and_ = all(" and "),
  or_ = all(" or "),
  not_ = function(_, bit) return bit("a") and "not " .. bit("a"), "no_wire" end,
  rs = function(_, bit, _, id) return bit("s") and "rs(" .. id .. "," .. bit("s") .. "," .. (bit("r") or "false") .. ")", "no_wire" end,
  edge = function(p, bit, _, id) return bit("a") and "edge(" .. id .. "," .. bit("a") .. "," .. tostring(p.dir ~= "fall") .. ")", "no_wire" end,
  ton = function(p, bit, _, id) return bit("a") and "ton(" .. id .. "," .. bit("a") .. "," .. num(p.time) .. ")", "no_wire" end,
  tof = function(p, bit, _, id) return bit("a") and "tof(" .. id .. "," .. bit("a") .. "," .. num(p.time) .. ")", "no_wire" end,
  count = function(p, bit, _, id)
    return (bit("up") or bit("down")) and "count(" .. table.concat({ id, bit("up") or "false", bit("down") or "false", bit("r") or "false", num(p.limit) }, ",") .. ")", "no_wire" end,
  compare = function(p, _, val) return val("x") and val("x") .. CMP[p.cmp] .. (val("y") or num(p.y)), "no_wire" end,
  math = function(p, _, val) return val("x") and OP[p.op]:format(val("x"), val("y") or num(p.y)), "no_wire" end,
  scale = function(p, _, val) return val("x") and "scale(" .. table.concat({ val("x"), num(p.from_min), num(p.from_max), num(p.to_min), num(p.to_max) }, ",") .. ")", "no_wire" end,
  pid = function(p, bit, val, id)
    return val("x") and "pid(" .. table.concat({ id, val("x"), val("sp") or num(p.sp), bit("on") or "true", num(p.kp), num(p.ti), num(p.td), num(p.to_min), num(p.to_max) }, ",") .. ")", "no_wire" end,
}

-- Setningen som styrer noe på bussen.
local SET = {
  out_signal = function(p, x) local d = source(p, "target") return d, d and "signal." .. d[3], "lv(" .. x .. ")" end,
  out_bundle = function(p, x) local d = source(p, "target") return d, "bundle." .. p.face .. "[" .. q("nordic_circuits:" .. p.color) .. "]", "lv(" .. x .. ")" end,
  out_bit = function(p, x) local d = source(p, "target") return d, d and d[2], "b(" .. x .. ")" end,
  out_num = function(p, x) local d = source(p, "target") return d, d and d[2], "n(" .. x .. ")" end,
  out_text = function(p, x) local d = source(p, "target") return d, d and d[2], "tx(" .. q(p.label) .. "," .. x .. "," .. q(p.unit) .. ")" end,
}

function C.compile(diagram)
  local nodes, ids, from, errors, lines, code = {}, {}, {}, {}, {}, {}
  for _, node in ipairs(diagram.nodes or {}) do nodes[node.id] = node; ids[#ids + 1] = node.id end
  table.sort(ids) -- rekkefølgen i skjemaet er tegnerekkefølgen, og den skal ikke endre programmet
  for _, w in ipairs(diagram.wires or {}) do from[w.to] = w.from end
  local at = select(2, PRELUDE:gsub("\n", ""))
  local state, held = {}, {} -- state: 1 = under arbeid, 2 = ferdig. held: verdier som trengs i neste kjøring

  local function visit(id)
    state[id] = 1
    local node = nodes[id]
    local wired = {}
    for _, port in ipairs({ "a", "b", "c", "d", "s", "r", "up", "down", "x", "y", "sp", "on" }) do
      local src = from[id .. "." .. port]
      if src then
        local other = src:match("^[^.]+")
        if not state[other] then visit(other) end
        if state[other] == 1 then held[src] = true end
        wired[port] = (state[other] == 1 and "O[" or "v[") .. q(src) .. "]"
      end
    end
    local function bit(port) return wired[port] and "b(" .. wired[port] .. ")" end
    local function val(port) return wired[port] and "n(" .. wired[port] .. ")" end
    local p, text, err = node.params or {}, nil, nil
    if node.kind == "lua" then
      text = "do local q_,r_=(function(a,b,c,d) local q,r do\n" .. p.code .. "\nend return q,r end)(" ..
        table.concat({ wired.a or "nil", wired.b or "nil", wired.c or "nil", wired.d or "nil" }, ",") .. ") v[" .. q(id .. ".q") .. "],v[" .. q(id .. ".r") .. "]=pure(q_),pure(r_) end"
    elseif SET[node.kind] then
      local x = wired.a or wired.x or node.kind == "out_text" and "nil" -- en fast tekst trenger ingen ledning
      if not x then err = "no_wire" else
        local d, target, value = SET[node.kind](p, x)
        if d then text = "do local d=out.io[" .. q(d[1]) .. "] if d then d." .. target .. "=" .. value .. " end end" else err = "no_target" end
      end
    else
      local expr, why = MAKE[node.kind](p, bit, val, q(id))
      if expr then
        local left = {}
        for _, port in ipairs(OUT[node.kind] or { "q" }) do left[#left + 1] = "v[" .. q(id .. "." .. port) .. "]" end
        text = table.concat(left, ",") .. "=" .. expr
      else err = why end
    end
    if err then errors[id] = T .. err end
    if text then
      local count = select(2, text:gsub("\n", "")) + 1
      lines[#lines + 1] = { at + 1, at + count, id }
      at = at + count
      code[#code + 1] = text
    end
    state[id] = 2
  end
  for _, id in ipairs(ids) do if not state[id] then visit(id) end end

  local keep = {}
  for src in require("util").sorted(held) do keep[#keep + 1] = "[" .. q(src) .. "]=v[" .. q(src) .. "]" end
  code[#code + 1] = "mem.o={" .. table.concat(keep, ",") .. "}"
  code[#code + 1] = "out.v=v"
  return PRELUDE .. table.concat(code, "\n"), errors, lines
end

-- Blokka og linja i den for en feil som «program:31: ..», eller nil.
function C.find_error(lines, message)
  local line = tonumber((message or ""):match(":(%d+):"))
  for _, l in ipairs(line and lines or {}) do
    if line >= l[1] and line <= l[2] then return l[3] end
  end
end

return C
