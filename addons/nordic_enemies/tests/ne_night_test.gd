extends SceneTree
## The nøkk and the werewolf in the real game (flat world with a pond and a forest biome): the nøkk lies in the water with its eyes above
## it, hits the one on the bank and pulls them in; the werewolf comes at full moon and only then.
## Run: TEST=ne_night_test.gd bash tests/kjor_godot_test.sh <core>
const P := "nordic_enemies:"
const TOP := 12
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


func _of(id: String) -> Array:
	return sim.mobs.filter(func(m) -> bool: return m.type == P + id and not m.dead)


func _clear() -> void:
	for m in sim.mobs.duplicate():
		sim._remove(sim.mobs.find(m))
	main.player.vitals.health = 20.0


func _start() -> void:
	var w = root.get_node("Worlds")
	var flat = load("res://scripts/flat_world.gd")
	w.selected = w.create("ne_night", "1", { "mode": "survival", "cheats": true, "mobs_passive": false, "mobs_hostile": true, "day_speed": 0.0,
		"spawn": "flat", "hunger": 0.0, "difficulty": "normal" }, { "world_type": flat.FLAT_TYPE,
		"flat": { "layers": [{ "block": "base:stone", "count": TOP }], "biome": "base:forest" },
		"enabled_folders": { "base": true, "nordic_enemies": true } })
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 200.0))
	check("verden er klar", await _until(func() -> bool: return main.player.body.on_ground and not main.world.is_busy(), 180.0))
	sim = main._host.game.entities.sim
	main._host.set_hour(12.0)
	var y: int = roundi(main.player.body.pos.y)
	var server = main._host.game.containers_net.world
	var water: int = server.find_block("base:water")
	var bank: Vector3 = main.player.body.pos
	var cx := floori(bank.x) + 2
	var cz := floori(bank.z)
	for dy in range(1, 6): # five deep, its edge two blocks from the player
		for x in range(0, 14):
			for z in range(-7, 8):
				server.set_block(Vector3i(cx + x, y - dy, cz + z), water)
	await _wait(3.0)
	_clear()
	main._host.set_hour(23.0)
	# far off first: it must stay where it was put, with its eyes above the water
	main.player.body.pos = bank - Vector3(22, 0, 0)
	var m = sim.spawn(P + "nokken", Vector3(cx + 7.5, y - 0.1 - 1.38, cz + 0.5))
	await _wait(6.0)
	var under: float = y - 0.1 - m.body.pos.y
	print("  nøkken: %.2f av kroppen under vann" % under)
	check("nøkken ligger i vannet med øynene over", under > 1.1 and under < 1.65 and m.body.in_fluid)
	main.player.body.pos = bank + Vector3(1.2, 0, 0)
	main.player.vitals.health = 20.0
	check("nøkken tar den som står på bredden", await _until(func() -> bool: return main.player.vitals.health < 19.9, 40.0))
	check("og drar dem ut i vannet", await _until(func() -> bool: return main.player.body.pos.x > cx + 0.3, 20.0))
	# the werewolf: moon phases go round in 8 days
	var full := 0
	var rows := []
	main.player.body.pos = bank - Vector3(22, 0, 0)
	for night in 8:
		main._host.game.weather.day_count += 1
		_clear()
		await _until(func() -> bool: return not _of("werewolf").is_empty(), 11.0) # the director looks every 4 s of game time
		rows.append(_of("werewolf").size())
		full += int(rows[-1] > 0)
	print("  varulv per natt: ", rows)
	check("varulven kommer, og bare ved én månefase", full == 1)
	_clear()
	sim.spawn(P + "werewolf", main.player.body.pos + Vector3(5, 0.3, 0))
	check("varulven går løs på spilleren", await _until(func() -> bool: return main.player.vitals.health < 19.9, 30.0))
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
