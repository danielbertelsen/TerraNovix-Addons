-- Arrows from the archers and boulders from the mountain trolls (the behaviour "nordic_enemies:shoot"). Closer than `near`,
-- or when nobody is within `far`, the mob goes on with its other behaviours.
local P = "nordic_enemies:"
local KINDS = {
  arrow = { model = P .. "arrow", speed = 26, damage = 3, near = 0, far = 18, wait = 2.5, from = 1.5 },
  boulder = { model = P .. "boulder", speed = 17, damage = 9, near = 6, far = 24, wait = 6, from = 3.2 },
}
local G = 9.81
local waits = {} -- mob uid -> seconds left before the next shot

tnx.register_damage_type({ id = P .. "arrow" })
tnx.register_damage_type({ id = P .. "boulder" })
tnx.register_behavior({ id = P .. "shoot", interval = 0.5 })

tnx.on("mob_think", function(e)
  if e.behavior ~= P .. "shoot" then return end
  local k = KINDS[e.params.kind]
  local left = (waits[e.uid] or 0) - 0.5
  waits[e.uid] = left > 0 and left or nil
  if not k or e.distance < k.near or e.distance > k.far then return end
  local eye = { x = e.x, y = e.y + k.from, z = e.z, frame = e.frame }
  local dx, dy, dz = e.px - eye.x, e.py + 1.1 - eye.y, e.pz - eye.z
  local far = math.sqrt(dx * dx + dy * dy + dz * dz)
  -- something in the way: get closer instead
  if far > 1 and tnx.world.raycast(eye.x, eye.y, eye.z, dx, dy, dz, { max = far - 0.5 }) then
    tnx.mobs.steer(e.uid, e.px, e.pz, false, 0.6)
    return
  end
  tnx.mobs.stand(e.uid, 0.6)
  if left > 0 then return end
  waits[e.uid] = k.wait
  local t = far / k.speed
  tnx.projectiles.spawn(eye, { x = dx / t, y = dy / t + G * t / 2, z = dz / t },
    { owner = "mob:" .. e.uid, look = { model = { id = k.model } }, data = { kind = e.params.kind }, life = 5 })
end)

tnx.on("projectile_hit", function(e)
  local d = e.data or {}
  local k = KINDS[d.kind]
  if k and e.kind == "entity" and e.entity:find("^player:") then
    tnx.damage.deal(e.entity, k.damage, P .. d.kind)
  end
  if d.kind == "boulder" then tnx.fx.play(e.point, { effect = "dust", amount = 12, size = 0.6, color = "#8a8a84" }) end
end)

tnx.on("mob_removed", function(e) waits[e.uid] = nil end)
tnx.on("mob_killed", function(e) waits[e.uid] = nil end)
