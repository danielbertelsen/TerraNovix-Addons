extends SceneTree
## Nordic Power i det ekte spillet (main.tscn, intern server, flat verden): vannhjul, vindmølle, girkasse og batteribank bygges fra vinduet
## sitt, og dynamoen gir strøm. Kjør: bash tests/kjor_godot_test.sh <terranovix-checkout> [mappe for bilder]
const P := "nordic_power:"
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
		load("res://scripts/mod_ui.gd").answer(1, { "window": P + "station", "button": button, "values": {}, "closed": true })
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


# Et vann på en 24 blokker høy kant, trykkrør ned til turbinen, den store generatoren rett på akselen og den lille på en aksling.
func _hydro(at: Vector3i) -> void:
	var top := 24
	for x in range(-10, 11):
		for z in range(-16, 2):
			var lake: bool = x >= -8 and x <= 8 and z >= -13 and z <= -2
			for y in range(0, top + 1):
				if z == 1 or z == -16 or absi(x) == 10 or (y >= top - 3 and not (lake and y > top - 3)):
					if not (absi(x) <= 1 and z >= -1 and z <= 0 and y >= top - 2) and not (x == 0 and z == 1 and y >= top - 2):
						_put("base:grass" if y == top else "base:stone", at + Vector3i(x, y, z))
				elif lake and y > top - 3 and y < top:
					_put("base:water", at + Vector3i(x, y, z))
	var intake := at + Vector3i(0, top - 1, 0)
	_put(P + "water_intake", intake)
	await _stand(Vector3(intake) + Vector3(0.5, 2.1, 1.9))
	await _press(intake, "build1")
	check("vanninntaket er bygget", await _formed(intake))
	for y in range(0, top - 1):
		_put(P + "penstock", at + Vector3i(0, y, 2))
	_put(P + "penstock", at + Vector3i(0, top - 2, 1))
	for z in range(3, 6):
		_put(P + "penstock", at + Vector3i(0, 0, z))
	var turbine := at + Vector3i(0, 0, 9)
	_put(P + "water_turbine", turbine)
	await _stand(Vector3(turbine) + Vector3(0.5, 0.1, 3.5))
	await _press(turbine, "build1")
	check("vannturbinen er bygget (42 blokker)", await _formed(turbine))
	check("vannet driver turbinen", await _until(func() -> bool: return _state(turbine + Vector3i(2, 0, -1), "tnx:grid_node").get("enabled", false) and _state(turbine, "tnx:machine").get("state") == "idle", 12.0))
	for x in range(3, 5):
		_put(P + "test_shaft", turbine + Vector3i(x, 0, -1))
	var big := turbine + Vector3i(7, 0, 0)
	_put(P + "generator_22000", big)
	await _stand(Vector3(big) + Vector3(0.5, 0.1, 3.5))
	await _press(big, "build1")
	check("den store generatoren er bygget", await _formed(big))
	var small := turbine + Vector3i(-1, 0, 8)
	_put(P + "generator_1000", small)
	await _stand(Vector3(small) + Vector3(0.5, 0.1, 3.5))
	await _press(small, "build1")
	check("den mellomstore generatoren er bygget", await _formed(small))
	_put(P + "test_shaft", small + Vector3i(-2, 0, -1))
	_put(P + "test_cable", small + Vector3i(2, 0, -1))
	await _stand(Vector3(turbine) + Vector3(3.5, 0.1, 4.5))
	await _wait(2.0)
	var v := Vector3(at)
	await _shot("8_vannkraftverk", v + Vector3(20, 15, 34), v + Vector3(2, 9, 4))
	await _shot("9_turbin_generator", v + Vector3(9, 5, 19), v + Vector3(3, 1, 8))
	await _shot("10_generator_1kv", Vector3(small) + Vector3(3.5, 2.6, 4), Vector3(small) + Vector3(0.4, 0.7, 0))
	await _shot("11_inntak", v + Vector3(8, top + 7, 8), v + Vector3(0, top - 1, -3))
	await _shot("12_turbin_bak", v + Vector3(-7, 4, 2.6), v + Vector3(0, 1, 7))


func _hold(id: String, count: int) -> void:
	player.inventory.set_stack(player.selected, null)
	player.inventory.add(id, count, 0, player.selected, player.selected + 1)
	await _wait(0.6)


