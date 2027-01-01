extends SceneTree
## Modellene i det ekte spillet (flat verden, vinter etterpå): alle dyrene får modellen sin, og klippet følger det de gjør.
## Kjør: bash tests/kjor_godot_test.sh <TerraNovix>
const P := "nordic_animals:"
const LAND := ["fox", "hare", "red_deer", "goat", "cat", "dog", "squirrel", "reindeer", "wolf", "polar_bear"]
const BIRDS := ["ptarmigan", "magpie", "bullfinch", "common_gull"]
const SEA := ["cod", "herring", "salmon", "squid", "humpback"]
var failures := 0
var main
var sim


func _initialize() -> void:
	process_frame.connect(_start, CONNECT_ONE_SHOT)


func check(what: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FEIL ") + what)
	failures += int(not ok)


func _until(test: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		if test.call():
			return true
		await process_frame
	return test.call()


func _clip(m) -> String:
	return String(main.player.mobs._views.get(m.uid, {}).get("clip", "ingen modell"))


## Tegnes salen? Dyret har da en byttet tekstur på modellens andre flate (salen er gjennomsiktig uten).
func _saddled(m) -> bool:
	var v: Dictionary = main.player.mobs._views.get(m.uid, {})
	if v.is_empty():
		return false
	for mi in (v["root"] as Node).find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).get_surface_override_material_count() > 1 and (mi as MeshInstance3D).get_surface_override_material(1) != null:
			return true
	return false


## Alle klippene de viser i løpet av `secs`.
func _seen(made: Dictionary, secs: float) -> Dictionary:
	var out := {}
	await _until(func() -> bool:
		for n in made:
			out.get_or_add(n, {})[_clip(made[n])] = true
		return false, secs)
	return out


func _put(names: Array, y: float) -> Dictionary:
	for m in sim.mobs.duplicate():
		sim._remove(sim.mobs.find(m))
	var out := {}
	for i in names.size():
		out[names[i]] = sim.spawn(P + names[i], main.player.body.pos + Vector3(4 + 3 * (i % 5), y, 3 * (i / 5) - 4))
	return out


func _start() -> void:
	var w = root.get_node("Worlds")
	var flat = load("res://scripts/flat_world.gd")
	w.selected = w.create("na_test", "1", { "mode": "creative", "cheats": true, "day_speed": 0.0,
		"spawn": "flat", "seasons": { "enabled": true, "days": 1 } }, { "world_type": flat.FLAT_TYPE,
		"flat": { "layers": [{ "block": "base:stone", "count": 12 }], "biome": "base:plains" }, "enabled_folders": { "base": true, "nordic_animals": true } })
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 200.0))
	check("verden er klar", await _until(func() -> bool: return main.player.body.on_ground and not main.world.is_busy(), 180.0))
	sim = main._host.game.entities.sim
	sim.cfg = sim.cfg.duplicate(true)
	sim.cfg["spawn"] = {}
	var made := _put(LAND, 0.3)
	var seen: Dictionary = await _seen(made, 12.0)
	for n in LAND:
		check("%s går %s" % [n, seen[n].keys()], seen[n].has("Walk") or seen[n].has("Run"))
	for n in LAND:
		sim.damage(made[n], 500.0, main.player.body.pos)
	seen = await _seen(made, 1.0)
	for n in LAND:
		check(n + " har dødsklipp", seen[n].has("Death"))
	made = _put(BIRDS, 4.0)
	seen = await _seen(made, 5.0)
	for n in BIRDS:
		check("%s flyr %s" % [n, seen[n].keys()], seen[n].has("Fly"))
	# vinterpelsen: en unge blir hvit, og er fortsatt en unge
	var hare = _put(["hare"], 0.3)["hare"]
	var life := preload("res://scripts/mob_life.gd")
	life.init(sim, hare, true)
	sim.life.set_baby(hare.uid, true)
	var winter := false
	for day in 5:
		main._host.game.weather.day_count += 1
		winter = await _until(func() -> bool: return hare.type == P + "winter_hare", 5.0)
		if winter:
			break
	check("harungen får vinterpels og er fortsatt en unge (størrelse %.2f)" % hare.scale, winter and life.is_baby(sim, hare) and hare.scale < 0.8)
	var moves: bool = await _until(func() -> bool: return _clip(hare) in ["Idle", "Walk", "Run"], 4.0)
	check("og har en modell: " + _clip(hare), moves)
	main._host.game.weather.day_count += 1
	check("den blir brun igjen om våren", await _until(func() -> bool: return hare.type == P + "hare", 8.0))
	# salen: den synes først når dyret har fått den, og en unge som vokser opp får ikke sal av seg selv
	for id in [P + "reindeer", P + "red_deer", "base:moose"]:
		var m = sim.spawn(id, main.player.body.pos + Vector3(5, 0.3, 0))
		await _until(func() -> bool: return sim.life.has(m.uid) and main.player.mobs._views.has(m.uid), 5.0)
		check(id + " uten sal fra starten", not _saddled(m))
		preload("res://scripts/mob_tame.gd").tame(sim, m, 1, main._host.game.mods)
		main._host.game.mod_bridge.mob_used(1, m, P + "saddle", 1)
		check(id + " får synlig sal", await _until(func() -> bool: return _saddled(m), 5.0))
		sim._remove(sim.mobs.find(m))
	var calf = sim.spawn(P + "reindeer", main.player.body.pos + Vector3(5, 0.3, 0))
	await _until(func() -> bool: return sim.life.has(calf.uid), 5.0)
	life.set_life(sim, calf, { "baby": true, "grow": 0.99 })
	check("kalven vokser opp", await _until(func() -> bool: return not life.is_baby(sim, calf), 60.0))
	await _until(func() -> bool: return false, 2.0)
	check("og har ikke sal", not _saddled(calf) and life.value(sim, calf, "p_saddle") == 1.0)
	sim._remove(sim.mobs.find(calf))
	var server = main._host.game.containers_net.world
	var y := floori(main.player.body.pos.y + 0.1)
	var x := floori(main.player.body.pos.x)
	var z := floori(main.player.body.pos.z)
	for dy in range(1, 8):
		for dx in range(3, 22):
			for dz in range(-10, 11):
				server.set_block(Vector3i(x + dx, y - dy, z + dz), server.find_block("base:water"))
	await _until(func() -> bool: return false, 3.0)
	made = _put(SEA, -4.0)
	seen = await _seen(made, 5.0)
	for n in SEA:
		check("%s svømmer %s" % [n, seen[n].keys()], seen[n].has("Swim"))
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
