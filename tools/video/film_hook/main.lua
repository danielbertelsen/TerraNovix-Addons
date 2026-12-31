-- Sier hvor stedene som er laget av generatoren ligger, så kameraene i filmscener.py kan settes der.
local said
tnx.on("world_started", function() tnx.timers.every(3, "film_hook:find") end)
tnx.on("timer", function(e)
  if e.name ~= "film_hook:find" or said then return end
  said = true
  for _, id in ipairs({ "nordic_villages:well_square" }) do
    for _, v in ipairs(tnx.structures.find(4200, 1400, 4096, { id = id, limit = 8, pieces = false })) do
      print("FILM_PLACE " .. id .. " " .. v.x .. " " .. v.y .. " " .. v.z)
    end
  end
end)

-- Skinner i sløyfe rundt haugen i «verksted»: to halve ellipser, så vogna kan gå runde etter runde.
tnx.on("command", function(e)
  if e.name ~= "film_rails" then return end
  local cx, y, cz = tonumber(e.args[1]), tonumber(e.args[2]), tonumber(e.args[3])
  for half = 0, 1 do
    local points = {}
    for i = 0, 10 do
      local a = (half + i / 10) * math.pi
      points[#points + 1] = { x = cx + 0.5 + 17 * math.cos(a), y = y + 0.1, z = cz + 0.5 + 14 * math.sin(a) }
    end
    local r = tnx.curves.create("film_hook:rail" .. half, { profile = "nordic_rails:rail", path = true, points = points })
    print("FILM_RAIL " .. tostring(r.ok) .. " " .. tostring(r.reason))
  end
end)

-- Rydder jernbanen i promoverdenen: alt som står så nær sporet at toget ville stoppet, tas vekk. Sier også hva som sto der.
tnx.on("command", function(e)
  if e.name ~= "film_clear_track" then return end
  local seen, gone = {}, {}
  for _, id in ipairs(tnx.curves.list("nordic_rails")) do seen[id] = tnx.curves.get(id).profile == "nordic_rails:track" or nil end
  for id in pairs(seen) do
    local g = tnx.curves.get(id)
    local a, b = tnx.curves.at(id, 0), tnx.curves.at(id, g.length)
    print(("FILM_TRACK %s %.0f %.1f,%.1f,%.1f %.1f,%.1f,%.1f"):format(tostring(id), g.length, a.x, a.y, a.z, b.x, b.y, b.z))
    for d = 0, g.length, 0.5 do
      local p = tnx.curves.at(id, d)
      for u = -3, 3, 0.5 do
        for h = 0, 8 do
          local x, y, z = math.floor(p.x - p.dz * u), math.floor(p.y + 0.01) + h, math.floor(p.z + p.dx * u)
          local n = tnx.world.get_block(x, y, z)
          if n and n ~= "base:air" and not n:find("station") then
            gone[n] = (gone[n] or 0) + 1
            tnx.world.set_block(x, y, z, "base:air")
          end
        end
      end
    end
  end
  for n, k in pairs(gone) do print("FILM_GONE " .. n .. " " .. k) end
end)

-- Sier hvor vognene er og om de har motor.
tnx.on("command", function(e)
  if e.name ~= "film_trains" then return end
  for _, g in ipairs(tnx.subgrids.list()) do
    print(("FILM_CAR %d %s %.1f %.1f %.1f %s %s"):format(g.id, tostring(g.tag), g.x, g.y, g.z, tostring(tnx.world.get_block({ x = 1, y = 0, z = 1, frame = g.id })),
      g.follow and tostring(g.follow.speed) or "-"))
  end
end)

-- Legger ved på et bål: film_feed x y z
tnx.on("command", function(e)
  if e.name ~= "film_feed" then return end
  local r = tnx.machines.insert(tonumber(e.args[1]), tonumber(e.args[2]), tonumber(e.args[3]), "base:oak_log", 6)
  print("FILM_FEED " .. tostring(type(r) == "table" and (r.ok or r.reason) or r))
end)

-- Folk på torget: film_folk x y z antall. De går fram og tilbake mellom tilfeldige steder så lenge det filmes.
local square, folk = nil, {}
local function spot()
  for _ = 1, 20 do
    local x, z = square.x + math.random(-13, 13), square.z + math.random(-8, 8)
    for y = square.y + 4, square.y - 5, -1 do
      if tnx.world.get_block(x, y, z) ~= "base:air" then
        if y <= square.y + 1 and tnx.world.get_block(x, y + 2, z) == "base:air" then return x + 0.5, y + 1, z + 0.5 end
        break
      end
    end
  end
  return square.x + 0.5, square.y + 2, square.z + 6.5
end
local function walk(id)
  local x, y, z = spot()
  tnx.npcs.move_to(id, x, y, z, 1.5)
end
tnx.on("command", function(e)
  if e.name ~= "film_folk" then return end
  square = { x = tonumber(e.args[1]), y = tonumber(e.args[2]), z = tonumber(e.args[3]) }
  for i = 1, tonumber(e.args[4]) do
    local id, x, y, z = "film_hook:folk" .. i, spot()
    local r = tnx.npcs.create(id, "nordic_villages:villager_" .. (i % 2 == 0 and "m" or "f"), x, y, z, "")
    folk[id] = true
    if i == 1 then print("FILM_FOLK " .. tostring(type(r) == "table" and (r.ok or r.reason) or r)) end
  end
  tnx.timers.after(1, "film_hook:walk")
end)
tnx.on("timer", function(e)
  if e.name == "film_hook:walk" then for id in pairs(folk) do walk(id) end end
end)
for _, event in ipairs({ "npc_arrived", "npc_stuck" }) do
  tnx.on(event, function(e)
    local id = e.id and folk[e.id] and e.id or e.npc
    if id and folk[id] then walk(id) end
  end)
end
