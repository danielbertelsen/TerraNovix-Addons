extends SceneTree
## PLS-en i det ekte spillet (main.tscn, intern server, flat verden) med Nordic Power og Nordic Farming: strømforsyning, CPU, I/O-modul,
## busskabel og en I/O-port ved en kvern. Editoren åpnes, et program lastes ned og styrer kverna fra en spak.
## Kjør: bash tests/kjor_plc_test.sh <terranovix-checkout> [mappe for bilder]
const M := "nordic_circuits:"
const Y := 8 # overflaten i den flate verdenen
const PROGRAM := """-- Kverna går når spaken er på, og lampa viser det
local mill = inp.io.mill
if out.io.mill then
	out.io.mill.run = inp.io.module1.signal.up > 0
	out.io.module1.signal.south = mill.state == "working" and 15 or 0
end
print("kverna er", mill and mill.state)"""
const PAUSE := 0.8 # sekunder serveren får på seg; med bilder (programvaretegning) går spillet mye tregere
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
	await _until(func() -> bool: return false, secs)


func _put(id: String, cell: Vector3i) -> void:
	server.set_block(cell, world.find_block(id))


func _name(cell: Vector3i) -> String:
	return world.block_name(world.get_block(cell))


func _state(cell: Vector3i, type: String) -> Dictionary:
	var s = world.get_block_state(cell)
	return s.get(type, {}) if s is Dictionary else {}


func _answer(window: String, button: String, values := {}, more := {}) -> void:
	var data := { "window": window, "values": values }
	if button != "":
		data["button"] = button
	data.merge(more)
	load("res://scripts/mod_ui.gd").answer(1, data)
	await _wait(PAUSE if out == "" else 3.0)


