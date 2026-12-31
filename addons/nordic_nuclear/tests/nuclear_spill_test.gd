extends SceneTree
## Nordic Nuclear i det ekte spillet (main.tscn, intern server, flat verden): reaktoren bygges fra vinduet, skallet gløder etter temperaturen,
## og kjernen smelter. Fysikken prøves i nuclear_test.cpp. Kjør: bash tests/kjor_godot_test.sh <terranovix-checkout> [mappe for bilder]
const P := "nordic_nuclear:"
const Y := 8 # overflaten i den flate verdenen
var failures := 0
var out := ""
var main
var player
var world
var server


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


func _wait(secs: float) -> void:
	var last := Engine.get_process_frames() + int(secs * 12.0)
	await _until(func() -> bool: return false, secs)
	while Engine.get_process_frames() < last:
		await process_frame


func _stand(p: Vector3) -> void:
	player.body.pos = p
	player.body.vel = Vector3.ZERO
	await _wait(0.6)


func _put(id: String, cell: Vector3i) -> void:
	server.set_block(cell, world.find_block(id))


func _state(cell: Vector3i, type: String) -> Dictionary:
	var s = world.get_block_state(cell)
	return s.get(type, {}) if s is Dictionary else {}


## Høyreklikker på kontrolleren og trykker på en knapp i vinduet.
func _press(cell: Vector3i, button: String) -> void:
	player.ui_open = false
	player.target = { "hit": true, "block": cell, "normal": Vector3i.BACK, "distance": 2.0, "point": Vector3(cell) + Vector3(0.5, 0.5, 1.0) }
	var action: StringName = root.get_node("Controls").action("place")
	Input.action_press(action)
	player._use_held()
	Input.action_release(action)
	await _wait(0.6)
	if button != "":
		load("res://scripts/mod_ui.gd").answer(1, { "window": "nordic_nuclear:reactor", "button": button, "values": {}, "closed": true })
		await _wait(1.0)
	_close()


func _close() -> void:
	for n in main.find_children("*", "", true, false):
		if n.get_script() == load("res://ui/structure_window.gd"): # verkstedets eget vindu
			n.close()
		elif n.get_script() == load("res://ui/addon_window.gd"):
			n.close_all()
	player.ui_open = false


func _shot(name: String, from: Vector3, at: Vector3) -> void:
	if out == "":
		return
	var hidden := []
	for n in main.find_children("*", "CanvasLayer", true, false):
		if n.visible:
			n.visible = false
			hidden.append(n)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.look_at_from_position(from, at)
	cam.make_current()
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	for n in hidden:
		n.visible = true
	cam.queue_free()
	player.camera.make_current()


func _formed(cell: Vector3i) -> bool:
	return await _until(func() -> bool: return bool(_state(cell, "tnx:multiblock").get("formed", false)), 5.0)


func _window(name: String, cell: Vector3i) -> void:
	_close()
	await _stand(Vector3(cell) + Vector3(0.5, 0.1, 3.5))
	player.target = { "hit": true, "block": cell, "normal": Vector3i.BACK, "distance": 2.0, "point": Vector3(cell) + Vector3(0.5, 0.5, 1.0) }
	var action: StringName = root.get_node("Controls").action("place")
	Input.action_press(action)
	player._use_held()
	Input.action_release(action)
	await _wait(1.0)
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))


func _probe(cell: Vector3i, what: String, value := 0.0) -> void:
	main.mods.emit_command("probe", PackedStringArray([str(cell.x), str(cell.y), str(cell.z), what, str(value)]), 1)


