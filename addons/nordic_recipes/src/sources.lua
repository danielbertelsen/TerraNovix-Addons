-- Alt som lager eller bruker en gjenstand, som oppføringer panelet kan vise (Nordic Recipes 0.3):
-- { key = fast navn (til favoritter), recipe = id for rutenettet (kan legges inn), widget = elementet «recipe»,
--   group = tekstnøkkelen til fanen (benken, ovnen, maskinen, drops), shapeless = true uten fast mønster,
--   id = oppskriftens id i spillet (for låsen; ikke på drops og egne oppskrifter),
--   needs = blokk-id-en når oppføringen er drops fra en blokk (for verktøykravet) }.
-- Kilder: håndverk og ovn (recipes.*), maskiner (production.recipes), det blokker og dyr slipper (blocks.list, mobs.types)
-- og oppskrifter andre addons har lagt i registeret `nordic_recipes:recipes`. Avslåtte gjenstander vises aldri.
local M = { ALL = 65536 } -- ALL: så mange listene kan ha (standard er 1000, og alle Nordic-addonene har rundt 8000 gjenstander)

tnx.register_extension_point({ id = "nordic_recipes:recipes",
  description = "Egne oppskrifter som Nordic Recipes skal vise (bier, handel, noe en maskin gjør uten oppskrift)",
  fields = { layout = "string?", columns = "integer?", inputs = "table", outputs = "table", station = "string?", time = "number?", arrow = "table?" } })
tnx.register_extension_point({ id = "nordic_recipes:machine_views",
  description = "Hvor plassene står når en maskins oppskrifter vises: id = maskinen, slots = { [buffer] = { x, y } }, arrow = { x, y }",
  fields = { slots = "table", arrow = "table" } })

local machine_block, known, views, eggs -- lest første gang de trengs
local droppers -- alt som slipper noe: { kind, source, shown, drops } (å liste alle blokkene tar 30 ms, så bare én gang)
local needs -- blokk -> { tool, tier }: blokka slipper ingenting uten det verktøyet
local members = {} -- #merkelapp -> gjenstandene som er med og ikke er slått av (ett oppslag i spillet tar over 100 ms)

local function load_lists()
  if known then return end
  known, eggs, machine_block, views = {}, {}, {}, {}
  -- En avslått gjenstand står ikke i lista i det hele tatt.
  for _, it in ipairs(tnx.items.list({ max = M.ALL })) do
    if not it.disabled then known[it.id] = true end
    if it.id:sub(-4) == "_egg" then eggs[it.id:sub(1, -5)] = it.id end
  end
  for _, m in ipairs(tnx.machines.types()) do machine_block[m.id] = m.block end
  for _, v in ipairs(tnx.extensions.list("nordic_recipes:machine_views")) do views[v.id] = v.data end
end

-- Gjenstandene en #merkelapp står for, uten de avslåtte, høyst 32. Huskes: lista endres ikke mens verdenen kjører.
local function members_of(tag)
  if not members[tag] then
    local list = {}
    for _, it in ipairs(tnx.items.list({ tag = tag, max = M.ALL })) do
      if #list < 32 and not it.disabled then list[#list + 1] = it.id end
    end
    members[tag] = list
  end
  return members[tag]
end

-- Tar avslåtte gjenstander ut av valgene på en plass (`items`): de spillet ikke lister. Gir false når plassen står uten valg.
-- Selve `item` sjekkes ikke mot lista: en buffer i en maskin kan være en væske eller noe annet enn en gjenstand.
local function clean(s)
  if not s.item then return true end -- en tom rute
  if type(s.items) == "table" then
    local keep = {}
    for _, id in ipairs(s.items) do
      if known[id] and #keep < 32 then keep[#keep + 1] = id end
    end
    s.items = keep
    if #keep == 0 and s.item:sub(1, 1) == "#" then return false end
  end
  return true
end

-- Er noe i oppskriften slått av? Da vises den ikke. Rydder også valgene i merkelappene.
local function off(w)
  for _, list in ipairs({ w.inputs, w.outputs }) do
    for _, s in ipairs(list) do
      if not clean(s) then return true end
    end
  end
  return false
end

local BENCH = "base:crafting_table"

