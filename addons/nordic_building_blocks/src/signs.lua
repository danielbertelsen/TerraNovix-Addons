-- Skilt, malerier og gjenstandsrammer (punkt 808). Innholdet ligger i tnx.data ("d:x:y:z:frame"), og tegnes med fx.set som en skjerm på
-- forsiden av blokka. Serveren eier alt, så det er likt for alle spillere. Effekter lagres ikke med verden: de settes på nytt ved start.
local M = "nordic_building_blocks:"
local MOTIFS = 6
local COLORS = { "black", "white", "red", "blue" }
local HEX = { black = "#1a1208", white = "#f4f1e8", red = "#a02a1c", blue = "#1f3f8a" }
-- Forsiden etter dreiningen i blokk-id-en (uten endelse: sør).
local SIDE = { [""] = { face = "south", x = 0, z = 1 }, _rw = { face = "west", x = -1, z = 0 },
  _rn = { face = "north", x = 0, z = -1 }, _re = { face = "east", x = 1, z = 0 } }
-- `out`: hvor langt foran midten av cella skjermen står (spillet legger den 0.505 ut av seg selv).
local SHOW = {
  sign = { out = 0.066, up = 0.25, width = 0.94, height = 0.44 },
  wall_sign = { out = -0.372, up = 0, width = 0.94, height = 0.44 },
  painting = { out = -0.434, up = 0, width = 0.875, height = 0.875 },
  large_painting = { out = -0.434, up = 0.5, right = 0.5, width = 1.875, height = 1.875 },
  item_frame = { out = -0.434, up = 0, width = 0.625, height = 0.625 },
}

