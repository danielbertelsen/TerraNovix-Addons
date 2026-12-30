extends SceneTree
## The haugbonde in a real grave of Nordic Depths: he is there, stands still, and comes when a chest in the grave is opened.
## Run: TEST=ne_grave_test.gd bash tests/kjor_godot_test.sh <core>. Slow: it makes real terrain.
const ID := "nordic_enemies:barrow_dweller"
var failures := 0
var main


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


func _start() -> void:
	var w = root.get_node("Worlds")
	w.selected = w.create("ne_grave", "4711", { "mode": "survival", "cheats": true, "mobs_hostile": true, "day_speed": 0.0, "hunger": 0.0 },
		{ "enabled_folders": { "base": true, "nordic_enemies": true, "nordic_depths": true, "ne_grave_hook": true } })
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var ok := await _until(func() -> bool: return main.player != null, 300.0)
	root.disable_3d = true
	var sim = null
	var who := []
	if ok:
		var start: Vector3 = main.player.body.pos
		sim = main._host.game.entities.sim
		main._host.set_hour(12.0)
		var grave := []
		ok = await _until(func() -> bool:
			main.player.vitals.health = 20.0
			if grave.is_empty() and main.player.body.pos.distance_to(start) > 60.0:
				grave.append(main.player.body.pos)
			if not grave.is_empty(): # in the rock above it: hold on, or the game lifts the player up to the surface
				main.player.body.pos = grave[0]
				main.player.body.vel = Vector3.ZERO
			who.assign(sim.mobs.filter(func(m) -> bool: return m.type == ID))
			return not who.is_empty(), 300.0)
	check("haugbonden bor i graven", ok)
	if ok:
		var m = who[0]
		for one in sim.mobs.duplicate(): # nobody else from the cave may be the one who hits
			if one != m:
				sim._remove(sim.mobs.find(one))
		var home: Vector3 = m.body.pos
		main.player.body.pos = home + Vector3(0, 0.1, 0)
		main.player.body.vel = Vector3.ZERO
		await _until(func() -> bool: return false, 4.0)
		main.player.vitals.health = 20.0
		var calm := await _until(func() -> bool: return main.player.vitals.health < 19.9, 5.0)
		check("han lar den som går forbi være i fred", not calm)
		var net = main._host.game.containers_net
		var chest: int = net.world.find_block("base:chest")
		var opened := 0
		for x in range(-30, 31):
			for z in range(-30, 31):
				for y in range(-6, 9):
					var cell := Vector3i(home.floor()) + Vector3i(x, y, z)
					if opened == 0 and net.world.get_block(cell) != 0 and net.world.block_name(net.world.get_block(cell)).contains("chest"):
						var got: Array = net.containers.loot_source.call(cell, 0)
						if not got.is_empty():
							opened += 1
							main.player.body.pos = Vector3(cell) + Vector3(0.5, 1.1, 0.5)
							m.body.pos = main.player.body.pos + Vector3(0.6, 0, 0)
		check("en gravkiste ble åpnet (%d)" % opened, opened > 0)
		check("da går han løs på den som åpnet", await _until(func() -> bool: return main.player.vitals.health < 19.9, 15.0))
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
