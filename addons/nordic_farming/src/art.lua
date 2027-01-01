-- Tegningene i vinduene (elementet canvas): kverna som går rundt, kjelen som koker, fisken i røyken og cellene i bikuba.
local M = {}
local W, H = 500, 142
local BACK = "#231e1a"

local function sheet(id, w, h)
  local shapes = {}
  local s = { widget = { type = "canvas", id = id, width = w, height = h, background = BACK, shapes = shapes } }
  function s.rect(x, y, rw, rh, fill, color) shapes[#shapes + 1] = { kind = "rect", x = x, y = y, w = rw, h = rh, fill = fill, color = color, width = color and 2 or 0 } end
  function s.circle(x, y, r, fill, color) shapes[#shapes + 1] = { kind = "circle", x = x, y = y, r = r, fill = fill, color = color, width = color and 2 or 0 } end
  function s.poly(points, fill, color) shapes[#shapes + 1] = { kind = "poly", points = points, fill = fill, color = color, width = color and 2 or 0 } end
  function s.line(points, color, width) shapes[#shapes + 1] = { kind = "line", points = points, color = color, width = width or 2 } end
  return s
end

local function flames(s, x, y, percent)
  for i = 0, 3 do
    local h = 16 + (percent * 7 + i * 11) % 12
    s.poly({ x + i * 24, y, x + 10 + i * 24, y - h, x + 20 + i * 24, y }, "#e0602a")
    s.poly({ x + 5 + i * 24, y, x + 10 + i * 24, y - h * 0.55, x + 15 + i * 24, y }, "#ffc04a")
  end
end

local function smoke(s, x, y, percent)
  for i = 0, 3 do
    local up = (percent * 2 + i * 12) % 48
    s.circle(x + i * 26 + (up % 9), y - up * 0.7, 5 + up / 8, "#cfc8c030")
  end
end

local draw = {}

function draw.quern(s, percent, on)
  s.rect(170, 118, 160, 14, "#5a3a20")
  s.poly({ 160, 84, 340, 84, 332, 118, 168, 118 }, "#6e6e6a", "#4a4a46")
  s.poly({ 172, 58, 328, 58, 336, 82, 164, 82 }, "#8f8f88", "#5a5a56")
  s.rect(238, 48, 24, 10, "#2a2622")
  local a = percent / 100 * 2 * math.pi
  local hx = 250 + math.cos(a) * 66
  for i = 0, 2 do -- riller i steinen som følger rundt
    local x = 250 + math.cos(a + i * 2.1) * 74
    s.line({ x, 60, x + (x - 250) * 0.07, 80 }, "#6e6e6a", 3)
  end
  s.rect(hx - 4, 22, 8, 38, "#a8784a", "#5a3a20")
  if on then
    for i = 0, 5 do s.rect(150 - (i * 3) % 7, 100 + (percent * 3 + i * 9) % 34, 5, 3, "#f0e8d0") end
    s.poly({ 124, 140, 150, 140 - percent * 0.14, 172, 140 }, "#f0e8d0")
  end
end

function draw.kitchen(s, percent, on)
  s.line({ 250, 0, 250, 26 }, "#6b5a48", 4)
  s.line({ 188, 60, 208, 30, 250, 24, 292, 30, 312, 60 }, "#8a8a90", 4)
  s.poly({ 180, 58, 320, 58, 324, 84, 306, 112, 194, 112, 176, 84 }, "#3a3a3e", "#5c5c62")
  s.rect(174, 52, 152, 10, "#4c4c52", "#6c6c74")
  s.rect(190, 134, 120, 8, "#5a3a20")
  if on then
    s.rect(184, 48, 132, 6, "#c8a060")
    for i = 0, 4 do s.circle(198 + i * 26, 48 - (percent + i * 3) % 5, 3 + (percent + i * 5) % 4, "#e0bc7c") end
    flames(s, 200, 136, percent)
    smoke(s, 208, 40, percent)
  end
end

function draw.smokehouse(s, percent, on)
  s.poly({ 170, 26, 250, 2, 330, 26 }, "#4a3220", "#2e1e12")
  s.rect(182, 26, 136, 116, "#6a4a32", "#3e2a1a")
  s.rect(194, 36, 112, 98, "#1c1410")
  s.line({ 196, 46, 304, 46 }, "#a8784a", 3)
  -- fisken går fra sølvgrå til gyllenbrun
  local t = on and percent / 100 or 0
  local fish = string.format("#%02x%02x%02x", math.floor(159 - 5 * t), math.floor(180 - 74 * t), math.floor(196 - 138 * t))
  for i = 0, 2 do
    local x = 216 + i * 34
    s.line({ x, 46, x, 54 }, "#d8d0b0", 1)
    s.poly({ x - 6, 54, x + 6, 54, x, 62 }, fish)
    s.poly({ x, 58, x + 9, 74, x + 5, 92, x, 98, x - 5, 92, x - 9, 74 }, fish)
  end
  if on then
    s.rect(204, 128, 92, 6, "#e0602a")
    smoke(s, 208, 124, percent)
    smoke(s, 212, 28, percent)
  end
end

function draw.composter(s, percent, on)
  for i = 0, 4 do s.rect(176, 50 + i * 18, 148, 14, "#6a4a32", "#3e2a1a") end
  s.rect(184, 36, 132, 16, "#3a4a22")
  for i = 0, 6 do s.circle(194 + i * 19, 40 + (i * 5 + (on and percent or 0)) % 9, 6, i % 2 == 0 and "#6fa84a" or "#8a6a3a") end
  -- mørk mold som vokser nedenfra
  if on then s.rect(186, 138 - percent * 0.8, 128, percent * 0.8, "#2a1e12c0") end
end

function draw.loom(s, percent, on)
  s.rect(170, 10, 10, 132, "#a8784a", "#5a3a20")
  s.rect(320, 10, 10, 132, "#a8784a", "#5a3a20")
  s.rect(170, 10, 160, 10, "#8a6230")
  for i = 0, 12 do s.line({ 188 + i * 10, 20, 188 + i * 10, 128 }, "#d8d0b0", 1) end
  local cloth = on and percent or 0
  if cloth > 0 then s.rect(186, 128 - cloth * 0.9, 128, cloth * 0.9, "#e8e0c4", "#c8bc96") end
  s.rect(182 + (on and percent * 5 % 100 or 0), 124 - cloth * 0.9, 30, 7, "#5a3a20")
  s.rect(176, 128, 148, 10, "#8a6230")
end

function draw.drying_rack(s, percent, on)
  s.rect(166, 14, 8, 128, "#a8784a", "#5a3a20")
  s.rect(326, 14, 8, 128, "#a8784a", "#5a3a20")
  s.rect(160, 20, 180, 10, "#8a6230")
  -- det som henger, krymper og mørkner mens det tørker
  local t = on and percent / 100 or 0
  local col = string.format("#%02x%02x%02x", math.floor(176 - 40 * t), math.floor(170 - 78 * t), math.floor(160 - 100 * t))
  local w = 10 - 4 * t
  for i = 0, 4 do
    local x = 192 + i * 29
    s.line({ x, 30, x, 42 }, "#d8d0b0", 1)
    s.poly({ x - w / 2, 42, x + w / 2, 42, x + w, 66, x + w / 2, 104, x, 110, x - w / 2, 104, x - w, 66 }, col)
  end
  if on then for i = 0, 3 do s.line({ 120 + (percent * 3 + i * 17) % 40, 40 + i * 24, 150 + (percent * 3 + i * 17) % 40, 40 + i * 24 }, "#dfe8f060", 2) end end
end

function draw.mead_barrel(s, percent, on)
  s.poly({ 198, 24, 302, 24, 322, 70, 302, 132, 198, 132, 178, 70 }, "#8a5a30", "#3e2a1a")
  for _, y in ipairs({ 40, 104 }) do s.rect(188, y, 124, 7, "#4c4c52") end
  s.circle(250, 78, 10, "#3a2612", "#dcb468")
  if on then
    for i = 0, 5 do
      local up = (percent * 3 + i * 9) % 40
      s.circle(220 + i * 12, 24 - up * 0.5, 2 + up / 14, "#f0d89080")
    end
  end
end

-- Framdriften som en stolpe nederst.
function M.draw(name, percent, on)
  local s = sheet("art", W, H + 14)
  draw[name](s, percent, on)
  s.rect(0, H + 4, W, 8, "#1a1410")
  if percent > 0 then s.rect(0, H + 4, W * percent / 100, 8, "#e7b36a") end
  return s.widget
end

-- Bikuba: 16 celler, en per vokskake; den neste fylles nedenfra mens biene jobber.
function M.hive(combs, max, percent, alive)
  local s = sheet("art", 320, 262)
  local R = 27
  for i = 0, max - 1 do
    local row, col = i // 4, i % 4
    local cx, cy = 52 + col * 62 + (row % 2) * 31, 238 - 40 - row * 55
    local function hex(r)
      local p = {}
      for k = 0, 5 do
        local a = math.pi / 6 + k * math.pi / 3
        p[#p + 1] = math.floor(cx + math.cos(a) * r + 0.5)
        p[#p + 1] = math.floor(cy + math.sin(a) * r + 0.5)
      end
      return p
    end
    s.poly(hex(R + 5), "#a86a18")
    s.poly(hex(R), i < combs and "#f0b030" or "#3a2612")
    if i < combs then s.circle(cx - 9, cy - 9, 4, "#ffe08a") end
    if i == combs and percent > 0 then s.poly(hex(math.max(3, R * percent / 100)), "#c8881c") end
  end
  if alive then
    for i = 0, 4 do -- bier som flytter seg litt for hver tegning
      local x, y = 30 + (i * 67 + percent * 5) % 262, 26 + (i * 53 + percent * 3) % 208
      s.circle(x - 2, y - 5, 4, "#dfe8f0c0")
      s.circle(x + 3, y - 5, 4, "#dfe8f0c0")
      s.rect(x - 7, y - 3, 14, 7, "#f0b828")
      s.rect(x - 3, y - 3, 2, 7, "#2a1a10")
      s.rect(x + 2, y - 3, 2, 7, "#2a1a10")
    end
  end
  return s.widget
end

return M
