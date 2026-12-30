extends SceneTree
## Nordic Enemies in the real game (flat world, survival): every mob can be put out, a boar hurts the player, the archer's
## arrows hit, a troll turns to stone by day, and the night brings something. Run: bash tests/kjor_godot_test.sh <core>
const P := "nordic_enemies:"
const ALL := ["boar", "wolverine", "lynx", "muskox", "viper", "forest_troll", "mountain_troll", "draug", "robber", "archer", "chief", "werewolf", "barrow_dweller"]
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


func _wait(secs: float) -> void:
	await _until(func() -> bool: return false, secs)


func _count(id: String) -> int:
	return sim.mobs.filter(func(m) -> bool: return m.type == P + id and not m.dead).size()


func _clear() -> void:
	for m in sim.mobs.duplicate():
		sim._remove(sim.mobs.find(m))
	main.player.vitals.health = 20.0


func _put(id: String, away: float):
	var at: Vector3 = main.player.body.pos + Vector3(away, 0.5, 0)
	return sim.spawn(P + id, at)


func _hurt(id: String, away: float, secs: float) -> bool:
	_clear()
	_put(id, away)
	return await _until(func() -> bool: return main.player.vitals.health < 19.9, secs)


func _start() -> void:
	var w = root.get_node("Worlds")
	var flat = load("res://scripts/flat_world.gd")
	var rules := { "mode": "survival", "cheats": true, "mobs_passive": false, "mobs_hostile": true, "day_speed": 0.0,
		"spawn": "flat", "hunger": 0.0, "difficulty": "normal" }
	w.selected = w.create("ne_test", "1", rules, { "world_type": flat.FLAT_TYPE,
		"flat": { "layers": [{ "block": "base:stone", "count": 8 }], "biome": "base:plains" },
		"enabled_folders": { "base": true, "nordic_enemies": true } })
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 200.0))
	check("verden er klar", await _until(func() -> bool: return main.player.body.on_ground and not main.world.is_busy(), 180.0))
	sim = main._host.game.entities.sim
	main._host.set_hour(12.0)
	await _wait(2.0)
	_clear()
	for id in ALL:
		_put(id, 30.0)
	await _wait(1.0)
	for id in ["boar", "wolverine", "lynx", "muskox", "viper", "robber", "archer", "chief"]:
		check(id + " kan settes ut", _count(id) == 1)
	check("trollene og draugen blir borte i dagslys", await _until(func() -> bool:
		return _count("forest_troll") + _count("mountain_troll") + _count("draug") == 0, 15.0))
	check("villsvinet går løs på spilleren", await _hurt("boar", 4.0, 40.0))
	check("bueskytteren treffer med pil", await _hurt("archer", 11.0, 40.0))
	check("huggormen biter og gir gift", await _hurt("viper", 1.5, 40.0))
	var after: float = main.player.vitals.health
	_clear()
	main.player.vitals.health = after
	check("giften virker videre", await _until(func() -> bool: return main.player.vitals.health < after, 6.0))
	main._host.set_hour(23.0)
	check("bergtrollet kaster stein", await _hurt("mountain_troll", 14.0, 40.0))
	_clear()
	# the night: the roll is made once a night for the player; try several nights until something comes
	var came := false
	for night in 20:
		main._host.game.weather.day_count += 1
		_clear()
		if await _until(func() -> bool: return sim.mobs.any(func(m) -> bool: return m.type in [P + "robber", P + "archer", P + "chief", P + "forest_troll", P + "mountain_troll", P + "draug"]), 6.0):
			came = true
			break
	check("natta bringer noen (%s)" % str(sim.mobs.map(func(m) -> String: return m.type)), came)
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
