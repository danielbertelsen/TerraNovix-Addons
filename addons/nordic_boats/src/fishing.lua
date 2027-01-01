-- Fiskestang: høyreklikk mot vann kaster snella, fra land eller fra en båt. Etter 5-14 sekunder napper det (melding), og du
-- har 3 sekunder på deg til å høyreklikke igjen for å dra inn fisken. For tidlig inndragning gir ingenting.
local ROD = "nordic_boats:fishing_rod"
local FISH = { { "herring", 30 }, { "cod", 25 }, { "salmon", 12 }, { "trout", 15 }, { "pike", 8 }, { "perch", 10 } } -- fisk, vekt
local token = 0
local state = {} -- spiller -> { phase = "wait" | "bite", token = n }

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

-- Spillerens sikte går gjennom vann (e.has_target gjelder bare faste blokker), så stanga skyter en egen stråle
-- fra øyet som også treffer vann. Strålen ser bare verdenens blokker, så båten er ikke i veien.
local REACH = 8

local function aims_at_water(player)
  for _, p in ipairs(tnx.players.list()) do
    if p.id == player and p.eye and p.look then
      local hit = tnx.world.raycast(p.eye.x, p.eye.y, p.eye.z, p.look.x, p.look.y, p.look.z, { max = REACH, fluids = true })
      return hit ~= nil and is_water(hit.block)
    end
  end
  return false
end

tnx.on("item_used", function(e)
  if e.item ~= ROD then return end
  local p = e.player
  local s = state[p]
  if s == nil then
    if not aims_at_water(p) then return end
    token = token + 1
    state[p] = { phase = "wait", token = token }
    tnx.timers.after(5 + math.random() * 9, "nb_bite", { player = p, token = token })
    tnx.players.message(p, "nordic_boats.fish.cast")
  elseif s.phase == "bite" then
    state[p] = nil
    tnx.inventory.give(p, pick(), 1)
    tnx.players.message(p, "nordic_boats.fish.caught")
  else
    state[p] = nil
    tnx.players.message(p, "nordic_boats.fish.reeled")
  end
end)

tnx.on("timer", function(e)
  local d = e.data or {}
  local p = d.player
  if e.name == "nb_bite" then
    local s = state[p]
    if s == nil or s.phase ~= "wait" or s.token ~= d.token then return end
    s.phase = "bite"
    tnx.players.message(p, "nordic_boats.fish.bite")
    tnx.timers.after(3, "nb_lost", { player = p, token = d.token })
  elseif e.name == "nb_lost" then
    local s = state[p]
    if s ~= nil and s.phase == "bite" and s.token == d.token then
      state[p] = nil
      tnx.players.message(p, "nordic_boats.fish.lost")
    end
  end
end)

tnx.on("player_left", function(e) state[e.id] = nil end)
