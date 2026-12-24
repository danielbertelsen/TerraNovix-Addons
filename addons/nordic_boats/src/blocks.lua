-- Blokkene skrogene er laget av, og de to malene. En båt har baugen mot +x, så rad 1 er venstre side sett forover.
-- Kjernen skjærer bort vannet i hele cellene til rommene og veggene rundt dem, ikke lenger ut: det som ligger under vannlinja
-- og ikke grenser til et rom, må derfor fylle cellen sin (kister inntil et tynt skrog ville vist vann bak plata).
local M = "nordic_boats:"
local B = { HELM = M .. "helm", THWART = M .. "thwart", THWART_SIDE = M .. "thwart_side", STERN = M .. "row_end", ENGINE = M .. "engine", FUEL = M .. "fuel_box", PUMP = M .. "bilge_pump" }

local function block(id, tex, boxes, extra)
  local d = { id = M .. id, hardness = 1.5, density = 550, tool = "axe", sound = "wood", color = "#8a6540", textures = { all = M .. tex }, category = M .. "boats" }
  if boxes then d.shape, d.boxes = "boxes", boxes end
  for k, v in pairs(extra or {}) do d[k] = v end
  tnx.register_block(d)
end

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
block("mast", "rail", { { 0.42, 0, 0.42, 0.58, 1, 0.58 } }, { density = LIGHT })
-- Rorstanden: pulten og rattet står alltid mot baugen, for det er bare én vei en båt har fram.
block("helm", "helm", { { 0.7, 0, 0.1, 1, 0.9, 0.9 }, { 0.62, 0.55, 0.3, 0.7, 0.95, 0.7 } }, { interact = "mod", textures = { all = M .. "deck", west = M .. "helm" } })
block("engine", "engine", { { 0.05, 0, 0.15, 0.95, 0.6, 0.85 }, { 0.2, 0.6, 0.25, 0.8, 0.8, 0.75 }, { 0.05, 0.6, 0.4, 0.15, 1, 0.6 } }, { sound = "metal", color = "#c08a30", density = 4500 })
block("fuel_box", "fuel_box", nil, { sound = "metal", color = "#4a4e56", storage = { slots = 9 } })
block("bilge_pump", "bilge_pump", { { 0.25, 0, 0.25, 0.75, 0.6, 0.75 }, { 0.45, 0.6, 0.45, 0.55, 0.95, 0.55 }, { 0.2, 0.88, 0.45, 0.8, 0.96, 0.55 } }, { sound = "metal", color = "#6a7078", interact = "mod" })

-- Tegn -> blokk. Stor bokstav og tall er dreininger (_rw vest, _rn nord, _re øst for grunnstillingen mot sør).
local ROW = { f = "row_floor", s = "row_side", n = "row_side_rn", a = "row_corner", b = "row_corner_rw", c = "row_corner_rn", d = "row_corner_re",
  e = "row_end_rw", E = "row_end_re", t = "thwart", u = "thwart_side", U = "thwart_side_rn" }
local MOTOR = { h = "hull", b = "hull_corner_rw", c = "hull_corner_rn", s = "rail", n = "rail_rn", w = "rail_rw", e = "rail_re",
  k = "rail_end", K = "rail_end_rw", y = "rail_bow_rw", x = "rail_bow_rn", m = "mast", H = "helm", M = "engine", F = "fuel_box", P = "bilge_pump" }

-- spot: der den som går om bord, havner. rim: ripa over bunnen. draft: hvor dypt tom båt ligger (bare til utsettingen).
-- warn: fribord som gir advarsel. top: høyeste fart i blokker/s.
B.KINDS = {
  rowboat = { palette = ROW, anchor = { 2, 0, 1 }, draft = 1.2, rim = 1.7, warn = 0.25, spot = { 3.5, 1, 1.5 }, helm = B.THWART,
    layers = { { ".fff.", "fffff", ".fff." }, { "anUnb", "e.t.E", "dsusc" } } },
  motorboat = { palette = MOTOR, anchor = { 4, 0, 2 }, draft = 1.15, rim = 2.6, warn = 0.6, spot = { 3.5, 1, 2.5 }, helm = B.HELM,
    layers = {
      { "hhhhhhb..", "hhhhhhhb.", "hhhhhhhh.", "hhhhhhhc.", "hhhhhhc.." },
      { "hhhhhhhb.", "hF.....hb", "hM...H.hh", "hP.....hc", "hhhhhhhc." },
      { "Knnnnnny.", "w.......y", "w......me", "w.......x", "kssssssx." },
      { ".........", ".........", ".......m.", ".........", "........." },
      { ".........", ".........", ".......m.", ".........", "........." },
      { ".........", ".........", ".......m.", ".........", "........." },
    } },
}
B.NAMES = { "rowboat", "motorboat" }
for _, name in ipairs(B.NAMES) do
  local kind, palette = B.KINDS[name], {}
  kind.count = {} -- blokkene i malen: en båt som har akkurat disse, kan tas opp
  for sign, id in pairs(kind.palette) do palette[sign] = M .. id end
  for _, layer in ipairs(kind.layers) do
    for _, row in ipairs(layer) do
      for sign in row:gmatch("[^.]") do kind.count[palette[sign]] = (kind.count[palette[sign]] or 0) + 1 end
    end
  end
  tnx.register_structure({ id = M .. name, anchor = kind.anchor, palette = palette, layers = kind.layers })
  tnx.register_item({ id = M .. name, stack = 1, category = M .. "boats", color = "#8a6540", texture = M .. name })
end
tnx.register_item({ id = M .. "boat_hook", stack = 1, category = M .. "boats", color = "#a07a50", texture = M .. "boat_hook" })

return B
