extends SceneTree
## The town wall: the pieces come one after the other, a corner bends towards the inside, and the builder puts up the gate.
## Run: TEST=nc_walls_test.gd bash tests/kjor_godot_test.sh <terranovix-checkout>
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
	worlds.selected = worlds.create("nc walls", "1", rules,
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
	var c: Dictionary = data["colony:1"]
	var one: Dictionary = data["people:1:1"][0]
	c["buildings"] = []
	c["known"] = { "masonry": true }
	var f := FileAccess.open(path, FileAccess.WRITE)
	var whole := RegEx.new() # Godot writes 2 as 2.0, and the game would read the number of a citizen as a decimal number
	whole.compile("(\\d)\\.0(?=[,}\\]])")
	f.store_string(whole.sub(JSON.stringify(file), "$1", true))
	f.close()

	await _open()
	q = main._host.game.game_query
	main._host.set_hour(8.0)
	for i in 3: # room for what three pieces are made of
		world.set_block(chest + Vector3i(-2 - 2 * i, 0, 0), world.find_block("base:chest"))
	var site := Vector3i(main.player.body.pos.floor())
	site = Vector3i(site.x, o.y, site.z + 4) # the player looks towards +z: the front of what is built faces -z, and its right side -x
	world.set_block(site, world.find_block(P + "site"))
	await _until(func() -> bool: return false, 1.0)
	main.player.ui_open = false
	main.player.block_used.emit(P + "site", site, "", 0)
	check("vinduet til byggeplassen åpnes", await _until(func() -> bool: return _shows("site"), 10.0))
	_window()._row_pressed("wall_gate", P + "site", "kind")
	await _until(func() -> bool: return false, 1.0)
	var first := _middle()
	check("porten vises %s" % str(first), first == Vector2i(site.x, site.z + 2))
	await _press("build")
	check("neste del står ved siden av %s" % str(_middle()), _middle() == first + Vector2i(-7, 0))
	await _pick("wall_corner")
	check("hjørnet står på samme plass %s" % str(_middle()), absi(_middle().x - first.x + 7) <= 2 and absi(_middle().y - first.y) <= 2)
	await _press("build")
	await _pick("wall")
	check("etter hjørnet svinger muren mot innsiden %s" % str(_middle()), _middle() == first + Vector2i(-7, -7))
	await _pick("wall_tower")
	check("et tårn passer på samme plass %s" % str(_middle()), _middle() == first + Vector2i(-7, -7))
	await _press("build")
	check("byggeplassen blir stående", world.get_block(site) == world.find_block(P + "site"))
	_window().close_all()
	main.player.ui_open = false
	main.player.block_used.emit(P + "townhall", o, "", 0)
	check("rådhuset samler muren i én rad", await _until(func() -> bool: return _shows("townhall") and _texts().has("Bymur, 3 deler"), 10.0))
	_window().close_all()
	main.player.ui_open = false
	var door := Vector3i(first.x, o.y, first.y)
	check("byggmesteren setter opp porten", await _until(func() -> bool: return world.block_name(world.get_block(door + Vector3i(0, 1, 0))).contains("door_oak") and world.block_name(world.get_block(door + Vector3i(3, 2, 0))) == "base:spruce_log" and world.block_name(world.get_block(door + Vector3i(-2, 5, 0))).contains("lantern"), 400.0))
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)


func _press(button: String) -> void:
	_window()._answer(P + "site", button)
	await _until(func() -> bool: return false, 1.0)


func _pick(kind: String) -> void:
	await _press("other")
	_window()._row_pressed(kind, P + "site", "kind")
	await _until(func() -> bool: return false, 1.0)


## The middle of the preview, seen from above.
func _middle() -> Vector2i:
	var p: Dictionary = main.build_ghost._previews.get(P + "building", {})
	var lo := Vector2i(1 << 30, 1 << 30)
	var hi := -lo
	var c: PackedInt32Array = p.get("cells", PackedInt32Array())
	for i in c.size() / 4:
		var at := Vector2i(p["origin"].x + c[i * 4], p["origin"].z + c[i * 4 + 2])
		lo = lo.min(at)
		hi = hi.max(at)
	return (lo + hi) / 2
