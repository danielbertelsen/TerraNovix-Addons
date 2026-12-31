extends SceneTree
## Gruvevognene i Nordic Rails i det ekte spillet (main.tscn, intern server, flat verden): spor, plater, vogner som kobles, kista, setet og
## tanga, med spillerens egne klikk, og en lampe fra Nordic Circuits på signalskinna.
## Kjør: bash tests/kjor_vogn_spill_test.sh <terranovix-checkout> [mappe for bilder]
const M := "nordic_rails:"
const Y := 8 # overflaten i den flate verdenen
var failures := 0
var out := ""
var main
var player
var world


func _initialize() -> void:
	process_frame.connect(_start, CONNECT_ONE_SHOT)


func check(what: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FEIL ") + what)
	if not ok:
		failures += 1


func _until(test: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		if test.call():
			return true
		await process_frame
	return test.call()


func _wait(secs: float) -> void:
	# minst et visst antall bilder også: med programvaretegning går det bare et par i sekundet
	var last := Engine.get_process_frames() + int(secs * 12.0)
	await _until(func() -> bool: return false, secs)
	while Engine.get_process_frames() < last:
		await process_frame


func _stand(p: Vector3) -> void:
	player.body.pos = p
	player.body.vel = Vector3.ZERO
	await _wait(0.6)


func _hold(id: String) -> void:
	player.inventory.set_stack(player.selected, null)
	player.inventory.add(id, 1, 0, player.selected, player.selected + 1)
	await _wait(0.5)


func _use(id: String, cell: Vector3i) -> void:
	await _hold(id)
	player.item_used.emit(id, 1, true, cell, 0)
	await _wait(1.5)


func _lay(from: Vector3, to: Vector3) -> void:
	await _hold(M + "rail_tool")
	load("res://scripts/mod_ui.gd").answer(1, { "curve_place": { "item": M + "rail_tool", "frame": 0, "radius": 8.0,
		"from": { "x": from.x, "y": from.y, "z": from.z }, "to": { "x": to.x, "y": to.y, "z": to.z } } })
	await _wait(1.0)


func _aim(car: int, cell: Vector3i) -> void:
	var t: Transform3D = player.query.vehicle_transform(car)
	player.target = { "hit": true, "subgrid": car, "frame": car, "vehicle": car, "block": cell, "normal": Vector3i.UP, "distance": 2.0,
		"point": t * (Vector3(cell) + Vector3(0.5, 1.0, 0.5)), "transform": t }


func _shot(name: String, from: Vector3, at: Vector3) -> void:
	if out == "":
		return
	for n in main.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.look_at_from_position(from, at)
	cam.make_current()
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	cam.queue_free()
	player.camera.make_current()


## Høyreklikk på det spilleren sikter på, gjennom spillerens egen kode.
func _click() -> void:
	var action: StringName = root.get_node("Controls").action("place")
	Input.action_press(action)
	player._use_held()
	Input.action_release(action)
	await _wait(0.8)


func _aim_block(cell: Vector3i) -> void:
	player.target = { "hit": true, "block": cell, "normal": Vector3i.UP, "distance": 3.0, "point": Vector3(cell) + Vector3(0.5, 1, 0.5) }


func _put(id: String, cell: Vector3i) -> String:
	await _hold(id)
	_aim_block(cell + Vector3i.DOWN)
	player._place_block(player.held_def())
	await _wait(0.6)
	return _name(cell)


func _name(cell: Vector3i) -> String:
	return world.block_name(maxi(world.get_block(cell), 0))


func _x(car: int) -> float:
	for g: Dictionary in world.get_subgrids():
		if int(g["id"]) == car:
			return g["position"].x
	return -999.0


func _cart_at(x: float) -> int:
	for g: Dictionary in world.get_subgrids():
		if absf(g["position"].x - x) < 0.45:
			return int(g["id"])
	return 0


func _key(forward: float) -> void:
	load("res://scripts/mod_ui.gd").answer(1, { "seat": { "forward": forward, "strafe": 0.0, "jump": false, "sneak": false, "sprint": false } })


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[args.find("--bilder") + 1] if "--bilder" in args else ""
	var worlds = root.get_node("Worlds")
	var id: String = load("res://scripts/workshop_world.gd").ensure(["base", "nordic_rails", "nordic_circuits"])
	worlds.selected = id
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	world = main.world
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 90.0))
	player = main.player
	await _until(func() -> bool: return player.body.on_ground and not world.is_busy(), 90.0)
	await _stand(Vector3(6, Y + 0.1, 5))
	await _lay(Vector3(-20, Y + 0.01, 0.5), Vector3(20, Y + 0.01, 0.5))
	await _lay(Vector3(20.5, Y + 0.01, 0.5), Vector3(34.5, Y + 0.01, 10.5))
	for p: Array in [["powered_rail", 6], ["detector_rail", 10], ["brake_rail", 14]]:
		var now: String = await _put(M + p[0], Vector3i(p[1], Y, 0))
		check("%s ligger mellom skinnene: %s" % [p[0], now], now == M + p[0])
	var lamp := Vector3i(10, Y, 1)
	await _put("nordic_circuits:lamp_white", lamp)
	var dark := _name(lamp)
	check("lampa står ved signalskinna: %s" % dark, dark.begins_with("nordic_circuits:"))
	await _stand(Vector3(3, Y + 0.1, 4))
	player.yaw = -PI / 2.0
	await _use(M + "chest_minecart", Vector3i(2, Y - 1, 0))
	await _use(M + "chest_minecart", Vector3i(2, Y - 1, 0))
	await _use(M + "minecart", Vector3i(1, Y - 1, 0))
	check("tre vogner på sporet", world.get_subgrids().size() == 3)
	var xs: Array = world.get_subgrids().map(func(g: Dictionary) -> float: return g["position"].x)
	xs.sort()
	check("de står inntil hverandre: %s" % [xs], xs.size() == 3 and absf(xs[1] - xs[0] - 1.01) < 0.02 and absf(xs[2] - xs[1] - 1.02) < 0.02)
	var cart := _cart_at(xs[0])
	var chest := _cart_at(xs[1])
	var front := _cart_at(xs[2])
	# Kista: høyreklikk åpner den, og den har sine egne 27 plasser.
	player.inventory.set_stack(player.selected, null)
	_aim(chest, Vector3i.ZERO)
	await _click()
	check("høyreklikk åpner kista i vogna", player.ui_open)
	for n in main.find_children("*", "", true, false):
		if n.has_method("close") and n.has_method("is_open") and n.is_open():
			n.close()
	player.ui_open = false
	var box = main._host.game.containers_net.containers.get_or_create(Vector3i.ZERO, "chest", chest)
	check("kista har 27 plasser", box.inv.size() == 27)
	box.inv.add("base:coal", 7)
	# Kroken: snik + høyreklikk på vogna med kiste kobler den til dem inntil.
	player.item_used.emit(M + "cart_hook", 1, true, Vector3i.ZERO, chest)
	await _wait(1.0)
	await _shot("1_vogner", Vector3(5, Y + 2.2, 4), Vector3(2, Y + 0.4, 0.5))
	await _shot("2_plater", Vector3(10.5, Y + 3.2, 4.2), Vector3(10.2, Y, 0.5))
	# Setet: høyreklikk med tom hånd. Så fram til drivskinna, og slipp tasten.
	load("res://scripts/mod_ui.gd").answer(1, { "seat": { "forward": 0.0, "strafe": 0.0, "jump": false, "sneak": true, "sprint": false } })
	await _wait(1.0)
	await _stand(Vector3(1, Y + 0.1, 3))
	player.inventory.set_stack(player.selected, null)
	_aim(cart, Vector3i.ZERO)
	await _click()
	_key(1.0)
	var lit := [false]
	check("vogna kjører til bremseskinna", await _until(func() -> bool:
		if _name(lamp) != dark:
			lit[0] = true
		if _x(front) > 7.5:
			_key(0.0)
		return absf(_x(front) - 14.5) < 0.05, 15.0))
	check("lampa lyste da toget kjørte over signalskinna", lit[0])
	await _wait(1.5)
	check("lampa er slukket: %s" % _name(lamp), _name(lamp) == dark or absf(_x(cart) - 10.5) < 1.2)
	check("vognene henger sammen: %.2f %.2f %.2f" % [_x(cart), _x(chest), _x(front)], absf(_x(front) - _x(chest) - 1.02) < 0.05 and absf(_x(chest) - _x(cart) - 1.02) < 0.05)
	check("spilleren sitter i vogna", absf(player.body.pos.x - _x(cart)) < 0.6)
	await _shot("3_tog", Vector3(17, Y + 2.5, 5), Vector3(13, Y + 0.4, 0.5))
	# Bremsa slippes med tom hånd: toget ruller videre gjennom svingen til enden.
	_aim_block(Vector3i(14, Y, 0))
	await _click()
	check("bremseskinna er av: %s" % _name(Vector3i(14, Y, 0)), _name(Vector3i(14, Y, 0)) == M + "brake_rail_off")
	await _wait(1.2)
	await _shot("4_sving", Vector3(34, Y + 7, -3), Vector3(26, Y, 4))
	await _wait(8.0)
	check("toget rullet til enden (%.1f)" % _x(front), _x(front) > 33.0)
	check("kullet ligger i kista ennå", box.inv.count("base:coal") == 7)
	# Punkt 776: en spak fra Nordic Circuits, med flateledning til plata. Signal slipper bremsa, uten signal bremser den igjen.
	# Tanga tar ikke en vogn med noe i kista eller noen i setet, men de tomme.
	for car: int in [chest, cart, front]:
		player.item_used.emit(M + "rail_tool", 1, true, Vector3i.ZERO, car)
		await _wait(1.2)
	check("bare den tomme vogna er tatt opp", world.get_subgrids().size() == 2 and _x(front) == -999.0)
	load("res://scripts/mod_ui.gd").answer(1, { "seat": { "forward": 0.0, "strafe": 0.0, "jump": false, "sneak": true, "sprint": false } })
	await _wait(1.0)
	await _stand(Vector3(-6, Y + 0.1, 4))
	var brake := Vector3i(-6, Y, 0)
	await _put(M + "brake_rail", brake)
	await _put("nordic_circuits:wire", brake + Vector3i(0, 0, 1))
	world.sys_set_block(brake + Vector3i(0, 0, 2), world.find_block("nordic_circuits:lever"))
	await _wait(1.0)
	_aim_block(brake + Vector3i(0, 0, 2))
	player.inventory.set_stack(player.selected, null)
	await _click()
	check("spaken slipper bremsa: %s" % _name(brake), await _until(func() -> bool: return _name(brake) == M + "brake_rail_off", 5.0))
	await _wait(1.0)
	_aim_block(brake + Vector3i(0, 0, 2))
	await _click()
	check("uten signal bremser den igjen: %s" % _name(brake), await _until(func() -> bool: return _name(brake) == M + "brake_rail", 5.0))
	main.queue_free()
	await process_frame
	worlds.selected = ""
	worlds.delete(id)
	print("nm_spill_test: " + ("ALT OK" if failures == 0 else "%d FEIL" % failures))
	quit(1 if failures > 0 else 0)
