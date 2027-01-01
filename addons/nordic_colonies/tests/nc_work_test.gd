extends SceneTree
## A trade of Nordic Colonies in the real game: the forester's hut is built as in nc_build_test, then a tree is felled.
## The builder: a building site and a pick in its window give an order, a citizen becomes the
## builder, fetches what it lacks from a chest on the land (the test hook fills the chest) and builds the house, door at the site.
## Run: TEST=nc_work_test.gd bash tests/kjor_godot_test.sh <terranovix-checkout>
const P := "nordic_colonies:"
var failures := 0
var main
var world
var npcs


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


func _people() -> Array:
	return npcs.npcs.values().filter(func(n) -> bool: return String(n["id"]).begins_with(P) and n["mob"] != null)


func _window():
	for n in main.find_children("*", "", true, false):
		if n.get_script() == load("res://ui/addon_window.gd"):
			return n
	return null


## A block id without its last short ending (the variant: _s, _hn, _unlc ...).
func _base(id: String) -> String:
	var at := id.rfind("_")
	return id.substr(0, at) if at > id.find(":") and id.length() - at <= 5 else id


## Cells of the structure that do not stand in the world, with the anchor at `o`, the front (+z of the file) turned to -z (rotation 2).
func _wrong(def: Dictionary, o: Vector3i) -> Dictionary:
	var a: Array = def["anchor"]
	var wrong := {}
	for y in def["layers"].size():
		for z in def["layers"][y].size():
			var row: String = def["layers"][y][z]
			for x in row.length():
				var ch := row[x]
				if ch == " ":
					continue
				var want: int = 0 if ch == "." else world.find_block(def["palette"][ch])
				var got: int = world.get_block(o + Vector3i(-(x - int(a[0])), y - int(a[1]), -(z - int(a[2]))))
				var key: String = "luft" if ch == "." else def["palette"][ch]
				# the house is turned half round, so turned blocks (stairs, beds, doors, windows) are other variants of the same block
				if got != want and not (ch != "." and (world.block_name(got).begins_with(_base(key)) or key.begins_with(_base(world.block_name(got))))):
					key += " ble " + world.block_name(got)
					wrong[key] = int(wrong.get(key, 0)) + 1
	return wrong


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	var def: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[args.find("--strukturer") + 1] + "/forester_1.json"))["structures"][0]
	var ww = load("res://scripts/workshop_world.gd")
	root.get_node("Worlds").selected = ww.ensure(["base", "nordic_villages", "nordic_building_blocks", "nordic_colonies", "nc_hook"])
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	world = main.world
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 200.0))
	check("verden er klar", await _until(func() -> bool: return main.player.body.on_ground and not world.is_busy(), 180.0))
	root.disable_3d = true
	npcs = main._host.game.entities.npcs
	main._host.set_hour(8.0)
	var me := Vector3i(main.player.body.pos.floor())
	var o := me + Vector3i(4, 0, -3)
	if world.get_block(o) != 0: # the feet are a little down in the floor
		o.y += 1
	world.set_block(o, world.find_block(P + "townhall"))
	await _until(func() -> bool: return false, 2.0)
	world.set_block(o + Vector3i(3, 0, 0), world.find_block("base:bed"))
	world.set_block(o + Vector3i(3, 0, -1), world.find_block("base:bed_hn"))
	world.set_block(o + Vector3i(-3, 0, 0), world.find_block("base:chest"))
	world.set_block(o + Vector3i(5, 0, 0), world.find_block("base:bed")) # a bed for the forester
	world.set_block(o + Vector3i(5, 0, -1), world.find_block("base:bed_hn"))
	check("en innbygger flytter inn", await _until(func() -> bool: return _people().size() >= 1, 30.0))
	var site := Vector3i(me.x, o.y, me.z + 3) # within reach, and the player stands at -z of it: the house rises towards +z
	world.set_block(site, world.find_block(P + "site"))
	await _until(func() -> bool: return false, 1.0)
	main.structure_window.close()
	main.player.ui_open = false
	main.player.block_used.emit(P + "site", site, "", 0)
	check("vinduet til byggeplassen åpnes", await _until(func() -> bool: return _window() != null and _window()._shown == P + "site", 8.0))
	_window()._row_pressed("forester", P + "site", "kind")
	await _until(func() -> bool: return false, 2.0)
	_window()._answer(P + "site", "build") # as the preview shows it
	await _until(func() -> bool: return false, 2.0)
	_window().close_all()
	main.player.ui_open = false
	var anchor := site + Vector3i(0, 0, 6)
	var wall: int = world.get_block(anchor)
	var left := func() -> int: return _wrong(def, anchor).values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	var before: int = left.call()
	print("  celler som mangler før bygging: ", before)
	check("byggmesteren begynner å bygge", await _until(func() -> bool: return left.call() < before, 180.0))
	var last := [before, Time.get_ticks_msec()]
	await _until(func() -> bool: # until the house stands, or nothing has been set for two minutes
		var n: int = left.call()
		if n < last[0]: # the array is changed in place: a lambda has its own copy of the variable
			last[0] = n
			last[1] = Time.get_ticks_msec()
		return n == 0 or Time.get_ticks_msec() - last[1] > 150000, 1500.0)
	var wrong := _wrong(def, anchor)
	check("huset står som i fila, med døra på byggeplassen %s" % (str(wrong) if not wrong.is_empty() else ""), wrong.is_empty())
	check("bakveggen står seks blokker bak byggeplassen", world.get_block(anchor) != wall)
	# the trade: a tree near the hut is felled by the second citizen, and the logs end in a chest
	var tree := site + Vector3i(-9, 0, 4)
	for y in 4:
		world.set_block(tree + Vector3i(0, y, 0), world.find_block("base:oak_log"))
	world.set_block(tree + Vector3i(0, 4, 0), world.find_block("base:oak_leaves"))
	await _until(func() -> bool: return false, 3.0)
	check("treet står", range(4).all(func(y: int) -> bool: return world.get_block(tree + Vector3i(0, y, 0)) != 0))
	print("  innbyggere: ", _people().size())
	check("skogshoggeren feller treet", await _until(func() -> bool:
		return range(4).all(func(y: int) -> bool: return world.get_block(tree + Vector3i(0, y, 0)) == 0), 300.0))
	var q = main._host.game.game_query
	var logs := func() -> int:
		var n := 0
		for x in range(-16, 17):
			for z in range(-16, 17):
				for y in 3:
					var at := site + Vector3i(x, y, z)
					if world.block_name(world.get_block(at)).begins_with("base:chest"):
						n += int(q.handle({ "op": "containers_count", "x": at.x, "y": at.y, "z": at.z, "item": "base:oak_log" }).get("count", 0))
		return n
	check("stokkene havner i ei kiste", await _until(func() -> bool: return logs.call() >= 4, 120.0))
	main.player.block_used.emit(P + "townhall", o, "", 0)
	check("rådhuset viser bygget", await _until(func() -> bool: return _window() != null and _window()._shown == P + "townhall", 8.0))
	# what a citizen carries is still theirs when the figure has been away (the player far off, or the world saved and loaded)
	var who := ""
	for id in npcs.npcs:
		if String(id).begins_with(P):
			who = id
	npcs.give(who, "base:apple", 3)
	await _until(func() -> bool: return false, 5.0)
	var home: Vector3 = main.player.body.pos
	main.player.body.pos = home + Vector3(150, 2, 0)
	check("figurene tas bort når spilleren er langt unna", await _until(func() -> bool: return not npcs.npcs.has(who), 60.0))
	main.player.body.pos = home + Vector3(0, 1, 0)
	check("sekken følger med når figuren lages igjen", await _until(func() -> bool:
		return npcs.npcs.has(who) and int(npcs.info(who)["items"].get("base:apple", 0)) == 3, 90.0))
	# a save takes the sack as it is at that very moment: what came into it since the colony last looked is not lost in the load
	npcs.give(who, "base:apple", 2)
	var old = npcs.npcs[who]["mob"]
	main.mods.emit_event("world_started", {}) # what the addons hear when the world is loaded
	await _until(func() -> bool: return false, 8.0)
	check("figuren spillet lagret beholdes etter lasting", npcs.npcs.has(who) and npcs.npcs[who]["mob"] == old)
	var apples := int(npcs.info(who)["items"].get("base:apple", 0))
	check("sekken er som da det ble lagret (%d epler)" % apples, apples == 5)
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
