-- Styrecomputeren: båten seiler mellom havnene i lista uten fører, langs veiene den husker (harbors.lua). Motor, ror og brensel er de
-- samme som når en spiller kjører. Nær kai går den sakte og flytter seg også sidelengs, og holder retningen spilleren la til med.
local B = require("blocks")
local S = require("boats")
local D = require("drive")
local E = require("effects")
local F = require("fuel")
local H = require("harbors")
local DT = 0.1
local CRUISE, SLOW = 7, 1.5    -- blokker/s
local BRAKE = 0.6              -- blokker/s² den regner med å klare når den skal stoppe
local GAIN, SIDE = 4, 1.5       -- hvor hardt den holder farten; sidepropellene mot motoren framover, bare i sakte fart. Sterke: båten må fra kai med last i strøm
local FRONT, HOME, SQUARE = 4, 0.35, 5 -- fri vei foran baugen; framme innen 0,35 blokker og 5 grader
local PATIENCE = 20            -- sekunder den prøver å komme helt på plass før den nøyer seg med det
local STUCK = 30               -- sekunder uten å komme videre før den sier fra
local MAX_STOPS = 32
local plans = {}               -- båt -> { stops, wait, on, free, at, from }: lagres
local open = {}                -- spiller -> båten computeren i vinduet står i

local function save(id) tnx.data.set("auto:" .. id, plans[id]) end
local function clamp(v, top) return math.max(-top, math.min(top, v)) end

-- Punktene med avstand fra start, og hvor det skal kjøres varsomt: ved endene, og der spilleren ikke kjørte med baugen først.
local function course(id, plan, g)
  local points, back = H.leg(id, plan.from, plan.stops[plan.at])
  if not points or #points < 2 then return end
  local c, d = { length = 0 }, 0
  for i, p in ipairs(points) do
    local q = points[i - 1]
    if q then d = d + math.sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2) end
    c[i] = { x = p.x, z = p.z, yaw = p.yaw, d = d }
  end
  c.length = d
  local near = math.max(10, 1.5 * math.max(g.size.x, g.size.z)) -- plass til å snu utenfor kaia
  for i = 1, #c - 1 do
    local p, q = c[i], c[i + 1]
    local way = math.cos(math.rad(p.yaw) - math.atan(-(q.z - p.z), q.x - p.x)) * (back and -1 or 1)
    p.careful = way < 0.5
  end
  c.near = near
  return c
end

local function at(c, s)
  s = math.max(0, math.min(c.length, s))
  local i = 1
  while i < #c - 1 and c[i + 1].d < s do i = i + 1 end
  local p, q = c[i], c[i + 1]
  local f = q.d > p.d and (s - p.d) / (q.d - p.d) or 0
  return p.x + (q.x - p.x) * f, p.z + (q.z - p.z) * f, p.yaw + H.apart(q.yaw, p.yaw) * f, p.careful or s < c.near or s > c.length - c.near
end

-- Punktet på ruta nærmest båten. Den leter bare litt framover, så en rute som krysser seg selv, går bra.
local function advance(c, g, s, far)
  local best, bd = s, math.huge
  for i = 0, far and math.ceil(c.length * 2) or 16 do
    local x, z = at(c, s + i * 0.5)
    local d = (x - g.x) ^ 2 + (z - g.z) ^ 2
    if d < bd then best, bd = s + i * 0.5, d end
  end
  return math.min(best, c.length)
end

local function reach(g, ux, uz) -- fra midten til kanten av båten i en retning
  local yaw = math.rad(g.yaw)
  local ahead, across = math.abs(math.cos(yaw) * ux - math.sin(yaw) * uz), math.abs(math.sin(yaw) * ux + math.cos(yaw) * uz)
  return (ahead * g.size.x + across * g.size.z) / 2
end

-- Overlapper båtene når `g` er flyttet så `o` ligger (dx, dz) unna? To kasser er fri når det finnes en retning med luft mellom
-- dem. En blokk mindre enn kassene, for baugen er spiss.
local function touches(g, o, dx, dz)
  for _, b in ipairs({ g, o }) do
    local c, s = math.cos(math.rad(b.yaw)), math.sin(math.rad(b.yaw))
    for _, a in ipairs({ { c, -s }, { s, c } }) do
      if math.abs(dx * a[1] + dz * a[2]) >= reach(g, a[1], a[2]) + reach(o, a[1], a[2]) - 1 then return false end
    end
  end
  return true
