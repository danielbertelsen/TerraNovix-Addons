extends SceneTree
## Nordic Oil i det ekte spillet (main.tscn, intern server, flat verden): addonen laster, de fylte kannene finnes, og alle maskinene
## blir hele. Kjør: bash tests/kjor_godot_test.sh <terranovix-checkout> [mappe for bilder]
const P := "nordic_oil:"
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
		load("res://scripts/mod_ui.gd").answer(1, { "window": P + "oil_machine", "button": button, "values": {}, "closed": true })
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


func _formed(cell: Vector3i) -> bool:
	return await _until(func() -> bool: return bool(_state(cell, "tnx:multiblock").get("formed", false)), 5.0)


## Bygger et mønster (lag nedenfra, rader langs +z, kolonner langs +x) med første rute i `o`.
func _build(o: Vector3i, layers: Array, key: Dictionary) -> void:
	for y in layers.size():
		for z in layers[y].size():
			for x in layers[y][z].length():
				if layers[y][z][x] != " ":
					_put(P + key[layers[y][z][x]], o + Vector3i(x, y, z))


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[args.find("--bilder") + 1] if "--bilder" in args else ""
	var worlds = root.get_node("Worlds")
	var id: String = load("res://scripts/workshop_world.gd").ensure(["base", "nordic_ores", "nordic_machines", "nordic_logistics", "nordic_power", "nordic_oil"])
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

	for can: String in ["jerry_can", "jerry_can_nordic_oil_diesel", "jerry_can_nordic_oil_petrol", "jerry_can_nordic_oil_heavy_oil", "jerry_can_oil"]:
		check("gjenstanden %s finnes" % can, player.registry.has_item(P + can))

	# Alle maskinene bygges rute for rute; hva de gjør, prøves i oil_test.cpp.
	for x in range(-2, 3):
		for z in range(-2, 3):
			_put(P + "crude", Vector3i(x, Y - 3, z))
	_build(Vector3i(-1, Y, -1), [["FSF", "FHF", "FOF"], [" C ", " F ", "   "]],
		{ "F": "derrick_frame", "S": "shaft_inlet", "H": "pump_head", "O": "oil_hatch", "C": "pumpjack_controller" })
	var pump := Vector3i(0, Y + 1, -1)
	await _stand(Vector3(0.5, Y + 0.1, 4.5))
	check("nikkepumpa er bygget", await _formed(pump))
	await _press(pump, "")
	_build(Vector3i(8, Y, -1), [["FSF", "FHF", "FOF"], ["FCF", "FFF", "FFF"], ["F F", " F ", "F F"], ["F F", " F ", "F F"], ["FFF", "FFF", "FFF"]],
		{ "F": "derrick_frame", "S": "shaft_inlet", "H": "drill_head", "O": "oil_hatch", "C": "rig_small_controller" })
	check("den lille riggen er bygget", await _formed(Vector3i(9, Y + 1, -1)))
	_build(Vector3i(14, Y, -1), [["FSFF", "FHHF", "FHHF", "FFOF"], ["FCFF", "FFFF", "FFFF", "FFFF"], ["F  F", " FF ", " FF ", "F  F"], ["F  F", " FF ", " FF ", "F  F"], ["F  F", "    ", "    ", "F  F"], ["FFFF", "FFFF", "FFFF", "FFFF"]],
		{ "F": "derrick_frame", "S": "shaft_inlet", "H": "drill_head", "O": "oil_hatch", "C": "rig_large_controller" })
	check("den store riggen er bygget", await _formed(Vector3i(15, Y + 1, -1)))
	_build(Vector3i(-8, Y, -1), [["FIF", "FFF", "FCF"], ["FBF", "F F", "FFF"], ["TTT", "T T", "TTT"], ["TDT", "T T", "TTT"], ["TTT", "T T", "TTT"], ["TPT", "TTT", "TTT"]],
		{ "F": "refinery_casing", "T": "tower_casing", "I": "crude_hatch", "B": "heavy_hatch", "D": "diesel_hatch", "P": "petrol_hatch", "C": "refinery_controller" })
	var tower := Vector3i(-7, Y, 1)
	check("raffineriet er bygget", await _formed(tower))
	await _press(tower, "")
	_build(Vector3i(-3, Y, 8), [["HCO"]], { "H": "petrol_engine_hatch", "C": "petrol_engine_controller", "O": "petrol_engine_shaft" })
	check("bensinmotoren er bygget", await _formed(Vector3i(-2, Y, 8)))
	_build(Vector3i(3, Y, 8), [["HFF", "FFF", "FFF"], ["FCO", "FFF", "FFF"]],
		{ "H": "diesel_engine_hatch", "F": "engine_casing", "C": "diesel_engine_controller", "O": "diesel_engine_shaft" })
	check("dieselmotoren er bygget", await _formed(Vector3i(4, Y + 1, 8)))
	_build(Vector3i(-15, Y, -1), [["FLF", "IFO", "FCF"], ["FFF", "F F", "FFF"], ["TTT", "TTT", "TTT"]],
		{ "F": "refinery_casing", "T": "tower_casing", "L": "chemical_hatch", "I": "item_input_hatch", "O": "item_output_hatch", "C": "chemical_controller" })
	var plant := Vector3i(-14, Y, 1)
	check("kjemianlegget er bygget", await _formed(plant))
	await _stand(Vector3(-13.5, Y + 0.1, 4.5))
	await _press(plant, "")
	var i := 0
	for b: String in ["steel_deck", "truss", "railing", "crude", "well_pipe", "asphalt"]:
		_put(P + b, Vector3i(-4 + i * 2, Y, 13))
		i += 1
	await _wait(1.5)
	await _shot("1_oversikt", Vector3(6, Y + 9, 24), Vector3(4, Y + 2, 0))
	await _shot("2_pumpe", Vector3(5, Y + 3, -6), Vector3(0.5, Y + 1, 0.5))
	await _shot("3_platformdeler", Vector3(0, Y + 3, 18), Vector3(0, Y + 0.5, 13))
	if out != "":
		await _window("4_vindu", tower)
		await _window("5_kjemianlegg", plant)
	main.queue_free()
	await process_frame
	worlds.selected = ""
	worlds.delete(id)
	print("oil_spill_test: " + ("ALT OK" if failures == 0 else "%d FEIL" % failures))
	quit(1 if failures > 0 else 0)
