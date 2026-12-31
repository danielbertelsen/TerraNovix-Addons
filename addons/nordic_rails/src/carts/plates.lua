-- Drivskinner, bremseskinner og signalskinner: flate plater som settes mellom skinnene, i samme blokk som sporet.
-- Ruta (carts/route.lua) finner driv- og bremseplatene den går over, og kjernen melder når vogna passerer dem. Signalplata er en
-- kontaktblokk (C++) som gir signal mens en vogn står på den. Av/på er to blokker, så tilstanden lagres med verdenen.
-- Driv- og bremseplatene og vekseldrevet er mottakere (punkt 776): signal = kjør (drivskinne på, brems av, avgrening).
local M = "nordic_rails:"
local P = {}
local KIND = { -- blokk -> { kind, on, other = blokka den bytter til }
  [M .. "powered_rail"] = { kind = "power", on = true, other = M .. "powered_rail_off" },
  [M .. "powered_rail_off"] = { kind = "power", on = false, other = M .. "powered_rail" },
  [M .. "brake_rail"] = { kind = "brake", on = true, other = M .. "brake_rail_off" },
  [M .. "brake_rail_off"] = { kind = "brake", on = false, other = M .. "brake_rail" },
}
local DETECTOR = M .. "detector_rail"
local MOTOR = M .. "switch_motor"

-- Fast rekkefølge: server og klient må registrere blokkene likt.
local function plate(id, item, extra)
  local d = { id = M .. id, shape = "boxes", hardness = 0.8, sound = "metal", color = "#6c7078", textures = { all = M .. id },
    category = id == item and M .. "carts" or nil, inventory = id ~= item and "none" or nil, drops = { { item = M .. item } },
    boxes = { { 0.28, 0, 0.28, 0.72, 0.12, 0.72 } } }
  for k, v in pairs(extra or {}) do d[k] = v end
  tnx.register_block(d)
end
plate("powered_rail", "powered_rail", { light = 4, emissive = 1.5 })
plate("powered_rail_off", "powered_rail")
plate("brake_rail", "brake_rail")
plate("brake_rail_off", "brake_rail")
plate("detector_rail", "detector_rail", { contact = true })
tnx.register_signal_node({ block = DETECTOR, role = "emitter", channel = "*", max = 15 })
tnx.register_block({ id = MOTOR, hardness = 1.0, sound = "metal", color = "#6c7078", category = M .. "carts", textures = { all = MOTOR } })
for _, id in ipairs({ "powered_rail", "powered_rail_off", "brake_rail", "brake_rail_off", "switch_motor" }) do
  tnx.register_signal_node({ block = M .. id, role = "receiver", channel = "*", max = 15 })
end

function P.changed() end        -- run.lua: ruter må regnes på nytt
function P.released(x, y, z) end -- run.lua: en drivskinne ble slått på, eller en bremseskinne av

-- Plata (som er på) i cella punktet ligger i, eller i den under (en bakke): "power", "brake" eller nil, og cella.
function P.at(x, y, z)
  x, y, z = math.floor(x), math.floor(y), math.floor(z)
  for dy = 0, -1, -1 do
    local k = KIND[tnx.world.get_block(x, y + dy, z)]
    if k then return k.on and k.kind or nil, x, y + dy, z end
  end
end

-- Slår en driv- eller bremseskinne på eller av. Alt som skal styre dem, går gjennom denne (høyreklikk nå, signaler i punkt 776).
function P.set_on(x, y, z, on)
  local k = KIND[tnx.world.get_block(x, y, z)]
  if k and k.on ~= on then tnx.world.set_block(x, y, z, k.other) end
end

-- Bare skiftene teller (av/på), så en plate uten signal kan fortsatt slås av og på med hånda.
tnx.on("signal_changed", function(e)
  local on = e.to > 0
  if on == (e.from > 0) then return end
  local id = tnx.world.get_block(e.x, e.y, e.z)
  local k = KIND[id]
  if id == MOTOR then
    require("carts/rails").set_switch(e.x + 0.5, e.y + 0.5, e.z + 0.5, on)
  elseif k then
    P.set_on(e.x, e.y, e.z, on == (k.kind == "power"))
    -- Den nye blokka starter uten signal: var pulsen kortere enn et nettsteg, kommer det aldri noen «av».
    if on then tnx.timers.after(0.5, "plate_signal", { x = e.x, y = e.y, z = e.z }) end
  end
end)

tnx.on("block_used", function(e)
  local k = KIND[e.block]
  if not k or e.item ~= "" or (e.frame or 0) ~= 0 then return end
  P.set_on(e.x, e.y, e.z, not k.on)
  tnx.players.message(e.player, "nordic_rails." .. k.kind .. (k.on and ".off" or ".on"))
end)

tnx.on("block_changed", function(e)
  if (e.frame or 0) ~= 0 then return end
  local new, old = KIND[e.new], KIND[e.old]
  if new or old then
    P.changed()
    if new and old and new.on == (new.kind == "power") then P.released(e.x, e.y, e.z) end
  end
  if (new and not old or e.new == DETECTOR) and (e.player or 0) ~= 0 then
    local _, off = require("carts/rails").nearest_rail(e.x + 0.5, e.y, e.z + 0.5, 1)
    if not off then tnx.players.message(e.player, "nordic_rails.plate.no_rail") end
  elseif e.new == MOTOR and (e.player or 0) ~= 0 and not require("carts/rails").junction(e.x + 0.5, e.y + 0.5, e.z + 0.5) then
    tnx.players.message(e.player, "nordic_rails.motor.no_switch")
  end
end, { blocks = { M .. "*" } })

-- Signalskinna gir 15 mens minst én vogn står på den, og HOLD sekunder etterpå: signalnettet regnes hvert 0,2 s og kunne ellers
-- gått glipp av en vogn i full fart.
local HOLD = 0.6
local inside = {} -- "x,y,z" -> { vogn -> true }
local function key(e) return e.x .. "," .. e.y .. "," .. e.z end
local function signal(e, level)
  if tnx.world.get_block(e.x, e.y, e.z) == DETECTOR then tnx.signal.set(e.x, e.y, e.z, level) end
end
tnx.on("block_entered", function(e)
  if e.block ~= DETECTOR or e.type ~= M .. "cart" then return end
  local k = key(e)
  inside[k] = inside[k] or {}
  inside[k][e.ref] = true
  signal(e, 15)
end)
tnx.on("block_left", function(e)
  local s = inside[key(e)]
  if not s or not s[e.ref] then return end
  s[e.ref] = nil
  if next(s) then return end
  inside[key(e)] = nil
  tnx.timers.after(HOLD, "detector", { x = e.x, y = e.y, z = e.z })
end)
tnx.on("timer", function(e)
  if e.name == "detector" and not inside[key(e.data)] then signal(e.data, 0) end
  if e.name ~= "plate_signal" then return end
  local d = e.data
  local k, i = KIND[tnx.world.get_block(d.x, d.y, d.z)], tnx.signal.info(d.x, d.y, d.z)
  if k and i and (i.input or 0) == 0 then P.set_on(d.x, d.y, d.z, k.kind ~= "power") end
end)

return P
