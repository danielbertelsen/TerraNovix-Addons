-- Blokkene skrogene er laget av, og malene. En båt har baugen mot +x, så rad 1 er venstre side sett forover.
local M = "nordic_boats:"
local B = { HELM = M .. "helm", THWART = M .. "thwart", THWART_SIDE = M .. "thwart_side", STERN = M .. "row_end", ENGINE = M .. "engine", FUEL = M .. "fuel_box", SLIP = M .. "slip", PUMP = M .. "bilge_pump", HARBOR = M .. "harbor_sign", COMPUTER = M .. "steering_computer",
  SAIL = M .. "sail", SAIL_ROLL = M .. "sail_roll", SAIL_LINE = M .. "sail_line", SAILS = {},
  LAMPS = { M .. "lantern", M .. "lantern_red", M .. "lantern_green" } }

local function block(id, tex, boxes, extra)
  local d = { id = M .. id, hardness = 1.5, density = 550, tool = "axe", sound = "wood", color = "#8a6540", textures = { all = M .. tex }, category = M .. "boats" }
  if boxes then d.shape, d.boxes = "boxes", boxes end
  for k, v in pairs(extra or {}) do d[k] = v end
  tnx.register_block(d)
end
B.block = block

-- En kvart kile i fire trinn: full mot +x og +z. `top` er høyden.
local function wedge(top)
  local out = {}
  for i = 0, 3 do out[i + 1] = { 0.75 - i * 0.25, 0, i * 0.25, 1, top, (i + 1) * 0.25 } end
  return out
end
local ROT = { rotates = true, place = "face_away" }

-- Robåt: tynne sider på 0,7, toftene er kasser på 0,45 (over vannlinja).
local T, H, S = 0.12, 0.7, 0.45
local seat = { rotates = true, place = "face_away", interact = "mod", textures = { all = M .. "row_wood", top = M .. "row_seat" } }
block("row_floor", "row_wood", { { 0, 0.4, 0, 1, 1, 1 } })
block("row_side", "row_wood", { { 0, 0, 1 - T, 1, H, 1 } }, ROT)
block("row_corner", "row_wood", wedge(H), ROT)
block("row_end", "row_wood", { { 0, 0, 1 - T, 1, H, 1 }, { 0, 0, 0, 1, S, 1 - T } }, seat)
block("thwart", "row_seat", { { 0, 0, 0, 1, S, 1 } }, { interact = "mod" })
block("thwart_side", "row_wood", { { 0, 0, 1 - T, 1, H, 1 }, { 0, 0, 0, 1, S, 1 - T } }, seat)

