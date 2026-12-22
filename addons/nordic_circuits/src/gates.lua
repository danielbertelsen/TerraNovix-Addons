-- Logikkporter og forsinker (som gates i Red Power): flate plater med inngang på sidene og baksiden og utgang foran.
-- shortcut: hver port er en PLS-blokk med et fast program (core har ingen portrolle i signalnettet ennå). Det gir høyst
-- 512 porter per verden og en egen Lua-sandkasse per port. Punkt 520 flytter dem til C++; blokk-id-ene blir de samme.
local U = require("util")
local M = U.M

-- v(f) er true når naboen på flaten f gir signal; has(f) når det står en signalnode der
local HEAD = "local s = inp.signal local function v(f) return (s[f] or 0) > 0 end local function has(f) return s[f] ~= nil end "
local LOGIC = {
  -- alle tilkoblede innganger på (minst én)
  and_gate = "local n, on = 0, 0 for _, f in ipairs({ L, R, B }) do if has(f) then n = n + 1 if v(f) then on = on + 1 end end end "
    .. "out.level = (n > 0 and on == n) and 15 or 0",
  or_gate = "out.level = (v(L) or v(R) or v(B)) and 15 or 0",
  not_gate = "out.level = v(B) and 0 or 15",
  -- RS-lås: venstre setter, høyre nullstiller (nullstill vinner hvis begge er på)
  rs_latch = "if v(R) then mem.q = false elseif v(L) then mem.q = true end out.level = mem.q and 15 or 0",
  -- forsinker: utgangen følger baksiden etter inp.vars.d skann (0,2 s hver)
  delay = "local d = inp.vars.d or 1 mem.h = mem.h or {} table.insert(mem.h, v(B)) local o = false "
    .. "while #mem.h > d do o = table.remove(mem.h, 1) end if #mem.h == d and #mem.h > 0 and d > 0 then out.level = o and 15 or 0 end",
}
-- plate og en tapp mot utgangen, per dreining.
-- shortcut: PLS-en kjenner bare blokk-id-er, ikke dreide varianter (rotates), så de fire dreiningene er egne blokker her,
-- og porten snus mot spilleren når den settes. Punkt 520 gjør dette overflødig.
local TAB = { [""] = { 0.4375, 0.125, 0.75, 0.5625, 0.25, 0.9375 }, ["_rw"] = { 0.0625, 0.125, 0.4375, 0.25, 0.25, 0.5625 },
  ["_rn"] = { 0.4375, 0.125, 0.0625, 0.5625, 0.25, 0.25 }, ["_re"] = { 0.75, 0.125, 0.4375, 0.9375, 0.25, 0.5625 } }

local function program(kind, suf)
  local f = U.FACES[suf]
  return string.format('local L, R, B = "%s", "%s", "%s" ', f.left, f.right, f.back) .. HEAD .. LOGIC[kind]
end

local GATES = {}
for kind in pairs(LOGIC) do
  local id = M .. kind
  GATES[id] = kind
  for _, suf in ipairs(U.SUFFIX) do
    tnx.register_block({ id = id .. suf, shape = "boxes", boxes = { { 0, 0, 0, 1, 0.125, 1 }, TAB[suf] }, hardness = 0.3, sound = "stone",
      category = M .. "circuits", textures = { all = M .. kind }, placeable = suf == "", drops = { { item = id } } })
    tnx.register_signal_node({ block = id .. suf, role = "emitter", max = 15, ports = { [U.FACES[suf].front] = "both" } })
    tnx.register_plc({ block = id .. suf, period = 0.2, steps = 2000, memory = 65536, max_source = 1024 })
  end
end

-- utgangen mot spilleren som satte porten (som rotates gjør for andre blokker)
local function toward_player(e)
  local best, bd = nil, math.huge
  for _, p in ipairs(tnx.players.list() or {}) do
    if p.id == e.player then
      local dx, dz = p.x - (e.x + 0.5), p.z - (e.z + 0.5)
      if math.abs(dx) > math.abs(dz) then best = dx < 0 and "_rw" or "_re" else best = dz < 0 and "_rn" or "" end
    end
  end
  return best
end

tnx.on("block_changed", function(e)
  local base, suf = U.split(e.new or "")
  local kind = GATES[base]
  if not kind then return end
  if suf == "" and (e.player or 0) > 0 then
    local want = toward_player(e)
    if want and want ~= "" then return tnx.world.set_block(e.x, e.y, e.z, base .. want) end
  end
  local r = tnx.plc.set_program(e.x, e.y, e.z, program(kind, suf))
  if not r.ok then tnx.log("warning", "nordic_circuits: " .. kind .. ": " .. tostring(r.error)) end
  if kind == "delay" then tnx.plc.set_vars(e.x, e.y, e.z, { d = 1 }) end
end)

-- høyreklikk på forsinkeren: 1, 2, 3, 4 skann (0,2 til 0,8 s)
tnx.on("block_used", function(e)
  local base = U.split(e.block)
  if base ~= M .. "delay" then return end
  local st = tnx.plc.status(e.x, e.y, e.z)
  local d = ((st and st.vars and st.vars.d or 1) % 4) + 1
  tnx.plc.set_vars(e.x, e.y, e.z, { d = d })
  tnx.players.message(e.player, "nordic_circuits.delay", { s = string.format("%.1f", d * 0.2) })
end)

CIRCUIT_GATES = GATES -- recipes.lua

tnx.on("plc_error", function(e)
  if e.mod == "nordic_circuits" then tnx.log("warning", "nordic_circuits: port " .. e.x .. "," .. e.y .. "," .. e.z .. ": " .. tostring(e.error)) end
end)
