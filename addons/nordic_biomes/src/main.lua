require("bilberries")
require("caves")
local models = require("trees")
local prefix = "nordic_biomes:"
local saplings, soil = {}, {["base:dirt"]=true, ["base:grass"]=true, ["base:moss"]=true}
for s in pairs(models) do saplings[prefix..s.."_sapling"]=models[s] end
for _,s in ipairs({"leaf_floor","moss_floor","needle_floor","lichen_floor"}) do soil[prefix..s]=true end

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

local queue, pending, clock, head, tail
local function reset() queue,pending,clock,head,tail={},{},0,1,0 end
reset()
tnx.on("world_started",reset)
local function key(x,y,z) return x..","..y..","..z end
local function track(x,y,z,id)
  local k=key(x,y,z)
  if pending[k] and pending[k].id==id then return end
  local task={x=x,y=y,z=z,id=id,key=k,due=clock+90}
  pending[k]=task
  tail=tail+1
  queue[tail]=task
end
tnx.on("block_changed",function(e)
  if saplings[e.new] then track(e.x,e.y,e.z,e.new)
  elseif saplings[e.old] then pending[key(e.x,e.y,e.z)]=nil end
end)
tnx.on("tick",function(e)
  clock=clock+e.dt
  local t=queue[head]
  if not t or t.due>clock then return end
  queue[head]=nil
  head=head+1
  if head>tail then head,tail=1,0 end
  if pending[t.key]~=t then return end
  pending[t.key]=nil
  local id=tnx.world.get_block(t.x,t.y,t.z)
  if id==nil then track(t.x,t.y,t.z,t.id)
  elseif id==t.id then
    if not grow(t.x,t.y,t.z,saplings[id]) then track(t.x,t.y,t.z,id) end
  end
end)
tnx.on("item_used",function(e)
  if not e.has_target then return end
  local id=tnx.world.get_block(e.x,e.y,e.z)
  if saplings[id] then track(e.x,e.y,e.z,id) end
end)
