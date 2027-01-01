-- Signalluka: oppsettet spilleren velger per farge, gjort om til et lite program som kjernen kjører (docs/PLS.md i spillet).
-- Oppsettet ligger som kommentarer øverst i programmet, så det lagres, flyttes og fjernes sammen med blokka.
-- En rad: { dir = "in"|"out", fn, item (id i en tabell som fill, ellers ""), kind = "boolean"|"number"|"text", how, value, min, max }.
local C = {}
local MARK = "--@ "
local FIELDS = { "color", "dir", "fn", "item", "kind", "how", "value", "min", "max" }

-- Hva en farge kan gjøre, den første er standard.
C.HOW = {
  ["in"] = { boolean = { "follow", "inverse", "pulse_on", "pulse_off" }, number = { "scale", "set" }, text = { "set" } },
  out = { boolean = { "true", "false" }, number = { "above", "below", "scale" }, text = { "is", "is_not" } },
}

function C.kind(type) return type == "boolean" and type or (type == "number" or type == "integer") and "number" or "text" end

-- "0,9" og "90%" er også tall.
function C.number(text)
  local s = tostring(text or ""):gsub(",", "."):gsub("%s", "")
  local percent = s:match("^(.-)%%$")
  local n = tonumber(percent or s)
  if not n or n ~= n or math.abs(n) > 1e12 then return nil end
  return percent and n / 100 or n
end

-- Trenger raden en verdi, og er den der?
function C.uses_value(r) return r.kind ~= "boolean" and not (r.how == "scale" and (r.dir == "in" or r.max)) end
function C.complete(r)
  if not C.uses_value(r) then return true end
  if r.kind == "text" then return r.value ~= "" end
  local n = C.number(r.value)
  return n ~= nil and (r.how ~= "scale" or n > 0)
end

local PRELUDE = [[
local m,o=inp.io.machine or {},out.io.machine
local there=next(m)~=nil and o~=nil
local s={}
for _,f in pairs(inp.bundle) do for c,l in pairs(f) do if l>(s[c] or 0) then s[c]=l end end end
local function lv(c) return s["nordic_circuits:"..c] or 0 end
local function put(c,l) for _,f in pairs(out.bundle) do f["nordic_circuits:"..c]=l end end
local function n(x) return type(x)=="number" and x or 0 end
local function hi(a,b) if a and b then return math.max(a,b) end return a or b end
mem.p,mem.w=mem.p or {},mem.w or {}
local function rise(c) local on=lv(c)>0 local was=mem.p[c] mem.p[c]=on return on and was==false end
local function wr(f,v,first) if v==nil or v==mem.w[f] or (first and mem.w[f]==nil and v==false) then o[f]=nil else o[f]=v end if v~=nil then mem.w[f]=v end end
]]

local function q(s) return string.format("%q", s) end
local function num(x) return string.format("%.17g", x) end

-- Uttrykket for det en farge setter en funksjon til.
local function wanted(color, r)
  local on = "lv(" .. q(color) .. ")"
  if r.kind == "text" then return "(" .. on .. ">0 and " .. q(r.value) .. " or nil)" end
  if r.how == "set" then return "(" .. on .. ">0 and " .. num(C.number(r.value)) .. " or nil)" end
  local lo, high = r.min or 0, r.max or 15
  return "(" .. num(lo) .. "+" .. num(high - lo) .. "*math.min(15," .. on .. ")/15)"
end

-- Nivået en farge gir ut: et uttrykk som er sant (15) eller usant (0), eller selve nivået når det følger et tall.
local function level(r)
  local v = r.item ~= "" and "(m[" .. q(r.fn) .. "] or {})[" .. q(r.item) .. "]" or "m[" .. q(r.fn) .. "]"
  if r.kind == "boolean" then return "(" .. v .. "==true)==" .. r.how .. " and 15" end
  if r.kind == "text" then return v .. (r.how == "is" and "==" or "~=") .. q(r.value) .. " and 15" end
  local value = C.number(r.value)
  if r.how == "scale" then return "math.floor(math.max(0,math.min(1,n(" .. v .. ")/" .. num(value or r.max) .. "))*15+.5)" end
  return "n(" .. v .. ")" .. (r.how == "above" and ">" or "<") .. num(value) .. " and 15"
