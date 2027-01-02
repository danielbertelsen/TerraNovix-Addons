extends SceneTree
## Work at a machine of another addon: the warehouse is built as in nc_build_test, then the courier feeds a crusher of the test hook.
## The builder: a building site and a pick in its window give an order, a citizen becomes the
## builder, fetches what it lacks from a chest on the land (the test hook fills the chest) and builds the house, door at the site.
## Run: TEST=nc_machine_test.gd bash tests/kjor_godot_test.sh <terranovix-checkout>
## ORES=1: also the crusher of Nordic Ores and the smelter of Nordic Smithing, which Colonies names itself (punkt 779).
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
	var def: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[args.find("--strukturer") + 1] + "/warehouse_1.json"))["structures"][0]
	var ww = load("res://scripts/workshop_world.gd")
	root.get_node("Worlds").selected = ww.ensure(["base", "nordic_villages", "nordic_building_blocks", "nordic_colonies", "nc_hook"]
		+ (["nordic_machines", "nordic_ores", "nordic_smithing"] if OS.get_environment("ORES") == "1" else []))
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
	world.set_block(o + Vector3i(5, 0, 0), world.find_block("base:bed")) # a bed for the courier
	world.set_block(o + Vector3i(5, 0, -1), world.find_block("base:bed_hn"))
	check("en innbygger flytter inn", await _until(func() -> bool: return _people().size() >= 1, 30.0))
	var site := Vector3i(me.x, o.y, me.z + 3) # within reach, and the player stands at -z of it: the house rises towards +z
	world.set_block(site, world.find_block(P + "site"))
	await _until(func() -> bool: return false, 1.0)
	main.structure_window.close()
	main.player.ui_open = false
	main.player.block_used.emit(P + "site", site, "", 0)
	check("vinduet til byggeplassen åpnes", await _until(func() -> bool: return _window() != null and _window()._shown == P + "site", 8.0))
	_window()._row_pressed("warehouse", P + "site", "kind")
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
	# the machine of another addon (the test hook names it in the register nordic_colonies:workplace): the courier carries stone
	# to it from a chest, and what it makes back to the warehouse
	var q = main._host.game.game_query
	var mill := o + Vector3i(-5, 0, 2)
	world.set_block(mill, world.find_block("nc_hook:crusher"))
	q.handle({ "op": "containers_insert", "x": o.x - 3, "y": o.y, "z": o.z, "item": "base:stone", "count": 8 })
	await _until(func() -> bool: return false, 3.0)
	check("maskinen står", world.block_name(world.get_block(mill)) == "nc_hook:crusher")
	print("  innbyggere: ", _people().size())
	var sand := func() -> int:
		var n := 0
		for x in range(-16, 17):
			for z in range(-16, 17):
				for y in 3:
					var at := site + Vector3i(x, y, z)
					if world.block_name(world.get_block(at)).begins_with("base:chest"):
						n += int(q.handle({ "op": "containers_count", "x": at.x, "y": at.y, "z": at.z, "item": "base:sand" }).get("count", 0))
		return n
	check("bæreren mater maskinen, og det den lager havner i ei kiste", await _until(func() -> bool: return sand.call() >= 1, 600.0))
	if OS.get_environment("ORES") == "1":
		await _real_machines(q, o, site)
	main.player.block_used.emit(P + "townhall", o, "", 0)
	check("rådhuset viser bygget", await _until(func() -> bool: return _window() != null and _window()._shown == P + "townhall", 8.0))
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)


## How many of an item lie in the chests round the building site.
func _in_chests(q, site: Vector3i, item: String) -> int:
	var n := 0
	for x in range(-16, 17):
		for z in range(-16, 17):
			for y in 3:
				var at := site + Vector3i(x, y, z)
				if world.block_name(world.get_block(at)).begins_with("base:chest"):
					n += int(q.handle({ "op": "containers_count", "x": at.x, "y": at.y, "z": at.z, "item": item }).get("count", 0))
	return n


func _put(at: Vector3i, block: String) -> void:
	world.set_block(at, world.find_block(block))


## A crusher and a smelter on the land: the courier takes raw ore to the crusher and coal to the smelter, and leaves ingots.
func _real_machines(q, o: Vector3i, site: Vector3i) -> void:
	var ores := "nordic_ores:"
	var c := o + Vector3i(-9, 0, -6) # the front corner of the crusher
	for y in 3:
		for x in 3:
			for z in 3:
				var block := ores + "machine_frame"
				if y == 0 and z == 0 and x == 1:
					block = ores + "crusher_shaft_inlet"
				elif y == 1 and z == 0 and x == 1:
					continue # the controller, last
				_put(c + Vector3i(x, y, z), block)
	_put(c + Vector3i(1, 1, 0), ores + "crusher_controller")
	var s := o + Vector3i(-9, 0, 2) # the smelter: a floor, a ring of bricks and one cell inside
	var bricks := "nordic_smithing:smelter_bricks"
	for x in 3:
		for z in 3:
			_put(s + Vector3i(x, 0, z), bricks)
			if x != 1 or z != 1:
				_put(s + Vector3i(x, 1, z), bricks)
	_put(s + Vector3i(1, 1, 1), "base:air")
	_put(s + Vector3i(1, 1, 0), "nordic_smithing:smelter_controller")
	await _until(func() -> bool: return false, 3.0)
	var chest := { "x": o.x - 3, "y": o.y, "z": o.z }
	for put in [["base:iron_ore", 8], ["base:coal", 8], ["base:iron_ingot", 4]]:
		q.handle({ "op": "containers_insert", "item": put[0], "count": put[1] }.merged(chest))
	check("bæreren tar malmen og kullet til maskinene", await _until(func() -> bool:
		return _in_chests(q, site, "base:iron_ore") == 0 and _in_chests(q, site, "base:coal") == 0, 600.0))
	await _until(func() -> bool: return false, 30.0)
	check("barrene blir liggende", _in_chests(q, site, "base:iron_ingot") == 4)
