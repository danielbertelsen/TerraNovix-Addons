extends SceneTree
## Research: the school works at a topic, which opens a building, and what is locked cannot be ordered. The town is written into
## the saved file, as in nc_hands_test.
## Run: TEST=nc_research_test.gd bash tests/kjor_godot_test.sh <terranovix-checkout>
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
	worlds.selected = worlds.create("nc research", "1", rules,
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
	one.erase("job")
	one["name"] = "Lærer Ås"
	one["skills"] = [2, 2, 2, 2, 2, 8]
	c["buildings"] = [
		{ "kind": "school", "level": 2, "x": o.x + 14, "y": o.y, "z": o.z + 10, "rot": 0 },
		{ "kind": "residence", "level": 2, "x": o.x - 14, "y": o.y, "z": o.z + 10, "rot": 0 }]
	c["study"] = { "school": { "id": "smithing", "done": 285 } } # five minutes in all
	var f := FileAccess.open(path, FileAccess.WRITE)
	var whole := RegEx.new() # Godot writes 2 as 2.0, and the game would read the number of a citizen as a decimal number
	whole.compile("(\\d)\\.0(?=[,}\\]])")
	f.store_string(whole.sub(JSON.stringify(file), "$1", true))
	f.close()

	await _open()
	q = main._host.game.game_query
	main._host.set_hour(8.0)
	main._host.game.game_query.handle({ "op": "containers_insert", "x": chest.x, "y": chest.y, "z": chest.z, "item": "base:wheat", "count": 20 })
	check("innbyggeren blir lærer", await _until(func() -> bool: return _has("Lærer Ås", "teacher") or _any("teacher"), 60.0))
	var site := o + Vector3i(-4, 0, 4)
	world.set_block(site, world.find_block(P + "site"))
	await _until(func() -> bool: return false, 1.0)
	main.player.ui_open = false
	main.player.block_used.emit(P + "site", site, "", 0)
	check("vinduet til byggeplassen åpnes", await _until(func() -> bool: return _shows("site"), 10.0))
	check("fjøs krever forskning", _texts().has("Krever forskning: Husdyr"))
	check("smikunst er lært, og smia er åpen", await _again(func() -> bool: return not _texts().has("Krever forskning: Smikunst"), site, "site"))
	_window()._row_pressed("barn", P + "site", "kind")
	await _until(func() -> bool: return false, 1.0)
	check("et låst bygg kan ikke velges", _texts().has("Krever forskning: Husdyr"))
	_window().close_all()
	main.player.ui_open = false
	main.player.block_used.emit(P + "townhall", o, "", 0)
	check("rådhuset åpnes", await _until(func() -> bool: return _shows("townhall"), 10.0))
	check("nivå 3 krever byggekunst", _texts().has("Krever forskning: Byggekunst"))
	check("universitetet kommer til slutt", _texts().has("Krever universitet nivå 1") and _texts().has("Lært"))
	_window()._in_view(P + "townhall", func() -> void: _window()._show_tab("research"))
	await _until(func() -> bool: return false, 0.5)
	var cut: Array = _window()._box.find_children("*", "Label", true, false).filter(func(l) -> bool: return l.is_visible_in_tree() and l.clip_text and l.size.x > 1.0 and l.get_theme_font("font").get_string_size(l.text, 0, -1, l.get_theme_font_size("font_size")).x > l.size.x)
	check("ingen navn i lista er kuttet %s" % str(cut.map(func(l) -> String: return "%s: %d" % [l.text, l.size.x])), cut.is_empty())
	_window()._row_pressed("husbandry", P + "townhall", "topics")
	await _until(func() -> bool: return false, 1.0)
	check("emnet er betalt og i gang", _count(chest, "base:wheat") <= 4 and _texts().any(func(t: String) -> bool: return t.contains("prosent ferdig")))
	check("arbeidet går framover", await _again(func() -> bool: return _texts().any(func(t: String) -> bool: return t.contains("prosent ferdig") and not t.begins_with("0 ")), o, "townhall"))
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)


func _any(job: String) -> bool:
	for n in main._host.game.entities.npcs.npcs.values():
		if n["mob"] != null and String(n["mob"].label.get("status", "")).ends_with("job_" + job):
			return true
	return false


## Opens the window of the block at `at` again and again until `test` holds.
func _again(test: Callable, at: Vector3i, id: String) -> bool:
	for i in 20:
		_window().close_all()
		await _until(func() -> bool: return false, 1.0)
		main.player.ui_open = false
		main.player.block_used.emit(P + id, at, "", 0)
		await _until(func() -> bool: return _shows(id), 5.0)
		if test.call():
			return true
	return false
