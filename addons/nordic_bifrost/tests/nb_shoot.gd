extends SceneTree
## Pictures of Nordic Bifrost in the real game: a data hall from outside and inside, and the windows. Not a test.
## Run: bash tests/nb_shoot.sh <terranovix-checkout> <folder for the pictures>
const P := "nordic_bifrost:"
const SIZE := Vector3i(11, 4, 9) # the room inside
var main
var world
var out := ""
var win


func _initialize() -> void:
	process_frame.connect(_start, CONNECT_ONE_SHOT)


func _until(test: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		if test.call():
			return true
		await process_frame
	return test.call()


func _wait(secs: float) -> void:
	await _until(func() -> bool: return false, secs)


func _put(at: Vector3i, id: String) -> void:
	var b: int = world.find_block(id)
	if b <= 0 and id != "base:air":
		print("no block ", id)
	world.set_block(at, maxi(b, 0))


func _shot(name: String, from: Vector3, at: Vector3, fov := 60.0) -> void:
	for n in root.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = fov
	cam.look_at_from_position(from, at)
	cam.make_current()
	root.disable_3d = false
	for i in 20:
		await process_frame
	_screen(name)
	root.disable_3d = true
	cam.queue_free()


func _screen(name: String) -> void:
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("picture ", name)


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[args.find("--bilder") + 1]
	var ww = load("res://scripts/workshop_world.gd")
	root.get_node("Worlds").selected = ww.ensure(["base", "nordic_machines", "nordic_bifrost", "nb_hook"])
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	world = main.world
	root.disable_3d = true
	await _until(func() -> bool: return main.player != null, 200.0)
	await _until(func() -> bool: return main.player.body.on_ground and not world.is_busy(), 180.0)
	main.structure_window.close()
	main._host.set_hour(11.0)
	var o := Vector3i(main.player.body.pos.floor()) + Vector3i(-6, 0, -16)
	for x in range(-4, SIZE.x + 6):
		for z in range(-3, SIZE.z + 9):
			_put(o + Vector3i(x, -1, z), "base:stone_bricks")
	await _hall(o)
	await _wait(12.0)
	var c := Vector3(o)
	await _shot("hall_ute", c + Vector3(-3.0, 4.2, SIZE.z + 9.0), c + Vector3(6.5, 1.8, SIZE.z - 2.0), 58.0)
	await _shot("hall_gang", c + Vector3(2.0, 2.7, SIZE.z + 0.4), c + Vector3(7.0, 1.9, 2.0), 78.0)
	await _shot("hall_rekker", c + Vector3(SIZE.x - 0.2, 3.6, SIZE.z + 0.2), c + Vector3(3.0, 1.4, 2.5), 75.0)
	await _shot("hall_styring", c + Vector3(3.2, 2.2, SIZE.z + 4.6), c + Vector3(3.6, 2.0, SIZE.z + 1.0), 50.0)
	if OS.get_environment("BARE") != "hall":
		await _windows(o + Vector3i(4, 2, SIZE.z + 1), o + Vector3i(2, 2, SIZE.z + 1))
	quit()


## The room is 1 to SIZE each way; the front (south) is mostly glass. Racks stand in three rows with their fronts to the aisles.
func _hall(o: Vector3i) -> void:
	var s := SIZE
	for x in s.x + 2:
		for y in s.y + 2:
			for z in s.z + 2:
				var edge := int(x in [0, s.x + 1]) + int(y in [0, s.y + 1]) + int(z in [0, s.z + 1])
				var id := "panel"
				if edge == 0:
					continue
				if y == 0:
					id = "floor_tile"
				elif y == s.y + 1:
					id = "ceiling_lamp" if x % 3 == 2 and z % 3 == 2 else "panel"
				elif z == s.z + 1 and edge == 1 and x > 5:
					id = "hall_glass"
				_put(o + Vector3i(x, y, z), P + id)
	for z in [2, 5]:
		for x in range(2, s.x):
			for y in range(1, 4):
				_put(o + Vector3i(x, y, z), P + ("compute_rack" if x > 7 else "disk_rack"))
				_put(o + Vector3i(x, y, z - 1), "base:air")
	for y in range(1, 4):
		for z in range(7, 9):
			_put(o + Vector3i(s.x, y, z), P + "disk_rack_rw")
	_put(o + Vector3i(1, 1, 4), P + "assembler")
	_put(o + Vector3i(1, 2, 4), P + "assembler")
	_put(o + Vector3i(1, 1, 5), P + "assembler")
	var f := s.z + 1
	_put(o + Vector3i(1, 1, f), P + "strip_curtain")
	_put(o + Vector3i(1, 2, f), P + "strip_curtain")
	_put(o + Vector3i(4, 2, f), P + "terminal")
	_put(o + Vector3i(5, 2, f), P + "access_point")
	_put(o + Vector3i(4, 1, f), P + "goods_hatch")
	_put(o + Vector3i(6, 0, f), P + "power_inlet_hv")
	_put(o + Vector3i(6, 0, f + 1), "nb_hook:plant")
	await _wait(2.0) # nb_hook puts the cards in first
	_put(o + Vector3i(3, 2, f), P + "hall_controller")
	_put(o + Vector3i(3, -1, f + 3), "base:gravel") # nb_hook moves the player here


func _window(block: String, at: Vector3i, id: String) -> bool:
	main.player.block_used.emit(P + block, at, "", 0)
	if await _until(func() -> bool: return win._windows.has(P + id), 10.0):
		await _wait(2.0)
		return true
	print("no block: the window did not open: ", id)
	return false


func _windows(terminal: Vector3i, _curtain: Vector3i) -> void:
	var ui = load("res://scripts/mod_ui.gd")
	win = load("res://ui/addon_window.gd").current
	win.visible = true
	root.disable_3d = false
	if await _window("hall_controller", terminal + Vector3i(-1, 0, 0), "hall"):
		_screen("vindu_styring")
		ui.answer(1, { "window": P + "hall", "button": "" })
		await _wait(1.0)
	if not await _window("terminal", terminal, "terminal"):
		return
	_screen("vindu_terminal")
	for w in win._windows[P + "terminal"]["def"]["widgets"]:
		if w.get("id", "") == "goods":
			for r in w["rows"]:
				if r["item"] == "base:iron_pickaxe":
					ui.answer(1, { "window": P + "terminal", "button": "goods", "row": r["id"], "values": {} })
	await _until(func() -> bool: return win._windows.has(P + "amount"), 10.0)
	for n in ["500", "5000"]: # enough, and too many
		ui.answer(1, { "window": P + "amount", "changed": "amount", "values": { "amount": n } })
		await _wait(2.0)
		_screen("vindu_antall_" + n)
	ui.answer(1, { "window": P + "amount", "changed": "amount", "values": { "amount": "500" } })
	ui.answer(1, { "window": P + "amount", "button": "go", "values": { "amount": "500" } })
	await _wait(1.5)
	_screen("vindu_jobb")
