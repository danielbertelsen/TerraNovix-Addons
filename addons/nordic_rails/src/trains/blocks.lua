-- Blokkene understellet og boggiene er laget av, og førersetet spilleren bygger inn selv.
-- En vogn har nesa mot +x. Alt er skrevet for den retningen.
local M = "nordic_rails:"
local B = { DRIVEN = M .. "bogie_motor", IDLE = M .. "bogie_bolster", COUPLER = M .. "coupler", SEAT = M .. "driver_seat", STAKE = M .. "stake", EXHAUST = M .. "exhaust", FUEL = M .. "fuel_box", STATION = M .. "station", COMPUTER = M .. "train_computer", CABINET = M .. "feeder_cabinet", HOUSING = M .. "feeder_housing", ELECTRIC = M .. "electric_motor", HATCH = M .. "cargo_hatch",
  BORE = M .. "tunnel_borer", CONTROL = M .. "bore_control", BORE_TRACKS = M .. "bore_tracks", LINING = M .. "tunnel_lining", LINING_SLAB = M .. "tunnel_lining_slab" }
B.LENGTHS = { 7, 11, 15 }
B.AXLE = { [7] = 2, [11] = 3, [15] = 5 } -- fra midten av vogna til midten av boggien

-- `density` 250 kg per blokk: et tomt understell på 15 blokker veier ca. 30 tonn med boggier. Det spilleren bygger, veier 1500 per blokk.
local function block(id, tex, boxes, extra)
  local d = { id = M .. id, hardness = 1.5, density = 250, sound = "metal", color = "#5c6068", textures = { all = M .. tex } }
  if boxes then d.shape, d.boxes = "boxes", boxes end
  for k, v in pairs(extra or {}) do d[k] = v end
  tnx.register_block(d)
end

block("deck", "deck")
block("coupler", "coupler")
block("stake", "frame", { { 0.4, 0, 0.4, 0.6, 1, 0.6 } })
block("step", "frame", { { 0, 0.05, 0.1, 1, 0.15, 0.9 }, { 0, 0.8, 0.1, 1, 0.9, 0.9 }, { 0, 0.05, 0.1, 0.1, 1, 0.9 }, { 0.9, 0.05, 0.1, 1, 1, 0.9 } })
-- Setet har pulten mot sør og settes med pulten dit spilleren ser. `interact`: klikket er addonens, så ingen blokk settes mot det.
block("driver_seat", "driver_seat", {
  { 0.2, 0, 0.05, 0.8, 0.4, 0.55 }, { 0.2, 0.4, 0, 0.8, 1, 0.1 },
  { 0.05, 0, 0.8, 0.95, 0.75, 1 }, { 0.05, 0.7, 0.7, 0.95, 0.8, 1 },
}, { category = M .. "trains", rotates = true, place = "face_away", interact = "mod" })
-- Dreiningen av setet -> hvor det vender i vogna (x, z).
B.SEAT_FACING = { [B.SEAT] = { 0, 1 }, [B.SEAT .. "_rw"] = { -1, 0 }, [B.SEAT .. "_rn"] = { 0, -1 }, [B.SEAT .. "_re"] = { 1, 0 } }

-- Brenselkasse: en kiste med 9 plasser. Motoren tar kull, stokker, planker og kvist fra den (power.lua).
block("fuel_box", "fuel_box", nil, { category = M .. "trains", storage = { slots = 9 } })

-- Eksosrør: ryker når toget har fører og drivboggi (effects.lua).
block("exhaust", "exhaust", { { 0.3, 0, 0.3, 0.7, 0.85, 0.7 }, { 0.22, 0.85, 0.22, 0.78, 1, 0.78 } }, { category = M .. "trains" })

block("station", "station", { { 0.44, 0, 0.44, 0.56, 0.4, 0.56 }, { 0, 0.4, 0.42, 1, 1, 0.58 } }, { category = M .. "trains", rotates = true, interact = "mod" })
block("train_computer", "train_computer", nil, { category = M .. "trains", rotates = true, interact = "mod", textures = { all = M .. "frame", front = M .. "train_computer" } })