-- Motorbåt: massivt skrog man kan gå på, og en lav rekke ytterst på dekket.
local LIGHT = 440 -- kg per blokk: tom båt ligger så høyt at den bærer ca. 45 blokker før den synker, men dypt nok til at et hull i bunnen lekker
local hull = { density = LIGHT, textures = { all = M .. "hull", top = M .. "deck" } }
block("hull", "hull", nil, hull)
block("hull_corner", "hull", wedge(1), { rotates = true, place = "face_away", density = LIGHT, textures = hull.textures })
local RAIL = { rotates = true, place = "face_away", density = LIGHT }
local R1, R2 = 0.45, 0.55 -- rekka: stolpe og håndlist
block("rail", "rail", { { 0, 0, 0.88, 1, 0.12, 1 }, { 0.44, 0.12, 0.9, 0.56, R1, 1 }, { 0, R1, 0.86, 1, R2, 1 } }, RAIL)
block("rail_end", "rail", { { 0, 0, 0.88, 1, 0.12, 1 }, { 0, R1, 0.86, 1, R2, 1 }, { 0, 0, 0, 0.12, 0.12, 0.88 }, { 0, R1, 0, 0.14, R2, 0.86 }, { 0, 0.12, 0.88, 0.12, R1, 1 } }, RAIL)
local bow = {}
for i = 0, 3 do bow[i + 1] = { 0.75 - i * 0.25, R1, i * 0.25, 1 - i * 0.25, R2, (i + 1) * 0.25 } end
for i = 0, 3 do bow[i + 5] = { 0.75 - i * 0.25, 0, i * 0.25, 1 - i * 0.25, 0.12, (i + 1) * 0.25 } end
block("rail_bow", "rail", bow, RAIL)
block("mast", "rail", { { 0.42, 0, 0.42, 0.58, 1, 0.58 } }, { density = 150 })
-- Seilet: duken henger litt til siden for midten, så den bytter side av masta når blokka snus (sails.lua). Nede er det en rull eller et tau.
local function sail(id, boxes, extra)
  local d = { sound = "grass", tool = "shears", hardness = 0.5, density = 20, color = "#d8cdb4", rotates = true, place = "face_away", interact = "mod" }
  for k, v in pairs(extra or {}) do d[k] = v end
  block(id, "sail", boxes, d)
  for _, way in ipairs({ "", "_rw", "_rn", "_re" }) do B.SAILS[#B.SAILS + 1] = M .. id .. way end
end
sail("sail", { { 0, 0, 0.62, 1, 1, 0.68 } })
sail("sail_roll", { { 0, 0.02, 0.38, 1, 0.26, 0.62 } }, { drops = B.SAIL, inventory = "none" })
sail("sail_line", { { 0.48, 0, 0.48, 0.52, 1, 0.52 } }, { drops = B.SAIL, inventory = "none" })
-- Rorstanden: pulten og rattet står mot baugen, også i en båt spilleren har bygd selv (own.lua). I malene er det `helm_re`.
block("helm", "helm", { { 0.1, 0, 0.7, 0.9, 0.9, 1 }, { 0.3, 0.55, 0.62, 0.7, 0.95, 0.7 } }, { rotates = true, place = "face_away", interact = "mod", textures = { all = M .. "deck", back = M .. "helm" } })
block("engine", "engine", { { 0.05, 0, 0.15, 0.95, 0.6, 0.85 }, { 0.2, 0.6, 0.25, 0.8, 0.8, 0.75 }, { 0.05, 0.6, 0.4, 0.15, 1, 0.6 } }, { sound = "metal", color = "#c08a30", density = 4500 })
block("fuel_box", "fuel_box", nil, { sound = "metal", color = "#4a4e56", storage = { slots = 9 } })
block("bilge_pump", "bilge_pump", { { 0.25, 0, 0.25, 0.75, 0.6, 0.75 }, { 0.45, 0.6, 0.45, 0.55, 0.95, 0.55 }, { 0.2, 0.88, 0.45, 0.8, 0.96, 0.55 } }, { sound = "metal", color = "#6a7078", interact = "mod" })

-- Beddingen båten bygges på: den blir aldri med i skroget.
block("slip", "row_wood", { { 0, 0, 0.1, 1, 1, 0.35 }, { 0, 0, 0.65, 1, 1, 0.9 }, { 0.35, 0.3, 0, 0.65, 0.7, 1 } })

-- Havneskiltet på kaia, og computeren som seiler mellom dem (harbors.lua og auto.lua).
block("harbor_sign", "harbor_sign", { { 0.44, 0, 0.44, 0.56, 0.4, 0.56 }, { 0, 0.4, 0.42, 1, 1, 0.58 } }, { rotates = true, interact = "mod" })
block("steering_computer", "steering_computer", nil, { rotates = true, interact = "mod", sound = "metal", color = "#33363c", textures = { all = M .. "lantern_cap", front = M .. "steering_computer" } })

-- Styrehuset, og lanternene. En lanterne er tent eller slukket (`_off`): et klikk på én bytter alle om bord (lights.lua).
local THIN = 150 -- tynne vegger, så båten ikke blir tung i toppen og krenger
block("cabin", "cabin", nil, { density = THIN })
block("cabin_window", "cabin_window", nil, { density = THIN, sound = "glass", transparent = "blend" })
local LAMP = { { 0.3, 0, 0.3, 0.7, 0.08, 0.7 }, { 0.35, 0.08, 0.35, 0.65, 0.5, 0.65 }, { 0.3, 0.5, 0.3, 0.7, 0.6, 0.7 } }
for i, id in ipairs({ "lantern", "lantern_red", "lantern_green" }) do
  local tex = { all = M .. id, top = M .. "lantern_cap", bottom = M .. "lantern_cap" }
  block(id, id, LAMP, { sound = "metal", density = LIGHT, interact = "mod", light = i == 1 and 13 or 7, emissive = 3, textures = tex })
  block(id .. "_off", id, LAMP, { sound = "metal", density = LIGHT, interact = "mod", drops = M .. id, inventory = "none", textures = tex })
end

-- Tegn -> blokk. Med kolon er det en blokk fra base. Stor bokstav og tall er dreininger (_rw vest, _rn nord, _re øst for grunnstillingen mot sør).
local ROW = { f = "row_floor", s = "row_side", n = "row_side_rn", a = "row_corner", b = "row_corner_rw", c = "row_corner_rn", d = "row_corner_re",
  e = "row_end_rw", E = "row_end_re", t = "thwart", u = "thwart_side", U = "thwart_side_rn" }
local MOTOR = { h = "hull", b = "hull_corner_rw", c = "hull_corner_rn", s = "rail", n = "rail_rn", w = "rail_rw", e = "rail_re",
  k = "rail_end", K = "rail_end_rw", y = "rail_bow_rw", x = "rail_bow_rn", m = "mast", H = "helm_re", M = "engine", F = "fuel_box", P = "bilge_pump",
  C = "cabin", G = "cabin_window", L = "base:ladder_e", l = "base:ladder_w", V = "sail", O = "lantern", W = "lantern_off", R = "lantern_red_off", N = "lantern_green_off" }

-- spot: der den som går om bord, havner. rim: ripa over bunnen. draft: hvor dypt tom båt ligger (bare til utsettingen).
-- warn: fribord som gir advarsel. top: høyeste fart i blokker/s, turn: grader/s. awash: fribord der den går ned (standard -0,2). ballast: kg i kjølen, så tom båt ligger over 1 dypt.
B.KINDS = {
  rowboat = { palette = ROW, anchor = { 2, 0, 1 }, draft = 1.2, rim = 1.7, warn = 0.25, spot = { 3.5, 1, 1.5 },
    layers = { { ".fff.", "fffff", ".fff." }, { "anUnb", "e.t.E", "dsusc" } } },
  motorboat = { palette = MOTOR, anchor = { 4, 0, 2 }, draft = 1.15, rim = 2.6, warn = 0.6, spot = { 3.5, 1, 2.5 }, top = 11, turn = 38,
    layers = {
      { "hhhhhhb..", "hhhhhhhb.", "hhhhhhhh.", "hhhhhhhc.", "hhhhhhc.." },
      { "hhhhhhhb.", "hF.....hb", "hM...H.hh", "hP.....hc", "hhhhhhhc." },
      { "Knnnnnny.", "w.......y", "w......me", "w.......x", "kssssssx." },
      { ".........", ".........", ".......m.", ".........", "........." },
      { ".........", ".........", ".......m.", ".........", "........." },
      { ".........", ".........", ".......W.", ".........", "........." },
    } },
  -- Seilbåt: samme skrog som motorbåten uten motor, med storseil bak masta og fokk foran.
  sailboat = { palette = MOTOR, anchor = { 4, 0, 2 }, draft = 1.15, rim = 2.6, warn = 0.6, spot = { 3.5, 1, 1.5 }, top = 9, turn = 38,
    layers = {
      { "hhhhhhb..", "hhhhhhhb.", "hhhhhhhh.", "hhhhhhhc.", "hhhhhhc.." },
      { "hhhhhhhb.", "h......hb", "h.H..m.hh", "hP.....hc", "hhhhhhhc." },
      { "Knnnnnny.", "w.......y", "w....m..e", "w.......x", "kssssssx." },
      { ".........", ".........", ".....m...", ".........", "........." },
      { ".........", ".........", ".VVVVmVVV", ".........", "........." },
      { ".........", ".........", ".VVVVmVV.", ".........", "........." },
      { ".........", ".........", ".VVVVmVV.", ".........", "........." },
      { ".........", ".........", ".VVVVmV..", ".........", "........." },
      { ".........", ".........", "..VVVm...", ".........", "........." },
      { ".........", ".........", ".....W...", ".........", "........." },
    } },
  -- Skøyte: maskinrom under styrehuset (med tent lanterne, for det er bekmørkt der), et skott, og et lasterom med åpen luke foran.
  cutter = { palette = MOTOR, anchor = { 7, 0, 3 }, draft = 1.5, rim = 3.6, warn = 0.7, spot = { 2.5, 3, 3.5 }, top = 10, turn = 24, awash = 0.5,
    layers = {
      { "hhhhhhhhhhb....", "hhhhhhhhhhhb...", "hhhhhhhhhhhhb..", "hhhhhhhhhhhhhh.", "hhhhhhhhhhhhc..", "hhhhhhhhhhhc...", "hhhhhhhhhhc...." },
      { "hhhhhhhhhhhb...", "h...Oh.....hb..", "hFM..h.....hhb.", "h....h.....hhhh", "hFM.Lh....lhhc.", "h..P.h.....hc..", "hhhhhhhhhhhc..." },
      { "hhhhhhhhhhhb...", "hhhhhhhhhhhhb..", "hhhhhh.....hhb.", "hhhhhh.....hhhh", "hhhhLh....lhhc.", "hhhhhhhhhhhhc..", "hhhhhhhhhhhc..." },
      { "Knnnnnnnnnny...", "wCCCCC......y..", "wC...C.......y.", "w...HC......m.e", "wC...C.......x.", "wCCCCC......x..", "kssssssssssx..." },
      { "...............", ".CGGGC.........", ".G...G.........", ".....G......m..", ".G...G.........", ".CGGGC.........", "..............." },
      { "...............", ".CCCCC.........", ".CCCCC.........", ".CCCCC......m..", ".CCCCC.........", ".CCCCC.........", "..............." },
      { "...............", ".....R.........", "...............", "............m..", "...............", ".....N.........", "..............." },
      { "...............", "...............", "...............", "............W..", "...............", "...............", "..............." },
    } },
  -- Lekter: to åpne lasterom og ingen motor. Den slepes.
  barge = { palette = MOTOR, anchor = { 6, 0, 3 }, draft = 1.15, rim = 3, warn = 0.6, spot = { 6.5, 3, 3.5 }, ballast = 20000,
    layers = {
      { "hhhhhhhhhhhb.", "hhhhhhhhhhhhh", "hhhhhhhhhhhhh", "hhhhhhhhhhhhh", "hhhhhhhhhhhhh", "hhhhhhhhhhhhh", "hhhhhhhhhhhc." },
      { "hhhhhhhhhhhb.", "h.....h.....h", "h.....h.....h", "hl....hl....h", "h.....h.....h", "hP....h.....h", "hhhhhhhhhhhc." },
      { "hhhhhhhhhhhb.", "h.....h.....h", "h.....h.....h", "hl....hl....h", "h.....h.....h", "h.....h.....h", "hhhhhhhhhhhc." },
      { ".............", "W............", ".............", ".............", ".............", ".............", "............." },
    } },
}
B.NAMES = { "rowboat", "sailboat", "motorboat", "cutter", "barge" }
function B.turned(id) return (id:gsub("_r[wne]$", "")) end -- uten dreiningen
function B.sail(id) return id:find("^nordic_boats:sail") ~= nil end
-- En lanterne teller likt om den er tent eller slukket, og et seil om det er oppe eller nede.
function B.plain(id) return B.sail(id) and B.SAIL or (id:gsub("_off$", "")) end
for _, name in ipairs(B.NAMES) do
  local kind, palette = B.KINDS[name], {}
  kind.count = {} -- blokkene i malen: en båt som har akkurat disse, kan tas opp
  for sign, id in pairs(kind.palette) do palette[sign] = id:find(":") and id or M .. id end
  for _, layer in ipairs(kind.layers) do
    for _, row in ipairs(layer) do
      for sign in row:gmatch("[^.]") do local id = B.plain(palette[sign]) kind.count[id] = (kind.count[id] or 0) + 1 end
    end
  end
  tnx.register_structure({ id = M .. name, anchor = kind.anchor, palette = palette, layers = kind.layers })
  tnx.register_item({ id = M .. name, stack = 1, category = M .. "boats", color = "#8a6540", texture = M .. name })
end
tnx.register_item({ id = M .. "boat_hook", stack = 1, category = M .. "boats", color = "#a07a50", texture = M .. "boat_hook" })
tnx.register_item({ id = M .. "rope", stack = 16, category = M .. "boats", color = "#c8b088", texture = M .. "rope" })

return B
