-- disable.json slår av basens furu og bjørk (blokkene). Oppskriftene deres blir stående og gir 12 advarsler ved verdenslasting
-- («lager/bruker ..., som ikke finnes»), så de tas bort her (punkt 426).
for _, tree in ipairs({ "pine", "birch" }) do
  for _, part in ipairs({ "planks", "planks_slab", "planks_stair" }) do
    tnx.remove_recipe("base:" .. tree .. "_" .. part)
  end
end

require("bilberries")
require("loot")
require("colors")
require("climate")
require("flora")
local models = require("trees")
local prefix = "nordic_biomes:"
local saplings, soil = {}, {["base:dirt"]=true, ["base:grass"]=true, ["base:moss"]=true}
for s in pairs(models) do saplings[prefix..s.."_sapling"]=models[s] end
for _,s in ipairs({"leaf_floor","moss_floor","needle_floor","lichen_floor"}) do soil[prefix..s]=true end

-- Frøplantene vokser av motorens klokke (register_update, API 1.60/1.63): motoren finner dem selv, holder tiden over
-- omstart, fravær og søvn, og gir `dt`. Snittet er GROW_SECONDS; sjansen per oppdatering regnes av dt, så resultatet
-- er det samme om dt er 5 sekunder eller en uke.
local GROW_SECONDS = 90
for id in pairs(saplings) do
  tnx.register_update({ block = id, near = 5, away = 30, wake = true })
end

-- Check the entire footprint before changing any blocks.
local function grow(x,y,z,model)
  if not soil[tnx.world.get_block(x,y-1,z)] then return false end
  local writes={}
  for _,row in ipairs(model.rows) do
    for i=1,#row[3] do
      local char=row[3]:sub(i,i)
      if char~=" " then
        local dx,dy,dz=i-7,row[1],row[2]
        if dx~=0 or dy~=0 or dz~=0 then
          local old=tnx.world.get_block(x+dx,y+dy,z+dz)
          if old~="air" and old~="base:air" then return false end
        end
        local cellBlock = char == "T" and model.log or (char == "B" and model.branch or model.leaves)
        writes[#writes+1]={x+dx,y+dy,z+dz,cellBlock}
      end
    end
  end
  for _,v in ipairs(writes) do tnx.world.set_block(v[1],v[2],v[3],v[4]) end
  return true
end

tnx.on("block_update", function(e)
  local model = saplings[e.block]
  if not model or (e.frame or 0) ~= 0 then return end
  if math.random() < 1 - math.exp(-e.dt / GROW_SECONDS) then
    grow(e.x, e.y, e.z, model) -- ikke plass: den prøver igjen ved neste oppdatering
  end
end)
require("soundscape")
