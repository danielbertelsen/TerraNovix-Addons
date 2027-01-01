-- Kverna, kjelen, røykeovnen, kompostbingen og vevstolen: maskiner som jobber videre når vinduet er lukket. Oppskriftene står i data.lua (tools/lag_data.py).
local data = require("data")
local window = require("window")
local art = require("art")
local sky = require("sky")
local prefix = "nordic_farming:"
local TEXT = window.TEXT
local CAPACITY = 64
-- En merkelapp vises som én av tingene i den, med en linje som sier at alle går.
local ANY = {
  ["#nordic_farming:smoking_wood"] = { icon = "base:oak_log", text = "machine.any_wood" },
  ["#nordic_farming:compostable"] = { icon = "nordic_farming:turnip", text = "machine.any_plant" },
}
local FX = {
  quern = { effect = "dust", amount = 2, rate = 1.5, size = 0.3, color = "#f0e8d0", offset = { y = 0.6 }, sound = prefix .. "quern" },
  kitchen = { effect = "smoke_thin", rate = 2, color = "#e8e8e8", end_color = "#ffffff", light = { color = "#ffaa55", energy = 0.8, range = 5, flicker = 0.4 }, sound = prefix .. "kitchen" },
  smokehouse = { effect = "smoke", rate = 2, sound = prefix .. "smokehouse" },
  composter = { effect = "dust", amount = 1, rate = 0.5, size = 0.3, color = "#6a5a32", offset = { y = 0.6 } },
  loom = { sound = prefix .. "loom" },
  mead_barrel = { effect = "dust", amount = 1, rate = 0.5, size = 0.15, color = "#f0d890", offset = { y = 0.7 } },
}
local by_id = {}
-- Fisken er Nordic Boats sin (punkt 809). Uten den finnes ingen å røyke, tørke eller koke, så oppskriftene vises ikke.
-- Boats står ikke i optional_depends: Boats nevner Farming der, og avhengighetene ville gått i ring. Derfor er navnet satt
-- sammen her, og det slås bare opp når vinduet tegnes (da er alle addoner lastet).
local BOATS = "nordic_boats"
ANY["#nordic_farming:raw_fish"] = { icon = BOATS .. ":herring", text = "machine.any_fish" }
for _, f in ipairs({ "herring", "cod", "salmon", "trout", "pike", "perch" }) do ANY["#nordic_farming:smoke_" .. f] = { icon = BOATS .. ":" .. f } end

local function has_fish(r)
  for _, i in ipairs(r.inputs) do
    if i[1] == "#nordic_farming:raw_fish" or i[1]:find("^#nordic_farming:smoke_") then return tnx.mods.is_loaded(BOATS) end
  end
  return true
end

local function define(name)
  local id = prefix .. name
  local recipes, buffers = {}, {}
  for _, r in ipairs(data.recipes) do
    if r.station == name then
      recipes[#recipes + 1] = r
      by_id[prefix .. r.id] = r
      for _, i in ipairs(r.inputs) do buffers[i[1]] = { capacity = CAPACITY, port = "in" } end
      for item in pairs(r.outputs) do buffers[item] = { capacity = CAPACITY, port = "out" } end
    end
  end
  tnx.register_machine({ id = id, block = id, screen = false, buffers = buffers, update = { away = 30, wake = true }, fx = FX[name] and { working = FX[name] } })
  local rows = { { id = "auto", text = TEXT .. "machine.auto" } }
  for _, r in ipairs(recipes) do
    local inputs = {}
    for _, i in ipairs(r.inputs) do inputs[i[1]] = i[2] end
    tnx.register_machine_recipe({ id = prefix .. r.id, machine = id, time = r.time, inputs = inputs, outputs = r.outputs })
    rows[#rows + 1] = { id = r.id, item = r.item }
    rows[#rows + 1] = { id = r.id, item = r.item }
  end

  local function render(s, info)
    local w = {}
    local function add(t) w[#w + 1] = t end
    local ins, outs, inside = {}, {}, 0
    for b, v in pairs(info.buffers) do
      local list = v.role == "output" and outs or ins
      list[#list + 1] = b
      if list == ins and v.amount >= 1 then inside = inside + 1 end
    end
    table.sort(ins)
    table.sort(outs)
    local selected = by_id[info.selected]
    local percent = math.floor((info.progress or 0) * 100 + 0.5)
    local state = info.state
    add({ type = "label", id = "lab_recipes", text = TEXT .. "machine.recipes", size = 15, color = "#a99d8d" })
    local shown_rows = {}
    for _, row in ipairs(rows) do
      local r = by_id[prefix .. row.id]
      if not r or has_fish(r) then shown_rows[#shown_rows + 1] = row end
    end
    add({ type = "list", id = "recipes", rows = shown_rows, height = 290, press = true, value = selected and selected.id or "auto" })
    add(art.draw(name, state == "working" and percent or 0, state == "working"))
    add({ type = "label", id = "state", text = TEXT .. "state." .. (state == "working" and "working" or state == "blocked" and "blocked" or state == "off" and "off" or "idle"),
      args = { percent = percent }, size = 18, color = state == "working" and "#e7b36a" or state == "blocked" and "#ec957d" or "#dbc6a9" })
    local shown = selected or by_id[info.recipe]
    add({ type = "label", id = "lab_needs", text = TEXT .. (shown and "machine.needs" or "machine.auto_hint"), size = 15, color = "#a99d8d" })
    local note
    for i, n in ipairs(shown and shown.inputs or {}) do
      local any = ANY[n[1]]
      note = note or any
      add({ type = "item", id = "need_" .. i, item = any and any.icon or n[1], count = n[2], inline = i > 1 })
    end
    if note then add({ type = "label", id = "note", text = TEXT .. note.text, size = 13, color = "#a99d8d" }) end
    local at = { x = s.x, y = s.y, z = s.z }
    add({ type = "label", id = "lab_in", text = TEXT .. "machine.input", size = 15, color = "#a99d8d" })
    -- alltid minst fire ledige slag, så en full ovn ikke skjuler noe som ligger der
    add({ type = "slots", id = "input", size = math.max(8, math.ceil((inside + 1) / 4) * 4), columns = 4, machine = { x = at.x, y = at.y, z = at.z, buffers = ins } })
    add({ type = "label", id = "lab_out", text = TEXT .. "machine.output", size = 15, color = "#a99d8d" })
    add({ type = "slots", id = "output", size = 8, columns = 4, can_put = false, machine = { x = at.x, y = at.y, z = at.z, buffers = outs } })
    return w
  end

  local function action(s, e)
    if e.button ~= "recipes" then return end
    local r = by_id[prefix .. (e.row or "")]
    -- bytter spilleren midt i, legges råvarene tilbake; er det fullt, sier motoren nei og ingenting endres
    pcall(tnx.machines.configure, s.x, s.y, s.z, { recipe = r and r.station == name and prefix .. r.id or "" })
  end

  window.define(id, { window = "station", width = 860, render = render, action = action })
end

for _, name in ipairs({ "quern", "kitchen", "smokehouse", "composter", "loom", "drying_rack", "mead_barrel" }) do define(name) end

-- Tørkestativet står mens det regner på det.
local RACK = prefix .. "drying_rack"
tnx.register_update({ block = RACK, near = 10, away = 60, wake = true })
tnx.on("block_update", function(e)
  if e.block ~= RACK or (e.frame or 0) ~= 0 then return end
  local info = tnx.machines.info(e.x, e.y, e.z)
  local dry = not sky.raining(e)
  if info and info.enabled ~= dry then tnx.machines.configure(e.x, e.y, e.z, { enabled = dry }) end
end)
