extends SceneTree
## Togene i Nordic Rails i det ekte spillet (main.tscn, intern server, flat verden): spor, to vogner, spilleren står på dekket, setter seg
## i førersetet og kjører. Kjør: bash tests/kjor_tog_spill_test.sh <terranovix-checkout> [mappe for bilder]
## Med en mappe tar den også bilder (krever skjerm eller xvfb).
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
	await _hold(M + "track_layer")
	load("res://scripts/mod_ui.gd").answer(1, { "curve_place": { "item": M + "track_layer", "frame": 0, "radius": 32.0,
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


## Lasterampe og losserampe mot luka på en vogn som står stille; førerens egen kiste røres ikke.
func _cargo() -> void:
	await _use(M + "frame_7", Vector3i(-30, Y - 1, 0))
	var car := 0
	for id: int in world.get_subgrids().map(func(g: Dictionary) -> int: return g["id"]):
		if absf((player.query.vehicle_transform(id) as Transform3D).origin.x + 29.5) < 4.0 and world.subgrid_get_block(id, Vector3i(3, 1, 2)) == world.find_block(M + "deck"):
			car = id
	var hatch := Vector3i(3, 2, 0)
	var own := Vector3i(4, 2, 2)
	world.subgrid_set_block(car, hatch, world.find_block(M + "cargo_hatch"))
	world.subgrid_set_block(car, own, world.find_block("base:chest"))
	var t: Transform3D = player.query.vehicle_transform(car)
	var ramp := Vector3i((t * (Vector3(hatch) + Vector3(0.5, 0.2, -0.5))).floor())
	await _place(M + "loading_ramp", ramp)
	var boxes = main._host.game.containers_net.containers
	var a = boxes.get_or_create(ramp, "chest", 0).inv
	var b = boxes.get_or_create(hatch, "chest", car).inv
	var c = boxes.get_or_create(own, "chest", car).inv
	a.add("base:coal", 40)
	c.add("base:stick", 5)
	await _wait(5.0)
	check("rampa har lastet luka (%d på rampa, %d i luka), ikke førerens kiste" % [a.count("base:coal"), b.count("base:coal")],
		a.count("base:coal") == 0 and b.count("base:coal") == 40 and c.count("base:coal") == 0)
	await _place(M + "unloading_ramp", ramp)
	await _wait(5.0)
	a = boxes.get_or_create(ramp, "chest", 0).inv
	check("losserampa har tømt luka (%d på rampa), og førerens kiste er i fred" % a.count("base:coal"),
		a.count("base:coal") == 40 and b.count("base:coal") == 0 and a.count("base:stick") == 0 and c.count("base:stick") == 5)


## Kjørecomputeren: spilleren går av, velger to stasjoner i vinduet, og toget kjører mellom dem uten fører.
func _auto(car: int) -> void:
	var ui = load("res://scripts/mod_ui.gd")
	ui.answer(1, { "seat": { "forward": 0.0, "strafe": 0.0, "jump": false, "sneak": true, "sprint": false } })
	await _wait(8.0)
	await _place(M + "station", Vector3i(24, Y, -4))
	await _place(M + "station", Vector3i(56, Y, -4))
	var cell := Vector3i(4, 2, 2)
	world.subgrid_set_block(car, cell, world.find_block(M + "train_computer"))
	await _wait(0.5)
	_aim(car, cell)
	var action: StringName = root.get_node("Controls").action("place")
	Input.action_press(action)
	player._use_held()
	Input.action_release(action)
	await _wait(0.6)
	for n in main.find_children("*", "", true, false): # verkstedets egne vinduer ligger over
		if n.get_script() == load("res://ui/structure_window.gd"):
			n.close()
	player.ui_open = false
	await _wait(0.5)
	var win = main.find_children("*", "", true, false).filter(func(n) -> bool: return n.get_script() == load("res://ui/addon_window.gd"))[0]
	check("kjørecomputeren åpner vinduet sitt", win.is_open())
	for x: int in [24, 56]:
		ui.answer(1, { "window": M + "auto", "button": "add", "row": "st:%d:%d:-4" % [x, Y], "values": { "wait": 5 } })
		await _wait(0.2)
	if out != "":
		for i in 6:
			await process_frame
		root.get_texture().get_image().save_png(out.path_join("8_computer.png"))
	ui.answer(1, { "window": M + "auto", "button": "go", "values": { "wait": 5 } })
	ui.answer(1, { "window": M + "auto", "button": "close", "values": {}, "closed": true })
	var at := func() -> float: return world.get_subgrids().filter(func(g: Dictionary) -> bool: return g["id"] == car)[0]["position"].x
	check("toget kjører til skiltet i vest", await _until(func() -> bool: return absf(at.call() - 29.5) < 0.7, 40.0))
	check("så til skiltet i øst", await _until(func() -> bool: return absf(at.call() - 50.5) < 0.7, 40.0))
	# Kullet byttes med strøm: elmotor om bord og et ladet mateskap ved sporet.
	world.subgrid_set_block(car, Vector3i(3, 2, 2), 0)
	world.subgrid_set_block(car, Vector3i(5, 2, 2), world.find_block(M + "electric_motor"))
	check("og tilbake på strøm fra skinnene", await _until(func() -> bool: return absf(at.call() - 29.5) < 0.7, 40.0))


## Tynne vegger satt av spilleren om bord: plata står på den siden hen ser mot, og døra kan åpnes i kjøretøyet.
func _walls(car: int) -> void:
	var on := func(id: String, below: Vector3i, yaw: float) -> String:
		await _hold(M + id)
		player.yaw = yaw
		_aim(car, below)
		player._place_block(player.held_def())
		await _wait(0.6)
		return world.block_name(maxi(world.subgrid_get_block(car, below + Vector3i.UP), 0))
	var names := []
	for y in [1, 2]:
		names.append(await on.call("wagon_%s_red" % ("wall" if y == 1 else "window"), Vector3i(1, y, 4), PI))
		names.append(await on.call("wagon_%s_red" % ("wall" if y == 1 else "window"), Vector3i(2, y, 0), 0.0))
	check("veggene står i hver sin ytterkant: %s" % [names], names[0] != names[1] and names.all(func(n: String) -> bool: return n.begins_with(M + "wagon_")))
	var shut: String = await on.call("wagon_door_red", Vector3i(2, 1, 4), PI)
	var cell := Vector3i(2, 2, 4)
	_aim(car, cell)
	var action: StringName = root.get_node("Controls").action("place")
	Input.action_press(action)
	player._use_held()
	Input.action_release(action)
	await _wait(0.6)
	var now: String = world.block_name(maxi(world.subgrid_get_block(car, cell), 0))
	check("vogndøra åpnes om bord: %s -> %s" % [shut, now], shut.begins_with(M + "wagon_door_red") and now.begins_with(M + "wagon_door_red") and now != shut)


## Spilleren graver bort det som står i cella, og setter blokka oppå den under.
func _place(id: String, cell: Vector3i) -> void:
	main._host.game.containers_net.world.set_block(cell, 0)
	await _wait(0.5)
	main._host.game.containers_net.world.set_block(cell, world.find_block(id))
	await _wait(0.5)


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[args.find("--bilder") + 1] if "--bilder" in args else ""
	var worlds = root.get_node("Worlds")
	var id: String = load("res://scripts/workshop_world.gd").ensure(["base", "nordic_rails", "nordic_machines", "nordic_power", "gen"])
	worlds.selected = id
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	world = main.world
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 90.0))
	player = main.player
	await _until(func() -> bool: return player.body.on_ground and not world.is_busy(), 90.0)
	await _stand(Vector3(20, Y + 0.1, 6))
	await _until(func() -> bool: return player.body.on_ground and not world.is_busy(), 90.0)
	await _lay(Vector3(-20, Y + 0.01, 0.5), Vector3(60, Y + 0.01, 0.5))
	await _lay(Vector3(20, Y + 0.01, 0.5), Vector3(56, Y + 0.01, 18.5))
	# Mateskapet lades gjennom en 22 kV-klemme fra Nordic Power mens resten av testen går.
	for x in [39, 40, 41]:
		for y in [Y, Y + 1]:
			for z in [-6, -5]:
				if Vector3i(x, y, z) != Vector3i(40, Y + 1, -5):
					main._host.game.containers_net.world.set_block(Vector3i(x, y, z), world.find_block(M + "feeder_housing"))
	await _place(M + "feeder_cabinet", Vector3i(40, Y + 1, -5))
	await _place("nordic_power:line_terminal_22000", Vector3i(40, Y + 2, -5))
	await _place("gen:source", Vector3i(41, Y + 2, -5))
	await _stand(Vector3(10, Y + 0.1, 6))
	await _use(M + "frame_11", Vector3i(14, Y - 1, 1))
	await _use(M + "frame_7", Vector3i(4, Y - 1, 1))
	check("to vogner med to boggier hver er satt ut", world.get_subgrids().size() == 6)
	# Det lengste understellet på et spor nord-sør: boggiene skal stå under vogna.
	await _lay(Vector3(-29.5, Y + 0.01, -25.5), Vector3(-29.5, Y + 0.01, 25.5))
	await _stand(Vector3(-24, Y + 0.1, 0))
	await _use(M + "frame_15", Vector3i(-30, Y - 1, 0))
	var there: Array = world.get_subgrids().filter(func(g: Dictionary) -> bool: return absf(g["position"].x + 29.5) < 0.3 and absf(g["position"].z) < 6.0)
	check("15 lang vogn og boggier står på sporet nord-sør", there.size() == 3)
	await _use(M + "track_layer", Vector3i(-30, Y - 1, 0))
	var left := 0
	for x in range(-33, -26):
		for y in range(Y, Y + 8):
			for z in range(-9, 10):
				left += int(world.get_block(Vector3i(x, y, z)) > 0)
	check("vogna er tatt opp uten å etterlate noe (%d kjøretøy, %d blokker)" % [world.get_subgrids().size(), left], world.get_subgrids().size() == 6 and left == 0)
	await _cargo()
	await _use(M + "frame_7", Vector3i(-14, Y - 1, 1))
	var last: Array = world.get_subgrids().filter(func(g: Dictionary) -> bool: return absf(g["position"].x + 13.5) < 1.0)
	await _walls(int(last[0]["id"]) if not last.is_empty() else 0)
	await _stand(Vector3(10, Y + 0.1, 6))
	await _use(M + "drive_bogie", Vector3i(17, Y - 1, 2))
	await _shot("1_vogner", Vector3(24, Y + 6, 12), Vector3(11, Y + 1.5, 0))
	await _shot("2_boggi", Vector3(18, Y + 1.2, 5.5), Vector3(16.5, Y + 0.8, 0))
	await _shot("3_veksel", Vector3(18, Y + 9, 10), Vector3(32, Y, 3))
	await _stand(Vector3(16.5, Y + 3.2, 0.5))
	await _wait(1.0)
	check("spilleren står på dekket (y %.2f)" % player.body.pos.y, absf(player.body.pos.y - (Y + 2.3)) < 0.05 and player.body.on_ground)
	var q: Dictionary = player.query.raycast(Vector3(17.5, Y + 4, 0.5), Vector3.DOWN, 4.0, 0)
	check("strålen treffer vogna: %s" % str(q.get("block")), q.has("subgrid"))
	if q.has("subgrid"):
		# Setet settes med blikket mot nesa og klikkes på, begge deler gjennom spillerens egen kode.
		var car := int(q["subgrid"])
		var seat := Vector3i(q["block"]) + Vector3i.UP
		await _hold(M + "driver_seat")
		player.yaw = -PI / 2.0
		_aim(car, Vector3i(q["block"]))
		player._place_block(player.held_def())
		await _wait(1.0)
		check("setet vender mot nesa: %s" % world.block_name(maxi(world.subgrid_get_block(car, seat), 0)), world.subgrid_get_block(car, seat) == world.find_block(M + "driver_seat_re"))
		world.subgrid_set_block(car, Vector3i(2, 2, 2), world.find_block(M + "exhaust"))
		# I survival går toget på kull fra kassa om bord.
		var box := Vector3i(3, 2, 2)
		world.subgrid_set_block(car, box, world.find_block(M + "fuel_box"))
		await _wait(0.5)
		var game = main._host.game # kistene og spillmodusen bor på den interne serveren
		var chest = game.containers_net.containers.get_or_create(box, "chest", car)
		check("brenselkassa har 9 plasser", chest.inv.size() == 9)
		chest.inv.add("base:coal", 2)
		var me: Dictionary = game.server.players()[0]
		print("  gamemode: ", game.server.commands.run(int(me["cid"]), String(me.get("pid", "")), "gamemode survival"))
		await _wait(0.5)
		_aim(car, seat)
		var action: StringName = root.get_node("Controls").action("place")
		Input.action_press(action)
		player._use_held()
		Input.action_release(action)
		await _wait(0.6)
		var tons := func() -> int: return main.player_hud.addon_hud.element_text("nordic_rails:load").get_slice(" ", 0).to_int()
		var empty: int = tons.call()
		world.subgrid_set_block(car, Vector3i(6, 2, 1), world.find_block("base:chest"))
		await _wait(0.5)
		game.containers_net.containers.get_or_create(Vector3i(6, 2, 1), "chest", car).inv.add("base:stone", 27 * 64)
		check("klikket satte ingen blokk mot setet", world.subgrid_get_block(car, seat + Vector3i.UP) == 0)
		await _shot("4_sete", Vector3(21, Y + 5, 4), Vector3(17, Y + 3, 0.5))
		# Et signal bak toget og ett foran, satt av spilleren: grønt når ingen står på strekningen.
		var near := Vector3i(28, Y, -4) # på siden vekk fra avgreningen: signalet hører til det nærmeste sporet
		await _hold(M + "signal")
		player.target = { "hit": true, "block": near + Vector3i.DOWN, "normal": Vector3i.UP, "distance": 3.0, "point": Vector3(near) + Vector3(0.5, 0, 0.5) }
		player._place_block(player.held_def())
		await _wait(1.0)
		var name_now: String = world.block_name(maxi(world.get_block(near), 0))
		check("signalet er satt og grønt, med forsiden mot spilleren: %s" % name_now, name_now == M + "signal_rw")
		await _shot("7_signal", Vector3(25, Y + 1.5, -1.5), Vector3(28.5, Y + 0.5, -3.5))
		var x0: float = player.body.pos.x
		for i in 3:
			for f in [1.0, 0.0]:
				load("res://scripts/mod_ui.gd").answer(1, { "seat": { "forward": f, "strafe": 0.0, "jump": false, "sneak": false, "sprint": false } })
				await _wait(0.2)
		await _wait(4.0)
		var fx = main.addon_fx
		var ids: Array = fx.active_ids()
		check("hjulene og eksosen vises", ids.any(func(i: String) -> bool: return ":w" in i and fx.parts(i).size() == 2) and ids.any(func(i: String) -> bool: return ":s" in i))
		await _shot("6_hjul", player.body.pos + Vector3(3, -0.6, 6), player.body.pos + Vector3(0, -1.5, 0))
		await _wait(2.0)
		print("  spilleren har flyttet seg %.1f blokker" % (player.body.pos.x - x0))
		check("toget kjører med spilleren i setet", player.body.pos.x - x0 > 8.0)
		check("en full kiste om bord veier (%d tonn, før %d)" % [tons.call(), empty], empty > 20 and tons.call() - empty >= 8 and tons.call() - empty <= 11)
		check("motoren har brent kull fra kassa", chest.inv.count("base:coal") == 1)
		name_now = world.block_name(maxi(world.get_block(near), 0))
		check("signalet er rødt når toget har passert: %s" % name_now, name_now == M + "signal_red_rw")
		await _shot("5_kjorer", player.body.pos + Vector3(8, 5, 11), player.body.pos)
		chest.inv.add("base:coal", 5)
		await _auto(car)
	main.queue_free()
	await process_frame
	worlds.selected = ""
	worlds.delete(id)
	print("nt_spill_test: " + ("ALT OK" if failures == 0 else "%d FEIL" % failures))
	quit(1 if failures > 0 else 0)
