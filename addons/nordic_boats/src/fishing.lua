-- Fiskestang: høyreklikk mot vann kaster snøret, fra land eller fra en båt. Duppen flyr ut og legger seg på vannet, og snøret
-- henger fra stanga. Etter 5-14 sekunder går duppen under (napp), og du har 3 sekunder på deg til å høyreklikke igjen.
-- For tidlig inndragning gir ingenting. Snøret og duppen er kurver (curves.*), så alle spillere ser dem.
local ROD = "nordic_boats:fishing_rod"
local FISH = { { "herring", 30 }, { "cod", 25 }, { "salmon", 12 }, { "trout", 15 }, { "pike", 8 }, { "perch", 10 } } -- fisk, vekt
local token = 0
local state = {} -- spiller -> { phase = "cast" | "wait" | "bite", token, x, y, z (duppen på vannet), flight, dip, tip }

local function profile(id, radius, color)
  tnx.register_curve_profile({ id = id, keep_up = false, shapes = { { circle = { radius = radius, sides = 6 }, color = color } } })
end
profile("nordic_boats:fishing_line", 0.01, "#e8e8e0")
profile("nordic_boats:bobber_red", 0.075, "#d83a2a")
profile("nordic_boats:bobber_white", 0.065, "#f4f4ec")

local FLIGHT = 6      -- steg duppen flyr i når snøret kastes
local STEP = 0.1      -- sekunder mellom hver oppdatering av snøret
local SURFACE = 0.88  -- vannflata i en vannblokk
local MAX_LINE = 14   -- lenger unna duppen enn dette, og snøret dras inn

local total = 0
for _, f in ipairs(FISH) do total = total + f[2] end
local function pick()
  local r = math.random() * total
  for _, f in ipairs(FISH) do
    r = r - f[2]
    if r <= 0 then return "nordic_boats:" .. f[1] end
  end
  return "nordic_boats:" .. FISH[1][1]
end

local function is_water(b) return b ~= nil and b:sub(1, 10) == "base:water" end

local function find(player)
  for _, p in ipairs(tnx.players.list()) do
    if p.id == player and p.eye and p.look then return p end
  end
end

-- Spillerens sikte går gjennom vann (e.has_target gjelder bare faste blokker), så stanga skyter en egen stråle
-- fra øyet som også treffer vann. Strålen ser bare verdenens blokker, så båten er ikke i veien.
local REACH = 8

-- Strålen går gjennom båten man sitter i og treffer vannet under den. Da flyttes duppen utover til den er klar av skroget.
local function under_boat(at)
  for _, g in ipairs(tnx.subgrids.list(0)) do
    local b = g.box
    if b and at.x > b.x1 - 0.3 and at.x < b.x2 + 0.3 and at.z > b.z1 - 0.3 and at.z < b.z2 + 0.3 and b.y1 < at.y + 2 and b.y2 > at.y - 2 then return true end
  end
  return false
end

local function clear_of_boats(p, at)
  local l = p.look
  local flat = math.sqrt(l.x * l.x + l.z * l.z)
  if flat < 0.001 or not under_boat(at) then return at end
  local out = { x = at.x, y = at.y, z = at.z }
  for _ = 1, 24 do
    out.x, out.z = out.x + l.x / flat * 0.25, out.z + l.z / flat * 0.25
    if not under_boat(out) then
      local down = tnx.world.raycast(out.x, out.y + 1, out.z, 0, -1, 0, { max = 2, fluids = true })
      if down and is_water(down.block) then return out end
    end
  end
  return at
end

local function water_target(player)
  local p = find(player)
  if p == nil then return end
  local hit = tnx.world.raycast(p.eye.x, p.eye.y, p.eye.z, p.look.x, p.look.y, p.look.z, { max = REACH, fluids = true })
  if hit == nil or not is_water(hit.block) then return end
  return clear_of_boats(p, { x = hit.point.x, y = hit.y + SURFACE, z = hit.point.z })
end

-- Tuppen av stanga: litt foran, til høyre for og under øyet, slik den holdes på skjermen.
local function rod_tip(p)
  local l = p.look
  local flat = math.sqrt(l.x * l.x + l.z * l.z)
  local rx, rz = 0, 0
  if flat > 0.001 then rx, rz = -l.z / flat, l.x / flat end
  local ux, uy, uz = -rz * l.y, rz * l.x - rx * l.z, rx * l.y -- opp sett fra spilleren
  local f, r, d = 0.7, 0.56, 0.31 -- der stangtuppen tegnes i førsteperson (målt på bilde, punkt 942)
  return { x = p.eye.x + l.x * f + rx * r - ux * d, y = p.eye.y + l.y * f - uy * d, z = p.eye.z + l.z * f + rz * r - uz * d }
