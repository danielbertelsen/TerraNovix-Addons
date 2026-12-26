-- Egne skrog: spilleren bygger båten av hvilke blokker som helst med et ratt om bord. Første klikk på rattet måler skroget, det neste
-- sjøsetter det (`subgrids.assemble_connected`). Baugen er dit rattet peker. Båtshaken setter båten ned som blokker igjen.
local B = require("blocks")
local S = require("boats")
local TOP = 11                                                   -- blokker/s med mer enn nok motorer
local HEADING = { _re = 0, _rn = 90, _rw = 180, [""] = 270 }     -- rattets dreining -> baugen, grader mot klokka fra lokal +x
local asked = {}                                                 -- spiller -> det hen fikk vite om skroget sist
local waiting = {}                                               -- båt -> spilleren som setter den ut eller ned
local ground

-- Det båten står på: jord, sand, stein, planter og beddingen. Stokker er lov i et skrog.
local function stop()
  if ground then return ground end
  ground = { B.SLIP }
  for _, b in ipairs(tnx.blocks.list({ max = 4096 })) do
    local wild = b.category == "natural" or (b.category or "") == "" and (b.shape == "rounded" or b.shape == "cross")
    if (b.tool == "shovel" or wild and b.tool ~= "axe") and #ground < 4096 then ground[#ground + 1] = b.id end
  end
  return ground
end

