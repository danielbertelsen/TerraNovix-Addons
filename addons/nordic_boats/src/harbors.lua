-- Havneskiltene på kaia, og veiene mellom dem: en båt med styrecomputer husker veien når en spiller kjører den fra ett skilt til et
-- annet. Den kan seile samme vei tilbake (auto.lua).
local B = require("blocks")
local S = require("boats")
local H = { all = {} }        -- nøkkel -> { x, y, z, frame, name }
local NEAR = 8                -- så langt fra skiltet skroget kan ligge
local STILL = 0.3             -- blokker/s: båten ligger ved kai
local STEP, BEND, TURN = 2, 0.4, 6 -- nytt punkt for hver 2. blokk; de som ligger på linje (0,4 blokker, 6 grader), slås sammen
local open = {}               -- spiller -> nøkkelen til skiltet i vinduet
local legs = {}               -- båt -> { ["fra>til"] = { { x, z, yaw }, ... } }
local trails = {}             -- båt -> { from, points, at, next }: turen spilleren kjører nå

local function key(e) return string.format("%d/%d/%d/%d", e.frame or 0, e.x, e.y, e.z) end
local function save() tnx.data.set("harbors", H.all) end
local function apart(a, b) return (a - b + 180) % 360 - 180 end
H.apart = apart

function H.sorted(frame)
  local out = {}
  for k, h in pairs(H.all) do
    if h.frame == frame then out[#out + 1] = k end
  end
  table.sort(out, function(a, b) return H.all[a].name .. a < H.all[b].name .. b end)
  return out
end

-- Så langt fra kai snur en båt som skal motsatt vei av den spilleren kjørte.
function H.turning(g) return math.max(10, 1.5 * math.max(g.size.x, g.size.z)) end

-- Er det land innenfor sirkelen båten trenger for å snu rundt (x, z)?
local function cramped(g, x, z)
  local r = math.sqrt(g.size.x ^ 2 + g.size.z ^ 2) / 2 + 0.5
  for i = 0, 15 do
    local a = i * math.pi / 8
    for _, h in ipairs({ 0.4, 1.6 }) do
      if tnx.world.raycast({ x = x, y = g.y + h, z = z, frame = g.frame }, { x = math.cos(a), y = 0, z = math.sin(a) }, { max = r }) then return true end
    end
  end
  return false
end

-- Kan båten ikke snu i en av endene, for eksempel i en kanal? Sjekkes mens spilleren kjører og landet er lastet.
local function check_room(tr, g, last)
  local far, i = 0, last and #tr.points or 1
  local step = last and -1 or 1
  while tr.points[i + step] and far < H.turning(g) do
    local p, q = tr.points[i], tr.points[i + step]
    far, i = far + math.sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2), i + step
  end
  if far < H.turning(g) and not last then return end -- ikke kommet så langt ennå
  tr.checked, tr.tight = true, tr.tight or cramped(g, tr.points[i].x, tr.points[i].z)
end

-- Nøkkelen til skiltet båten ligger ved, eller nil.
function H.near(g)
  local best, bd = nil, NEAR ^ 2
  for k, h in pairs(H.all) do
    if h.frame == (g.frame or 0) and math.abs(h.x - g.x) + math.abs(h.z - g.z) < 100 then
      local p = tnx.subgrids.to_local(g.id, h.x + 0.5, h.y, h.z + 0.5)
      local dx, dz = math.max(-p.x, 0, p.x - g.size.x), math.max(-p.z, 0, p.z - g.size.z)
      if dx * dx + dz * dz < bd then best, bd = k, dx * dx + dz * dz end
    end
  end
  return best
end

-- Veien fra ett skilt til et annet: den som er kjørt, ellers den motsatte snudd. Andre svar: true når den er snudd.
function H.leg(id, from, to)
  local mine = legs[id] or {}
  if mine[from .. ">" .. to] then return mine[from .. ">" .. to], false end
  local back = mine[to .. ">" .. from]
  if not back then return end
  local out = {}
  for i = #back, 1, -1 do out[#out + 1] = back[i] end
  out.tight = back.tight
  return out, true
end

local function on_line(a, b, c)
  local dx, dz = c.x - a.x, c.z - a.z
  local d = math.sqrt(dx * dx + dz * dz)
  if d < 0.1 or math.abs(apart(a.yaw, b.yaw)) > TURN or math.abs(apart(b.yaw, c.yaw)) > TURN then return false end
  local along = ((b.x - a.x) * dx + (b.z - a.z) * dz) / d
  return along > 0 and along < d and math.abs((b.x - a.x) * dz - (b.z - a.z) * dx) / d < BEND
end