func _pipe(id: String, points: Array) -> void:
	var p: Vector3i = points[0]
	_put(id, p)
	for to: Vector3i in points:
		while p != to:
			p += (to - p).sign()
			_put(id, p)


# En kjel fra vinduet (standardstørrelsen, 300 kW), fylt for hånd, som driver turbinen på 100 kW og den store generatoren.
func _steam(at: Vector3i) -> void:
	var kettle := at + Vector3i.UP # gulvet i kjelen ligger under styringen
	_put(P + "boiler", kettle)
	await _stand(Vector3(at) + Vector3(0.5, 0.1, 3.5))
	await _press(kettle, "build1")
	check("kjelen er bygget fra vinduet", await _formed(kettle))
	var fuel := kettle + Vector3i(-1, 0, 0)
	var water := kettle + Vector3i(1, 0, 0)
	var steam := at
	for x in range(-2, 3):
		if world.get_block(kettle + Vector3i(x, 3, -1)) == world.find_block(P + "steam_port"):
			steam = kettle + Vector3i(x, 3, -1)
	for x in range(-2, 3):
		if world.get_block(kettle + Vector3i(x, 3, -2)) == world.find_block(P + "steam_port"):
			steam = kettle + Vector3i(x, 3, -2)
	check("lukene ble med", steam != at and world.get_block(fuel) == world.find_block(P + "fuel_port") and world.get_block(water) == world.find_block(P + "water_port"))
	var turbine := at + Vector3i(9, 0, 0)
	_put(P + "steam_turbine", turbine)
	await _stand(Vector3(turbine) + Vector3(0.5, 0.1, 3.5))
	await _press(turbine, "build1")
	check("dampturbinen er bygget", await _formed(turbine))
	var gen := turbine + Vector3i(4, 0, 1)
	_put(P + "generator_22000", gen)
	await _stand(Vector3(gen) + Vector3(0.5, 0.1, 3.5))
	await _press(gen, "build1")
	check("generatoren står rett på turbinen", await _formed(gen))
	var g := "nordic_logistics:gas_pipe"
	var f := "nordic_logistics:fluid_pipe"
	var up := steam + Vector3i.UP
	_pipe(g, [up, Vector3i(up.x, up.y, at.z - 2), Vector3i(at.x + 6, up.y, at.z - 2), Vector3i(at.x + 6, at.y, at.z - 2)])
	_pipe(f, [turbine + Vector3i(1, 0, -3), turbine + Vector3i(1, 0, -5), at + Vector3i(4, 0, -5), at + Vector3i(4, 0, 0), at + Vector3i(4, 0, 1), at + Vector3i(4, 1, 1), at + Vector3i(1, 1, 1)])
	await _stand(Vector3(at) + Vector3(0.5, 0.1, 3.5))
	for i in 2:
		await _hold("base:bucket_water", 1)
		await _press(water, "")
		await _close()
	await _hold("base:coal", 40)
	await _press(fuel, "")
	await _close()
	check("fylt for hånd: kjelen lager damp", await _until(func() -> bool: return _state(kettle, "tnx:machine").get("state") == "working", 8.0))
	check("rørene står", world.get_block(up) == world.find_block(g) or world.block_name(maxi(world.get_block(up), 0)).begins_with(g))
	check("dampen når turbinen, og den holder generatoren i gang", await _until(func() -> bool: return bool(_state(turbine, "tnx:grid_node").get("enabled", false)), 40.0))
	var v := Vector3(at)
	await _shot("13_dampkraftverk", v + Vector3(6, 8, 16), v + Vector3(6, 1, 0))
	await _shot("14_dampturbin", v + Vector3(11, 4, 7), v + Vector3(9, 0.8, -1))
	await _shot("15_dampkraftverk_bak", v + Vector3(2, 6, -13), v + Vector3(6, 1, 0))
	var engine := at + Vector3i(0, 0, 9)
	_put(P + "steam_engine", engine)
	await _stand(Vector3(engine) + Vector3(0.5, 0.1, 3.5))
	await _press(engine, "build1")
	check("dampmaskinen er bygget", await _formed(engine))
	var large := at + Vector3i(9, 0, 9)
	_put(P + "steam_turbine_large", large)
	await _stand(Vector3(large) + Vector3(0.5, 0.1, 3.5))
	await _press(large, "build1")
	check("den store turbinen er bygget", await _formed(large))
	var huge := at + Vector3i(4, 0, 18)
	_put(P + "steam_turbine_huge", huge)
	await _stand(Vector3(huge) + Vector3(0.5, 0.1, 3.5))
	await _press(huge, "build1")
	check("turbinen på 1 MW er bygget", await _formed(huge))
	var strong := huge + Vector3i(5, 0, 1)
	_put(P + "generator_132000", strong)
	await _stand(Vector3(strong) + Vector3(0.5, 0.1, 3.5))
	await _press(strong, "build1")
	check("generatoren på 132 kV er bygget", await _formed(strong))
	await _shot("19_1mw", Vector3(huge) + Vector3(2.5, 5, 10), Vector3(huge) + Vector3(1.5, 1, 0))
	await _wait(1.0)
	await _shot("16_dampmaskin", Vector3(engine) + Vector3(3, 2.6, 4), Vector3(engine) + Vector3(0.4, 0.8, 0))
	await _shot("17_stor_dampturbin", Vector3(large) + Vector3(3, 3.4, 6), Vector3(large) + Vector3(0, 1, 0))
	if out != "":
		await _stand(v + Vector3(0.5, 0.1, 3.5))
		player.target = { "hit": true, "block": kettle, "normal": Vector3i.BACK, "distance": 2.0, "point": Vector3(kettle) + Vector3(0.5, 0.5, 1.0) }
		var action: StringName = root.get_node("Controls").action("place")
		Input.action_press(action)
		player._use_held()
		Input.action_release(action)
		await _wait(1.0)
		root.get_texture().get_image().save_png(out.path_join("18_kjelvindu.png"))
		await _close()


