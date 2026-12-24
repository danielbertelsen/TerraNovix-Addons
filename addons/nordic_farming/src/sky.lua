-- Vær og årstid for vekstene og biene.
local M = {}

function M.winter()
  local cal = tnx.calendar and tnx.calendar.get and tnx.calendar.get()
  return cal ~= nil and cal.season == "winter"
end

function M.raining()
  local w = tnx.weather and tnx.weather.get and tnx.weather.get()
  return w ~= nil and w.precipitation == "rain"
end

return M
