-- Oppskriftspanelet til venstre for inventaret (Nordic Recipes): oppskriftene til en gjenstand, eller favorittene.
-- Spillet tegner hver oppskrift selv (elementet «recipe»); sources.lua finner dem. R over en gjenstand viser det som lager den,
-- U det den brukes i. Et klikk på en plass går videre til den gjenstanden («Tilbake» går tilbake), Shift-klikk legger
-- oppskriften i rutenettet.
local sources = require("sources")
local PER_PAGE = 2 -- som i Not Enough Items: to under hverandre i et lite panel
local MAX_FAVORITES = 40
local MAX_HISTORY = 20
local state = {}  -- spiller -> { item, mode = "makes"/"uses"/"favorites", group, page, list = { oppføring, ... }, history }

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

-- Fanene (benken, ovnen, en maskin, drops) i den rekkefølgen de dukker opp: liste av { text, at = { plass i s.list, ... } }.
-- Favorittene står på én fane.
local function groups_of(s)
  local groups, by_text = {}, {}
  for i, e in ipairs(s.list) do
    local text = s.mode == "favorites" and "nordic_recipes.favorites" or e.group
    if not by_text[text] then
      by_text[text] = { text = text, at = {} }
      groups[#groups + 1] = by_text[text]
    end
    local at = by_text[text].at
    at[#at + 1] = i
  end
  return groups
end

-- En linje med < tekst >.
local function add_pager(widgets, prev, next_id, text, args)
  widgets[#widgets + 1] = { type = "button", id = prev, text = "<" }
  widgets[#widgets + 1] = { type = "label", inline = true, text = text, args = args }
  widgets[#widgets + 1] = { type = "button", id = next_id, text = ">", inline = true }
end

local function show(player)
  local s = state[player]
  local favs = favorites(player)
  s.groups = groups_of(s)
  s.group = math.max(1, math.min(s.group or 1, #s.groups))
  local group = s.groups[s.group] or { at = {} }
  s.pages = math.max(1, math.ceil(#group.at / PER_PAGE))
  s.page = math.max(1, math.min(s.page, s.pages))
  local widgets = {}
  if #s.history > 0 then widgets[#widgets + 1] = { type = "button", id = "back", text = "nordic_recipes.back" } end
  if s.item then
    local other = s.mode == "makes" and "uses" or "makes"
    widgets[#widgets + 1] = { type = "item", id = "what", item = s.item, enabled = false }
    widgets[#widgets + 1] = { type = "button", id = other, text = "nordic_recipes." .. other, inline = true }
  end
  widgets[#widgets + 1] = { type = "button", id = "favorites", text = "nordic_recipes.favorites", inline = s.item ~= nil, enabled = s.mode ~= "favorites" }
  if s.item and s.mode ~= "favorites" then
    widgets[#widgets + 1] = sources.need_label(s.item) -- blokka selv krever et verktøy (nil: ingen linje)
  end
  if #s.groups > 1 then
    add_pager(widgets, "prev_group", "next_group", group.text)
  elseif group.text and s.mode ~= "favorites" then
    widgets[#widgets + 1] = { type = "label", text = group.text }
  end
  if #s.list == 0 then
    widgets[#widgets + 1] = { type = "label", text = "nordic_recipes.none_" .. s.mode }
  end
  for n = (s.page - 1) * PER_PAGE + 1, math.min(s.page * PER_PAGE, #group.at) do
    local i = group.at[n]
    local e = s.list[i]
    e.widget.id = "r" .. i
    widgets[#widgets + 1] = e.widget
    local locked = sources.locked_labels(player, e)
    for _, label in ipairs(locked or {}) do widgets[#widgets + 1] = label end
    if e.needs then widgets[#widgets + 1] = sources.need_label(e.needs) end
    widgets[#widgets + 1] = { type = "button", id = "f" .. i, text = favorite_index(favs, e) and "nordic_recipes.favorite_remove" or "nordic_recipes.favorite_add" }
    if e.recipe and not locked then
      widgets[#widgets + 1] = { type = "button", id = "p" .. i, text = "nordic_recipes.fill", inline = true }
    end
    if e.shapeless then
      widgets[#widgets + 1] = { type = "label", text = "nordic_recipes.shapeless", size = 13, color = "#a99d8d" }
    end
  end
  if s.pages > 1 then add_pager(widgets, "prev", "next", "nordic_recipes.page", { page = s.page, pages = s.pages }) end
  tnx.ui.open(player, "recipes", { title = "nordic_recipes.title_" .. s.mode, side = "left", dock = true, fit = true, width = 340, widgets = widgets })
end

local M = {}

-- Historikken for neste visning: den gamle, pluss det som vises nå hvis det byttes til noe annet. Lukkes panelet, er
-- den borte.
local function history_to(s, item, mode)
  if not s then return {} end
  local history = s.history
  if s.item ~= item or s.mode ~= mode then
    history[#history + 1] = { item = s.item, mode = s.mode, group = s.group, page = s.page }
    if #history > MAX_HISTORY then table.remove(history, 1) end
  end
  return history
end

-- Viser oppskriftene for gjenstanden. `mode`: "makes" (det som lager den) eller "uses" (det den brukes i).
function M.open(player, item, mode)
  if item:sub(1, 1) == "#" then return end -- en merkelapp er ikke en gjenstand (serveren har sjekket resten)
  state[player] = { item = item, mode = mode, page = 1, list = sources.find(item, mode), history = history_to(state[player], item, mode) }
  show(player)
end

local function open_favorites(player, page)
  local s = state[player]
  local item = s and s.item
  state[player] = { item = item, mode = "favorites", page = page or 1, list = favorite_list(player), history = history_to(s, item, "favorites") }
  show(player)
end

-- «Tilbake»: forrige visning, på samme fane og side.
local function back(player, s)
  local last = table.remove(s.history)
  if not last then return end
  state[player] = { item = last.item, mode = last.mode, group = last.group, page = last.page, history = s.history,
    list = last.mode == "favorites" and favorite_list(player) or sources.find(last.item, last.mode) }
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
  local fill = entry and (kind == "p" or kind == "r" and e.shift and entry.recipe)
  if fill and sources.locked_labels(e.player, entry) then
    show(e.player) -- låst: ingenting legges inn, og panelet viser hva som mangler
  elseif fill then
    tnx.ui.fill_recipe(e.player, entry.recipe) -- Shift-klikk eller «Legg inn»: ingrediensene inn i rutenettet
  elseif entry and kind == "f" then
    toggle_favorite(e.player, s, entry)
  elseif e.item then -- et klikk på en plass i en oppskrift: videre til den gjenstanden
    M.open(e.player, e.item, e.right and "uses" or "makes")
  elseif e.button == "back" then
    back(e.player, s)
  elseif e.button == "favorites" then
    open_favorites(e.player)
  elseif (e.button == "makes" or e.button == "uses") and s.item then
    M.open(e.player, s.item, e.button)
  elseif e.button == "prev" or e.button == "next" then
    s.page = (s.page - 1 + (e.button == "next" and 1 or -1)) % s.pages + 1
    show(e.player)
  elseif (e.button == "prev_group" or e.button == "next_group") and #s.groups > 1 then
    s.group = (s.group - 1 + (e.button == "next_group" and 1 or -1)) % #s.groups + 1
    s.page = 1
    show(e.player)
  end
end)

tnx.on("ui_closed", function(e)
  if e.window == "recipes" then state[e.player] = nil end
end)

return M
