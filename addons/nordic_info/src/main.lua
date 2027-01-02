-- Nordic Info (punkt 940, 946): a small panel with position, biome, time played, weather, temperature, pollution and room.
-- Each line is a HUD element with `panel = true`, so the game draws one frame around them.
local M, T = "nordic_info:", "mod.nordic_info."

-- Seconds played in this world, per player name (the player id is new every time someone joins). Counted from when the addon was turned on.
local function played(p)
  local key = "played." .. tostring(p.name or p.id):sub(1, 48)
  local s = (tnx.data.get(key) or 0) + 1
  tnx.data.set(key, s)
  return s
end

local function round(v) return math.floor(v + 0.5) end

local function line(p, id, order, text, args)
  if not tnx.settings.get(id, p.id) then return tnx.hud.remove(p.id, id) end
  if not text then return tnx.hud.remove(p.id, id) end
  tnx.hud.set(p.id, id, { type = "icon", image = M .. id, size = 20, panel = true, order = order,
    anchor = tnx.settings.get("corner", p.id), text = text, args = args })
end

local function weather_line(climate, frame)
  local w = tnx.weather.get(frame)
  if not w or not w.type then return nil end
  local args = { w = "weather.name." .. w.type }
  if climate and climate.precipitation ~= "" then
    args.f = "weather.phase." .. climate.precipitation
    return T .. "weather_falls", args
  end
  return T .. "weather", args
end

local function pollution_line(here)
  local worst = 0
  for _, t in ipairs({ here.air, here.ground }) do
    for _, v in pairs(t) do worst = math.max(worst, v) end
  end
  if worst < 1 then return nil end -- clean: no line (also in a world where nothing pollutes)
  return T .. "pollution", { level = T .. "level." .. here.level }
end

-- The room the player is in, as the game's room detection sees it (the same one that keeps warmth and smoke in): approved when it
-- is closed. Outdoors there is no line.
local function room_line(p, climate)
  if not tnx.settings.get("room", p.id) then return nil end
  local room = tnx.rooms.of("player:" .. p.id)
  if not room and climate and climate.sheltered then -- under a roof: a room built before the addon was turned on is found this way
    tnx.rooms.rescan(p.x, p.y + 0.5, p.z)
    room = tnx.rooms.of("player:" .. p.id)
    if not room then return T .. "room.none" end
  end
  if not room then return nil end
  return T .. (room.sealed and "room.ok" or "room.open")
end

local function update(p, climate, dirt, seconds)
  line(p, "position", 1, T .. "position", { x = math.floor(p.x), y = math.floor(p.y), z = math.floor(p.z) })
  line(p, "biome", 2, climate and climate.biome ~= "" and T .. "biome" or nil, climate and { b = "biome." .. climate.biome:gsub(":", ".") })
  line(p, "played", 3, T .. "played", { h = seconds // 3600, m = seconds // 60 % 60 })
  local text, args = weather_line(climate, p.frame)
  line(p, "weather", 4, text, args)
  line(p, "temperature", 5, climate and T .. "temperature" or nil, climate and { t = round(climate.temperature) })
  line(p, "pollution", 6, pollution_line(dirt))
  line(p, "room", 7, room_line(p, climate))
end

tnx.on("world_started", function()
  tnx.rooms.enable({ detect = "building" })
  tnx.timers.every(1, M .. "round")
end)
tnx.on("timer", function(e)
  if e.name ~= M .. "round" then return end
  local players = tnx.players.list()
  if #players == 0 then return end
  local places = {}
  for i, p in ipairs(players) do places[i] = { x = p.x, y = p.y, z = p.z, frame = p.frame } end
  local climate, dirt = tnx.climate.at_many(places), tnx.pollution.at_many(places)
  for i, p in ipairs(players) do update(p, climate[i] or nil, dirt[i], played(p)) end
end)
