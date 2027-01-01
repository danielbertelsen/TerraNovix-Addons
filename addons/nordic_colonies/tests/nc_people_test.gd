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


## How fast the figure with this name works (1 is the usual).
func _pace(who: String) -> float:
	for n in main._host.game.entities.npcs.npcs.values():
		if String(n.get("name", "")) == who:
			return float(n.get("pace", 1.0))
	return 0.0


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
	worlds.selected = worlds.create("nc people", "1", rules,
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
	var part := []
	# strength, craft, nature, cooking, legs, mind (skills.lua)
	var gifts := [[3, 2, 3, 2, 3, 2], [2, 2, 8, 2, 2, 2], [2, 2, 2, 8, 2, 4], [8, 2, 3, 2, 3, 2]]
	for n in range(1, 5):
		var who := one.duplicate(true)
		who.erase("job")
		who["n"] = n
		who["name"] = "Innbygger %d" % n
		who["skills"] = gifts[n - 1]
		who["taught"] = 100000 if n == 3 else 0 # as good as learned
		part.append(who)
	data["people:1:1"] = part
	c["serial"] = 4
	c["beds"] = range(4).map(func(i: int) -> String: return "%d,%d,%d" % [o.x + 3 + 2 * i, o.y, o.z])
	c["buildings"] = [
		{ "kind": "kitchen", "level": 1, "x": o.x + 14, "y": o.y, "z": o.z + 10, "rot": 0 },
		{ "kind": "farm", "level": 1, "x": o.x - 14, "y": o.y, "z": o.z + 10, "rot": 0 }]
	var f := FileAccess.open(path, FileAccess.WRITE)
	var whole := RegEx.new() # Godot writes 2 as 2.0, and the game would read the number of a citizen as a decimal number
	whole.compile("(\\d)\\.0(?=[,}\\]])")
	f.store_string(whole.sub(JSON.stringify(file), "$1", true))
	f.close()

	await _open()
	q = main._host.game.game_query
	main._host.set_hour(8.0)
	check("den som er best til mat, blir kokk", await _until(func() -> bool: return _has("Innbygger 3", "cook"), 60.0))
	check("den som er best med natur, blir bonde", _has("Innbygger 2", "farmer"))
	check("en annen er uten arbeid", await _until(func() -> bool: return _has("Innbygger 4", ""), 10.0))
	check("den flinke bonden er rask (%.2f)" % _pace("Innbygger 2"), await _until(func() -> bool: return absf(_pace("Innbygger 2") - 1.17) < 0.01, 10.0))
	check("den uten arbeid har vanlig fart (%.2f)" % _pace("Innbygger 4"), is_equal_approx(_pace("Innbygger 4"), 1.0))
	main.player.ui_open = false
	main.player.block_used.emit(P + "townhall", o, "", 0)
	check("rådhuset åpnes", await _until(func() -> bool: return _shows("townhall"), 10.0))
	_window()._row_pressed("4", P + "townhall", "people")
	check("vinduet til innbyggeren åpnes", await _until(func() -> bool: return _shows("citizen"), 10.0))
	var texts := _texts()
	check("evnene står der %s" % str(texts), texts.has("Styrke: 8") and texts.has("Kløkt: 2"))
	var before: Vector3 = _body("Innbygger 4").body.pos
	var gone := [0]
	var jump := [0.0]
	var last := [before]
	var watch := func() -> void:
		var m = _body("Innbygger 4")
		if m == null:
			gone[0] += 1
			return
		jump[0] = maxf(jump[0], m.body.pos.distance_to(last[0]))
		last[0] = m.body.pos
	process_frame.connect(watch)
	_window()._row_pressed("cook", P + "citizen", "trade")
	check("innbygger 4 er kokk nå", await _until(func() -> bool: return _has("Innbygger 4", "cook"), 20.0))
	check("en dårlig kokk er treg", await _until(func() -> bool: return absf(_pace("Innbygger 4") - 0.837) < 0.01, 10.0))
	check("figuren ble aldri borte (%d bilder) og hoppet ikke (%.2f blokker)" % [gone[0], jump[0]], gone[0] <= 1 and jump[0] < 0.4)
	process_frame.disconnect(watch)
	check("den gamle kokken er uten arbeid", await _until(func() -> bool: return _has("Innbygger 3", ""), 20.0))
	_window()._answer(P + "citizen", "auto")
	check("kolonien velger selv igjen, og tar den beste", await _until(func() -> bool: return _has("Innbygger 3", "cook"), 20.0))
	_window().close_all()
	await _until(func() -> bool: return false, 1.0)
	main.player.ui_open = false
	load("res://scripts/mod_bridge.gd").current.mob_used(1, _body("Innbygger 3"), "", 0)
	check("vinduet åpnes når du bruker en innbygger", await _until(func() -> bool: return _shows("citizen"), 10.0))
	check("hun har lært av arbeidet %s" % str(_texts()), _texts().has("Matlaging: 9"))
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
