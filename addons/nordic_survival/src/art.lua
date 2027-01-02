-- Tegningene i bålvinduet (elementet canvas): ilden, gryta som koker, og pilen mot kokt vann.
local M = {}
local W, H = 540, 150
local MID = (W - 360) // 2 -- ilden er tegnet 360 bred og står midt på flaten

local function sheet(id, w, h, back)
  local shapes = {}
  local s = { widget = { type = "canvas", id = id, width = w, height = h, background = back, shapes = shapes } }
  function s.rect(x, y, rw, rh, fill, color) shapes[#shapes + 1] = { kind = "rect", x = x, y = y, w = rw, h = rh, fill = fill, color = color, width = color and 2 or 0 } end
  function s.circle(x, y, r, fill, color) shapes[#shapes + 1] = { kind = "circle", x = x, y = y, r = r, fill = fill, color = color, width = color and 2 or 0 } end
  function s.poly(points, fill, color) shapes[#shapes + 1] = { kind = "poly", points = points, fill = fill, color = color, width = color and 2 or 0 } end
  function s.line(points, color, width) shapes[#shapes + 1] = { kind = "line", points = points, color = color, width = width or 2 } end
  return s
end

local function flame(s, x, y, w, h, lean)
  s.poly({ x - w, y, x - w * 0.5, y - h * 0.5, x + lean, y - h, x + w * 0.4, y - h * 0.55, x + w, y }, "#d6521f")
  s.poly({ x - w * 0.55, y, x - w * 0.2, y - h * 0.35, x + lean * 0.5, y - h * 0.65, x + w * 0.6, y }, "#f59a2c")
  s.poly({ x - w * 0.25, y, x + lean * 0.2, y - h * 0.35, x + w * 0.25, y }, "#ffe08a")
end

-- Flytter alt som tegnes etterpå sidelengs.
local function shift(s, dx)
  local function points(p)
    for i = 1, #p, 2 do p[i] = p[i] + dx end
    return p
  end
  local rect, circle, poly, line = s.rect, s.circle, s.poly, s.line
  function s.rect(x, ...) rect(x + dx, ...) end
  function s.circle(x, ...) circle(x + dx, ...) end
  function s.poly(p, ...) poly(points(p), ...) end
  function s.line(p, ...) line(points(p), ...) end
  return rect
end

local function stones(s, hearth)
  if hearth then -- ildstedet: mur bak og på sidene
    for row = 0, 4 do
      for i = 0, 1 do
        local x = 62 + i * 24 - (row % 2) * 6
        s.rect(x, 30 + row * 20, 22, 18, "#6d727d", "#42454d")
        s.rect(x + 192 + (row % 2) * 12, 30 + row * 20, 22, 18, "#6d727d", "#42454d")
      end
    end
    s.rect(60, 16, 240, 14, "#8a8f9b", "#4c505a")
  else
    for i = 0, 7 do s.circle(110 + i * 20, 132 + (i % 2) * 3, 10, "#62666e", "#3c3f45") end
  end
end

function M.fire(hearth, burning, boiling, percent)
  local s = sheet("art", W, H + 10, "#231e1a")
  local bar = shift(s, MID)
  if burning then
    s.circle(180, 128, 70, "#ff8a2c1c")
    s.circle(180, 132, 44, "#ffb04a26")
  end
  stones(s, hearth)
  s.line({ 132, 136, 226, 110 }, "#4a2e18", 13)
  s.line({ 134, 110, 228, 136 }, "#5c3a1e", 13)
  s.circle(134, 110, 6, "#b98a52", "#4a2e18")
  s.circle(226, 110, 6, "#b98a52", "#4a2e18")
  if burning then
    local function beat(i) return (percent * 7 + i * 13) % 17 end
    local top = boiling and 0.62 or 1 -- flammene slikker under gryta
    for i = 0, 4 do
      local mid = 2 - math.abs(i - 2)
      flame(s, 148 + i * 16, 128, 13 + mid * 3, (36 + mid * 20 + beat(i)) * top, beat(i + 2) - 8)
    end
    for i = 0, 5 do
      local up = (percent * 5 + i * 23) % 70
      s.circle(146 + (i * 31) % 74, 60 - up * 0.6, 2, "#ffc46a")
    end
  else
    s.poly({ 142, 138, 164, 128, 196, 130, 220, 138 }, "#55504c")
    s.line({ 158, 124, 190, 128 }, "#2a2420", 4)
  end
  if boiling then
    s.line({ 120, 12, 240, 12 }, "#6b5a48", 4)
    s.line({ 158, 44, 180, 12, 202, 44 }, "#8a8a90", 2)
    s.poly({ 152, 44, 208, 44, 202, 70, 190, 78, 170, 78, 158, 70 }, "#3a3a3e", "#6c6c74")
    s.rect(148, 40, 64, 7, "#55555c", "#7a7a82")
    for i = 0, 3 do s.circle(162 + i * 12, 38 - (percent * 3 + i * 11) % 20, 3 + (percent + i) % 3, "#dfe8f070") end
  end
  -- det som er igjen av veden som brenner nå
  bar(0, H + 3, W, 6, "#120e0b")
  if burning then bar(0, H + 3, math.max(1, W * (100 - percent) / 100), 6, "#f08030") end
  return s.widget
end

function M.arrow(percent)
  local s = sheet("arrow", 80, 40, "#00000000")
  local shape = { 4, 14, 48, 14, 48, 4, 76, 20, 48, 36, 48, 26, 4, 26 }
  s.poly(shape, "#4a423a")
  if percent > 0 then
    local to = 4 + 72 * percent / 100
    if to <= 48 then s.rect(4, 14, to - 4, 12, "#e7b36a")
    else
      local half = 16 * (76 - to) / 28
      s.poly({ 4, 14, 48, 14, 48, 4, to, 20 - half, to, 20 + half, 48, 36, 48, 26, 4, 26 }, "#e7b36a")
    end
  end
  return s.widget
end

return M