end

local function ids(player)
  return "nordic_boats:line_" .. player, "nordic_boats:bob_red_" .. player, "nordic_boats:bob_white_" .. player
end

local function erase(player)
  for _, id in ipairs({ ids(player) }) do tnx.curves.remove(id) end
end

local function stop(player)
  state[player] = nil
  erase(player)
end

-- Duppen med bunnen av den hvite delen på (x, y - 0.08, z), og snøret fra stanga til toppen av den.
local function draw(player, s, x, y, z)
  local line, red, white = ids(player)
  tnx.curves.create(white, { profile = "nordic_boats:bobber_white", from = { x = x, y = y - 0.08, z = z }, to = { x = x, y = y + 0.04, z = z } })
  tnx.curves.create(red, { profile = "nordic_boats:bobber_red", from = { x = x, y = y + 0.04, z = z }, to = { x = x, y = y + 0.17, z = z } })
  tnx.curves.create(line, { profile = "nordic_boats:fishing_line", from = s.tip, to = { x = x, y = y + 0.17, z = z },
    sag = s.phase == "wait" and 0.22 or 0.08 })
  s.at = { x = x, y = y, z = z }
end

local function moved(a, b)
  return math.abs(a.x - b.x) + math.abs(a.y - b.y) + math.abs(a.z - b.z) > 0.04
end

-- Ett steg: duppen flyr, flyter eller napper, og snøret følger stanga.
local function step(player, s)
  local p = find(player)
  if p == nil or (p.eye.x - s.x) ^ 2 + (p.eye.z - s.z) ^ 2 > MAX_LINE * MAX_LINE then
    stop(player)
    if p then tnx.players.message(player, "nordic_boats.fish.reeled") end
    return
  end
  local tip = rod_tip(p)
  local x, y, z = s.x, s.y, s.z
  if s.phase == "cast" then
    s.flight = s.flight + 1
    local t = s.flight / FLIGHT
    x, z = tip.x + (s.x - tip.x) * t, tip.z + (s.z - tip.z) * t
    y = tip.y + (s.y - tip.y) * t + math.sin(t * math.pi) * 1.2
    if s.flight >= FLIGHT then
      s.phase = "wait"
      x, y, z = s.x, s.y, s.z
      tnx.fx.play(math.floor(s.x), math.floor(s.y), math.floor(s.z), { effect = "splash", amount = 6 })
    end
  elseif s.phase == "bite" then
    s.dip = not s.dip
    y = s.y - (s.dip and 0.32 or 0.22) -- under vannet, og den rykker
  end
  if s.tip == nil or s.at == nil or moved(tip, s.tip) or moved({ x = x, y = y, z = z }, s.at) then
    s.tip = tip
    draw(player, s, x, y, z)
  end
  tnx.timers.after(STEP, "nb_line", { player = player, token = s.token })
end

tnx.on("item_used", function(e)
  if e.item ~= ROD then return end
  local p = e.player
  local s = state[p]
  if s == nil then
    local at = water_target(p)
    if at == nil then return end
    token = token + 1
    s = { phase = "cast", token = token, x = at.x, y = at.y, z = at.z, flight = 0 }
    state[p] = s
    tnx.timers.after(5 + math.random() * 9, "nb_bite", { player = p, token = token })
    tnx.players.message(p, "nordic_boats.fish.cast")
    step(p, s)
  elseif s.phase == "bite" then
    stop(p)
    tnx.inventory.give(p, pick(), 1)
    tnx.players.message(p, "nordic_boats.fish.caught")
  else
    stop(p)
    tnx.players.message(p, "nordic_boats.fish.reeled")
  end
end)

tnx.on("timer", function(e)
  local d = e.data or {}
  local p = d.player
  local s = p and state[p]
  if s == nil or s.token ~= d.token then return end
  if e.name == "nb_line" then
    step(p, s)
  elseif e.name == "nb_bite" then
    s.phase = "bite"
    tnx.players.message(p, "nordic_boats.fish.bite")
    tnx.fx.play(math.floor(s.x), math.floor(s.y), math.floor(s.z), { effect = "splash", amount = 16 })
    tnx.timers.after(3, "nb_lost", { player = p, token = d.token })
  elseif e.name == "nb_lost" and s.phase == "bite" then
    stop(p)
    tnx.players.message(p, "nordic_boats.fish.lost")
  end
end)

-- Kurvene lagres med verdenen: fjern dem som lå igjen da noen gikk midt i et fiske.
tnx.on("player_left", function(e) stop(e.id) end)
tnx.on("player_joined", function(e) stop(e.id) end)
