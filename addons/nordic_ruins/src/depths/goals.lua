-- The goal under the ground: every kind of place has one relic in its great chest (loot.lua), and the three together make the
-- rune lantern (recipes.json). Notices tell the player what to do at each step. mood.lua calls near() with the parts round a player.
local P, T = "nordic_ruins:", "mod.nordic_ruins."
local G = {}
local RELICS = { grave = "kings_seal", mine = "mountain_heart", troll = "troll_stone" }
local ORDER = { "grave", "mine", "troll" }
local GREAT = { king = true, ship = true, throne = true, well = true, vein = true, office = true, pit = true, hoard = true, nest = true, shrine = true }

local said = {} -- player id -> { key -> true }, this session

local function once(p, key)
  said[p.id] = said[p.id] or {}
  if said[p.id][key] then return false end
  said[p.id][key] = true
  return true
end

local function has(p, kind) return tnx.data.get("got:" .. p.id .. ":" .. RELICS[kind]) == true end
local function name(kind) return "item:" .. P .. RELICS[kind] end

-- The player is underground and there is a place within reach: say once in the world that there is something to look for.
function G.below(p)
  if tnx.data.get("hint:" .. p.id) or not once(p, "hint") then return end
  tnx.data.set("hint:" .. p.id, true)
  tnx.notify(p.id, { title = T .. "hint", text = T .. "hint_text", icon = P .. "rune_lantern", seconds = 10 })
end

-- parts: the parts of places close to the player, { d, kind, great, place }.
function G.near(p, parts)
  for _, a in ipairs(parts) do
    if a.d < 8 and once(p, a.place) then
      tnx.notify(p.id, { title = T .. "enter." .. a.kind, text = T .. (has(p, a.kind) and "done" or "goal"), args = { item = name(a.kind) },
        icon = P .. RELICS[a.kind], seconds = 8 })
    end
    if a.great and a.d < 10 and once(p, "great:" .. a.place) then
      tnx.notify(p.id, { title = T .. "great", text = T .. "great_text", icon = "base:chest" })
    end
  end
end

function G.is_great(piece) return GREAT[piece.id:match("_(%a+)$") or ""] == true end

-- A relic the player carries for the first time.
function G.look(p)
  for _, kind in ipairs(ORDER) do
    if not has(p, kind) and (tnx.inventory.count(p.id, P .. RELICS[kind]) or 0) > 0 then
      tnx.data.set("got:" .. p.id .. ":" .. RELICS[kind], true)
      local left = {}
      for _, k in ipairs(ORDER) do
        if not has(p, k) then left[#left + 1] = T .. "where." .. RELICS[k] end
      end
      if #left == 0 then
        tnx.notify(p.id, { title = T .. "all", text = T .. "all_text", icon = P .. "rune_lantern", seconds = 12 })
      else
        tnx.notify(p.id, { title = T .. "got", text = T .. (#left == 2 and "missing" or "missing_one"),
          args = { item = name(kind), n = 3 - #left, a = left[1], b = left[2] }, icon = P .. RELICS[kind], seconds = 8 })
      end
    end
  end
end

tnx.on("item_crafted", function(e)
  if e.item == P .. "rune_lantern" then
    tnx.notify(e.player, { title = T .. "lantern", text = T .. "lantern_text", icon = e.item, seconds = 10 })
  end
end)
tnx.on("world_started", function() said = {} end)
tnx.on("player_left", function(e) said[e.id] = nil end)

return G
