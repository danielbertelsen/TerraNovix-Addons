extends SceneTree
## The hordes and the registers: another addon (ne_reg_hook) turns the hordes on (option auto) and adds lynxes to them.
## They come at night and are gone by day. Run: TEST=ne_horde_test.gd bash tests/kjor_godot_test.sh <core>
const P := "nordic_enemies:"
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


func _count(id: String) -> int:
	return sim.mobs.filter(func(m) -> bool: return m.type == P + id and not m.dead).size()


func _start() -> void:
	var w = root.get_node("Worlds")
	var flat = load("res://scripts/flat_world.gd")
	var rules := { "mode": "creative", "cheats": true, "mobs_passive": false, "mobs_hostile": true, "day_speed": 0.0,
		"spawn": "flat", "difficulty": "normal" }
	w.selected = w.create("ne_horde", "1", rules, { "world_type": flat.FLAT_TYPE,
		"flat": { "layers": [{ "block": "base:stone", "count": 8 }], "biome": "base:plains" },
		"enabled_folders": { "base": true, "nordic_enemies": true, "ne_reg_hook": true } })
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 200.0))
	check("verden er klar", await _until(func() -> bool: return main.player.body.on_ground and not main.world.is_busy(), 180.0))
	sim = main._host.game.entities.sim
	main._host.set_hour(23.0)
	check("horden kommer om natta, med gauper fra den andre addonen (%s)" % str(sim.mobs.map(func(m) -> String: return m.type)),
		await _until(func() -> bool: return _count("lynx") >= 2, 40.0))
	main._host.set_hour(12.0)
	check("horden er borte med dagen", await _until(func() -> bool: return _count("lynx") == 0, 20.0))
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
