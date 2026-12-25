-- Oppskriftspanelet til venstre for inventaret (Nordic Recipes): oppskriftene til en gjenstand, eller favorittene.
-- Spillet tegner hver oppskrift selv (elementet «recipe»); sources.lua finner dem. R over en gjenstand viser det som lager den,
-- U det den brukes i. Et klikk på en plass går videre til den gjenstanden, Shift-klikk legger oppskriften i rutenettet.
local sources = require("sources")
local PER_PAGE = 3 -- får plass i høyden på en vanlig skjerm; panelet blar på en mindre
local MAX_FAVORITES = 40
local state = {}  -- spiller -> { item, mode = "makes"/"uses"/"favorites", page, list = { oppføring, ... } }

-- Favorittene til spilleren i denne verdenen: liste av { key, item, mode }.
local function favorites(player)
  return tnx.data.get("favorites_" .. player) or {}
end

local function favorite_index(favs, e)
  for i, f in ipairs(favs) do
    if f.key == e.key then return i end
  end
end

-- Favorittene som oppføringer. En oppskrift som er borte (addonen er slått av) hoppes over.
local function favorite_list(player)
  local list, found = {}, {}
  for _, f in ipairs(favorites(player)) do
    local id = f.item .. "\n" .. f.mode
    found[id] = found[id] or sources.find(f.item, f.mode)
    for _, e in ipairs(found[id]) do
      if e.key == f.key then
        e.item, e.mode = f.item, f.mode
        list[#list + 1] = e
        break
      end
    end
  end
  return list
end

local function show(player)
  local s = state[player]
  local favs = favorites(player)
  local pages = math.max(1, math.ceil(#s.list / PER_PAGE))
  s.page = math.max(1, math.min(s.page, pages))
  local widgets = {}
  if s.item then widgets[#widgets + 1] = { type = "item", id = "what", item = s.item, enabled = false } end
  widgets[#widgets + 1] = { type = "button", id = "makes", text = "nordic_recipes.makes", inline = s.item ~= nil, enabled = s.item ~= nil and s.mode ~= "makes" }
  widgets[#widgets + 1] = { type = "button", id = "uses", text = "nordic_recipes.uses", inline = true, enabled = s.item ~= nil and s.mode ~= "uses" }
  widgets[#widgets + 1] = { type = "button", id = "favorites", text = "nordic_recipes.favorites", inline = true, enabled = s.mode ~= "favorites" }
  if pages > 1 then -- over oppskriftene, så blaingen ikke rulles ut av syne
    widgets[#widgets + 1] = { type = "button", id = "prev", text = "<" }
    widgets[#widgets + 1] = { type = "button", id = "next", text = ">", inline = true }
    widgets[#widgets + 1] = { type = "label", inline = true, text = "nordic_recipes.page", args = { page = s.page, pages = pages } }
  end
  if #s.list == 0 then
    widgets[#widgets + 1] = { type = "label", text = "nordic_recipes.none_" .. s.mode }
  end
  for i = (s.page - 1) * PER_PAGE + 1, math.min(s.page * PER_PAGE, #s.list) do
    local e = s.list[i]
    widgets[#widgets + 1] = { type = "button", id = "f" .. i, text = favorite_index(favs, e) and "nordic_recipes.favorite_remove" or "nordic_recipes.favorite_add" }
    if e.recipe then
      widgets[#widgets + 1] = { type = "button", id = "p" .. i, text = "nordic_recipes.fill", inline = true }
    end
    e.widget.id = "r" .. i
    widgets[#widgets + 1] = e.widget
  end
  tnx.ui.open(player, "recipes", { title = "nordic_recipes.recipes", side = "left", dock = true, widgets = widgets })
end

local M = {}

-- Viser oppskriftene for gjenstanden. `mode`: "makes" (det som lager den) eller "uses" (det den brukes i).
function M.open(player, item, mode)
  if item:sub(1, 1) == "#" then return end -- en merkelapp er ikke en gjenstand (serveren har sjekket resten)
  state[player] = { item = item, mode = mode, page = 1, list = sources.find(item, mode) }
  show(player)
end

local function open_favorites(player, page)
  local s = state[player]
  state[player] = { item = s and s.item, mode = "favorites", page = page or 1, list = favorite_list(player) }
  show(player)
end

-- Legger oppføringen til i favorittene, eller tar den ut.
local function toggle_favorite(player, s, e)
  local favs = favorites(player)
  local at = favorite_index(favs, e)
  if at then
    table.remove(favs, at)
  elseif #favs < MAX_FAVORITES then
    favs[#favs + 1] = { key = e.key, item = e.item or s.item, mode = e.mode or s.mode }
  end
  tnx.data.set("favorites_" .. player, favs)
  if s.mode == "favorites" then open_favorites(player, s.page) else show(player) end
end

tnx.register_key({ id = "recipe", key = "R", text = "nordic_recipes.key.recipe", context = "item" })
tnx.register_key({ id = "uses", key = "U", text = "nordic_recipes.key.uses", context = "item" })

tnx.on("key_pressed", function(e)
  if e.key == "recipe" then M.open(e.player, e.item, "makes") end
  if e.key == "uses" then M.open(e.player, e.item, "uses") end
end)

tnx.on("ui_action", function(e)
  local s = state[e.player]
  if e.window ~= "recipes" or not s then return end
  local kind, n = e.button:match("^([rfp])(%d+)$")
  local entry = n and s.list[tonumber(n)]
  if entry and (kind == "p" or kind == "r" and e.shift and entry.recipe) then
    tnx.ui.fill_recipe(e.player, entry.recipe) -- Shift-klikk eller «Legg inn»: ingrediensene inn i rutenettet
  elseif entry and kind == "f" then
    toggle_favorite(e.player, s, entry)
  elseif e.item then -- et klikk på en plass i en oppskrift: videre til den gjenstanden
    M.open(e.player, e.item, e.right and "uses" or "makes")
  elseif e.button == "favorites" then
    open_favorites(e.player)
  elseif (e.button == "makes" or e.button == "uses") and s.item then
    M.open(e.player, s.item, e.button)
  elseif e.button == "prev" or e.button == "next" then
    local pages = math.max(1, math.ceil(#s.list / PER_PAGE))
    s.page = (s.page - 1 + (e.button == "next" and 1 or -1)) % pages + 1
    show(e.player)
  end
end)

tnx.on("ui_closed", function(e)
  if e.window == "recipes" then state[e.player] = nil end
end)

return M