-- Strøm (electric.lua): matestasjonen står ved sporet, elmotoren om bord. Klemma på taket er fra Nordic Power.
B.POWERED = tnx.mods.is_loaded("nordic_power")
if B.POWERED then
  block("feeder_cabinet", "feeder_cabinet", nil, { category = M .. "trains", interact = "mod" })
  block("feeder_housing", "feeder_housing", nil, { category = M .. "trains" })
  block("electric_motor", "electric_motor", nil, { category = M .. "trains" })
end

-- Tynne vegger: plata står i ytterkanten av blokka, på den siden spilleren ser mot, så rommet inni mister ikke en hel blokk.
-- Hjørnet har plater foran og til høyre. Fargen er en `tint` over den samme grå teksturen.
local THIN = 0.12
B.PAINT = { "red", "green", "cream" }
local COLORS = { red = "#a8382c", green = "#2f5d46", cream = "#e6d9b4" }
for _, name in ipairs(B.PAINT) do
  local color = COLORS[name]
  local wall = { transparent = "none", textures = { all = M .. "wagon_wall" }, tint = color }
  local plate = { category = M .. "trains", rotates = true, place = "face_away", color = color, tint = color }
  block("wagon_wall_" .. name, "wagon_wall", { { 0, 0, 1 - THIN, 1, 1, 1 } }, plate)
  block("wagon_corner_" .. name, "wagon_wall", { { 0, 0, 1 - THIN, 1, 1, 1 }, { 0, 0, 0, THIN, 1, 1 - THIN } }, plate)
  block("wagon_window_" .. name, "wagon_glass", { { 0, 0, 1 - THIN, 1, 0.1, 1 }, { 0, 0.9, 1 - THIN, 1, 1, 1 }, { 0, 0.1, 0.92, 1, 0.9, 0.96 } }, {
    category = M .. "trains", rotates = true, place = "face_away", color = color, transparent = "blend", tint = "#cfe8f060", sound = "glass", seal = "full", box_looks = { wall, wall, {} } })
  block("wagon_door_" .. name, "wagon_wall", nil, { category = M .. "trains", color = color, tint = color, door = { thickness = THIN, height = 2 },
    textures_upper = { all = M .. "wagon_door" } })
end
block("wagon_roof", "frame", { { 0, 0, 0, 1, THIN, 1 } }, { category = M .. "trains" })

-- Boggi: 3 x 3 blokker, hjulene står på skinnene (0,75 fra midten; `wheelset.glb` dekker dem når de snurrer), akslene i første og siste rad.
local function wheel(z1, z2, rod1, rod2, side1, side2)
  return { { 0.14, 0.24, z1, 0.86, 0.56, z2 }, { 0.22, 0.12, z1, 0.78, 0.68, z2 }, { 0.34, 0.04, z1, 0.66, 0.76, z2 },
    { 0.44, 0.34, rod1, 0.56, 0.46, rod2 }, { 0, 0.35, side1, 1, 0.6, side2 } }
end
block("bogie_wheel_l", "frame", wheel(0.66, 0.84, 0.3, 1, 0.3, 0.45))
block("bogie_wheel_r", "frame", wheel(0.16, 0.34, 0, 0.7, 0.55, 0.7))
block("bogie_axle", "frame", { { 0.44, 0.34, 0, 0.56, 0.46, 1 } })
block("bogie_side_l", "frame", { { 0, 0.35, 0.3, 1, 0.6, 0.45 }, { 0.35, 0.6, 0.3, 0.65, 0.75, 1 } })
block("bogie_side_r", "frame", { { 0, 0.35, 0.55, 1, 0.6, 0.7 }, { 0.35, 0.6, 0, 0.65, 0.75, 0.7 } })
block("bogie_bolster", "frame", { { 0.35, 0.5, 0, 0.65, 0.75, 1 }, { 0.3, 0.75, 0.3, 0.7, 1, 0.7 } })
block("bogie_motor", "motor", { { 0, 0.15, 0.05, 1, 0.75, 0.95 }, { 0.3, 0.75, 0.3, 0.7, 1, 0.7 } })

tnx.register_structure({ id = M .. "bogie", anchor = { 1, 0, 1 },
  palette = { l = M .. "bogie_wheel_l", r = M .. "bogie_wheel_r", a = M .. "bogie_axle", s = M .. "bogie_side_l", t = M .. "bogie_side_r", b = B.IDLE },
  layers = { { "lsl", "aba", "rtr" } } })

