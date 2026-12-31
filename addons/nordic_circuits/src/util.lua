-- Felles hjelpere: retning fra blokk-id-ens dreiing, og naboceller.
-- Dreide blokker heter <id> (forsiden mot sør), <id>_rw (vest), <id>_rn (nord), <id>_re (øst), og med up_down
-- <id>_ru (opp) og <id>_rd (ned). SUFFIX er bare de fire vannrette (portene på gulvet). Porter på vegg heter
-- <id>_w<vegg><utgang>: veggen plata ligger mot (n, e, s, w) og utgangen sett av den som ser på plata (u, d, l, r).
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
  if not base then base, suf = id:match("^(.-)(_w[nesw][udlr])$") end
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

-- Veggen i cella (x, y, z) spilleren siktet på da de satte noe der: siktelinja går gjennom cella og ut mot blokka det ble
-- klikket på. Gir siden (n, e, s, w) og treffpunktet målt fra midten av cella, eller nil (gulv, tak, ingen blokk bak).
local SIDES = { x = { [-1] = "w", [1] = "e" }, z = { [-1] = "n", [1] = "s" } }
function U.wall_aimed(player, x, y, z)
  for _, p in ipairs(tnx.players.list() or {}) do
    if p.id == player and p.eye and p.look then
      local cell, near, far, axis = { x = x, y = y, z = z }, -math.huge, math.huge, nil
      for _, a in ipairs({ "x", "y", "z" }) do
        if p.look[a] ~= 0 then
          local t0, t1 = (cell[a] - p.eye[a]) / p.look[a], (cell[a] + 1 - p.eye[a]) / p.look[a]
          if t0 > t1 then t0, t1 = t1, t0 end
          near = math.max(near, t0)
          if t1 < far then far, axis = t1, a end
        end
      end
      if near > far or far <= 0 or far > 10 or axis == "y" then return nil end
      local step = p.look[axis] > 0 and 1 or -1
      cell[axis] = cell[axis] + step
      if U.empty(U.block(cell.x, cell.y, cell.z)) then return nil end
      return SIDES[axis][step], { x = p.eye.x + p.look.x * far - x - 0.5, y = p.eye.y + p.look.y * far - y - 0.5,
        z = p.eye.z + p.look.z * far - z - 0.5 }
    end
  end
  return nil
end

function U.block(x, y, z)
  return tnx.world.get_block(x, y, z) or "base:air"
end

function U.empty(id)
  return id == "base:air" or id == nil
end

return U
