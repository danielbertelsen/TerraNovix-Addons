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
  -- forsinker: utgangen følger baksiden 1–4 steg senere (høyreklikk)
  delay = function(f) return { logic = "delay", inputs = { f.back }, delay = 1 } end,
}
-- plate og en tapp mot utgangen, per dreining.
-- shortcut: de fire dreiningene er egne blokker (rotates på shape = "boxes" kommer i core, punkt 525), og porten snus mot
-- spilleren når den settes.
local TAB = { [""] = { 0.4375, 0.125, 0.75, 0.5625, 0.25, 0.9375 }, ["_rw"] = { 0.0625, 0.125, 0.4375, 0.25, 0.25, 0.5625 },
  ["_rn"] = { 0.4375, 0.125, 0.0625, 0.5625, 0.25, 0.25 }, ["_re"] = { 0.75, 0.125, 0.4375, 0.9375, 0.25, 0.5625 } }

local GATES = {}
for kind, logic in pairs(LOGIC) do
  local id = M .. kind
  GATES[id] = kind
  for _, suf in ipairs(U.SUFFIX) do
    tnx.register_block({ id = id .. suf, shape = "boxes", boxes = { { 0, 0, 0, 1, 0.125, 1 }, TAB[suf] }, hardness = 0.3, sound = "stone",
      category = M .. "circuits", textures = { all = M .. kind }, placeable = suf == "", drops = { { item = id } } })
    local def = logic(U.FACES[suf])
    def.block, def.role, def.channel, def.max, def.output = id .. suf, "gate", "*", 15, U.FACES[suf].front
    tnx.register_signal_node(def)
  end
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
  if not GATES[base] or suf ~= "" or (e.player or 0) <= 0 then return end
  local want = toward_player(e)
  if want and want ~= "" then tnx.world.set_block(e.x, e.y, e.z, base .. want) end
end)

-- høyreklikk på forsinkeren: 1, 2, 3, 4 steg (0,2 til 0,8 s)
tnx.on("block_used", function(e)
  local base = U.split(e.block)
  if base ~= M .. "delay" then return end
  local i = tnx.signal.info(e.x, e.y, e.z)
  local d = (((i and i.delay) or 1) % 4) + 1
  local r = tnx.signal.set_delay(e.x, e.y, e.z, d)
  tnx.players.message(e.player, "nordic_circuits.delay", { s = string.format("%.1f", d * 0.2) })
end)

CIRCUIT_GATES = GATES -- recipes.lua
