-- Vær og årstid for biene. Vekstene (crops.json) får det av motoren.
local M = {}

function M.winter()
  local cal = tnx.calendar and tnx.calendar.get and tnx.calendar.get()
  return cal ~= nil and cal.season == "winter"
end

-- Regn eller sludd akkurat her (punkt 641): været tolkes per sted, så det kan regne i dalen og snø på fjellet. Under tak er det tørt.
function M.raining(p)
  local c = tnx.climate.at(p.x, p.y, p.z)
  return c ~= nil and c.wet
end

return M