-- Gir slaget (sign, wall_sign, painting ...) og siden, eller nil for andre blokker.
local function kind_of(block)
  if not block or block:sub(1, #M) ~= M then return nil end
  local name, turn = block:sub(#M + 1), ""
  local t = name:match("_r[wne]$")
  if t then name, turn = name:sub(1, -4), t end
  for _, kind in ipairs({ "wall_sign", "sign", "large_painting", "painting", "item_frame" }) do
    if name == kind or name:sub(1, #kind + 1) == kind .. "_" then return kind, SIDE[turn] end
  end
end

local function key_of(p)
  return ("d:%d:%d:%d:%d"):format(p.x, p.y, p.z, p.frame or 0)
end

local function fx_id(p)
  return (("s%d_%d_%d_%d"):format(p.x, p.y, p.z, p.frame or 0):gsub("-", "m"))
end

local function pos_of(p)
  return { x = p.x, y = p.y, z = p.z, frame = p.frame }
end

-- Tegner innholdet (eller fjerner skjermen når det ikke er noe å vise).
local function draw(at, block, rec)
  local kind, side = kind_of(block)
  local id = fx_id(at)
  if not kind or not rec or (rec.text == "" or (kind == "item_frame" and not rec.item)) then
    tnx.fx.remove(id)
    return
  end
  local s = SHOW[kind]
  local screen = { face = side.face, width = s.width, height = s.height, background = "" }
  if rec.item then
    screen.item = rec.item
  elseif rec.motif then
    screen.image, screen.text = M .. "painting_" .. rec.motif, ""
  else
    screen.text, screen.align, screen.size, screen.color = rec.text, "center", 0.11, HEX[rec.color] or HEX.black
  end
  local right = s.right or 0
  local offset = { x = side.x * (s.out - 0.505) + side.z * right, y = s.up, z = side.z * (s.out - 0.505) - side.x * right }
  -- pcall: eldre core har ikke screen.item
  local ok, err = pcall(tnx.fx.set, id, pos_of(at), { range = 48, offset = offset, screen = screen })
  if not ok then tnx.log("warn", "skilt: " .. tostring(err)) end
end

local function save(at, block, rec)
  if rec then rec.block = block end
  local r = tnx.data.set(key_of(at), rec)
  if r and not r.ok then tnx.log("warn", "skilt lagres ikke: " .. tostring(r.reason)) end
  draw(at, block, rec)
end

local editing = {} -- spiller -> skiltet vinduet gjelder

local function open_sign(player, at, rec)
  editing[player] = pos_of(at)
  local options = {}
  for _, c in ipairs(COLORS) do options[#options + 1] = { id = c, text = "nordic_building_blocks.sign." .. c } end
  tnx.ui.open(player, "sign", { title = "nordic_building_blocks.sign.title", widgets = {
    { type = "text", id = "text", lines = 4, max_length = 80, value = rec and rec.text or "" },
    { type = "choice", id = "color", text = "nordic_building_blocks.sign.color", options = options, value = rec and rec.color or "black" },
    { type = "button", id = "ok", text = "nordic_building_blocks.sign.ok", close = true },
  } })
end

-- Legger det spilleren holder i ramma, eller gir tilbake det som står der.
local function use_frame(player, at, block, rec)
  if rec and rec.item then
    tnx.inventory.give(player, rec.item, 1, rec.data)
    save(at, block, nil)
    return
  end
  local inv = tnx.inventory.list(player)
  local held = inv and inv.slots[inv.selected]
  if not held then return end
  local data = held.data
  local state = tnx.inventory.get_state(player, inv.selected)
  if state and next(state) then
    local with_state = tnx.items.state_data(held.item, state)
    for k, v in pairs(data or {}) do with_state[k] = v end
    data = with_state
  end
  if tnx.inventory.take_slot(player, inv.selected, 1) == 1 then
    save(at, block, { item = held.item, data = data })
  end
end

tnx.on("block_used", function(e)
  local kind = kind_of(e.block)
  if not kind or not tnx.areas.can("player:" .. e.player, "build", pos_of(e)).allowed then return end
  local rec = tnx.data.get(key_of(e))
  if kind == "sign" or kind == "wall_sign" then
    open_sign(e.player, e, rec)
  elseif kind == "item_frame" then
    use_frame(e.player, e, e.block, rec)
  else
    save(e, e.block, { motif = (rec and rec.motif or 0) % MOTIFS + 1 })
  end
end)

tnx.on("ui_action", function(e)
  if e.window ~= "sign" or e.button ~= "ok" then return end
  local at = editing[e.player]
  editing[e.player] = nil
  if not at then return end
  local block = tnx.world.get_block(at)
  local kind = kind_of(block)
  if (kind ~= "sign" and kind ~= "wall_sign") or not tnx.areas.can("player:" .. e.player, "build", at).allowed then return end
  local text = e.values.text or ""
  save(at, block, text:match("%S") and { text = text, color = e.values.color } or nil)
end)

-- Et nytt maleri får første motiv, og et som fjernes, mister innholdet. Det i en ramme faller ut.
tnx.on("block_changed", function(e)
  local old, new = kind_of(e.old), kind_of(e.new)
  if old and old ~= new then
    local rec = tnx.data.get(key_of(e))
    if rec and rec.item then
      if e.player ~= 0 then
        tnx.inventory.give(e.player, rec.item, 1, rec.data)
      else
        tnx.items.drop(rec.item, 1, e.x + 0.5, e.y + 0.5, e.z + 0.5)
      end
    end
    save(e, e.new, nil)
  end
  if new and old ~= new and (new == "painting" or new == "large_painting") then
    save(e, e.new, { motif = 1 })
  end
end, { blocks = { M .. "*" } })

tnx.on("world_started", function()
  for _, key in ipairs(tnx.data.keys()) do
    local x, y, z, frame = key:match("^d:(-?%d+):(-?%d+):(-?%d+):(%d+)$")
    if x then
      local at = { x = tonumber(x), y = tonumber(y), z = tonumber(z), frame = tonumber(frame) ~= 0 and tonumber(frame) or nil }
      -- Cella er sjelden lastet ennå: blokk-id-en lagres derfor med innholdet.
      local rec = tnx.data.get(key)
      if rec then draw(at, rec.block, rec) end
    end
  end
end)