# Den store vindturbinen og 22 kV-motoren: bygges fra vinduet.
func _big(at: Vector3i) -> void:
	_put(P + "wind_turbine", at)
	await _stand(Vector3(at.x + 0.5, Y + 0.1, at.z + 3.5))
	await _press(at, "build1")
	check("den store vindturbinen er bygget", await _formed(at))
	check("vinden driver turbinen", await _until(func() -> bool: return _state(at, "tnx:machine").get("state") == "idle", 8.0))
	await _shot("8_vindturbin", Vector3(at.x + 16, Y + 8, at.z - 26), Vector3(at.x, Y + 13, at.z - 2))
	await _shot("9_vindturbin_bak", Vector3(at.x + 9, Y + 4, at.z + 12), Vector3(at.x, Y + 11, at.z - 2))
	var motor := Vector3i(at.x + 16, Y, at.z)
	_put(P + "motor_22000", motor)
	await _stand(Vector3(motor.x + 0.5, Y + 0.1, motor.z + 3.5))
	await _press(motor, "build1")
	check("22 kV-motoren er bygget", await _formed(motor))
	await _shot("10_motor_22kv", Vector3(motor.x + 4.5, Y + 4.5, motor.z + 5), Vector3(motor.x, Y + 1.2, motor.z - 1))


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[args.find("--bilder") + 1] if "--bilder" in args else ""
	var worlds = root.get_node("Worlds")
	var id: String = load("res://scripts/workshop_world.gd").ensure(["base", "nordic_machines", "nordic_logistics", "nordic_power"])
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

	# En elv i en renne, og et lite hjul på tvers av den. Spilleren står sør for navet, så hjulet står i øst-vest.
	for x in range(-6, 22):
		for z in range(-1, 2):
			_put("base:water_current_e_14", Vector3i(x, Y - 1, z))
			_put("base:stone", Vector3i(x, Y - 2, z))
	var hub := Vector3i(0, Y, 0)
	_put(P + "water_wheel_hub", hub)
	await _stand(Vector3(0.5, Y + 0.1, 4.5))
	await _press(hub, "")
	await _press(hub, "build1")
	check("det lille vannhjulet er bygget fra vinduet", await _formed(hub))
	check("elva driver hjulet", await _until(func() -> bool: return _state(hub, "tnx:grid_node").get("enabled", false) and _state(hub, "tnx:machine").get("state") == "idle", 8.0))
	_put(P + "test_shaft", Vector3i(0, Y, 1))
	_put(P + "dynamo_rw", Vector3i(0, Y, 2))
	_put(P + "test_cable", Vector3i(0, Y, 3))
	_put(P + "electric_consumer", Vector3i(0, Y, 4))
	await _stand(Vector3(3.5, Y + 0.1, 5.5))
	check("dynamoen gir strøm til forbrukeren",
		await _until(func() -> bool: return float(_state(Vector3i(0, Y, 4), "tnx:grid_node").get("flow", 0.0)) > 100.0, 8.0))
	await _shot("1_vannhjul", Vector3(4.5, Y + 2.2, 6), Vector3(0.3, Y + 0.4, 0.5))

	var big := Vector3i(14, Y + 1, 0)
	_put(P + "water_wheel_hub", big)
	await _stand(Vector3(14.5, Y + 0.1, 4.0))
	await _press(big, "build2")
	check("det store vannhjulet er bygget", await _formed(big))
	await _shot("2_stort_hjul", Vector3(18.5, Y + 3, 6.5), Vector3(14, Y + 1.2, 0.5))

	var mill := Vector3i(-20, Y, 0)
	_put(P + "windmill_base", mill)
	await _stand(Vector3(-19.5, Y + 0.1, -3.5))
	await _press(mill, "build1")
	check("vindmølla er bygget (85 blokker)", await _formed(mill))
	check("vinden driver den", await _until(func() -> bool: return _state(mill, "tnx:grid_node").get("enabled", false) and _state(mill, "tnx:machine").get("state") == "idle", 8.0))
	await _shot("3_vindmolle", Vector3(-11, Y + 4, 15), Vector3(-19.5, Y + 5.5, 1))
	await _shot("4_vindmolle_bak", Vector3(-14, Y + 2.5, -9), Vector3(-19.5, Y + 4, 0))
	var formed = main.find_children("*", "", true, false).filter(func(n) -> bool: return n.get_script() == load("res://scripts/formed_models.gd"))
	check("modellene vises og snurrer", not formed.is_empty() and formed[0].shown_count() >= 3
		and formed[0]._shown.values().all(func(s) -> bool: return s["part"].get("player") == null or s["part"]["player"].is_playing() or s["clip"] == ""))

	var gear := Vector3i(0, Y, 16)
	_put(P + "gearbox", gear)
	await _stand(Vector3(0.5, Y + 0.1, 19.5))
	await _press(gear, "build1")
	check("girkassa er bygget", await _formed(gear))
	var bank := Vector3i(8, Y, 16)
	_put(P + "battery_bank", bank)
	await _stand(Vector3(8.5, Y + 0.1, 19.5))
	await _press(bank, "build1")
	check("batteribanken er bygget", await _formed(bank))
	_put(P + "test_shaft", Vector3i(-2, Y, 15))
	_put(P + "test_shaft", Vector3i(2, Y, 15))
	_put(P + "test_cable", Vector3i(8, Y, 17))
	await _wait(1.5)
	await _shot("5_girkasse_batteri", Vector3(4.5, Y + 3.5, 22), Vector3(4.2, Y + 0.6, 15.5))
	var i := 0
	for b: String in ["water_wheel_hub", "water_wheel_paddle", "water_wheel_spoke", "windmill_base", "windmill_wall", "windmill_cap", "windmill_sail", "windmill_hub",
			"dynamo", "gearbox", "gear_socket_slow", "gear_socket_fast", "battery_cell", "battery_bank"]:
		_put(P + b, Vector3i(-8 + i * 2 % 14, Y + int(i / 7) * 2, 30))
		i += 1
	await _stand(Vector3(-1.5, Y + 0.1, 36))
	await _wait(1.0)
	await _shot("6_blokker", Vector3(-1.5, Y + 2.5, 38), Vector3(-1.5, Y + 1.2, 30))
	await _hydro(Vector3i(60, Y, 0))
	await _steam(Vector3i(100, Y, 0))
	await _big(Vector3i(140, Y, 0))
	if out != "":
		await _stand(Vector3(3.5, Y + 0.1, 5.5))
		player.target = { "hit": true, "block": hub, "normal": Vector3i.BACK, "distance": 2.0, "point": Vector3(hub) + Vector3(0.5, 0.5, 1.0) }
		var action: StringName = root.get_node("Controls").action("place")
		Input.action_press(action)
		player._use_held()
		Input.action_release(action)
		await _wait(1.0)
		root.get_texture().get_image().save_png(out.path_join("7_vindu.png"))
	main.queue_free()
	await process_frame
	worlds.selected = ""
	worlds.delete(id)
	print("np_spill_test: " + ("ALT OK" if failures == 0 else "%d FEIL" % failures))
	quit(1 if failures > 0 else 0)
