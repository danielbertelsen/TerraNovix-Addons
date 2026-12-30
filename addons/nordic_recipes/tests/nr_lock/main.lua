-- Bare for testen: låser kista og glasset slik en forskningsaddon gjør. Tasten låser opp kista.
tnx.register_unlock({ id = "nr_lock:carpentry" })
tnx.lock_recipe("base:chest", "nr_lock:carpentry")
tnx.lock_recipe("base:smelt_glass", "nr_lock:not_registered")
tnx.register_key({ id = "unlock", key = "K", text = "K" })
tnx.on("key_pressed", function(e)
  if e.key == "unlock" then tnx.skills.unlock("player:" .. e.player, "nr_lock:carpentry") end
end)
