-- Logikkporter og forsinker (som gates i Red Power): flate plater med inngang på sidene og baksiden og utgang foran.
-- Kjernen regner portene i C++ (signalnettet, API 1.195, role = "gate"): ingen Lua eller PLS per port, og utgangen kommer
-- ett steg (0,2 s) etter inngangene.
local U = require("util")
local M = U.M

-- logikken per port; inngangene som flater sett fra blokka (venstre, høyre, bak)
local LOGIC = {
  and_gate = function(f) return { logic = "and", inputs = { f.left, f.right, f.back } } end,
  or_gate = function(f) return { logic = "or", inputs = { f.left, f.right, f.back } } end,
  not_gate = function(f) return { logic = "not", inputs = { f.back } } end,
  -- RS-lås: venstre setter, høyre nullstiller (nullstill vinner hvis begge er på)
  rs_latch = function(f) return { logic = "latch", set = f.left, reset = f.right } end,
}
-- plate og en tapp mot utgangen, per dreining.
-- shortcut: de fire dreiningene er egne blokker (rotates på shape = "boxes" kommer i core, punkt 525), og porten snus mot
-- spilleren når den settes.
local TAB = { [""] = { 0.4375, 0.125, 0.75, 0.5625, 0.25, 0.9375 }, ["_rw"] = { 0.0625, 0.125, 0.4375, 0.25, 0.25, 0.5625 },
  ["_rn"] = { 0.4375, 0.125, 0.0625, 0.5625, 0.25, 0.25 }, ["_re"] = { 0.75, 0.125, 0.4375, 0.9375, 0.25, 0.5625 } }

-- en boks i grunnstillingen (utgang mot sør) dreid til suf
local function turn(b, suf)
  if suf == "_rw" then return { 1 - b[6], b[2], b[1], 1 - b[3], b[5], b[4] } end
  if suf == "_rn" then return { 1 - b[4], b[2], 1 - b[6], 1 - b[1], b[5], 1 - b[3] } end
  if suf == "_re" then return { b[3], b[2], 1 - b[4], b[6], b[5], 1 - b[1] } end
  return b
end

local GATES = {} -- blokk-id uten dreining -> port
local function register(kind, name, logic, extra)
  local id = M .. name
  GATES[id] = kind
  for _, suf in ipairs(U.SUFFIX) do
    local boxes = { { 0, 0, 0, 1, 0.125, 1 }, TAB[suf] }
    local looks
    if extra then -- pinnen har sin egen tekstur, så den synes mot plata
      boxes[3] = turn(extra, suf)
      local plate = { textures = { all = M .. kind .. suf } }
      looks = { plate, plate, { textures = { all = M .. "delay_pin" } } }
    end
    tnx.register_block({ id = id .. suf, shape = "boxes", boxes = boxes, box_looks = looks, hardness = 0.3, sound = "stone",
      category = M .. "circuits", textures = { all = M .. kind .. suf }, placeable = name == kind and suf == "",
      inventory = name ~= kind and "none" or nil, drops = { { item = M .. kind } },
      interact = kind == "delay" and "mod" or nil }) -- høyreklikk stiller tiden, setter ikke en blokk
    local def = logic(U.FACES[suf])
    def.block, def.role, def.channel, def.max, def.output = id .. suf, "gate", "*", 15, U.FACES[suf].front
    tnx.register_signal_node(def)
  end
end
for kind, logic in U.sorted(LOGIC) do register(kind, kind, logic) end

-- Forsinker: utgangen følger baksiden 1–5 steg senere (0,2 til 1 s). Hver tid er sin egen blokk (delay, delay_2 .. delay_5),
-- så pinnen på plata viser tiden: nærmest baksiden er 0,2 s, nærmest utgangen 1 s.
local STEPS = 5
local function delay_name(d) return d == 1 and "delay" or "delay_" .. d end
for d = 1, STEPS do
  local z = 0.0625 + (d - 1) * 0.15625 -- grunnstillingen: utgangen mot sør
  register("delay", delay_name(d), function(f) return { logic = "delay", inputs = { f.back }, delay = d } end,
    { 0.1875, 0.125, z, 0.375, 0.3125, z + 0.125 })
end

-- utgangen mot spilleren som satte porten (som rotates gjør for andre blokker)
local function toward_player(e)
  local best = nil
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
  if not GATES[base] or suf ~= "" or (e.player or 0) <= 0 or GATES[U.split(e.old or "")] then return end
  local want = toward_player(e)
  if want and want ~= "" then tnx.world.set_block(e.x, e.y, e.z, base .. want) end
end, { blocks = { "nordic_circuits:*" } })

-- høyreklikk på forsinkeren: neste tid (0,2 0,4 0,6 0,8 1,0 s)
tnx.on("block_used", function(e)
  local base, suf = U.split(e.block)
  if GATES[base] ~= "delay" then return end
  local d = tonumber(base:match("_(%d)$")) or 1
  d = d % STEPS + 1
  tnx.world.set_block(e.x, e.y, e.z, M .. delay_name(d) .. suf)
  tnx.players.message(e.player, "nordic_circuits.delay", { s = string.format("%.1f", d * 0.2) })
end)

CIRCUIT_GATES = GATES -- recipes.lua
