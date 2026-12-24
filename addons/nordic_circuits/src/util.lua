-- Felles hjelpere: retning fra blokk-id-ens dreiing, og naboceller.
-- Dreide blokker heter <id> (forsiden mot sør), <id>_rw (vest), <id>_rn (nord), <id>_re (øst), og med up_down
-- <id>_ru (opp) og <id>_rd (ned). SUFFIX er bare de fire vannrette (portene).
local U = {}

U.M = "nordic_circuits:"
U.SUFFIX = { "", "_rw", "_rn", "_re" }

-- forsiden, baksiden og venstre/høyre sett fra blokka (mot forsiden), som flatenavn og steg
local FACES = {
  [""]    = { front = "south", back = "north", left = "east",  right = "west",  d = { 0, 0, 1 } },
  ["_rw"] = { front = "west",  back = "east",  left = "south", right = "north", d = { -1, 0, 0 } },
  ["_rn"] = { front = "north", back = "south", left = "west",  right = "east",  d = { 0, 0, -1 } },
  ["_re"] = { front = "east",  back = "west",  left = "north", right = "south", d = { 1, 0, 0 } },
  ["_ru"] = { d = { 0, 1, 0 } },
  ["_rd"] = { d = { 0, -1, 0 } },
}
U.FACES = FACES

-- "nordic_circuits:piston_rw" -> "nordic_circuits:piston", "_rw"
function U.split(id)
  local base, suf = id:match("^(.-)(_r[wneud])$")
  if base then return base, suf end
  return id, ""
end

-- retningen (steg) til en dreid blokk, eller nil hvis id-en ikke er en av basene
function U.facing(id, bases)
  local base, suf = U.split(id)
  if not bases[base] then return nil end
  return FACES[suf], base, suf
end

-- som pairs(), men alltid i samme rekkefølge. Alt som registreres i en løkke må bruke denne: server og klient må få blokkene
-- i lik rekkefølge, ellers blir spilleren avvist («Blokklista er ikke lik serverens»).
function U.sorted(t)
  local keys, i = {}, 0
  for k in pairs(t) do keys[#keys + 1] = k end
  table.sort(keys)
  return function()
    i = i + 1
    return keys[i], t[keys[i]]
  end
end

function U.block(x, y, z)
  return tnx.world.get_block(x, y, z) or "base:air"
end

function U.empty(id)
  return id == "base:air" or id == nil
end

return U
