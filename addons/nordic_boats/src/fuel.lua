-- Brensel i motorbåten: samme varer og brenntid som i ovnen. En kull er 80 sekunder på fullt pådrag med én motor.
local F = {}
local FUEL = { { "base:coal", 80 }, { "#base:logs", 15 }, { "#base:planks", 15 }, { "base:stick", 5 } }
-- shortcut: resten av biten som brenner, huskes ikke når verden lukkes (høyst én kull), lagre den i tnx.data hvis noen merker det
local fire = {} -- båt -> sekunder igjen

-- Brenner `need` sekunder for båten. False når kassene er tomme.
function F.burn(id, boxes, need)
  local left = fire[id] or 0
  for _, box in ipairs(boxes) do
    for _, f in ipairs(FUEL) do
      while left < need do
        local r = tnx.containers.extract(box, f[1], 1)
        if not r.ok or (r.moved or 0) < 1 then break end
        left = left + f[2]
      end
    end
  end
  fire[id] = math.max(0, left - need)
  return left >= need
end

function F.minutes(boxes, engines)
  local sum = 0
  for _, box in ipairs(boxes) do
    for _, f in ipairs(FUEL) do sum = sum + f[2] * (tnx.containers.count(box, f[1]).count or 0) end
  end
  if boxes[1] then sum = sum + (fire[boxes[1].frame] or 0) end
  return math.floor(sum / math.max(1, engines) / 60)
end

return F