end

-- Er noe i veien de neste `far` blokkene i retning (ux, uz)? Båter ser den alltid, land bare ute på ruta: kaia skal den jo inn til.
local function blocked(g, ux, uz, far, land, draft)
  local mine, wide = reach(g, ux, uz), reach(g, -uz, ux)
  for _, o in ipairs(tnx.subgrids.list()) do
    if o.id ~= g.id and (o.frame or 0) == (g.frame or 0) and math.abs(o.x - g.x) + math.abs(o.z - g.z) < 120 and math.abs(o.y - g.y) < 8 then
      local dx, dz = o.x - g.x, o.z - g.z
      if dx * ux + dz * uz > 0 and not touches(g, o, dx, dz) then
        for i = 1, math.ceil(far / 2) do
          local step = far * i / math.ceil(far / 2)
          if touches(g, o, dx - ux * step, dz - uz * step) then return true end
        end
      end
    end
  end
  for _, p in ipairs(tnx.players.list()) do -- noen som svømmer
    local dx, dz = p.x - g.x, p.z - g.z
    local ahead = dx * ux + dz * uz
    if (p.frame or 0) == (g.frame or 0) and ahead > mine and ahead < mine + far and math.abs(dz * ux - dx * uz) < wide and p.y > g.y - 2 and p.y < g.y + draft + 1 then return true end
  end
  if not land then return false end
  for _, side in ipairs({ -0.9, 0, 0.9 }) do
    for _, h in ipairs({ 0.4, draft + 0.4 }) do
      local from = { x = g.x + ux * (mine + 0.3) - uz * wide * side, y = g.y + h, z = g.z + uz * (mine + 0.3) + ux * wide * side, frame = g.frame }
      if tnx.world.raycast(from, { x = ux, y = 0, z = uz }, { max = far }) then return true end
    end
  end
  return false
end

local function hold(id, g, c, s)
  local x, z = at(c, s + 48)
  local side = 10 + math.max(g.size.x, g.size.z) -- hele båten må ligge i lastet land, ellers venter kjernen med den
  tnx.chunks.hold("boat" .. id, math.floor(math.min(g.x, x)) - side, math.floor(g.y) - 2, math.floor(math.min(g.z, z)) - side,
    math.floor(math.max(g.x, x)) + side, math.floor(g.y) + g.size.y + 4, math.floor(math.max(g.z, z)) + side)
end

local function depart(id, t, plan)
  S.docked[id] = nil
  plan.from, plan.at = plan.stops[plan.at], plan.at % #plan.stops + 1
  t.wait, t.course = nil, nil
  save(id)
  S.weigh(id) -- en kropp igjen
end

-- Båten står: grunnen i vinduet, og en beskjed til dem om bord når den er ny.
local function trouble(t, plan, g, why)
  plan.note = why
  if t.told ~= why then S.tell(g, "auto." .. why) end
  t.told = why
end

