extends SceneTree
## Pictures of Nordic Logistics in the real game: drawers and barrels, the larger chests, the big storage and things on their way through
## the pipes. Not a test. Run: bash tests/nl_shoot.sh <terranovix-checkout> <folder for the pictures>
const P := "nordic_logistics:"
var main
var world
var out := ""
var pipes: Array[Vector3i] = []


func _initialize() -> void:
	process_frame.connect(_start, CONNECT_ONE_SHOT)


func _until(test: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		if test.call():
			return true
		await process_frame
	return test.call()


func _put(at: Vector3i, id: String) -> void:
	var b: int = world.find_block(id)
	if id == P + "vacuum_pipe":
		pipes.append(at)
	if b <= 0:
		print("no block ", id)
	world.set_block(at, b)


## With `frames` it takes that many pictures of what moves, one after the other: name_00, name_01 ..
func _shot(name: String, from: Vector3, at: Vector3, fov := 55.0, frames := 0) -> void:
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
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	for i in frames:
		for k in 2:
			await process_frame
		root.get_texture().get_image().save_png(out.path_join("%s_%02d.png" % [name, i]))
	print("picture ", name)
	root.disable_3d = true
	cam.queue_free()


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[args.find("--bilder") + 1]
	var ww = load("res://scripts/workshop_world.gd")
	root.get_node("Worlds").selected = ww.ensure(["base", "nordic_machines", "nordic_building_blocks", "nordic_logistics", "nl_hook"])
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	world = main.world
	root.disable_3d = true
	await _until(func() -> bool: return main.player != null, 200.0)
	await _until(func() -> bool: return main.player.body.on_ground and not world.is_busy(), 180.0)
	main.structure_window.close()
	main._host.set_hour(11.0)
	var o := Vector3i(main.player.body.pos.floor()) + Vector3i(-6, 0, -9)
	if world.get_block(o) != 0:
		o.y += 1
	for x in range(-3, 27):
		for z in range(-7, 12):
			_put(o + Vector3i(x, -1, z), "base:stone_bricks")
	# the wall of drawers, with the controller in the middle, barrels at the side
	for x in 6:
		for y in 3:
			_put(o + Vector3i(x, y, 0), P + "drawer_controller" if x == 3 and y == 1 else P + ["drawer_1", "drawer_4", "drawer_2"][(x + y) % 3])
	for y in 2:
		_put(o + Vector3i(7, y, 0), P + "barrel")
		_put(o + Vector3i(8, y, 0), P + "barrel")
	_put(o + Vector3i(-2, 0, 0), P + "steel_chest")
	_put(o + Vector3i(-2, 1, 0), P + "titanium_chest")
	_put(o + Vector3i(-3, 0, 0), "base:chest")
	# the big storage: 3 blocks inside each way, the controller in front, a pipe into the side
	var b := o + Vector3i(12, 0, -5)
	for x in 5:
		for y in 5:
			for z in 5:
				var edge := int(x in [0, 4]) + int(y in [0, 4]) + int(z in [0, 4])
				if edge > 0:
					_put(b + Vector3i(x, y, z), P + "storage_controller" if x == 2 and y == 1 and z == 4 else "base:glass" if edge == 1 and y == 4 else P + "storage_wall")
	for x in range(5, 8):
		_put(b + Vector3i(x, 1, 2), P + "vacuum_pipe")
	# the pipes: a crate, a way with corners, the terminal
	var q := o + Vector3i(12, 0, 5)
	_put(q, P + "crate")
	var way := [Vector3i(1, 0, 0), Vector3i(2, 0, 0), Vector3i(3, 0, 0), Vector3i(3, 1, 0), Vector3i(3, 2, 0), Vector3i(4, 2, 0), Vector3i(5, 2, 0), Vector3i(6, 2, 0), Vector3i(6, 1, 0), Vector3i(6, 0, 0), Vector3i(7, 0, 0), Vector3i(8, 0, 0)]
	for w in way:
		_put(q + w, P + "vacuum_pipe")
	_put(q + Vector3i(9, 0, 0), P + "order_terminal")
	_craft_line(o + Vector3i(30, 0, 0))
	await _until(func() -> bool: return false, 3.0)
	var info = main._host.game.entities.npcs.blocks # set_block does not join the pipes, as a player's click does
	for at in pipes:
		world.set_block(at, info.connect_id(P + "vacuum_pipe", at, func(p: Vector3i) -> int: return world.get_block(p)))
	await _until(func() -> bool: return false, 5.0)
	var c := Vector3(o)
	var only := args[args.find("--bare") + 1] if "--bare" in args else ""
	if only == "" or only == "autocrafting":
		var k := c + Vector3(30, 0, 0)
		Engine.time_scale = 0.2 # the picture machine is slow: let the game wait for it
		await _shot("autocrafting", k + Vector3(6.8, 2.1, 6.0), k + Vector3(7.2, 1.0, 0.5), 66.0)
		await _shot("autocrafting_film", k + Vector3(6.8, 2.1, 6.0), k + Vector3(7.2, 1.0, 0.5), 66.0, 90)
		await _shot("autocrafting_naer", k + Vector3(8.4, 1.9, 3.3), k + Vector3(8.4, 1.15, 0.5), 62.0, 90)
		Engine.time_scale = 1.0
		await _window(Vector3i(k) + Vector3i(14, 1, 0))
	if only != "":
		return quit()
	await _shot("skuffer", c + Vector3(3.5, 2.3, 5.2), c + Vector3(3.4, 1.4, 0.5))
	await _shot("skuffer_naer", c + Vector3(1.8, 1.9, 2.6), c + Vector3(1.6, 1.5, 0.5))
	await _shot("kister", c + Vector3(-0.6, 1.9, 3.6), c + Vector3(-1.6, 0.9, 0.5))
	await _shot("stort_lager", Vector3(b) + Vector3(8.0, 3.4, 9.0), Vector3(b) + Vector3(3.6, 1.9, 2.5))
	await _shot("ror", Vector3(q) + Vector3(2.5, 3.0, 5.6), Vector3(q) + Vector3(4.8, 1.0, 0.5))
	await _shot("ror_naer", Vector3(q) + Vector3(4.2, 1.9, 2.4), Vector3(q) + Vector3(3.9, 1.6, 0.5))
	quit()


## A line that makes iron picks: drawers with logs, ore and planks, three benches under the pipe (the first with a furnace), the terminal.
## nl_hook fills it, teaches the benches and asks the terminal to keep picks stocked.
func _craft_line(at: Vector3i) -> void:
	for x in range(-3, 18):
		for z in range(-1, 9):
			_put(at + Vector3i(x, -1, z), "base:stone_bricks")
		for y in 4: # something dark behind the glass
			_put(at + Vector3i(x, y, -2), "base:slate")
	for x in 2:
		for y in 2:
			_put(at + Vector3i(x, y, 0), P + "drawer_1")
	for x in range(2, 14):
		_put(at + Vector3i(x, 1, 0), P + "vacuum_pipe")
	for x in [4, 7, 10]:
		_put(at + Vector3i(x, 0, 0), P + "crafting_bench")
	_put(at + Vector3i(4, 0, 1), "base:furnace")
	_put(at + Vector3i(14, 1, 0), P + "order_terminal")
	_put(at + Vector3i(14, 0, 0), "base:chest")


## The page "Craft" of the terminal, as a player sees it: the plan for ten picks, and then the job.
func _window(at: Vector3i) -> void:
	for x in 12: # nl_hook fills them with all kinds of things
		for y in 2:
			_put(at + Vector3i(x - 12, y + 1, 0), P + "drawer_4")
	_put(at + Vector3i(0, -2, 3), "base:gravel") # nl_hook moves the player here
	await _until(func() -> bool: return main.player.body.pos.distance_to(Vector3(at)) < 5.0, 10.0)
	await _until(func() -> bool: return false, 1.0)
	load("res://ui/addon_window.gd").current.visible = true
	main.player.block_used.emit(P + "order_terminal", at, "", 0)
	var win = load("res://ui/addon_window.gd").current
	if not await _until(func() -> bool: return win._windows.has(P + "order_terminal"), 10.0):
		return print("no block: the terminal did not open")
	var id := P + "order_terminal"
	var ui = load("res://scripts/mod_ui.gd")
	root.disable_3d = false
	var small := P + "order_amount"
	await _until(func() -> bool: return false, 2.0)
	_screen("varer")
	for w in win._windows[id]["def"]["widgets"]:
		if w["id"] == "order":
			for r in w["rows"]:
				if r["item"] == "base:iron_pickaxe":
					ui.answer(1, { "window": id, "button": "order", "row": r["id"], "values": {} })
	await _until(func() -> bool: return win._windows.has(small), 10.0)
	for n in ["10", "9000"]: # enough, and too many
		ui.answer(1, { "window": small, "changed": "amount", "values": { "amount": n } })
		await _until(func() -> bool: return false, 2.0)
		_screen("antall_" + n)
	ui.answer(1, { "window": small, "button": "go", "values": { "amount": "10" } })
	await _until(func() -> bool: return false, 2.0)
	_screen("bestilt")
	root.disable_3d = true


func _screen(name: String) -> void:
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("picture ", name)
