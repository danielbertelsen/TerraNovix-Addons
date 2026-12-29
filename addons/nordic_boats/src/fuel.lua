-- Brensel i motorbåten: samme varer og brenntid som i ovnen. En kull er 80 sekunder på fullt pådrag med én motor.
local F = {}
local FUEL = { { "base:coal", 80 }, { "#base:logs", 15 }, { "#base:planks", 15 }, { "base:stick", 5 } }
-- Fulle jerrykanner fra Nordic Oil: { vare, sekunder, tom kanne }. Én kanne varer lenger enn en full stabel kull.
if tnx.mods.is_loaded("nordic_oil") then
  local can = "nordic_oil:jerry_can"
  FUEL[#FUEL + 1] = { can .. "_nordic_oil_diesel", 7200, can }
  FUEL[#FUEL + 1] = { can .. "_nordic_oil_petrol", 5400, can }
end
local fire = {} -- båt (tekst) -> sekunder igjen. Lagres når en kanne åpnes og når verden lukkes
local function save() tnx.data.set("fire", fire) end
tnx.on("world_started", function() fire = tnx.data.get("fire") or {} end)
tnx.on("world_stopping", save)

-- Brenner `need` sekunder for båten. False når kassene er tomme.
function F.burn(id, boxes, need)
  local key = tostring(id)
  local left, opened = fire[key] or 0, false
  for _, box in ipairs(boxes) do
    for _, f in ipairs(FUEL) do
      while left < need do
        local r = tnx.containers.extract(box, f[1], 1)
        if not r.ok or (r.moved or 0) < 1 then break end
        left = left + f[2]
        if f[3] then
          tnx.containers.insert(box, f[3], 1)
          opened = true
        end
      end
    end
  end
  fire[key] = left > need and left - need or nil
  if opened then save() end
  return left >= need
end

function F.minutes(boxes, engines)
  local sum = 0
  for _, box in ipairs(boxes) do
    for _, f in ipairs(FUEL) do sum = sum + f[2] * (tnx.containers.count(box, f[1]).count or 0) end
  end
  if boxes[1] then sum = sum + (fire[tostring(boxes[1].frame)] or 0) end
  return math.floor(sum / math.max(1, engines) / 60)
end

return F
