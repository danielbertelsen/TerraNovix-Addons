-- Brøytingen (punkt 676): snøen i toghøyde nær sporet tas vekk. Ett `world.scan` leser et helt stykke spor, og blokkene tas bort
-- litt om gangen: hver endring koster, og mange på én gang ga hakk.
local SEG = 4            -- blokker spor per skann
local HALF = 3           -- blokker til siden for sporet
local EVERY = 0.1        -- sekunder mellom hver runde
local SPREAD = 15        -- køen tømmes over omtrent så mange runder, minst LEAST blokker per runde
local LEAST = 4
local queue, first, last, queued = {}, 1, 0, {} -- blokkene som venter, i den rekkefølgen toget når dem
local running = false
local P = {}

local function snow(b) return b == "base:snow" or b:find("snow_layer", 1, true) ~= nil end
P.snow = snow

local function clear(q)
  queued[q.key] = nil
  local b = tnx.world.get_block(q.x, q.y, q.z)
  if b and snow(b) then tnx.world.set_block(q.x, q.y, q.z, "base:air") end
end

-- Snøen fra avstanden `from` til `to` (`from` kan være størst). `at(d)` gir punkt og retning i avstanden d, og `lift` er hvor
-- høyt over sporet det punktet ligger (ruta til et tog går i RIDE). Hele snøblokker nærmere `from` enn `near` stopper toget før
-- køen rekker dem, så de tas med en gang. Resten legges i køen.
function P.plow(at, from, to, lift, near)
  local dir = to < from and -1 or 1
  local a = at(from)
  for d = 0, math.abs(to - from) - 0.001, SEG do
    local b = at(from + dir * math.min(d + SEG, math.abs(to - from)))
    local low = math.ceil(math.min(a.y, b.y) - lift - 0.05)
    local found = tnx.world.scan(math.min(a.x, b.x) - HALF, low, math.min(a.z, b.z) - HALF,
      math.max(a.x, b.x) + HALF, math.ceil(math.max(a.y, b.y) - lift - 0.05) + 1, math.max(a.z, b.z) + HALF, { positions = true, max = 4096 })
    local dx, dz = b.x - a.x, b.z - a.z
    local len = math.sqrt(dx * dx + dz * dz)
    for _, q in ipairs(len > 0 and found.positions or {}) do
      local rx, rz = q.x + 0.5 - a.x, q.z + 0.5 - a.z
      local along, off = (rx * dx + rz * dz) / len, math.abs(rz * dx - rx * dz) / len
      if snow(q.block) and off <= HALF + 0.5 and along > -1 and along < len + 1 then
        q.key = q.x .. " " .. q.y .. " " .. q.z
        if q.block == "base:snow" and d + along < near then
          clear(q)
        elseif not queued[q.key] then
          queued[q.key] = true
          last = last + 1 -- `#queue` gjelder ikke når plassene foran er tømt
          queue[last] = q
        end
      end
    end
    a = b
  end
  if queue[first] and not running then
    running = true
    tnx.timers.every(EVERY, "plow")
  end
end

tnx.on("timer", function(e)
  if e.name ~= "plow" then return end
  for _ = 1, math.max(LEAST, math.ceil((last - first + 1) / SPREAD)) do
    local q = queue[first]
    if not q then break end
    queue[first], first = nil, first + 1
    clear(q)
  end
  if not queue[first] then
    queue, first, last, running = {}, 1, 0, false
    tnx.timers.cancel("plow")
  end
end)

return P