-- Et punkt sløyfes når alle fra det forrige beholdte til det neste ligger på linje.
local function thin(points)
  local out, last = { points[1], tight = points.tight }, 1
  for i = 2, #points do
    local keep = i == #points
    for j = last + 1, i do keep = keep or not on_line(points[last], points[j], points[i + 1]) end
    if keep then out[#out + 1], last = points[i], i end
  end
  return out
end

local function write(id, from, to, points)
  local rows = {}
  for i, p in ipairs(points) do rows[i] = string.format("%.2f %.2f %.1f", p.x, p.z, p.yaw) end
  return tnx.data.set("leg:" .. id .. ":" .. from .. ">" .. to, table.concat(rows, ";") .. (points.tight and ";trang" or ""))
end

-- Fra drive.lua to ganger i sekundet mens en spiller kjører en båt med styrecomputer. `ashore`: hen satte seg eller reiste seg nå. Da
-- ligger båten ved kai selv om strømmen tar den.
function S.track(id, t, g, ashore)
  local tr = trails[id] or { points = {} }
  trails[id] = tr
  local yaw = math.deg(S.bow(g)) % 360
  local here = { x = g.x, z = g.z, yaw = yaw }
  local k = H.near(g)
  if tr.next and k ~= tr.at then tr.from, tr.points, tr.next, tr.checked, tr.tight = tr.at, tr.next, nil, nil, nil end -- la fra kai
  for _, list in ipairs({ tr.points, tr.next }) do
    local p = list[#list]
    if p and ((p.x - g.x) ^ 2 + (p.z - g.z) ^ 2 > STEP ^ 2 or math.abs(apart(p.yaw, yaw)) > TURN * 2) then list[#list + 1] = here end
  end
  if tr.from and not tr.checked then check_room(tr, g) end
  if not k or not ashore and math.sqrt(g.velocity.x ^ 2 + g.velocity.z ^ 2) > STILL then return end
  if tr.from and tr.from ~= k and H.all[tr.from] then
    local points = { table.unpack(tr.points) }
    points[#points + 1] = here
    check_room(tr, g, true)
    points.tight = tr.tight
    points = thin(points)
    legs[id] = legs[id] or {}
    legs[id][tr.from .. ">" .. k] = points
    if not write(id, tr.from, k, points) then
      S.say(t.player, "auto.too_long")
    elseif not tr.next then
      S.say(t.player, "auto.learned", { from = H.all[tr.from].name, to = H.all[k].name })
    end
  end
  tr.next, tr.at = { here }, k
end

function H.forget(id)
  legs[id], trails[id] = nil, nil
  for _, k in ipairs(tnx.data.keys()) do
    if k:match("^leg:(%d+):") == tostring(id) then tnx.data.remove(k) end
  end
end

local function window(player, k)
  open[player] = k
  tnx.ui.open(player, "harbor", { title = "nordic_boats.harbor.title", widgets = {
    { type = "text", id = "name", text = "nordic_boats.harbor.name", value = H.all[k].name, max_length = 32 },
    { type = "button", id = "ok", text = "nordic_boats.harbor.ok", close = true },
  } })
end

tnx.on("block_changed", function(e)
  local new, old = B.turned(e.new or "") == B.HARBOR, B.turned(e.old or "") == B.HARBOR
  if new == old or (e.frame or 0) >= 1000000 then return end
  local k = key(e)
  if not new then
    H.all[k] = nil
    return save()
  end
  local n = 1
  for _ in pairs(H.all) do n = n + 1 end
  H.all[k] = { x = e.x, y = e.y, z = e.z, frame = e.frame or 0, name = "Havn " .. n }
  save()
  if (e.player or 0) > 0 then window(e.player, k) end
end, { blocks = { "nordic_boats:*" } })

tnx.on("block_used", function(e)
  local k = B.turned(e.block) == B.HARBOR and key(e)
  if k and H.all[k] then window(e.player, k) end
end)

tnx.on("ui_action", function(e)
  local h = e.window == "harbor" and H.all[open[e.player]]
  local name = h and tostring(e.values.name or ""):match("^%s*(.-)%s*$")
  if not h or name == "" then return end
  h.name = name
  save()
end)

tnx.on("world_started", function()
  H.all = tnx.data.get("harbors") or {}
  for _, k in ipairs(tnx.data.keys()) do
    local id, leg = k:match("^leg:(%d+):(.+)$")
    id = tonumber(id)
    if id and tnx.subgrids.get(id) then
      local points = { tight = tnx.data.get(k):find(";trang$") ~= nil }
      for x, z, yaw in tnx.data.get(k):gmatch("([^; ]+) ([^; ]+) ([^; ]+)") do points[#points + 1] = { x = tonumber(x), z = tonumber(z), yaw = tonumber(yaw) } end
      legs[id] = legs[id] or {}
      legs[id][leg] = points
    elseif id then
      tnx.data.remove(k)
    end
  end
end)

return H
