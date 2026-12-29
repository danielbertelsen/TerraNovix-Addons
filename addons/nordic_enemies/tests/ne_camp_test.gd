extends SceneTree
## A camp in a ruin of Nordic Ruins, in the real generator: the test hook moves the player near one, and the robbers are
## there. Run: TEST=ne_camp_test.gd bash tests/kjor_godot_test.sh <core>
const P := "nordic_enemies:"
var main


func _initialize() -> void:
	process_frame.connect(_start, CONNECT_ONE_SHOT)


func _until(test: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		if test.call():
			return true
		await process_frame
	return test.call()


func _start() -> void:
	var w = root.get_node("Worlds")
	w.selected = w.create("ne_camp", "878579719", { "mode": "creative", "cheats": true, "mobs_passive": false, "mobs_hostile": true, "day_speed": 0.0 },
		{ "enabled_folders": { "base": true, "nordic_ruins": true, "nordic_enemies": true, "ne_hook": true } })
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var ok := await _until(func() -> bool: return main.player != null, 300.0)
	root.disable_3d = true
	var sim = null
	if ok:
		sim = main._host.game.entities.sim
		main._host.set_hour(12.0)
		ok = await _until(func() -> bool:
			return sim.mobs.any(func(m) -> bool: return m.type in [P + "robber", P + "archer", P + "chief"]), 300.0)
	print(("  ok   " if ok else "  FEIL ") + "røverne holder til i ruinen " + (str(sim.mobs.map(func(m) -> String: return m.type)) if sim else ""))
	print("ALT OK" if ok else "1 FEIL")
	quit(0 if ok else 1)
