extends SceneTree
## The skills of the citizens: the one who suits a trade best gets it, the player can choose another in the window of a citizen,
## and they learn by working. The town is written into the saved file, as in nc_hands_test.
## Run: TEST=nc_people_test.gd bash tests/kjor_godot_test.sh <terranovix-checkout>
const P := "nordic_colonies:"

var main
var world
var failures := 0
var q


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


func _open() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	world = main.world
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 200.0))
	check("verden er klar", await _until(func() -> bool: return main.player.body.on_ground and not world.is_busy(), 180.0))
	root.disable_3d = true


func _figures() -> int:
	return main._host.game.entities.npcs.npcs.keys().filter(func(id) -> bool: return String(id).begins_with(P)).size()


func _count(at: Vector3i, item: String) -> int:
	return int(q.handle({ "op": "containers_count", "x": at.x, "y": at.y, "z": at.z, "item": item }).get("count", 0))


func _window():
	for n in main.find_children("*", "", true, false):
		if n.get_script() == load("res://ui/addon_window.gd"):
			return n
	return null


func _shows(id: String) -> bool:
	return _window() != null and _window()._view_of(P + id) != ""


func _texts() -> Array:
	return _window()._box.find_children("*", "Label", true, false).map(func(l) -> String: return l.text)


## The figure with this name.
func _body(who: String):
	for n in main._host.game.entities.npcs.npcs.values():
		if n["mob"] != null and String(n.get("name", "")) == who:
			return n["mob"]
	return null


## Whether the figure with this name shows that trade over its head ("" = none).
func _has(who: String, job: String) -> bool:
	var m = _body(who)
	return m != null and String(m.label.get("status", "")).get_slice("job_", 1) == job


func _start() -> void:
	var ww = load("res://scripts/workshop_world.gd")
	var worlds = root.get_node("Worlds")
	var enabled := {}
	for f in ["base", "nordic_villages", "nordic_building_blocks", "nordic_colonies", "nc_hook"]:
		enabled[f] = true
	var flat = load("res://scripts/flat_world.gd")
	var rules: Dictionary = ww.rules()
	rules["mobs_passive"] = true
	worlds.selected = worlds.create("nc barn", "1", rules,
		{ "world_type": flat.FLAT_TYPE, "flat": { "layers": ww.FLOOR_LAYERS, "biome": flat.DEFAULT_BIOME }, "enabled_folders": enabled })
	var path: String = worlds.path_of(worlds.selected) + "/regions/addon_data.json"
	await _open()
	main._host.set_hour(8.0)
	var o := Vector3i(main.player.body.pos.floor()) + Vector3i(4, 0, -3)
	if world.get_block(o) != 0: # the feet are a little down in the floor
		o.y += 1
	world.set_block(o, world.find_block(P + "townhall"))
	await _until(func() -> bool: return false, 2.0)
	world.set_block(o + Vector3i(3, 0, 0), world.find_block("base:bed"))
	world.set_block(o + Vector3i(3, 0, -1), world.find_block("base:bed_hn"))
	var chest := o + Vector3i(-3, 0, 0)
	world.set_block(chest, world.find_block("base:chest"))
	check("en innbygger flytter inn", await _until(func() -> bool: return _figures() >= 1, 30.0))
	main.queue_free()
	await _until(func() -> bool: return false, 5.0)
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var data: Dictionary = file["addons"]["nordic_colonies"]["data"]
	var barns := []
	for level in [1, 2, 3]:
		barns.append({ "kind": "barn", "level": level, "x": o.x - 24, "y": o.y, "z": o.z - 24 + 18 * (level - 1), "rot": 0 })
	data["colony:1"]["buildings"] = barns
	var f := FileAccess.open(path, FileAccess.WRITE)
	var whole := RegEx.new() # Godot writes 2 as 2.0, and the game would read the number of a citizen as a decimal number
	whole.compile("(\\d)\\.0(?=[,}\\]])")
	f.store_string(whole.sub(JSON.stringify(file), "$1", true))
	f.close()

	await _open()
	main._host.set_hour(8.0)
	var args := OS.get_cmdline_user_args()
	var pens := []
	for b in barns:
		var def: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[args.find("--strukturer") + 1] + "/barn_%d.json" % b["level"]))["structures"][0]
		var at := Vector3i(b["x"], b["y"], b["z"]) - Vector3i(def["anchor"][0], def["anchor"][1], def["anchor"][2])
		for y in def["layers"].size():
			for z in def["layers"][y].size():
				for x in def["layers"][y][z].length():
					var ch: String = def["layers"][y][z][x]
					if ch != " ":
						world.set_block(at + Vector3i(x, y, z), 0 if ch == "." else world.find_block(def["palette"][ch]))
		var field := {}
		for m in def["markers"]:
			if m["type"] == "field":
				field[m["name"]] = at + Vector3i(m["at"][0], m["at"][1], m["at"][2])
		pens.append(AABB(Vector3(field["a"]), Vector3(field["b"] - field["a"]) + Vector3(1, 0, 1)))
	var animals := func() -> Array: return main._host.game.entities.sim.mobs.filter(func(m) -> bool: return String(m.data.get("nc_barn", "")) != "")
	check("fjøsene fylles (3, 5 og 7 dyr)", await _until(func() -> bool: return animals.call().size() >= 15, 200.0))
	var out := {}
	var looks := 0
	var end := Time.get_ticks_msec() + 120000
	while Time.get_ticks_msec() < end:
		await process_frame
		looks += 1
		for m in animals.call():
			var p: Vector3 = m.body.pos
			if not pens.any(func(pen: AABB) -> bool: return p.x > pen.position.x - 0.7 and p.x < pen.end.x + 0.7 and p.z > pen.position.z - 0.7 and p.z < pen.end.z + 0.7 and p.y < pen.position.y + 1.8):
				out[m.uid] = "%s ved %s" % [m.def["id"], p]
	check("dyrene blir i innhegningen i to minutter (%d dyr, %d bilder) %s" % [animals.call().size(), looks, str(out.values().slice(0, 4))], out.is_empty())
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
