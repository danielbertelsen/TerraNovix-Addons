extends SceneTree
## Gruvevognene i Nordic Rails i en ekte verden: skinne som kurve + bane, vogn settes ut på skinnen og kjører når W trykkes.
## Kjør: bash tests/kjor_vogn_godot_test.sh <terranovix-checkout>
const X := 40
const M := "nordic_rails:"
var failures := 0
var ids := {}
var world
var host


func _initialize() -> void:
	process_frame.connect(_main, CONNECT_ONE_SHOT)


func check(what: String, ok: bool) -> void:
	if ok:
		print("  ok   ", what)
	else:
		failures += 1
		print("  FEIL ", what)


func _until(cond: Callable, ms := 8000) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ms:
		if cond.call():
			return true
		await process_frame
	return cond.call()


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < sec * 1000.0:
		await process_frame


func _stone(i: int) -> bool:
	return world.block_name(world.get_block(Vector3i(X + i, 120, X))) == "base:stone"


func _main() -> void:
	world = ClassDB.instantiate("VoxelWorld")
	root.add_child(world)
	world.seed = 7
	world.view_distance = 2
	var bi = load("res://tools/tnx_test_support.gd").setup_base(world, ids)
	host = ClassDB.instantiate("ModHost")
	var info: Dictionary = host.load_mods(PackedStringArray([OS.get_cmdline_user_args()[0]]), PackedStringArray(), PackedStringArray(ids.keys()))
	check("lastes uten feil: %s" % str(info), info.get("errors", []).size() == 0 and int(info.get("failed", 1)) == 0 and int(info.get("loaded", 0)) == 2)
	load("res://scripts/mod_blocks.gd").register(host, bi, world)
	world.set_mod_host(host)
	world.host = true
	world.start()
	world.viewer_position = Vector3(X, 72, X)
	check("chunkene lastes", await _until(func(): return world.is_block_loaded(Vector3i(X, 120, X)) and world.is_block_loaded(Vector3i(X + 35, 70, X + 39)), 20000))
	# flatt gulv under skinnene, luft over
	for x in range(X - 2, X + 36):
		for z in range(X - 2, X + 40):
			world.set_block(Vector3i(x, 69, z), ids["base:stone"])
			for y in range(70, 74):
				world.set_block(Vector3i(x, y, z), 0)
	world.set_block(Vector3i(X, 120, X), 0)
	await _wait(0.5)

	host.emit_event("command", { "player": 1, "name": "nm_rail", "args": ["70"] })
	check("skinnen (kurve + bane) lages", await _until(func(): return _stone(0)))

	host.emit_event("command", { "player": 1, "name": "nm_rail2", "args": ["70"] })
	check("skinne nr. 2 ved enden av nr. 1", await _until(func(): return _stone(4)))
	host.emit_event("command", { "player": 1, "name": "nm_rail3", "args": ["70"] })
	check("avgrening ved samme blokk", await _until(func(): return _stone(6)))
	var branch := OS.get_cmdline_user_args().size() > 1 and OS.get_cmdline_user_args()[1] == "branch"
	if branch:
		host.emit_event("item_used", { "player": 1, "item": M + "switch_key", "has_target": true, "x": 60, "y": 69, "z": 60 })
	host.emit_event("item_used", { "player": 1, "item": M + "minecart", "has_target": true, "x": X + 2, "y": 69, "z": X })
	await _wait(1.0)
	host.emit_event("seat_input", { "player": 1, "forward": 1, "strafe": 0 })
	await _wait(3.0)
	host.emit_event("command", { "player": 1, "name": "nm_check", "args": [] })
	await _wait(0.5)
	check("én vogn er satt ut", _stone(1))
	check("vogna følger banen", _stone(2))
	check("vogna har flyttet seg", _stone(3))
	await _wait(20.0)
	host.emit_event("command", { "player": 1, "name": "nm_check2", "args": [] })
	await _wait(0.5)
	check("vogna passerer skjøten", _stone(5))
	check("riktig gren (%s)" % ("avgrening" if branch else "rett fram"), _stone(7) == branch)
	print("nm_godot_test: ", "ALT OK" if failures == 0 else "%d feil" % failures)
	quit(failures)