-- Fra drive.lua hver tick for en båt computeren styrer.
function S.pilot(id, t, g, kind, k, afloat)
  local plan = plans[id]
  if t.ticks % 20 == 1 and t.course then hold(id, g, t.course, t.s) end
  if t.wait then
    t.wait, t.notch, plan.note = t.wait - DT, 0, "waiting"
    if t.wait <= 0 then depart(id, t, plan) end
    return
  end
  if not t.course then
    t.course = course(id, plan, g)
    if not t.course then plan.note, t.notch = "no_leg", 0 return end
    t.s, t.late, t.ix, t.iz = advance(t.course, g, 0, true), 0, 0, 0
    hold(id, g, t.course, t.s)
  end
  local c = t.course
  t.s = advance(c, g, t.s)
  local rem = c.length - t.s
  local vx, vz = g.velocity.x, g.velocity.z
  local v = math.sqrt(vx * vx + vz * vz)
  local _, _, _, careful = at(c, t.s)
  local x, z, yaw = at(c, t.s + (careful and 1.5 or math.max(4, math.min(10, v * 1.3))))
  local dx, dz = x - g.x, z - g.z
  local d = math.sqrt(dx * dx + dz * dz)
  local ux, uz = d > 0.01 and dx / d or 0, d > 0.01 and dz / d or 0
  if not careful then yaw = math.deg(math.atan(-dz, dx)) end
  local bow = S.bow(g)
  local off = H.apart(yaw, math.deg(bow))
  local cx, cz = math.cos(bow), -math.sin(bow)

  local want = SLOW
  if not careful then
    want = math.min(CRUISE, kind.top * 0.7, SLOW + math.sqrt(2 * BRAKE * math.max(0, rem - c.near))) * math.max(0, math.cos(math.rad(off))) ^ 3
  elseif math.abs(off) > 30 and rem > 1 then
    want = 0.2 -- snu først
  end
  if rem < 2 then want = math.min(want, d * 0.6) end
  if t.ticks % 5 == 0 then
    local far = (careful and 1.5 or FRONT + v * v / (2 * BRAKE)) + (t.blocked and 1 or 0) -- litt mer når den venter, så den ikke lister seg fram
    t.blocked = rem > 1 and d > 0.1 and blocked(g, careful and ux or cx, careful and uz or cz, far, not careful and math.abs(off) < 30, kind.draft)
  end
  if t.blocked then want = 0 end
  plan.note = t.blocked and "blocked" or "sailing"

  -- Fra farten den har til den den vil ha. `ix` og `iz` er det som må til mot motstand og strøm.
  local ex, ez = ux * want - vx, uz * want - vz
  t.ix, t.iz = clamp(t.ix + ex * DT, 3), clamp(t.iz + ez * DT, 3)
  local ax, az = ex * GAIN + t.ix, ez * GAIN + t.iz
  local mass = k.base + g.water * 3000
  local top = #t.engines * D.THRUST / mass
  local ahead = math.max(-top / 2, math.min(top, ax * cx + az * cz))
  local side = (careful or v < 3) and clamp(ax * -cz + az * cx, top * SIDE) or 0
  local rate = clamp(off * 0.8, kind.turn * math.max(0.7, math.min(1, v / 4)))
  local use = math.max(0.05, math.min(1, math.max(math.abs(ahead), math.abs(side)) / math.max(0.01, top)))
  t.notch = clamp(math.floor(ahead / math.max(0.01, top) * 4 + 0.5), 4)
  if t.blocked or math.abs(off) > 30 or math.abs(t.s - (t.mark or -1)) > 0.5 then t.mark, t.slow = t.s, 0 end
  t.slow = t.slow + DT
  local why = #t.engines == 0 and "no_engine" or not afloat and "heavy" or not plan.free and not F.burn(id, t.boxes, #t.engines * use * DT) and "no_fuel"
  if why then t.notch = 0 return trouble(t, plan, g, why) end
  if t.slow > STUCK then trouble(t, plan, g, "stuck") else t.told = nil end
  D.push(id, g, mass, ahead * cx - side * cz, ahead * cz + side * cx, rate)

  -- Framme?
  if rem > 1.5 then t.late = 0 return end
  local gx, gz, gyaw = at(c, c.length)
  local miss = math.sqrt((gx - g.x) ^ 2 + (gz - g.z) ^ 2)
  if not t.blocked then t.late = t.late + DT end
  if v < 0.2 and (miss < HOME and math.abs(H.apart(gyaw, math.deg(bow))) < SQUARE or t.late > PATIENCE) then
    S.docked[id], t.wait = true, plan.wait
    S.weigh(id) -- strømmen slipper taket
  end
end

local function start(id, delay)
  D.driven[id] = { player = 0, auto = true, motor = true, notch = 0, ticks = 0, delay = delay, boxes = {}, engines = {} }
  D.engines(id, D.driven[id])
end

local function off(id)
  if not plans[id] or not plans[id].on then return end
  plans[id].on, plans[id].note = false, nil
  save(id)
  D.driven[id], S.docked[id] = nil, nil
  E.stop(id)
  tnx.chunks.release("boat" .. id)
  if S.get(id) then S.weigh(id) end
end

