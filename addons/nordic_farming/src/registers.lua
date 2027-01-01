-- Our food and crops as registers other addons can read (tnx.extensions.list). Nordic Colonies does: its citizens eat the food and
-- its farmer grows the crops. We cannot write in the registers of Colonies: it loads after us (it needs Nordic Building Blocks,
-- which loads after us), and tnx.extend finds only what is loaded.
local data = require("data")
local FOOD, CROP = "nordic_farming:food", "nordic_farming:crop"

tnx.register_extension_point({ id = FOOD, description = "Food: the item, how much hunger it stills, and what is left when it is eaten",
  fields = { item = "string", food = "number", leftover = "string?" } })
tnx.register_extension_point({ id = CROP, description = "A crop: the item that is sown on farmland, the block it becomes and the ripe block",
  fields = { seed = "string", plant = "string", ripe = "string" } })

for _, f in ipairs(data.food) do
  if not f.drink then tnx.extend(FOOD, f.id, { item = f.id, food = f.food, leftover = f.leftover }) end
end
for _, c in ipairs(data.crops) do
  local id = "nordic_farming:" .. c.id
  tnx.extend(CROP, id, { seed = c.seed, plant = id .. "_1", ripe = id .. "_3" })
end
