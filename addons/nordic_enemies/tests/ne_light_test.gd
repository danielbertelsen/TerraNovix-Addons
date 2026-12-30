extends SceneTree
## Torches keep enemies away (punkt 828): a boar that appears by itself within 30 blocks of a torch is taken away again, one
## farther off stays (by day too), and those who live in a camp stay. Run: TEST=ne_light_test.gd bash tests/kjor_godot_test.sh <core>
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


# A boar at `away` blocks from the torch, as the game itself would put it there; is it still there a moment later?
func _stays(torch: Vector3, away: Vector3, extra := {}) -> bool:
	var m = sim.spawn(P + "boar", torch + away, -1.0, -1.0, 0, 0, extra)
	if m == null:
		return false
	await _until(func() -> bool: return false, 2.0)
	var there: bool = sim.mobs.has(m)
	if there:
		sim._remove(sim.mobs.find(m))
	return there


func _start() -> void:
	var w = root.get_node("Worlds")
	var flat = load("res://scripts/flat_world.gd")
	var rules := { "mode": "creative", "cheats": true, "mobs_passive": false, "mobs_hostile": true, "day_speed": 0.0,
		"spawn": "flat", "difficulty": "normal" }
	w.selected = w.create("ne_light", "1", rules, { "world_type": flat.FLAT_TYPE,
		"flat": { "layers": [{ "block": "base:stone", "count": 8 }], "biome": "base:plains" },
		"enabled_folders": { "base": true, "nordic_enemies": true } })
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 200.0))
	check("verden er klar", await _until(func() -> bool: return main.player.body.on_ground and not main.world.is_busy(), 180.0))
	sim = main._host.game.entities.sim
	main._host.set_hour(12.0)
	var at: Vector3 = main.player.body.pos.floor() + Vector3(0.5, 0.0, 0.5)
	check("villsvinet blir før fakkelen settes", await _stays(at, Vector3(8, 0, 0)))
	main.world.set_block(Vector3i(at.floor()), main.world.find_block("base:torch"))
	await _until(func() -> bool: return false, 2.0)
	check("ikke 8 blokker fra fakkelen", not await _stays(at, Vector3(8, 0, 0)))
	check("ikke 29 blokker fra fakkelen", not await _stays(at, Vector3(29, 0, 0)))
	check("men 40 blokker unna, også om dagen", await _stays(at, Vector3(40, 0, 0)))
	check("de som bor i en leir blir", await _stays(at, Vector3(8, 0, 0), { "data": { "nordic_enemies_camp": "1:1" } }))
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