local function missing(id, plan, i)
  local from = plan.stops[(i - 2) % #plan.stops + 1]
  return #plan.stops > 1 and not H.leg(id, from, plan.stops[i])
end

local function window(player, id)
  open[player] = id
  local plan, g = plans[id], tnx.subgrids.get(id)
  local rows, options, lack = {}, {}, false
  for i, k in ipairs(plan.stops) do
    local gone = missing(id, plan, i)
    lack = lack or gone
    rows[i] = { id = "r" .. i, text = H.all[k] and H.all[k].name or "nordic_boats.auto.gone", color = gone and "#ff8a5c" or plan.on and i == plan.at and "#ffd060" or nil }
  end
  for i, k in ipairs(H.sorted(g.frame or 0)) do
    if i <= 200 then options[i] = { id = k, text = H.all[k].name } end -- 200: en liste tar ikke flere rader
  end
  local w = {
    { type = "label", text = "nordic_boats.auto." .. (plan.on and (plan.note or "sailing") or lack and "lack" or "off") },
    { type = "list", id = "stops", rows = rows, height = 180, press = true },
    { type = "label", text = "nordic_boats.auto." .. (#options > 0 and "add" or "none") },
  }
  if #options > 0 then w[#w + 1] = { type = "list", id = "add", rows = options, height = 160, search = true, press = true } end
  w[#w + 1] = { type = "slider", id = "wait", text = "nordic_boats.auto.wait", min = 5, max = 300, step = 5, value = plan.wait }
  w[#w + 1] = { type = "button", id = "go", text = "nordic_boats.auto." .. (plan.on and "stop" or "start"), enabled = plan.on or #plan.stops > 1 and not lack }
  w[#w + 1] = { type = "button", id = "close", text = "nordic_boats.auto.close", close = true, inline = true }
  tnx.ui.open(player, "auto", { title = "nordic_boats.auto.title", widgets = w })
end

-- Starter fra havna båten ligger i, eller sier hvorfor ikke.
local function go(player, id, plan)
  local g = S.get(id)
  if D.driven[id] then return S.say(player, "seat.taken") end
  if S.moored(id) then return S.say(player, "seat.moored") end
  local here = H.near(g)
  for i, k in ipairs(plan.stops) do
    if missing(id, plan, i) then return S.say(player, "auto.lack") end
  end
  for i, k in ipairs(plan.stops) do
    if k == here then
      plan.on, plan.from, plan.at, plan.free = true, k, i % #plan.stops + 1, S.player(player).mode == "creative"
      return start(id)
    end
  end
  S.say(player, "auto.far")
end

tnx.on("block_used", function(e)
  if B.turned(e.block) ~= B.COMPUTER then return end
  if not S.get(e.frame) then return S.say(e.player, "auto.ashore") end
  plans[e.frame] = plans[e.frame] or { stops = {}, wait = 30, on = false, at = 1 }
  window(e.player, e.frame)
end)

tnx.on("ui_action", function(e)
  local id = e.window == "auto" and open[e.player]
  local plan = id and plans[id]
  if not plan or not S.get(id) then return end
  plan.wait = math.max(5, math.min(300, tonumber(e.values.wait) or plan.wait))
  if e.button == "go" and plan.on then
    off(id)
  elseif e.button == "go" and #plan.stops > 1 then
    go(e.player, id, plan)
  elseif e.button == "add" and H.all[e.row or ""] and #plan.stops < MAX_STOPS and plan.stops[#plan.stops] ~= e.row then
    off(id) -- ruta er en annen: start på nytt
    plan.stops[#plan.stops + 1] = e.row
  elseif e.button == "stops" and plan.stops[tonumber((e.row or ""):sub(2)) or 0] then
    off(id)
    table.remove(plan.stops, tonumber(e.row:sub(2)))
  end
  save(id)
  if e.button ~= "close" then window(e.player, id) end
end)

-- Computeren er brutt, eller båten er tatt opp.
tnx.on("block_changed", function(e)
  if B.turned(e.old or "") ~= B.COMPUTER or B.turned(e.new or "") == B.COMPUTER or (e.frame or 0) < 1000000 then return end
  if plans[e.frame] then off(e.frame) end
  plans[e.frame] = nil
  tnx.data.remove("auto:" .. e.frame)
  H.forget(e.frame)
end, { blocks = { "nordic_boats:*" } })

tnx.on("world_started", function()
  local n = 0
  for _, k in ipairs(tnx.data.keys()) do
    local id = tonumber(k:match("^auto:(%d+)$"))
    if id and S.get(id) then
      plans[id] = tnx.data.get(k)
      if plans[id].on then
        start(id, n * 2 % 20) -- veiing, skanning og strekninger havner i hver sin tick
        n = n + 1
      end
    elseif id then
      tnx.data.remove(k)
      tnx.chunks.release("boat" .. id)
    end
  end
end)
