-- Oppskriftene til en gjenstand, vist i et sidepanel til venstre for inventaret (Nordic Recipes 0.2).
-- Spillet tegner hver oppskrift selv (elementet «recipe»); her hentes oppskriftene og gjøres om til det elementet.
-- R over en gjenstand viser det som lager den, U det den brukes i. Et klikk på en plass i en oppskrift går videre til den gjenstanden.
local PER_PAGE = 6 -- panelet blar når de ikke får plass i høyden
local state = {}  -- spiller -> { item, mode = "makes"/"uses", page, list = { element, ... } }
local machine_block -- maskin-id -> blokka, lest første gang

local function block_of(machine)
  if not machine_block then
    machine_block = {}
    for _, m in ipairs(tnx.machines.types()) do machine_block[m.id] = m.block end
  end
  return machine_block[machine]
end

-- En oppskrift fra recipes.* som et «recipe»-element: mønsteret rute for rute i benken, ellers ingrediensene på rad.
local function crafting_widget(r)
  local w = { type = "recipe", layout = r.type == "smelting" and "furnace" or "grid", inputs = {},
    outputs = { { item = r.result.item, count = r.result.count } } }
  if r.time and r.time > 0 then w.time = r.time end
  if r.station == "furnace" then w.station = "base:furnace" else w.station = r.station_block end -- blokka som er stasjonen
  local by_item = {}
  for _, ing in ipairs(r.ingredients) do by_item[ing.item] = ing end
  if r.type == "shaped" then
    w.columns = 1
    for _, row in ipairs(r.pattern) do w.columns = math.max(w.columns, #row) end
    for _, row in ipairs(r.pattern) do
      for i = 1, w.columns do
        local item = r.key[row:sub(i, i)]
        w.inputs[#w.inputs + 1] = item and { item = item, items = by_item[item] and by_item[item].items } or {}
      end
    end
  else
    for _, ing in ipairs(r.ingredients) do w.inputs[#w.inputs + 1] = { item = ing.item, count = ing.count, items = ing.items } end
  end
  return w
end

-- Bufferne i en maskinoppskrift ({ id = mengde }) som plasser, i fast rekkefølge. En #merkelapp får gjenstandene den står for.
local function slots(amounts, chance)
  local ids = {}
  for id in pairs(amounts) do ids[#ids + 1] = id end
  table.sort(ids)
  local out = {}
  for i = 1, math.min(#ids, chance and 6 or 12) do
    local id = ids[i]
    local s = { item = id, count = amounts[id] }
    if chance then
      if chance[id] then s.chance = chance[id] end
    elseif id:sub(1, 1) == "#" then
      s.items = {}
      for _, it in ipairs(tnx.items.list({ tag = id })) do
        if #s.items < 32 then s.items[#s.items + 1] = it.id end
      end
    end
    out[#out + 1] = s
  end
  return out
end

local function machine_widget(r)
  return { type = "recipe", layout = "flow", columns = 2, time = r.time, station = block_of(r.machine),
    inputs = slots(r.inputs), outputs = slots(r.outputs, type(r.chance) == "table" and r.chance or {}) }
end

-- Alle oppskriftene som lager (`makes`) eller bruker (`uses`) gjenstanden: håndverk og ovn først, så maskiner.
local function find(item, mode)
  local list = {}
  for _, r in ipairs(mode == "makes" and tnx.recipes.for_item(item) or tnx.recipes.uses(item)) do
    list[#list + 1] = crafting_widget(r)
  end
  for _, r in ipairs(tnx.production.recipes(mode == "makes" and { produces = item } or { uses = item })) do
    if next(r.inputs) and next(r.outputs) then list[#list + 1] = machine_widget(r) end
  end
  return list
end

local function show(player)
  local s = state[player]
  local pages = math.max(1, math.ceil(#s.list / PER_PAGE))
  s.page = math.max(1, math.min(s.page, pages))
  local widgets = {
    { type = "item", id = "what", item = s.item, enabled = false },
    { type = "button", id = "makes", text = "nordic_recipes.makes", inline = true, enabled = s.mode ~= "makes" },
    { type = "button", id = "uses", text = "nordic_recipes.uses", inline = true, enabled = s.mode ~= "uses" },
  }
  if pages > 1 then -- over oppskriftene, så blaingen ikke rulles ut av syne
    widgets[#widgets + 1] = { type = "button", id = "prev", text = "<" }
    widgets[#widgets + 1] = { type = "label", text = "nordic_recipes.page", args = { page = s.page, pages = pages }, inline = true }
    widgets[#widgets + 1] = { type = "button", id = "next", text = ">", inline = true }
  end
  if #s.list == 0 then
    widgets[#widgets + 1] = { type = "label", text = s.mode == "makes" and "nordic_recipes.none_makes" or "nordic_recipes.none_uses" }
  end
  for i = (s.page - 1) * PER_PAGE + 1, math.min(s.page * PER_PAGE, #s.list) do
    local w = s.list[i]
    w.id = "r" .. i
    widgets[#widgets + 1] = w
  end
  tnx.ui.open(player, "recipes", { title = "nordic_recipes.recipes", side = "left", dock = true, widgets = widgets })
end

local M = {}

-- Viser oppskriftene for gjenstanden. `mode`: "makes" (det som lager den) eller "uses" (det den brukes i).
function M.open(player, item, mode)
  if item:sub(1, 1) == "#" then return end -- en merkelapp er ikke en gjenstand (serveren har sjekket resten)
  state[player] = { item = item, mode = mode, page = 1, list = find(item, mode) }
  show(player)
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
  if e.item then -- et klikk på en plass i en oppskrift: videre til den gjenstanden
    M.open(e.player, e.item, e.right and "uses" or "makes")
  elseif e.button == "makes" or e.button == "uses" then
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
