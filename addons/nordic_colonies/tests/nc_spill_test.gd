extends SceneTree
## The colony buildings in the real game: every file in structures/ is set into the building workshop with `struct load` (as Daniel does
## when he opens one there), and every cell is compared with the file. Run: bash tests/kjor_godot_test.sh <terranovix-checkout> [folder for pictures]
var failures := 0
var out := ""
var main
var world
var said: Array = []
var npcs
var NpcBuild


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


func _shot(name: String, from: Vector3, at: Vector3) -> void:
	root.disable_3d = false
	for n in root.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.far = 400.0
	cam.look_at_from_position(from, at)
	cam.make_current()
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	cam.queue_free()
	root.disable_3d = true


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[args.find("--bilder") + 1] if "--bilder" in args else ""
	var src: String = args[args.find("--strukturer") + 1]
	var lib = load("res://scripts/structure_library.gd")
	var ww = load("res://scripts/workshop_world.gd")
	var folder: String = lib.folder().path_join("nordic_colonies")
	DirAccess.make_dir_recursive_absolute(folder)
	var names: Array = []
	for f in DirAccess.get_files_at(src):
		if f.ends_with(".json"):
			DirAccess.copy_absolute(src.path_join(f), folder.path_join(f))
			names.append(f.get_basename())
	names.sort()
	check("21 bygg i mappa", names.size() == 21)
	root.get_node("Worlds").selected = ww.ensure(["base", "nordic_villages", "nordic_building_blocks"])
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	world = main.world
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 200.0))
	check("verkstedet er klart", await _until(func() -> bool: return main.player.body.on_ground and not world.is_busy() and main.structure_window.is_open(), 180.0))
	root.disable_3d = true
	main.structure_window.cheats.output.connect(func(t: String) -> void: said.append(t))
	var i := 0
	for name in names:
		var def: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src.path_join(name + ".json")))["structures"][0]
		var o: Vector3i = ww.ORIGIN + Vector3i((i / 3 - 3) * 26, 28 if name.begins_with("mine") else 0, (i % 3 - 1) * 20) # the mines hang in the air: they go 21 down
		i += 1
		var unknown: Array = def["palette"].values().filter(func(b) -> bool: return world.find_block(b) <= 0)
		check(name + ": alle blokkene finnes " + str(unknown), unknown.is_empty())
		said.clear()
		main.structure_window.cheats.execute("struct load %s %d %d %d" % [name, o.x, o.y, o.z])
		await _until(func() -> bool: return not said.is_empty(), 60.0)
		for k in 20:
			await process_frame
		if npcs == null:
			npcs = main._host.game.entities.npcs
			NpcBuild = load("res://scripts/npc_build.gd")
		# the builder must be able to build it from what a player can have: every block costs an item that exists (the game's own rule)
		var odd := []
		for key in def["palette"].values():
			var info = npcs.blocks.get_info(world.find_block(key))
			var item: String = NpcBuild.item_of(npcs, info, key)
			var as_block: int = world.find_block(item)
			if item != "" and (not npcs.items.has_item(item) or (as_block > 0 and not npcs.blocks.get_info(as_block).placeable)) and not item in odd:
				odd.append(item)
		check("%s: alle blokkene koster en gjenstand spilleren kan ha %s" % [name, str(odd) if not odd.is_empty() else ""], odd.is_empty())
		var a: Array = def["anchor"]
		var cells := 0
		var wrong := {}
		for y in def["layers"].size():
			for z in def["layers"][y].size():
				var row: String = def["layers"][y][z]
				for x in row.length():
					var ch := row[x]
					if ch == " ":
						continue
					cells += 1
					var want: int = 0 if ch == "." else world.find_block(def["palette"][ch])
					var got: int = world.get_block(o + Vector3i(x - int(a[0]), y - int(a[1]), z - int(a[2])))
					var key: String = "luft" if ch == "." else def["palette"][ch]
					# a fence joins its neighbours (another variant of the same block), and the gravel path of a mine hanging in the air falls
					if got != want and not (ch != "." and world.block_name(got).begins_with(key)) and not (key == "base:gravel" and name.begins_with("mine")):
						key += " ble " + world.block_name(got)
						wrong[key] = int(wrong.get(key, 0)) + 1
		check("%s: %d celler står som i fila %s %s" % [name, cells, str(wrong) if not wrong.is_empty() else "", str(said)], wrong.is_empty())
		if out != "":
			var mid := Vector3(o) + Vector3(0, 3, 5)
			await _shot(name, mid + Vector3(13, 9, 17), mid)
			await _shot(name + "_inne", Vector3(o) + Vector3(0.5, 7.5, 3.5), Vector3(o) + Vector3(0.5, 0, 3.4)) if name.begins_with("res") or name.begins_with("ware") else null
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