-- Understell: stigtrinn på siden, dekk, og runger i hjørnene som gir lasteprofilen (5 bred, 4 høy over dekket). Kjernen
-- låser boksen til kjøretøyet når det settes ut, så rungene må stå der fra starten; spilleren kan ta dem bort etterpå.
for _, n in ipairs(B.LENGTHS) do
  local half = (n - 1) // 2
  local step = string.rep(".", half) .. "s" .. string.rep(".", half)
  local none, deck = string.rep(".", n), string.rep("d", n)
  local edge = string.rep("d", half) .. "." .. string.rep("d", half) -- åpning over trinnet, så man kommer opp
  local ends, posts = "c" .. string.rep("d", n - 2) .. "c", "p" .. string.rep(".", n - 2) .. "p"
  local layers = { { step, none, none, none, step }, { edge, deck, ends, deck, edge } }
  for h = 3, 6 do layers[h] = { posts, none, none, none, posts } end
  tnx.register_structure({ id = M .. "frame_" .. n, anchor = { half, 0, 2 },
    palette = { s = M .. "step", d = M .. "deck", c = M .. "coupler", p = B.STAKE }, layers = layers })
  tnx.register_item({ id = M .. "frame_" .. n, stack = 8, category = M .. "trains", color = "#5c6068", texture = M .. "frame_" .. n })
end
B.FRAME_BLOCKS = {}
for _, n in ipairs({ "step", "deck", "coupler", "stake" }) do B.FRAME_BLOCKS[M .. n] = true end
tnx.register_item({ id = M .. "drive_bogie", stack = 8, category = M .. "trains", color = "#c08a30", texture = M .. "drive_bogie" })

-- Tunnelboren (bore.lua): et understell på 11 med borhode foran, motor, og styreskap, brenselkasse, skinnekasse og binge mot dekket
-- bak. De faste delene kan ikke hugges løs; boren tas opp hel med skinnetanga.
local fixed = { hardness = -1 }
block("bore_head", "bore_head", nil, fixed)
block("bore_hull", "motor", nil, fixed)
block("bore_control", "frame", nil, { hardness = -1, interact = "mod", textures = { all = M .. "frame", west = M .. "bore_control" } })
block("bore_bin", "bore_bin", nil, fixed)
tnx.register_grid_node({ block = M .. "bore_bin", resource = "tnx:items", role = "storage", rate = 64, capacity = 512, slots = 8 })
block("bore_tracks", "bore_tracks", nil, { hardness = -1, storage = { slots = 9 } })
block("tunnel_lining", "tunnel_lining", nil, { density = 1500, sound = "stone", color = "#8d9094", drops = {} })
block("tunnel_lining_slab", "tunnel_lining", { { 0, 0, 0, 1, 0.5, 1 } }, { density = 1500, sound = "stone", color = "#8d9094", drops = {} })
B.BORE_BLOCKS = { [B.FUEL] = "holds", [B.BORE_TRACKS] = "holds", [M .. "bore_bin"] = true, [B.CONTROL] = true, [M .. "bore_head"] = true, [M .. "bore_hull"] = true }

local walk, hull = "..........H", ".......hhhH"
tnx.register_structure({ id = B.BORE, anchor = { 5, 0, 2 },
  palette = { s = M .. "step", d = M .. "deck", c = M .. "coupler", H = M .. "bore_head", h = M .. "bore_hull", K = B.CONTROL, F = B.FUEL, T = B.BORE_TRACKS, B = M .. "bore_bin" },
  layers = {
    { ".....s.....", "...........", "...........", "...........", ".....s....." },
    { "ddddd.ddddd", "ddddddddddd", "cdddddddddc", "ddddddddddd", "ddddd.ddddd" },
    { walk, "......FhhhH", "......KhhhH", "......ThhhH", walk },
    { walk, hull, "......BhhhH", hull, walk },
    { walk, hull, hull, hull, walk },
    { walk, walk, walk, walk, walk },
  } })
tnx.register_item({ id = B.BORE, stack = 1, category = M .. "trains", color = "#c08a30", texture = M .. "tunnel_borer" })

return B