## Vannreaktor og dampgenerator bygget fra vinduene, med rør for varmt vann og returvann mellom dem.
func _water(at: Vector3i) -> void:
	var boiler := at + Vector3i(10, 0, 0)
	for control in [[P + "water_reactor_control", at], [P + "steam_generator", boiler]]:
		_put(control[0], control[1])
		await _stand(Vector3(control[1]) + Vector3(0.5, 0.1, 3.5))
		await _until(func() -> bool: return not world.is_busy(), 20.0)
		await _press(control[1], "")
		await _press(control[1], "build")
		check("%s er bygget fra vinduet" % control[0], await _formed(control[1]))
	_pipe([at + Vector3i(-1, 4, -4), at + Vector3i(-1, 7, -4), at + Vector3i(-1, 7, 1), at + Vector3i(7, 7, 1), at + Vector3i(7, 0, 1), at + Vector3i(9, 0, 1)])
	_pipe([at + Vector3i(9, 2, 1), at + Vector3i(9, 9, 1), at + Vector3i(1, 9, 1), at + Vector3i(1, 9, -2), at + Vector3i(1, 4, -2)])
	_probe(boiler, "fill")
	_probe(at, "fill")
	await _wait(1.5)
	_probe(at, "fill")
	_probe(at, "rods", 0)
	check("dampgeneratoren lager damp av varmt vann fra reaktoren", await _until(func() -> bool: return _state(boiler, "tnx:machine").get("cycles", 0) > 0, 90.0))
	await _shot("14_vannreaktor", Vector3(at) + Vector3(3, 9, 13), Vector3(at) + Vector3(5, 3, -2))
	if out != "":
		await _window("15_vindu_vannreaktor", at)
		await _window("16_vindu_dampgenerator", boiler)
		_put(P + "centrifuge", at + Vector3i(0, 0, 8))
		await _wait(0.5)
		await _window("17_vindu_sentrifuge", at + Vector3i(0, 0, 8))
	_close()


func _pipe(corners: Array) -> void:
	var p: Vector3i = corners[0]
	_probe(p, "pipe")
	for q: Vector3i in corners.slice(1):
		while p != q:
			p += (q - p).sign()
			_probe(p, "pipe")