end

-- Flere farger på samme funksjon: av/på er på når en av «følger» er på og ingen av «omvendt», av tall gjelder det høyeste,
-- av tekster den første. Et trykk (puls) husker svaret til neste trykk. `run` og `speed` holdes av programmet, resten skrives når de endrer seg.
local function control(fn, rows)
  local held = fn == "run" or fn == "speed"
  if rows[1][2].kind ~= "boolean" then
    local v = {}
    for _, r in ipairs(rows) do v[#v + 1] = wanted(r[1], r[2]) end
    local expr = v[1]
    for i = 2, #v do expr = rows[1][2].kind == "text" and expr .. " or " .. v[i] or "hi(" .. expr .. "," .. v[i] .. ")" end
    return held and "o." .. fn .. "=" .. expr or "wr(" .. q(fn) .. "," .. expr .. ")"
  end
  local by = { follow = {}, inverse = {}, pulse_on = {}, pulse_off = {} }
  for _, r in ipairs(rows) do table.insert(by[r[2].how], r[1]) end
  if #by.follow + #by.inverse > 0 then
    local any, none = {}, {}
    for _, c in ipairs(by.follow) do any[#any + 1] = "lv(" .. q(c) .. ")>0" end
    for _, c in ipairs(by.inverse) do none[#none + 1] = "lv(" .. q(c) .. ")==0" end
    if #any > 0 then table.insert(none, 1, "(" .. table.concat(any, " or ") .. ")") end
    local expr = table.concat(none, " and ")
    -- Ved start skrives ikke «av» til addonens egne funksjoner: en nødstopp noen har trykket på, skal ikke slippes av en spak som er av.
    return held and "o." .. fn .. "=" .. expr or "wr(" .. q(fn) .. "," .. expr .. "," .. tostring(fn ~= "on") .. ")"
  end
  local code = { "local v" }
  for _, c in ipairs(by.pulse_on) do code[#code + 1] = "if rise(" .. q(c) .. ") then v=true end" end
  for _, c in ipairs(by.pulse_off) do code[#code + 1] = "if rise(" .. q(c) .. ") then v=false end" end
  code[#code + 1] = held and "if v~=nil then mem.w." .. fn .. "=v end o." .. fn .. "=mem.w." .. fn or "o[" .. q(fn) .. "]=v"
  return "do " .. table.concat(code, " ") .. " end"
end

-- rows: farge -> rad. Gir programmet, eller "" når ingenting er satt opp.
function C.compile(rows)
  local head, ins, order, outs = {}, {}, {}, {}
  for color, r in require("util").sorted(rows) do
    local l = {}
    for i, f in ipairs(FIELDS) do l[i] = f == "color" and color or tostring(r[f] == nil and "" or r[f]) end
    head[#head + 1] = MARK .. table.concat(l, "|")
    if not C.complete(r) then -- står i oppsettet til verdien er på plass
    elseif r.dir == "out" then outs[#outs + 1] = "put(" .. q(color) .. ",there and " .. level(r) .. " or 0)"
    else
      if not ins[r.fn] then ins[r.fn] = {}; order[#order + 1] = r.fn end
      table.insert(ins[r.fn], { color, r })
    end
  end
  if #head == 0 then return "" end
  local code = { table.concat(head, "\n"), PRELUDE .. "if there then" }
  for _, fn in ipairs(order) do code[#code + 1] = control(fn, ins[fn]) end
  code[#code + 1] = "end"
  for _, l in ipairs(outs) do code[#code + 1] = l end
  return table.concat(code, "\n")
end

-- Oppsettet i et program, tilbake til rader.
function C.read(program)
  local rows = {}
  for line in (program or ""):gmatch("[^\n]+") do
    if line:sub(1, #MARK) ~= MARK then break end
    local r, i = {}, 0
    for part in (line:sub(#MARK + 1) .. "|"):gmatch("([^|]*)|") do i = i + 1; if FIELDS[i] then r[FIELDS[i]] = part end end
    local color = r.color
    r.color, r.min, r.max = nil, tonumber(r.min), tonumber(r.max)
    rows[color] = r
  end
  return rows
end

function C.clean(text) return (tostring(text or ""):gsub("[|%c]", "")) end

return C
