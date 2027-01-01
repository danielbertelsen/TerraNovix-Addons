extends SceneTree
## The mine in the real game, in a flat world of forty layers of stone: the builder digs the shaft out, and when the mine is
## done the stone it dug goes to the chest. Nothing of it stays in its sack.
## The builder: a building site and a pick in its window give an order, a citizen becomes the
## builder, fetches what it lacks from a chest on the land (the test hook fills the chest) and builds the house, door at the site.
## Run: TEST=nc_mine_test.gd bash tests/kjor_godot_test.sh <terranovix-checkout>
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
	var ww = load("res://scripts/workshop_world.gd")
	var flat = load("res://scripts/flat_world.gd")
	var worlds = root.get_node("Worlds")
	for w in worlds.list(): # the world of the last run
		if String(w.get("name", "")) == "nc mine":
			worlds.delete(String(w["id"]))
	var enabled := {}
	for f in ["base", "nordic_villages", "nordic_building_blocks", "nordic_colonies", "nc_hook"]:
		enabled[f] = true
	worlds.selected = worlds.create("nc mine", "1", ww.rules(),
		{ "world_type": flat.FLAT_TYPE, "flat": { "layers": [{ "block": "base:stone", "count": 40 }], "biome": flat.DEFAULT_BIOME }, "enabled_folders": enabled })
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
	var chest := o + Vector3i(-3, 0, 0)
	world.set_block(chest, world.find_block("base:chest"))
	check("en innbygger flytter inn", await _until(func() -> bool: return _people().size() >= 1, 30.0))
	var site := Vector3i(me.x, o.y, me.z + 3)
	world.set_block(site, world.find_block(P + "site"))
	await _until(func() -> bool: return false, 1.0)
	if main.get("structure_window") != null:
		main.structure_window.close()
	main.player.ui_open = false
	main.player.block_used.emit(P + "site", site, "", 0)
	check("vinduet til byggeplassen åpnes", await _until(func() -> bool: return _window() != null and _window()._shown == P + "site", 8.0))
	_window()._row_pressed("mine", P + "site", "kind")
	await _until(func() -> bool: return false, 2.0)
	_window()._answer(P + "site", "build") # as the preview shows it
	await _until(func() -> bool: return false, 2.0)
	_window().close_all()
	main.player.ui_open = false
	var mark := o + Vector3i(-8, 0, -6)
	world.set_block(mark, world.find_block("base:clay")) # the hook: turned to gold when the build order is done
	var q = main._host.game.game_query
	var stored := func() -> int: return int(q.handle({ "op": "containers_count", "x": chest.x, "y": chest.y, "z": chest.z, "item": "base:stone" }).get("count", 0))
	var carried := func() -> int:
		var n := 0
		for id in npcs.npcs:
			if String(id).begins_with(P):
				n += int(npcs.info(id)["items"].get("base:stone", 0))
		return n
	check("byggmesteren graver ut stein", await _until(func() -> bool: return carried.call() + stored.call() >= 10, 600.0))
	check("gruva blir ferdig", await _until(func() -> bool: return world.get_block(mark) == world.find_block("base:gold_ore"), 2400.0))
	print("  da gruva er ferdig: %d stein i sekken, %d i kista" % [carried.call(), stored.call()])
	check("steinen fra sjakta havner i kista, ikke i sekken", await _until(func() -> bool: return carried.call() == 0 and stored.call() > 0, 400.0))
	print("  etterpå: %d stein i sekken, %d i kista" % [carried.call(), stored.call()])
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
