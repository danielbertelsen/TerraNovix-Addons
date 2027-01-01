extends SceneTree
## The builder goes from one house to the next (punkt 789): a town hall is built, which makes the land larger, and then a kitchen
## 16 blocks to the east. The test hook puts what the builder lacks in the chests.
##   TID=1200 TEST=nc_next_test.gd bash tests/kjor_godot_test.sh <terranovix-checkout>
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


func _order(site: Vector3i, kind: String) -> void:
	main.player.body.pos = Vector3(site) + Vector3(0.5, 0.1, -2.5) # in front of the site, which decides the way the house turns
	await _until(func() -> bool: return false, 1.0)
	world.set_block(site, world.find_block(P + "site"))
	await _until(func() -> bool: return false, 1.0)
	main.structure_window.close()
	main.player.ui_open = false
	main.player.block_used.emit(P + "site", site, "", 0)
	check("vinduet til byggeplassen åpnes", await _until(func() -> bool: return _window() != null and _window()._shown == P + "site", 8.0))
	_window()._row_pressed(kind, P + "site", "kind")
	await _until(func() -> bool: return false, 2.0)
	_window()._answer(P + "site", "build") # as the preview shows it
	await _until(func() -> bool: return false, 2.0)
	_window().close_all()
	main.player.ui_open = false


## Waits until the house stands as in the file, or nothing has been set for two minutes.
func _built(def: Dictionary, anchor: Vector3i) -> void:
	var left := func() -> int: return _wrong(def, anchor).values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	var last := [left.call(), Time.get_ticks_msec()]
	await _until(func() -> bool:
		var n: int = left.call()
		if n < last[0]:
			last[0] = n
			last[1] = Time.get_ticks_msec()
		return n == 0 or Time.get_ticks_msec() - last[1] > 120000, 600.0)
	var wrong := _wrong(def, anchor)
	check("%s står som i fila %s" % [def["id"], str(wrong) if not wrong.is_empty() else ""], wrong.is_empty())


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	var defs := {}
	for id in ["townhall_1", "kitchen_1"]:
		defs[id] = JSON.parse_string(FileAccess.get_file_as_string(args[args.find("--strukturer") + 1] + "/%s.json" % id))["structures"][0]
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
	if world.get_block(o) != 0:
		o.y += 1
	world.set_block(o, world.find_block(P + "townhall"))
	await _until(func() -> bool: return false, 2.0)
	for x in [3, 5]:
		world.set_block(o + Vector3i(x, 0, 0), world.find_block("base:bed"))
		world.set_block(o + Vector3i(x, 0, -1), world.find_block("base:bed_hn"))
	for x in [-3, -5]:
		world.set_block(o + Vector3i(x, 0, 0), world.find_block("base:chest"))
	check("en innbygger flytter inn", await _until(func() -> bool: return _people().size() >= 1, 30.0))
	var site := Vector3i(me.x, o.y, me.z + 3)
	await _order(site, "townhall")
	await _built(defs["townhall_1"], site + Vector3i(0, 0, 6))
	await _until(func() -> bool: return false, 15.0)
	var next := site + Vector3i(16, 0, 0)
	await _order(next, "kitchen")
	await _built(defs["kitchen_1"], next + Vector3i(0, 0, 6))
	# a builder who is shut in is taken to the town hall, and gets to the next site
	var stone: int = world.find_block("base:stone_bricks")
	var builder = _people().filter(func(n) -> bool: return String(n["id"]).ends_with("c1_1"))[0]["mob"]
	var at := Vector3i(builder.body.pos.floor())
	for x in range(-1, 2):
		for z in range(-1, 2):
			for y in range(0, 4):
				if y == 3 or x != 0 or z != 0:
					world.set_block(at + Vector3i(x, y, z), stone)
	var third := site + Vector3i(-16, 0, 0)
	var ground: int = world.get_block(third + Vector3i(0, -1, 6))
	await _order(third, "warehouse")
	check("en innestengt byggmester kommer seg til neste byggeplass", await _until(func() -> bool:
		return world.get_block(third + Vector3i(0, -1, 6)) != ground, 280.0))
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
