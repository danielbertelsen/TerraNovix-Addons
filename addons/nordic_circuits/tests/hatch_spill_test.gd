extends SceneTree
## Styringslukene i det ekte spillet: signalluka og PLS-luka står i veggen på reaktoren i Nordic Nuclear. Fargene settes opp i vinduet, en spak
## på en isolert ledning gir nødstopp gjennom buntkabelen, og en lampe lyser når kjernen er varm.
## Kjør: TEST=hatch_spill_test bash tests/kjor_plc_test.sh <terranovix-checkout> [mappe for bilder]
const M := "nordic_circuits:"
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
	await _until(func() -> bool: return false, secs if out == "" else secs * 3.0)


func _put(id: String, cell: Vector3i) -> void:
	server.set_block(cell, world.find_block(id))


func _name(cell: Vector3i) -> String:
	return world.block_name(world.get_block(cell))


func _state(cell: Vector3i, type: String) -> Dictionary:
	var s = world.get_block_state(cell)
	return s.get(type, {}) if s is Dictionary else {}


func _window():
	for n in main.find_children("*", "", true, false):
		if n.get_script() == load("res://ui/addon_window.gd"):
			return n
	return null


func _open(cell: Vector3i) -> void:
	_window().close_all()
	player.ui_open = false
	player.body.pos = Vector3(cell) + Vector3(1.5, 0.1, 2.5)
	player.body.vel = Vector3.ZERO
	await _wait(0.8)
	player.target = { "hit": true, "block": cell, "normal": Vector3i.BACK, "distance": 2.0, "point": Vector3(cell) + Vector3(0.5, 0.5, 1.0) }
	var action: StringName = root.get_node("Controls").action("place")
	Input.action_press(action)
	player._use_held()
	Input.action_release(action)
	await _wait(0.8)


func _answer(window: String, button: String, values := {}, more := {}) -> void:
	var data := { "window": window, "values": values }
	if button != "":
		data["button"] = button
	data.merge(more)
	load("res://scripts/mod_ui.gd").answer(1, data)
	await _wait(0.6)


## Raden i en liste i vinduet som har teksten `find` i argumentene sine.
func _row(list: String, prefix: String, find: String) -> String:
	for w in _window()._windows[M + "hatch"]["def"]["widgets"]:
		if w.get("id") == list:
			for r in w["rows"]:
				if String(r["id"]).begins_with(prefix) and String(r.get("args", {}).get("name", "")) == find:
					return r["id"]
	return ""