## En skjerm på andre siden av to radioer: teksten, stolpen, grafen og knappen styres fra et skjema.
func _radio_and_screen(cpu: Vector3i) -> void:
	var near := Vector3i(3, Y, 1)
	var far := Vector3i(-4, Y, 1)
	var screen := Vector3i(-5, Y, 1)
	_put(M + "bus_radio", near)
	_put(M + "bus_radio", far)
	_put(M + "screen", screen)
	await _wait(1.0)
	check("skjermen får navn selv", _state(screen, "tnx:bus_node").get("name") == "screen1")
	await _open(far)
	await _answer(M + "plc_name", "save", { "name": "Hall 2" })
	check("en ugyldig kanal avvises", _state(far, "tnx:wireless_node").get("channel", "") != "Hall 2")
	await _answer(M + "plc_name", "save", { "name": "hall_2" })
	check("radioen er på kanalen", _state(far, "tnx:wireless_node").get("channel") == "hall_2")
	var line := func(n: String): return _state(screen, M + "screen").get(n)
	var diagram := { "nodes": [
		{ "id": "n1", "kind": "in_num", "x": 20, "y": 30, "params": { "source": "mill.progress" } },
		{ "id": "n2", "kind": "out_text", "x": 420, "y": 20, "params": { "target": "screen1.line2", "label": "Kvern:", "unit": "" } },
		{ "id": "n3", "kind": "out_num", "x": 420, "y": 200, "params": { "target": "screen1.bar1" } }, { "id": "n4", "kind": "out_num", "x": 420, "y": 320, "params": { "target": "screen1.graph" } },
		{ "id": "n5", "kind": "out_text", "x": 720, "y": 20, "params": { "target": "screen1.line1", "label": "Mølla", "unit": "" } },
		{ "id": "n6", "kind": "out_text", "x": 720, "y": 180, "params": { "target": "screen1.button1", "label": "KJØR", "unit": "" } },
		{ "id": "n7", "kind": "in_bit", "x": 20, "y": 200, "params": { "source": "screen1.on1" } }, { "id": "n8", "kind": "out_bit", "x": 720, "y": 340, "params": { "target": "mill.run" } } ],
		"wires": [ { "from": "n1.n", "to": "n2.a" }, { "from": "n1.n", "to": "n3.x" }, { "from": "n1.n", "to": "n4.x" }, { "from": "n7.q", "to": "n8.a" } ] }
	await _open(near)
	await _answer(M + "plc_name", "save", { "name": "hall_2" })
	await _open(cpu)
	await _change("diagram", diagram)
	await _answer(M + "plc", "download", { "diagram": diagram })
	check("på samme kanal får skjermen teksten", await _until(func() -> bool: return line.call("line1") == "Mølla" and line.call("button1") == "KJØR", 30.0))
	var quern := Vector3i(6, Y, 1)
	check("kverna står til knappen trykkes", await _until(func() -> bool: return _state(quern, "tnx:machine").get("state") == "off", 30.0))
	_window().close_all()
	player.ui_open = false
	player.body.pos = Vector3(screen) + Vector3(0.5, 0.1, 2.2)
	await _wait(2.0)
	var eye := Vector3(screen) + Vector3(0.5, 0.15, 2.5)
	var hit: Dictionary = main.find_children("*", "", true, false).filter(func(n: Node) -> bool: return "screens" in n and n.screens != null and n.screens.has_method("aimed"))[0].screens.aimed(eye, Vector3(0, 0, -1), 4.0)
	check("spilleren sikter på skjermen (%s)" % hit, not hit.is_empty())
	load("res://scripts/mod_ui.gd").answer(1, hit)
	check("et trykk på knappen starter kverna", await _until(func() -> bool: return line.call("on1") == true and _state(quern, "tnx:machine").get("state") == "working", 30.0))
	await _wait(6.0)
	if out != "":
		var cam := Camera3D.new()
		root.add_child(cam)
		cam.look_at_from_position(Vector3(screen) + Vector3(1.0, 1.0, 2.4), Vector3(screen) + Vector3(0.7, 0.5, 1.0))
		cam.make_current()
		await _wait(3.0)
		await _shot("6_skjerm")
		cam.free()
	await _open(near)
	await _answer(M + "plc_name", "save", { "name": "hall_3" })
	check("på en annen kanal er skjermen borte fra bussen, og kverna stopper", await _until(func() -> bool: return _state(quern, "tnx:machine").get("state") == "off", 30.0))


## Spilleren bytter fane eller endrer skjemaet.
func _change(field: String, value) -> void:
	load("res://scripts/mod_ui.gd").answer(1, { "window": M + "plc", "changed": field, "values": { field: value } })
	await _wait(PAUSE if out == "" else 3.0)


func _window():
	for n in main.find_children("*", "", true, false):
		if n.get_script() == load("res://ui/addon_window.gd"):
			return n
	return null


