extends SceneTree
## What stood on the land before the town hall: beds bring people and chests are stores, also the ones at the edge that the land
## reaches when it grows.
## Run: TEST=nc_before_test.gd bash tests/kjor_godot_test.sh <terranovix-checkout>
const P := "nordic_colonies:"

var main
var world
var failures := 0


func _initialize() -> void:
	process_frame.connect(_start, CONNECT_ONE_SHOT)


func check(what: String, ok: bool) -> void:
	if ok:
		print("  ok   ", what)
	else:
		failures += 1
		print("  FEIL ", what)


func _until(done: Callable, seconds: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		if done.call():
			return true
		await process_frame
	return false


func _figures() -> int:
	return main._host.game.entities.npcs.npcs.keys().filter(func(id) -> bool: return String(id).begins_with(P)).size()


func _start() -> void:
	var ww = load("res://scripts/workshop_world.gd")
	var worlds = root.get_node("Worlds")
	var enabled := {}
	for f in ["base", "nordic_villages", "nordic_building_blocks", "nordic_colonies", "nc_hook"]:
		enabled[f] = true
	var flat = load("res://scripts/flat_world.gd")
	var rules: Dictionary = ww.rules()
	rules["mobs_passive"] = true
	worlds.selected = worlds.create("nc before", "1", rules,
		{ "world_type": flat.FLAT_TYPE, "flat": { "layers": ww.FLOOR_LAYERS, "biome": flat.DEFAULT_BIOME }, "enabled_folders": enabled })
	var path: String = worlds.path_of(worlds.selected) + "/regions/addon_data.json"
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	world = main.world
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 200.0))
	check("verden er klar", await _until(func() -> bool: return main.player.body.on_ground and not world.is_busy(), 180.0))
	root.disable_3d = true
	main._host.set_hour(8.0)
	var o := Vector3i(main.player.body.pos.floor()) + Vector3i(4, 0, -3)
	if world.get_block(o) != 0: # the feet are a little down in the floor
		o.y += 1
	var want := { "beds": [], "chests": [], "machines": [o + Vector3i(0, 0, 6)] }
	for i in 2:
		var bed := o + Vector3i(3 + 20 * i, 0, 0)
		world.set_block(bed, world.find_block("base:bed"))
		world.set_block(bed + Vector3i(0, 0, -1), world.find_block("base:bed_hn"))
		want["beds"].append(bed)
	for at in [Vector3i(-3, 0, 0), Vector3i(-32, 0, 5), Vector3i(-33, 0, 5)]: # the last one is outside the land
		world.set_block(o + at, world.find_block("base:chest"))
		if at.x >= -32:
			want["chests"].append(o + at)
	world.set_block(want["machines"][0], world.find_block("nc_hook:crusher"))
	await _until(func() -> bool: return false, 2.0)
	world.set_block(o, world.find_block(P + "townhall"))
	check("en innbygger flytter inn i senga som sto der før rådhuset", await _until(func() -> bool: return _figures() >= 1, 40.0))
	var late := o + Vector3i(5, 0, 5)
	world.set_block(late, world.find_block("base:chest"))
	want["chests"].append(late)
	await _until(func() -> bool: return false, 15.0)
	main.queue_free()
	await _until(func() -> bool: return false, 5.0)
	var c: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))["addons"]["nordic_colonies"]["data"]["colony:1"]
	for list in want:
		var keys: Array = want[list].map(func(v: Vector3i) -> String: return "%d,%d,%d" % [v.x, v.y, v.z])
		var got: Array = c[list].duplicate()
		keys.sort()
		got.sort()
		check("%s er med, én gang hver %s" % [list, got], got == keys)
	check("hele landet er sett over, og søket er slutt", c.get("unseen", []).is_empty())
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
