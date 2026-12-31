-- Sporvekselnøkkelen: bytter mellom rett fram og avgrening i den nærmeste sporvekselen, på smale skinner eller togspor.
local M = "nordic_rails:"
local tracks = require("tracks")
local rails = require("carts/rails")
local run = require("carts/run")
local cars = require("trains/cars")
local couple = require("trains/couple")

tnx.register_item({ id = M .. "switch_key", stack = 1, category = M .. "carts", color = "#c0a040", texture = M .. "switch_key" })

local function dist(p, x, z) return p and (p.x - x) ^ 2 + (p.z - z) ^ 2 or math.huge end

tnx.on("item_used", function(e)
  if e.item ~= M .. "switch_key" or not e.has_target then return end
  local x, y, z = e.x + 0.5, e.y + 1, e.z + 0.5
  if (e.frame or 0) ~= 0 then -- om bord: bare fra en gruvevogn
    local g = run.get(e.frame)
    if not g then return end
    x, y, z = math.floor(g.x) + 0.5, math.floor(g.y), math.floor(g.z) + 0.5
  end
  local cart, train = rails.switch_near(x, y, z), couple.switch_near(x, y, z)
  if not cart and not train then return cars.say(e.player, "switch.none") end
  local wide = dist(train, x, z) < dist(cart, x, z)
  local p = wide and train or cart
  if wide and cars.near(p.x, p.y, p.z, 3) then return cars.say(e.player, "switch.busy") end
  local branch = not tracks.branch(p)
  tracks.set_branch(p, branch)
  tnx.play_sound(M .. "switch", p.x + 0.5, p.y + 0.5, p.z + 0.5)
  cars.say(e.player, branch and "switch.branch" or "switch.straight")
  if wide then couple.changed() else run.changed() end
end)
