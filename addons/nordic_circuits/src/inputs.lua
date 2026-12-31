-- Signalinnganger: spak, knapper, trykkplater og snubletråd. Alle er sendere (emitter) som gir 15 til ledningen inntil.
-- Spak og knapp bytter blokk for å vise av/på; nivået settes når den nye blokka står (block_changed), fordi en ny nodeblokk
-- starter med ren tilstand. Trykkplater og snubletråd bruker kontaktblokker (docs/Kontaktblokker.md), som kjernen sjekker i C++.
local U = require("util")
local M = U.M
local C = M .. "circuits"

local function click(x, y, z) tnx.play_sound(M .. "click", x + 0.5, y + 0.5, z + 0.5) end

local function emitter(id) tnx.register_signal_node({ block = id, role = "emitter", channel = "*", max = 15, rotates = true }) end

-- Spak og knapp sitter på veggen, gulvet eller taket spilleren klikker på: baksiden (nord i grunnstillingen) mot flaten.
local LEVER_OFF = { { 0.3, 0.25, 0, 0.7, 0.75, 0.125 }, { 0.44, 0.2, 0.125, 0.56, 0.5, 0.5 } }
local LEVER_ON = { { 0.3, 0.25, 0, 0.7, 0.75, 0.125 }, { 0.44, 0.5, 0.125, 0.56, 0.8, 0.5 } }
for _, v in ipairs({ { "lever", LEVER_OFF, true }, { "lever_on", LEVER_ON, false } }) do
  tnx.register_block({ id = M .. v[1], shape = "boxes", boxes = v[2], rotates = true, up_down = true, hardness = 0.5, sound = "wood",
    color = "#6b5a44", category = C, interact = "mod", placeable = v[3], drops = { { item = M .. "lever" } }, textures = { all = M .. "lever" } })
  emitter(M .. v[1])
end

-- knapp: stein holder 1 s, tre 1,5 s
local BUTTON_TIME = { stone_button = 1.0, wood_button = 1.5 }
for _, b in ipairs({ { "stone_button", "base:stone", "stone" }, { "wood_button", "base:planks_warm", "wood" } }) do
  for _, on in ipairs({ false, true }) do
    tnx.register_block({ id = M .. b[1] .. (on and "_on" or ""), shape = "boxes", rotates = true, up_down = true, hardness = 0.5, sound = b[3],
      boxes = { { 0.35, 0.4, 0, 0.65, 0.6, on and 0.0625 or 0.125 } }, category = C, interact = "mod", placeable = not on,
      drops = { { item = M .. b[1] } }, textures = { all = b[2] } })
    emitter(M .. b[1] .. (on and "_on" or ""))
  end
end

-- trykkplater og snubletråd: hvem som utløser dem
local PLATES = {
  stone_plate = { tex = "base:stone", kinds = { player = true, mob = true, npc = true, ent = true, vehicle = true } },
  wood_plate = { tex = "base:planks_warm", kinds = { player = true, mob = true, npc = true, ent = true, vehicle = true, item = true } },
  tripwire = { tex = M .. "tripwire", kinds = { player = true, mob = true, npc = true, ent = true, vehicle = true } },
}
for id, p in U.sorted(PLATES) do
  local boxes = id == "tripwire" and { { 0, 0.09, 0.47, 1, 0.12, 0.53 }, { 0.47, 0.09, 0, 0.53, 0.12, 1 } }
    or { { 0.0625, 0, 0.0625, 0.9375, 0.0625, 0.9375 } }
  tnx.register_block({ id = M .. id, shape = "boxes", boxes = boxes, hardness = 0.5, contact = true, category = C,
    textures = { all = p.tex }, color = "#8a8a8a" })
  tnx.register_signal_node({ block = M .. id, role = "emitter", channel = "*", max = 15 })
end

-- rotates snur spak og knapp etter blikkretningen; på skrå mot en vegg kunne de da havne på feil side og henge i lufta
local ON_WALL = { n = "", e = "_rw", s = "_rn", w = "_re" }
tnx.on("block_changed", function(e)
  local base, suf = U.split(e.new or "")
  if (base ~= M .. "lever" and base ~= M .. "stone_button" and base ~= M .. "wood_button") or (e.player or 0) <= 0
    or U.split(e.old or "") == base then return end
  local side = U.wall_aimed(e.player, e.x, e.y, e.z)
  if side and ON_WALL[side] ~= suf then tnx.world.set_block(e.x, e.y, e.z, base .. ON_WALL[side]) end
end, { blocks = { "nordic_circuits:*" } })

local function key(e) return e.x .. "," .. e.y .. "," .. e.z end
local inside = {} -- hvem som står på hver plate nå (ref -> true); går tapt ved omstart, og da teller neste kontakt på nytt

tnx.on("block_entered", function(e)
  local p = PLATES[e.block:sub(#M + 1)]
  if not p or e.block:sub(1, #M) ~= M or not p.kinds[e.kind] then return end
  local k = key(e)
  inside[k] = inside[k] or {}
  if next(inside[k]) == nil then
    if e.block ~= M .. "tripwire" then click(e.x, e.y, e.z) end
    tnx.signal.set(e.x, e.y, e.z, 15)
  end
  inside[k][e.ref] = true
end)

tnx.on("block_left", function(e)
  local k = key(e)
  local s = inside[k]
  if not s then return end
  s[e.ref] = nil
  if next(s) == nil then
    inside[k] = nil
    if PLATES[e.block:sub(#M + 1)] then tnx.signal.set(e.x, e.y, e.z, 0) end
  end
end)

tnx.on("block_used", function(e)
  local base, suf = U.split(e.block)
  if base == M .. "lever" or base == M .. "lever_on" or base == M .. "stone_button" or base == M .. "wood_button" then click(e.x, e.y, e.z) end
  if base == M .. "lever" then
    tnx.world.set_block(e.x, e.y, e.z, M .. "lever_on" .. suf)
  elseif base == M .. "lever_on" then
    tnx.world.set_block(e.x, e.y, e.z, M .. "lever" .. suf)
  elseif base == M .. "stone_button" or base == M .. "wood_button" then
    tnx.world.set_block(e.x, e.y, e.z, base .. "_on" .. suf)
  end
end)

tnx.on("block_changed", function(e)
  local base = U.split(e.new or "")
  if base == M .. "lever_on" then
    tnx.signal.set(e.x, e.y, e.z, 15)
  elseif base == M .. "stone_button_on" or base == M .. "wood_button_on" then
    tnx.signal.set(e.x, e.y, e.z, 15)
    tnx.timers.after(BUTTON_TIME[base:sub(#M + 1, -4)], "nc_button", { x = e.x, y = e.y, z = e.z })
  end
end, { blocks = { "nordic_circuits:*" } })

tnx.on("timer", function(e)
  if e.name ~= "nc_button" then return end
  local d = e.data
  local base, suf = U.split(U.block(d.x, d.y, d.z))
  if base == M .. "stone_button_on" or base == M .. "wood_button_on" then
    tnx.world.set_block(d.x, d.y, d.z, base:sub(1, -4) .. suf)
  end
end)