local function save()
  local list = {}
  for _, kind in pairs(S.own) do list[#list + 1] = kind end
  tnx.data.set("own", list)
end

-- Høyden til vannflata ved skroget og hvor mange av sidene som har vann.
local function sea(r)
  local cx, cz, wet, top = r.x + r.size.x / 2, r.z + r.size.z / 2, 0, nil
  for _, p in ipairs({ { r.x - 0.5, cz }, { r.x + r.size.x + 0.5, cz }, { cx, r.z - 0.5 }, { cx, r.z + r.size.z + 0.5 } }) do
    for y = r.y + r.size.y, r.y - 10, -1 do
      if S.is_water(p[1], y + 0.5, p[2]) then wet, top = wet + 1, math.max(top or y, y) break end
    end
  end
  return top, wet
end

-- Hviler skroget på grunnen eller står det inntil den? Da kan kaia ha blitt med.
-- shortcut: et skrog med over 30 000 celler i boksen sjekkes ikke, legg det i `assemble_connected` hvis noen savner det
local function on_land(r, frame)
  if r.size.x * r.size.y * r.size.z > 30000 then return false end
  local wild, solid, cells = {}, {}, {}
  for _, id in ipairs(stop()) do wild[id] = id ~= B.SLIP end
  for y = r.y - 1, r.y + r.size.y do
    for x = r.x - 1, r.x + r.size.x, 32 do
      local from, to = { x = x, y = y, z = r.z - 1, frame = frame }, { x = math.min(x + 31, r.x + r.size.x), y = y, z = r.z + r.size.z, frame = frame }
      for _, at in ipairs(tnx.world.scan(from, to, { positions = true, max = 4096 }).positions or {}) do
        if solid[at.block] == nil then solid[at.block] = (tnx.physics.block(at.block) or {}).medium == "solid" end
        if solid[at.block] then cells[at.x .. "/" .. at.y .. "/" .. at.z] = wild[at.block] and 1 or wild[at.block] == nil and at or nil end
      end
    end
  end
  for _, at in pairs(cells) do
    if at ~= 1 then
      for _, d in ipairs({ { 1, 0, 0 }, { -1, 0, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }) do
        if cells[(at.x + d[1]) .. "/" .. (at.y + d[2]) .. "/" .. (at.z + d[3])] == 1 then return true end
      end
    end
  end
  return false
end

-- Vannet som skal stå der en bedding sto: det nærmeste i samme høyde som er kilde eller elv, ikke rennende rester.
local function water_at(at)
  for out = 1, 32 do
    for _, d in ipairs({ { out, 0 }, { -out, 0 }, { 0, out }, { 0, -out } }) do
      local id = tnx.world.get_block({ x = at.x + d[1], y = at.y, z = at.z + d[2], frame = at.frame })
      local p = id and tnx.physics.block(id)
      if p and p.medium == "fluid" and not id:find("_flow_") and not id:find("_fall$") then return id end
    end
  end
  return "base:water"
end

-- Beddingen rundt skroget ryddes når båten går, og spilleren får den igjen.
local function clear_slip(player, r, frame, top)
  local from, to = { x = r.x - 1, y = r.y - 1, z = r.z - 1, frame = frame }, { x = r.x + r.size.x, y = r.y + r.size.y, z = r.z + r.size.z, frame = frame }
  local cells = tnx.world.scan(from, to, { blocks = { B.SLIP } }).positions or {}
  for _, at in ipairs(cells) do
    at.frame = frame
    tnx.world.set_block({ x = at.x, y = at.y, z = at.z, frame = frame }, at.y <= top and water_at(at) or "base:air")
  end
  local p = S.player(player)
  if #cells > 0 and p and p.mode ~= "creative" then tnx.inventory.give(player, B.SLIP, #cells) end
end

-- Klikk på et ratt som ikke er om bord i en båt.
function S.helm(e)
  local at, frame = { x = e.x, y = e.y, z = e.z, frame = e.frame }, e.frame or 0
  local r = tnx.subgrids.assemble_connected(at, { stop = stop(), check = true })
  if not r.ok then return S.say(e.player, r.reason == "too_big" and "own.too_big" or "own.failed") end
  local args = { blocks = r.blocks, long = math.max(r.size.x, r.size.z), wide = math.min(r.size.x, r.size.z), tons = string.format("%.1f", r.mass / 1000), draft = string.format("%.1f", r.draft or 0), free = string.format("%.1f", r.rim - (r.draft or 0)) }
  if not r.draft then return S.say(e.player, "own.sinks", args) end
  local top, wet = sea(r)
  if wet < 2 then return S.say(e.player, "own.dry") end
  local sum = table.concat({ e.x, e.y, e.z, frame, r.blocks, r.mass, r.rim }, "/")
  if asked[e.player] ~= sum then
    asked[e.player] = sum
    return S.say(e.player, on_land(r, frame) and "own.quay" or "own.ready", args) -- én melding: den neste skriver over den forrige
  end
  asked[e.player] = nil
  local go = tnx.subgrids.assemble_connected(at, { stop = stop(), tag = "own" })
  if not go.ok then return S.say(e.player, "own.failed") end
  local heading = HEADING[e.block:match("_r[wne]$") or ""]
  local ahead, side = math.cos(math.rad(heading)), -math.sin(math.rad(heading))
  local long = heading % 180 == 0 and r.size.x or r.size.z
  S.own[go.id] = { own = true, id = go.id, heading = heading, rim = r.rim, draft = r.draft, warn = math.min(0.6, (r.rim - r.draft) / 2), top = TOP,
    turn = math.max(12, math.min(45, 360 / long)), spot = { math.floor(e.x - r.x + 0.5 - ahead) + 0.5, e.y - r.y, math.floor(e.z - r.z + 0.5 - side) + 0.5 } }
  waiting[go.id] = e.player
  S.setup(go.id)
  clear_slip(e.player, r, frame, top)
  save()
end

-- Båtshaken: rett opp, dreid til nærmeste kvarte omdreining og på hele blokker, og så blokker i verdenen igjen.
function S.land(player, g)
  local yaw = math.floor(g.yaw / 90 + 0.5) * 90
  local sx, sz = g.size.x, g.size.z
  if yaw % 180 ~= 0 then sx, sz = sz, sx end
  tnx.subgrids.body(g.id, false)
  local r = tnx.subgrids.teleport(g.id, { x = math.floor(g.x - sx / 2 + 0.5) + sx / 2, y = math.floor(g.y + 0.5), z = math.floor(g.z - sz / 2 + 0.5) + sz / 2, yaw = yaw % 360, pitch = 0, roll = 0 })
  if r.ok then r = tnx.subgrids.disassemble(g.id) end
  if r.ok then waiting[g.id] = player return end
  S.weigh(g.id)
  S.say(player, "own.blocked")
end

tnx.on("subgrid_assembled", function(e)
  if not S.own[e.id] then return end
  if e.ok then
    S.say(waiting[e.id], "own.launched")
  else
    S.say(waiting[e.id], "own.failed")
    S.own[e.id] = nil
    save()
  end
  waiting[e.id] = nil
end)

tnx.on("subgrid_disassembled", function(e)
  if not S.own[e.id] then return end
  if e.ok then
    S.own[e.id] = nil
    save()
  else
    S.weigh(e.id)
  end
  if waiting[e.id] then S.say(waiting[e.id], e.ok and "own.landed" or "own.blocked") end
  waiting[e.id] = nil
end)

tnx.on("world_started", function()
  for _, kind in ipairs(tnx.data.get("own") or {}) do S.own[kind.id] = kind end
end)