## Et basseng med to stativer under vann, en beholder og en kiste med brukte staver.
func _pool(at: Vector3i) -> void:
	await _stand(Vector3(at) + Vector3(3.5, 0.1, 3.5))
	await _until(func() -> bool: return not world.is_busy(), 20.0)
	for x in range(-2, 3):
		for z in range(-2, 3):
			for y in range(-5, 0):
				var edge := absi(x) == 2 or absi(z) == 2 or y == -5
				_put("base:stone" if edge else "base:air", at + Vector3i(x, y, z))
	await _wait(1.0)
	for rack in [Vector3i(0, -4, 0), Vector3i(1, -4, 0)]:
		_put(P + "fuel_rack", at + rack)
	_put(P + "waste_cask", at + Vector3i(4, 0, 0))
	_put("base:chest", at + Vector3i(4, 0, 2))
	await _stand(Vector3(at) + Vector3(3.5, 0.1, 3.5))
	for rack in [Vector3i(0, -4, 0), Vector3i(1, -4, 0)]:
		_probe(at + rack, "spent", 8)
	check("tørt stativ står", await _until(func() -> bool: return _state(at + Vector3i(0, -4, 0), "tnx:machine").get("state") == "dry", 5.0))
	for x in range(-1, 2):
		for z in range(-1, 2):
			for y in range(-4, 0):
				if y > -4 or world.get_block(at + Vector3i(x, y, z)) != world.find_block(P + "fuel_rack"):
					_put("base:water", at + Vector3i(x, y, z))
	check("stativet kjøler under vann", await _until(func() -> bool: return _state(at + Vector3i(0, -4, 0), "tnx:machine").get("state") == "working", 6.0))
	await _wait(1.5)
	await _shot("10_basseng", Vector3(at) + Vector3(1.0, 5.0, 3.2), Vector3(at) + Vector3(1.0, -2.0, 0.6))
	main._host.set_hour(23.0)
	await _wait(2.0)
	await _shot("10_basseng_natt", Vector3(at) + Vector3(1.0, 5.0, 3.2), Vector3(at) + Vector3(1.0, -2.0, 0.6))
	main._host.set_hour(12.0)
	if out != "":
		await _window("11_vindu_stativ", at + Vector3i(0, -4, 0))
		await _window("12_vindu_beholder", at + Vector3i(4, 0, 0))
		_close()
	var chest := at + Vector3i(4, 0, 2)
	_probe(chest, "stråler under", 100)
	await _wait(0.5)
	_probe(chest, "chest", 12)
	await _wait(4.0)
	_probe(chest, "stråler over", 300) # en kiste med brukte staver
	await _wait(0.5)
	_put("base:air", chest)
	await _wait(4.0)
	_probe(chest, "stråler under", 100) # kista er borte
	await _wait(0.5)


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[args.find("--bilder") + 1] if "--bilder" in args else ""
	var worlds = root.get_node("Worlds")
	var id: String = load("res://scripts/workshop_world.gd").ensure(["base", "nordic_ores", "nordic_machines", "nordic_logistics", "nordic_power", "nordic_nuclear", "nuclear_probe"])
	worlds.selected = id
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	world = main.world
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 40.0))
	if main.player == null:
		quit(1)
		return
	player = main.player
	server = main._host.game.containers_net.world
	await _until(func() -> bool: return player.body.on_ground and not world.is_busy(), 90.0)
	for item: String in ["fuel_rod", "enriched_uranium", "enriched_fuel_rod", "spent_fuel_rod", "cooled_fuel_rod", "geiger_counter", "lead_case", "iodine_tablets", "suit_helmet", "suit_jacket", "suit_trousers", "suit_boots"]:
		check("gjenstanden %s finnes" % item, player.registry.has_item(P + item))

	var at := Vector3i(0, Y + 1, 0) # én over bakken, så det blir plass til gulvet
	_put(P + "reactor_control", at)
	await _stand(Vector3(0.5, Y + 0.1, 3.5))
	if out != "":
		await _window("1_vindu_bygge", at)
	await _press(at, "")
	await _press(at, "build")
	check("reaktoren er bygget fra vinduet", await _formed(at))
	_probe(at, "fill")
	await _wait(2.5)
	await _shot("2_kald", Vector3(5, Y + 5, 7), Vector3(0, Y + 2, -2))
	if out != "":
		await _window("3_vindu", at)
		_close()
	for step in [[450, "reactor_wall_hot1", "4_varm"], [550, "reactor_wall_hot2", "5_rodglodende"], [900, "reactor_wall_hot3", "6_oransje"]]:
		_probe(at, "temperature", step[0])
		check("skallet blir %s" % step[1], await _until(func() -> bool: return world.get_block(at + Vector3i(3, 0, 0)) == world.find_block(P + step[1]), 4.0))
		await _wait(0.8)
		await _shot(step[2], Vector3(5, Y + 5, 7), Vector3(0, Y + 2, -2))
	if out != "":
		await _window("7_vindu_farlig", at)
		_close()
	check("reaktoren står etter fargebyttene", await _formed(at))
	_probe(at, "temperature", 1300)
	check("kjernen smelter", await _until(func() -> bool: return world.get_block(at) == world.find_block(P + "corium"), 4.0))
	await _wait(1.0)
	await _shot("8_smeltet", Vector3(5, Y + 5, 7), Vector3(0, Y + 2, -2))
	await _pool(Vector3i(70, Y, 0))
	await _water(Vector3i(120, Y + 1, 0))
	var i := 0
	for b: String in ["reactor_control", "water_reactor_control", "reactor_wall", "reactor_glass", "steam_port", "water_port", "hot_port", "return_port", "fuel_port", "coolant_pump", "scram_button", "relief_valve", "gauge",
			"fuel_column", "graphite_moderator", "control_rod", "water_channel", "steam_generator", "tube_bundle", "centrifuge", "fuel_rack", "waste_cask", "corium"]:
		_put(P + b, Vector3i(-11 + i, Y, 14))
		i += 1
	await _wait(1.0)
	await _shot("9_blokker", Vector3(0.5, Y + 4.5, 25), Vector3(0.5, Y + 0.5, 14))
	main.queue_free()
	await process_frame
	worlds.selected = ""
	worlds.delete(id)
	print("nuclear_spill_test: " + ("ALT OK" if failures == 0 else "%d FEIL" % failures))
	quit(1 if failures > 0 else 0)
