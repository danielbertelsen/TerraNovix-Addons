extends SceneTree
## The builder of Nordic Colonies in the real game: a building site and a pick in its window give an order, a citizen becomes the
## builder, fetches what it lacks from a chest on the land (the test hook fills the chest) and builds the house, door at the site.
## Run: TEST=nc_build_test.gd bash tests/kjor_godot_test.sh <terranovix-checkout>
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
				var cell := o + Vector3i(-(x - int(a[0])), y - int(a[1]), -(z - int(a[2])))
				var feet: Vector3 = main.player.body.pos
				if cell.x == floori(feet.x) and cell.z == floori(feet.z) and absf(feet.y - 1.0 - cell.y) < 1.0: # nobody changes the block a player stands on
					continue
				var got: int = world.get_block(cell)
				var key: String = "luft" if ch == "." else def["palette"][ch]
				# the house is turned half round, so turned blocks (stairs, beds, doors, windows) are other variants of the same block
				if got != want and not (ch != "." and (world.block_name(got).begins_with(_base(key)) or key.begins_with(_base(world.block_name(got))))):
					key += " ble " + world.block_name(got)
					wrong[key] = int(wrong.get(key, 0)) + 1
	return wrong


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	var def: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[args.find("--strukturer") + 1] + "/residence_1.json"))["structures"][0]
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
	for i in 4: # four chests: the materials of three levels do not fit in one
		world.set_block(o + Vector3i(-3 - 2 * i, 0, 0), world.find_block("base:chest"))
	await _until(func() -> bool: return false, 1.0)
	main._host.game.game_query.handle({ "op": "containers_insert", "x": o.x - 3, "y": o.y, "z": o.z, "item": "base:bread", "count": 8 }) # a long day
	check("en innbygger flytter inn", await _until(func() -> bool: return _people().size() >= 1, 30.0))
	var site := Vector3i(me.x, o.y, me.z + 3) # within reach, and the player stands at -z of it: the house rises towards +z
	world.set_block(site, world.find_block(P + "site"))
	await _until(func() -> bool: return false, 1.0)
	main.structure_window.close()
	main.player.ui_open = false
	main.player.block_used.emit(P + "site", site, "", 0)
	check("vinduet til byggeplassen åpnes", await _until(func() -> bool: return _window() != null and _window()._shown == P + "site", 8.0))
	_window()._row_pressed("residence", P + "site", "kind")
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
	var mark := o + Vector3i(0, 4, 0)
	for i in 12: # the hook turns the ore to gold when a room is sealed
		world.set_block(mark, 0)
		world.set_block(mark, world.find_block("base:diamond_ore"))
		await _until(func() -> bool: return false, 5.0)
		if world.get_block(mark) == world.find_block("base:gold_ore"):
			break
	check("huset er et lukket rom", world.get_block(mark) == world.find_block("base:gold_ore"))
	world.set_block(mark, 0)
	main.player.block_used.emit(P + "townhall", o, "", 0)
	check("rådhuset viser bygget", await _until(func() -> bool: return _window() != null and _window()._shown == P + "townhall", 8.0))
	main.player.body.pos = Vector3(me.x + 8.5, main.player.body.pos.y, me.z - 2.5) # out of the way: the next levels are wider and longer
	await _until(func() -> bool: return false, 2.0)
	print("  spilleren står ", main.player.body.pos, " (flyttet fra ", me, ")")
	# the next levels: ordered with a press on the building in the town hall, and only what differs is built
	for level in [2, 3]:
		var def2: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[args.find("--strukturer") + 1] + "/residence_%d.json" % level))["structures"][0]
		var left2 := func() -> int: return _wrong(def2, anchor).values().reduce(func(a: int, b: int) -> int: return a + b, 0)
		var before2: int = left2.call()
		print("  celler som mangler før nivå %d: %d" % [level, before2])
		await _until(func() -> bool: return false, 6.0) # the colony hears that the house is finished a few seconds after the last block
		main.player.block_used.emit(P + "townhall", o, "", 0)
		await _until(func() -> bool: return false, 2.0)
		main._host.set_hour(8.0)
		_window()._row_pressed("1", P + "townhall", "buildings")
		await _until(func() -> bool: return false, 2.0)
		if _window() != null:
			_window().close_all()
		main.player.ui_open = false
		check("byggmesteren begynner på nivå %d" % level, await _until(func() -> bool: return left2.call() != before2, 240.0))
		for id in npcs.npcs:
			print("  figur ", npcs.info(id))
		var last2 := [before2, Time.get_ticks_msec()]
		await _until(func() -> bool:
			var n: int = left2.call()
			if n != last2[0]: # the old level is first taken down where it differs, so the count goes up before it goes down
				last2[0] = n
				last2[1] = Time.get_ticks_msec()
			return n == 0 or Time.get_ticks_msec() - last2[1] > 900000, 2700.0)
		var wrong2 := _wrong(def2, anchor)
		if not wrong2.is_empty():
			for k in 8:
				for id in npcs.npcs:
					var n: Dictionary = npcs.npcs[id]
					if String(n["state"]) == "idle" or n["job"].get("kind", "") != "build":
						continue
					var m = n["mob"]
					var j: Dictionary = n["job"].duplicate()
					var pl: Array = j["plan"]
					j.erase("plan")
					print("  spor ", id, " ", n["state"], " wait ", n["wait"], " cd ", n["cd"], " pos ", m.body.pos, " frozen ", m.frozen, " path ", m.path_status, " goal ", m.npc_goal, " slow ", npcs._slow.has(id), " steg ", pl[int(j["i"])] if int(j["i"]) < pl.size() else [], " av ", pl.size(), " jobb ", j, " tider ", npcs.jobs.build_times(id))
				await _until(func() -> bool: return false, 4.0)
		check("nivå %d står som i fila %s" % [level, str(wrong2) if not wrong2.is_empty() else ""], wrong2.is_empty())
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