## Stiller spilleren foran blokka og høyreklikker på den.
func _open(cell: Vector3i) -> void:
	_window().close_all()
	player.ui_open = false
	player.body.pos = Vector3(cell) + Vector3(0.5, 0.1, 3.0)
	player.body.vel = Vector3.ZERO
	await _wait(PAUSE if out == "" else 3.0)
	player.target = { "hit": true, "block": cell, "normal": Vector3i.BACK, "distance": 2.0, "point": Vector3(cell) + Vector3(0.5, 0.5, 1.0) }
	var action: StringName = root.get_node("Controls").action("place")
	Input.action_press(action)
	player._use_held()
	Input.action_release(action)
	await _until(func() -> bool: return _window()._shown != "", 6.0)
	await _wait(PAUSE if out == "" else 2.0)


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
	var id: String = load("res://scripts/workshop_world.gd").ensure(["base", "nordic_machines", "nordic_power", "nordic_farming", "nordic_circuits"])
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
	for n in main.find_children("*", "CanvasLayer", true, false): # verkstedverdenens egne vinduer
		if n.get_script() == load("res://ui/structure_window.gd"):
			n.close()

	var generator := Vector3i(0, Y, -1)
	var cpu := Vector3i(1, Y, 0)
	var module := Vector3i(2, Y, 0)
	var port := Vector3i(5, Y, 1)
	var quern := Vector3i(6, Y, 1)
	_put("nordic_power:electric_generator", generator)
	_put(M + "plc_psu", Vector3i(0, Y, 0))
	_put(M + "plc_cpu", cpu)
	_put(M + "io_module", module)
	for c in [Vector3i(3, Y, 0), Vector3i(4, Y, 0), Vector3i(4, Y, 1)]:
		_put(M + "bus_cable", c)
	_put(M + "io_port", port)
	_put("nordic_farming:quern", quern)
	_put(M + "lever", module + Vector3i.UP)
	_put(M + "lamp_green", module + Vector3i.BACK)
	await _wait(1.0)
	var connect = load("res://scripts/block_connect.gd") # spillet velger armene når en spiller eller en addon setter blokka
	for c in [Vector3i(3, Y, 0), Vector3i(4, Y, 0), Vector3i(4, Y, 1)]:
		server.set_block(c, connect.connect_id(main.blocks, M + "bus_cable", c, world.get_block))
	await _wait(1.0)
	check("kabelen får armer mot modulen og svingen (%s)" % _name(Vector3i(4, Y, 0)), _name(Vector3i(4, Y, 0)) == M + "bus_cable_csw" and _name(Vector3i(3, Y, 0)) == M + "bus_cable_cew")
	check("porten og modulen får navn selv", _state(port, "tnx:bus_node").get("name") == "port1" and _state(module, "tnx:bus_node").get("name") == "module1")

	# Navnet på porten
	await _open(port)
	check("vinduet til porten", _window()._shown == M + "plc_name")
	await _answer(M + "plc_name", "save", { "name": "to ord" })
	check("et ugyldig navn avvises", _state(port, "tnx:bus_node").get("name") == "port1")
	await _answer(M + "plc_name", "save", { "name": "mill" })
	check("porten heter mill", _state(port, "tnx:bus_node").get("name") == "mill")
	await _shot("1_port")

	# En feil i programmet: teksten blir liggende som kladd
	await _open(cpu)
	check("editoren åpnes på FBD når CPU-en er tom", _window()._shown == M + "plc" and _window().control_of("diagram") != null)
	await _change("tab", "lua")
	await _answer(M + "plc", "download", { "code": "if then" })
	await _shot("2_feil")
	await _open(cpu)
	check("kladden er der når vinduet åpnes igjen", _window().control_of("code").text == "if then")

	# 24 V fra generatoren er for lite; 230 V starter CPU-en
	await _answer(M + "plc", "download", { "code": PROGRAM })
	check("uten strøm står programmet", await _until(func() -> bool: return _state(cpu, "tnx:plc").get("state") == "unpowered", 30.0))
	await _open(generator)
	await _answer("nordic_power:power_test", "apply", { "voltage": "v230", "amps": 5, "enabled": true }, { "closed": true })
	check("med 230 V inn går programmet", await _until(func() -> bool: return _state(cpu, "tnx:plc").get("state") == "running", 30.0))
	for i in player.inventory.slots.size():
		player.inventory.slots[i] = null
	player.inventory.add("nordic_farming:rye", 32)
	await _open(quern)
	await _answer("nordic_farming:station", "", {}, { "move": { "from": { "field": "bag", "slot": 1 }, "to": { "field": "input", "slot": 8 }, "count": 32 } })
	await _wait(1.0)
	check("spaken er av: kverna står (%s)" % _state(quern, "tnx:machine"), _state(quern, "tnx:machine").get("state") == "off")
	await _open(module + Vector3i.UP)
	check("spaken på: kverna maler", await _until(func() -> bool: return _state(quern, "tnx:machine").get("state") == "working", 30.0))
	check("lampa på modulen lyser", await _until(func() -> bool: return _name(module + Vector3i.BACK) == M + "lamp_green_on", 30.0))

	# Lista med enheter: et klikk legger funksjonen nederst i programmet
	await _open(cpu)
	await _wait(1.0)
	check("editoren åpnes på Lua når programmet er Lua", _window().control_of("code") != null)
	await _shot("3_editor")
	await _answer(M + "plc", "io", { "code": PROGRAM }, { "row": "f1" })
	check("et klikk i lista legger funksjonen i programmet", _window().control_of("code").text.length() > PROGRAM.length())
	await _answer(M + "plc", "run", { "code": PROGRAM })
	check("stopp i editoren stopper programmet, og kverna går av seg selv", _state(cpu, "tnx:plc").get("state") == "stopped")

	# FBD: spaken styrer kverna etter ett sekund, og lampa viser at den går
	await _change("tab", "fbd")
	await _change("diagram", { "nodes": [ { "id": "n1", "kind": "ton", "x": 330, "y": 40, "params": { "time": 1 } } ], "wires": [] })
	await _answer(M + "plc", "download", {})
	check("en blokk uten ledning lastes ikke ned", _state(cpu, "tnx:plc").get("state") == "stopped")
	var diagram := { "nodes": [
		{ "id": "n1", "kind": "in_signal", "x": 20, "y": 30, "params": { "source": "module1.signal.up" } }, { "id": "n2", "kind": "ton", "x": 330, "y": 40, "params": { "time": 1 } },
		{ "id": "n3", "kind": "out_bit", "x": 640, "y": 60, "params": { "target": "mill.run" } }, { "id": "n4", "kind": "in_text", "x": 20, "y": 240, "params": { "source": "mill.state", "is": "working" } },
		{ "id": "n5", "kind": "out_signal", "x": 640, "y": 240, "params": { "target": "module1.signal.south" } }, { "id": "n6", "kind": "lua", "x": 330, "y": 230, "params": { "code": "q = a == true" } } ],
		"wires": [ { "from": "n1.q", "to": "n2.a" }, { "from": "n2.q", "to": "n3.a" }, { "from": "n4.q", "to": "n6.a" }, { "from": "n6.q", "to": "n5.a" } ] }
	await _change("diagram", diagram)
	await _answer(M + "plc", "download", { "diagram": diagram })
	check("skjemaet lastes ned og går", await _until(func() -> bool: return _state(cpu, "tnx:plc").get("state") == "running", 30.0))
	check("kverna går og lampa lyser", await _until(func() -> bool: return _state(quern, "tnx:machine").get("state") == "working" and _name(module + Vector3i.BACK) == M + "lamp_green_on", 30.0))
	await _open(module + Vector3i.UP)
	check("spaken av: kverna står og lampa er av", await _until(func() -> bool: return _state(quern, "tnx:machine").get("state") == "off" and _name(module + Vector3i.BACK) == M + "lamp_green", 30.0))
	await _open(module + Vector3i.UP)
	await _open(cpu)
	await _wait(2.0)
	var editor = _window().control_of("diagram")
	check("skjemaet er der når vinduet åpnes igjen, med verdier på ledningene", editor != null and editor.diagram()["nodes"].size() == 6 and _window()._windows[M + "plc"].get("live", {}).get("values", {}).get("n2.q") == true)
	await _shot("5_fbd")
	await _radio_and_screen(cpu)

	_window().close_all()
	player.ui_open = false
	if out != "":
		for n in main.find_children("*", "CanvasLayer", true, false):
			n.visible = false
		var cam := Camera3D.new()
		root.add_child(cam)
		cam.look_at_from_position(Vector3(3.4, Y + 2.4, 4.6), Vector3(3.0, Y + 0.4, 0.0))
		cam.make_current()
		await _wait(3.0)
		await _shot("4_ute")
	main.queue_free()
	await process_frame
	worlds.selected = ""
	worlds.delete(id)
	print("plc_spill_test: " + ("ALT OK" if failures == 0 else "%d FEIL" % failures))
	quit(1 if failures > 0 else 0)