func _shot(name: String) -> void:
	if out == "":
		return
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[args.find("--bilder") + 1] if "--bilder" in args else ""
	var worlds = root.get_node("Worlds")
	var id: String = load("res://scripts/workshop_world.gd").ensure(["base", "nordic_ores", "nordic_machines", "nordic_logistics", "nordic_power", "nordic_nuclear", "nuclear_probe", "nordic_circuits"])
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
	for n in main.find_children("*", "CanvasLayer", true, false):
		if n.get_script() == load("res://ui/structure_window.gd"):
			n._workshop = false
			n.close()

	# Skallet: 3 x 2 x 3 inni, styringen i forsiden. Signalluka og PLS-luka står i forsiden, ved siden av hverandre.
	var control := Vector3i(0, Y + 1, 0)
	var hatch := Vector3i(1, Y, 0)
	var plc_hatch := Vector3i(2, Y, 0)
	for x in range(-2, 3):
		for y in range(0, 4):
			for z in range(-4, 1):
				var edge := absi(x) == 2 or y == 0 or y == 3 or z == -4 or z == 0
				if edge:
					_put(P + "reactor_wall", Vector3i(x, Y + y, z))
	_put(M + "signal_hatch", hatch)
	_put(M + "io_port", plc_hatch)
	_put(P + "reactor_control", control)
	for n in main.find_children("*", "CanvasLayer", true, false): # panelene i verkstedet dekker vinduet på bildene
		if out != "" and String(n.get_script().resource_path if n.get_script() else "").contains("workshop"):
			n.visible = false
	var formed := func() -> bool: return bool(_state(control, "tnx:multiblock").get("formed", false))
	check("reaktoren er ferdig med begge lukene i veggen", await _until(formed, 8.0))
	# Buntkabel ut fra luka, rød ledning til en spak og blå til en lampe
	for z in [1, 2, 3]:
		_put(M + "bundled", Vector3i(1, Y, z))
	_put(M + "insulated_red", Vector3i(2, Y, 3))
	_put(M + "lever", Vector3i(3, Y, 3))
	_put(M + "insulated_blue", Vector3i(0, Y, 3))
	_put(M + "lamp_blue", Vector3i(-1, Y, 3))
	await _wait(1.0)

	await _open(hatch)
	check("vinduet åpnes", _window()._shown == M + "hatch")
	await _answer(M + "hatch", "colors", {}, { "row": "red" })
	var scram := _row("functions", "in_", "scram")
	check("lista har reaktorens egen nødstopp", scram != "")
	await _answer(M + "hatch", "functions", {}, { "row": scram })
	await _answer(M + "hatch", "colors", {}, { "row": "blue" })
	await _answer(M + "hatch", "functions", {}, { "row": _row("functions", "out_", "temperature") })
	await _shot("1_mangler_verdi")
	await _answer(M + "hatch", "apply", { "how_blue": "above", "value_blue": "400" })
	await _answer(M + "hatch", "colors", {}, { "row": "white" })
	await _answer(M + "hatch", "functions", {}, { "row": _row("functions", "out_", "fill water") })
	await _answer(M + "hatch", "apply", { "how_white": "above", "value_white": "90%" })
	check("programmet går", _state(hatch, "tnx:plc").get("state") == "running")
	await _shot("2_vindu")
	await _open(plc_hatch)
	check("PLS-luka har navn og vindu", _window()._shown == M + "plc_name" and _state(plc_hatch, "tnx:bus_node").get("name") == "port1")
	await _shot("3_pls_luke")

	var reactor := func(field: String): return _state(control, P + "reactor").get(field)
	check("nødstoppen er ikke på", reactor.call("scram") == false and _name(Vector3i(-1, Y, 3)) == M + "lamp_blue")
	await _open(Vector3i(3, Y, 3))
	check("spaken på rød gir nødstopp", await _until(func() -> bool: return reactor.call("scram") == true, 8.0))
	main.mods.emit_command("probe", PackedStringArray([str(control.x), str(control.y), str(control.z), "temperature", "480"]), 1)
	check("over 400 grader lyser lampa på blå", await _until(func() -> bool: return _name(Vector3i(-1, Y, 3)) == M + "lamp_blue_on", 8.0))
	check("reaktoren står etter fargebyttet i veggen", formed.call())
	if out != "":
		_window().close_all()
		player.ui_open = false
		for n in main.find_children("*", "CanvasLayer", true, false):
			n.visible = false
		var cam := Camera3D.new()
		root.add_child(cam)
		cam.look_at_from_position(Vector3(5.5, Y + 3.6, 7.5), Vector3(0.8, Y + 1.0, 0.5))
		cam.make_current()
		await _wait(1.0)
		await _shot("4_ute")
		for n in main.find_children("*", "CanvasLayer", true, false):
			n.visible = true
		player.camera.make_current()
	await _open(Vector3i(3, Y, 3))
	check("spaken av slipper nødstoppen", await _until(func() -> bool: return reactor.call("scram") == false, 8.0))
	await _open(hatch)
	await _answer(M + "hatch", "colors", {}, { "row": "blue" })
	await _answer(M + "hatch", "clear", {})
	check("fjernet: lampa slukker", await _until(func() -> bool: return _name(Vector3i(-1, Y, 3)) == M + "lamp_blue", 8.0))
	main.queue_free()
	await process_frame
	worlds.selected = ""
	worlds.delete(id)
	print("hatch_spill_test: " + ("ALT OK" if failures == 0 else "%d FEIL" % failures))
	quit(1 if failures > 0 else 0)
