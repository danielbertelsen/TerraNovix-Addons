extends SceneTree
## The preview of a building: it shows the blocks as the game will set them in all four turns, can be moved, stays when the window
## is closed, and the order comes where it stood.
## Run: TEST=nc_preview_test.gd bash tests/kjor_godot_test.sh <terranovix-checkout>
const P := "nordic_colonies:"
var failures := 0
var main
var world
var site: Vector3i
var cw := {} # block -> the same turned a quarter clockwise, as the game has it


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


func _window():
	for n in main.find_children("*", "", true, false):
		if n.get_script() == load("res://ui/addon_window.gd"):
			return n
	return null


## The window beside the world, or in the middle: whether `id` is shown.
func _shows(id: String) -> bool:
	return _window() != null and _window()._view_of(id) != ""


func _press(button: String) -> void:
	_window()._answer(P + "site", button)
	await _until(func() -> bool: return false, 0.7)


## The cells of the preview: place -> block.
func _ghost() -> Dictionary:
	var p: Dictionary = main.build_ghost._previews.get(P + "building", {})
	var out := {}
	for i in p.get("cells", []).size() / 4:
		var c: PackedInt32Array = p["cells"]
		out[p["origin"] + Vector3i(c[i * 4], c[i * 4 + 1], c[i * 4 + 2])] = p["names"][c[i * 4 + 3]]
	return out


## The cells above the floor as the game would set them (npc_plan.cpp) with the door at `door`, turned `rot` quarters clockwise.
func _expected(kind: String, door: Vector3i, rot: int) -> Dictionary:
	var args := OS.get_cmdline_user_args()
	var def: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[args.find("--strukturer") + 1] + "/%s.json" % kind))["structures"][0]
	var a: Array = def["anchor"]
	var front := 0
	for m in def["markers"]:
		if m["type"] == "entrance":
			front = int(m["at"][2]) - int(a[2])
	var out := {}
	for y in range(int(a[1]), def["layers"].size()):
		for z in def["layers"][y].size():
			var row: String = def["layers"][y][z]
			for x in row.length():
				if row[x] == " " or row[x] == ".":
					continue
				var d := Vector3i(x - int(a[0]), y - int(a[1]), z - int(a[2]) - front)
				var id: int = world.find_block(def["palette"][row[x]])
				for i in rot:
					d = Vector3i(-d.z, d.y, d.x)
					id = cw.get(id, id)
				if d != Vector3i.ZERO or door != site: # the building site itself is left out
					out[door + d] = world.block_name(id)
	out.erase(site)
	return out


func _open(at: Vector3i) -> bool:
	main.structure_window.close()
	main.player.ui_open = false
	main.player.block_used.emit(P + "site", at, "", 0)
	return await _until(func() -> bool: return _shows(P + "site"), 8.0)


func _start() -> void:
	var ww = load("res://scripts/workshop_world.gd")
	root.get_node("Worlds").selected = ww.ensure(["base", "nordic_villages", "nordic_building_blocks", "nordic_colonies", "nc_hook"])
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	world = main.world
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 200.0))
	check("verden er klar", await _until(func() -> bool: return main.player.body.on_ground and not world.is_busy(), 180.0))
	root.disable_3d = true
	var pairs: PackedInt32Array = load("res://scripts/block_turns.gd").pairs(main.blocks)
	for i in pairs.size() / 2:
		cw[pairs[i * 2]] = pairs[i * 2 + 1]
	var me := Vector3i(main.player.body.pos.floor())
	var o := me + Vector3i(4, 0, -3)
	if world.get_block(o) != 0: # the feet are a little down in the floor
		o.y += 1
	world.set_block(o, world.find_block(P + "townhall"))
	site = Vector3i(me.x, o.y, me.z + 3) # the player stands at -z of it: the house rises towards +z
	world.set_block(site, world.find_block(P + "site"))
	await _until(func() -> bool: return false, 2.0)
	check("vinduet åpnes", await _open(site))
	for kind in ["workshop", "residence", "kitchen", "mine", "fishery"]:
		_window()._row_pressed(kind, P + "site", "kind")
		await _until(func() -> bool: return false, 1.0)
		var bad := []
		for t in 4:
			var rot := (2 + t) % 4
			var got := _ghost()
			var want := _expected(kind + "_1", site, rot)
			for c in want:
				if got.get(c, "") != want[c]:
					bad.append("%s: %s, ikke %s" % [rot, got.get(c, "ingenting"), want[c]])
			if got.size() < want.size() or want.is_empty():
				bad.append("%d celler av %d" % [got.size(), want.size()])
			await _press("turn")
		check("%s vises slik det blir bygd, alle fire veier %s" % [kind, str(bad.slice(0, 4)) if not bad.is_empty() else ""], bad.is_empty())
		await _press("other")
	_window()._row_pressed("workshop", P + "site", "kind")
	await _until(func() -> bool: return false, 1.0)
	_window().close_all()
	await _until(func() -> bool: return false, 0.5)
	check("forhåndsvisningen blir stående når vinduet lukkes", not _ghost().is_empty() and not _shows(P + "site"))
	check("byggeplassen husker bygget", await _open(site) and not _ghost().is_empty())
	for b in ["left", "left", "ahead", "turn", "turn", "turn", "turn"]:
		await _press(b)
	# the player looks towards +z, so their left is +x
	var door := site + Vector3i(2, 0, 1)
	var moved := _expected("workshop_1", door, 2)
	var off := _ghost().keys().filter(func(c) -> bool: return c.y >= door.y and not moved.has(c))
	check("bygget flyttes %s" % (str(off.slice(0, 5)) if not off.is_empty() else ""), off.is_empty() and moved.keys().all(func(c) -> bool: return _ghost().has(c)))
	_window()._in_view(P + "site", func() -> void: _window()._controls["top"].button_pressed = true)
	await _until(func() -> bool: return false, 1.0)
	check("høyeste nivå kan vises", _ghost().size() > moved.size() * 1.5)
	var t0 := Time.get_ticks_msec()
	_window()._answer(P + "site", "build")
	check("byggeplassen ble med dit døra kommer", await _until(func() -> bool: return world.get_block(door) == world.find_block(P + "site") and world.get_block(site) == 0, 15.0))
	check("forhåndsvisningen er borte", await _until(func() -> bool: return _ghost().is_empty() and not _shows(P + "site"), 15.0))
	print("  bestilt på %d ms" % (Time.get_ticks_msec() - t0))
	site = door + Vector3i(-2, 0, 0)
	world.set_block(site, world.find_block(P + "site"))
	await _until(func() -> bool: return false, 1.0)
	await _open(site)
	_window()._row_pressed("residence", P + "site", "kind")
	await _until(func() -> bool: return false, 1.0)
	await _press("build")
	check("et bygg kan ikke bestilles oppå et annet", _shows(P + "site") and not _ghost().is_empty())
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