-- En oppskrift fra recipes.*. Alt utenom ovnen vises i benkens rutenett på 3 x 3: et mønster øverst til venstre, og uten fast
-- mønster ingrediensene i rekkefølge, én per rute slik de legges.
local function crafting_widget(r)
  local w = { type = "recipe", layout = "grid", columns = 3, inputs = {}, station = r.station_block or BENCH,
    outputs = { { item = r.result.item, count = r.result.count } } }
  if r.time and r.time > 0 then w.time = r.time end
  if r.type == "smelting" then
    w.layout, w.columns, w.station = "furnace", nil, r.station == "furnace" and "base:furnace" or r.station_block
    for _, ing in ipairs(r.ingredients) do w.inputs[#w.inputs + 1] = { item = ing.item, count = ing.count, items = ing.items } end
    return w
  end
  if r.type == "shaped" then
    local by_item = {}
    for _, ing in ipairs(r.ingredients) do by_item[ing.item] = ing end
    for y = 1, 3 do
      for x = 1, 3 do
        local item = r.key[(r.pattern[y] or ""):sub(x, x)]
        w.inputs[#w.inputs + 1] = item and { item = item, items = by_item[item] and by_item[item].items } or {}
      end
    end
    return w
  end
  local total = 0
  for _, ing in ipairs(r.ingredients) do total = total + (ing.count or 1) end
  local spread = r.type == "shapeless" and total <= 9
  for _, ing in ipairs(r.ingredients) do
    for _ = 1, spread and ing.count or 1 do
      w.inputs[#w.inputs + 1] = { item = ing.item, count = not spread and ing.count or nil, items = ing.items }
    end
  end
  while #w.inputs < 9 do w.inputs[#w.inputs + 1] = {} end
  return w
end

-- Bufferne i en maskinoppskrift ({ id = mengde }) som plasser, i fast rekkefølge. En #merkelapp får gjenstandene den står for.
local function slots(amounts, chance, at)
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
      s.items = members_of(id)
    end
    if at then
      if not at[id] then return nil end -- oppsettet kjenner ikke bufferen: bruk standardoppsettet
      s.x, s.y = at[id].x, at[id].y
    end
    out[#out + 1] = s
  end
  return out
end

-- Maskinens eget oppsett hvis addonen har registrert det (`nordic_recipes:machine_views`), ellers inn og ut på rad.
local function machine_widget(r)
  local chance = type(r.chance) == "table" and r.chance or {}
  local v = views[r.machine]
  if v then
    local ins, outs = slots(r.inputs, nil, v.slots), slots(r.outputs, chance, v.slots)
    if ins and outs then
      return { type = "recipe", layout = "free", arrow = v.arrow, time = r.time, station = machine_block[r.machine], inputs = ins, outputs = outs }
    end
  end
  return { type = "recipe", layout = "flow", columns = 2, time = r.time, station = machine_block[r.machine],
    inputs = slots(r.inputs), outputs = slots(r.outputs, chance) }
end

local function has(list, item, also_members)
  for _, s in ipairs(list) do
    if s.item == item then return true end
    if also_members and type(s.items) == "table" then
      for _, id in ipairs(s.items) do
        if id == item then return true end
      end
    end
  end
  return false
end

-- Det en blokk eller et dyr slipper: kilden til venstre, det den gir til høyre.
local function drop_widget(source, drops)
  local outs = {}
  for i = 1, math.min(#drops, 6) do
    local d = drops[i]
    outs[#outs + 1] = { item = d.item, count = (d.min + d.max) / 2, chance = d.chance < 1 and d.chance or nil }
  end
  return { type = "recipe", layout = "flow", columns = 1, inputs = { { item = source } }, outputs = outs }
end

local function add_drops(list, item, mode, d)
  local hit = mode == "uses" and (d.source == item or d.shown == item) or mode == "makes" and has(d.drops, item)
  if hit then
    list[#list + 1] = { key = d.kind .. ":" .. d.source, group = "nordic_recipes.drops", widget = drop_widget(d.shown, d.drops),
      needs = d.kind == "b" and d.source or nil } -- å høste med høyreklikk krever ikke verktøy
  end
end

local function load_droppers()
  if droppers then return end
  droppers, needs = {}, {}
  local function add(kind, source, shown, drops)
    if type(drops) == "table" and #drops > 0 then droppers[#droppers + 1] = { kind = kind, source = source, shown = shown, drops = drops } end
  end
  for _, b in ipairs(tnx.blocks.list({ max = M.ALL })) do
    if (b.tier or -1) >= 0 and (b.tool or "") ~= "" then needs[b.id] = { tool = b.tool, tier = b.tier } end
    add("b", b.id, b.id, b.drops)
    add("h", b.id, b.id, b.harvest)
  end
  for _, m in ipairs(tnx.mobs.types()) do
    if not m.disabled then add("a", m.id, eggs[m.id] or m.id, m.drops) end -- dyret vises som egget sitt
  end
end

-- Leser listene én gang (90 ms med alle Nordic-addonene).
function M.load()
  load_lists()
  load_droppers()
end

-- Teksten om verktøyet blokka krever for å slippe noe («Krever hakke av jern eller bedre»), eller nil uten krav. Nivåene
-- er spillets: 1 stein, 2 kobber, 3 jern, 4 diamant.
local LEVELS = { "stone", "copper", "iron", "diamond" }
function M.need_label(block)
  M.load()
  local n = needs[block]
  if not n then return nil end
  local level = LEVELS[n.tier]
  local text = n.tier == 0 and "needs_tool" or level and "needs_level" or "needs_tier"
  return { type = "label", text = "nordic_recipes." .. text, size = 13, color = "#e0b060",
    args = { tool = "tool." .. n.tool, level = level and "nordic_recipes.level_" .. level or n.tier } }
end

-- Linjene «Låst: krever …» for en oppføring, én per opplåsing som mangler, eller nil når den er åpen for spilleren.
-- Navnet er `name_key` eller `mod.<addon>.<navn>` (som i spillets egne lister); er den ikke registrert (addonen er slått av), vises id-en.
function M.locked_labels(player, e)
  local missing
  if e.id then missing = tnx.recipes.locked(player, e.id)
  elseif e.makes then missing = tnx.tech.missing(player, e.makes) end -- egne oppskrifter (støping) har ingen id i spillet
  if not missing then return nil end
  local names = {}
  for _, u in ipairs(tnx.skills.unlock_types()) do
    names[u.id] = (u.name_key or "") ~= "" and u.name_key or "mod." .. u.id:gsub(":", ".")
  end
  for _, a in ipairs(tnx.tech.ages()) do names[a.id] = "mod." .. a.id:gsub(":", ".") end
  local labels = {}
  for _, u in ipairs(missing) do
    labels[#labels + 1] = { type = "label", text = "nordic_recipes.locked_needs", size = 13, color = "#e0b060", args = { what = names[u] or u } }
  end
  if #labels == 0 then labels[1] = { type = "label", text = "nordic_recipes.locked", size = 13, color = "#e0b060" } end
  return labels
end

-- Alle oppføringene som lager (`makes`) eller bruker (`uses`) gjenstanden: håndverk og ovn, maskiner, egne oppskrifter, drops.
function M.find(item, mode)
  M.load()
  local list = {}
  for _, r in ipairs(mode == "makes" and tnx.recipes.for_item(item) or tnx.recipes.uses(item)) do
    local grid = (r.type == "shaped" or r.type == "shapeless") and not (r.time and r.time > 0)
    list[#list + 1] = { key = "c:" .. r.id, id = r.id, recipe = grid and r.id or nil, shapeless = r.type == "shapeless", widget = crafting_widget(r) }
  end
  for _, r in ipairs(tnx.production.recipes(mode == "makes" and { produces = item } or { uses = item })) do
    if next(r.inputs) and next(r.outputs) then list[#list + 1] = { key = "m:" .. r.id, id = r.id, widget = machine_widget(r) } end
  end
  for _, x in ipairs(tnx.extensions.list("nordic_recipes:recipes")) do
    local d = x.data
    if mode == "makes" and has(d.outputs, item) or mode == "uses" and has(d.inputs, item, true) then
      list[#list + 1] = { key = "x:" .. x.id, makes = d.outputs and d.outputs[1] and d.outputs[1].item, widget = { type = "recipe", layout = d.layout or "flow", columns = d.columns, inputs = d.inputs,
        outputs = d.outputs, station = d.station, time = d.time, arrow = d.arrow } }
    end
  end
  for _, d in ipairs(droppers) do add_drops(list, item, mode, d) end
  local out = {}
  for _, e in ipairs(list) do
    local station = e.widget.station
    e.group = e.group or station and "block." .. station:gsub(":", ".") or "nordic_recipes.other"
    if not off(e.widget) then out[#out + 1] = e end
  end
  return out
end

return M
