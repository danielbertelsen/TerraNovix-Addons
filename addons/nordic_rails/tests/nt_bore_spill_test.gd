extends "nt_spill_test.gd"
## Tunnelboren (punkt 878) i det ekte spillet: gjennom en haug av stein med vann i, med en vogn bak som får steinen, gjennom en
## kiste og en ovn med noe i, og stopp når føreren går av. Kjør: TEST=nt_bore_spill_test.gd bash tests/kjor_tog_spill_test.sh <terranovix-checkout> [mappe for bilder]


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
	await _stand(Vector3(-10, Y + 0.1, 6))
	await _until(func() -> bool: return player.body.on_ground and not world.is_busy(), 90.0)
	await _lay(Vector3(-40, Y + 0.01, 0.5), Vector3(0, Y + 0.01, 0.5))
	var server = main._host.game.containers_net.world
	var put := func(cell: Vector3i, block: String) -> void: server.set_block(cell, world.find_block(block))
	for x in range(1, 30):
		for z in range(-5, 7):
			for y in range(Y, Y + 10):
				put.call(Vector3i(x, y, z), "base:iron_ore" if (x * 7 + y * 3 + z * 5) % 23 == 0 else "base:stone")
	for x in [8, 9]:
		for z in range(-2, 3):
			for y in range(Y + 2, Y + 6):
				put.call(Vector3i(x, y, z), "base:water")
	var chest_at := Vector3i(26, Y + 1, 1)
	put.call(chest_at, "base:chest")
	await _wait(1.0)
	main._host.game.containers_net.containers.get_or_create(chest_at, "chest", 0).inv.add("base:coal", 3)
	var oven_at := Vector3i(25, Y + 4, -1)
	put.call(oven_at, "base:furnace")
	await _wait(1.0)
	main._host.game.containers_net.containers.get_or_create(oven_at, "furnace", 0).inv.add("base:gold_ore", 5, 0, 0, 1)
	await _stand(Vector3(-26, Y + 0.1, 6))
	await _use(M + "frame_11", Vector3i(-32, Y - 1, 1))
	await _use(M + "tunnel_borer", Vector3i(-20, Y - 1, 1))
	var bore := 0
	var wagon := 0
	for g: Dictionary in world.get_subgrids():
		if world.subgrid_get_block(g["id"], Vector3i(6, 2, 2)) == world.find_block(M + "bore_control"):
			bore = g["id"]
		elif world.subgrid_get_block(g["id"], Vector3i(3, 1, 2)) == world.find_block(M + "deck"):
			wagon = g["id"]
	check("boren og en vogn er satt ut", bore > 0 and wagon > 0)
	var hatch := Vector3i(5, 2, 2)
	world.subgrid_set_block(wagon, hatch, world.find_block(M + "cargo_hatch"))
	await _wait(0.5)
	player.inventory.set_stack(player.selected, null)
	await _click(bore, Vector3i(0, 1, 2))
	await _click(bore, Vector3i(6, 2, 2))
	for n in main.find_children("*", "", true, false): # verkstedets egne vinduer ligger over
		if n.get_script() == load("res://ui/structure_window.gd"):
			n.close()
	player.ui_open = false
	await _wait(0.5)
	var win = main.find_children("*", "", true, false).filter(func(n) -> bool: return n.get_script() == load("res://ui/addon_window.gd"))[0]
	check("styreskapet åpner vinduet sitt", win.is_open())
	if out != "":
		for i in 6:
			await process_frame
		root.get_texture().get_image().save_png(out.path_join("3_vindu.png"))
	await _stand(player.query.vehicle_transform(bore) * Vector3(4.5, 2.05, 2.5)) # boren graver bare med noen om bord
	var ui = load("res://scripts/mod_ui.gd")
	ui.answer(1, { "window": M + "bore", "changed": "speed", "values": { "speed": "s3", "grade": "g1" } })
	ui.answer(1, { "window": M + "bore", "button": "start", "values": {} })
	ui.answer(1, { "window": M + "bore", "button": "close", "values": {}, "closed": true })
	await _shot("1_bore", Vector3(-4, Y + 4, 8), Vector3(-15, Y + 2.5, 0))
	var at := func(frame: int) -> float: return world.get_subgrids().filter(func(g: Dictionary) -> bool: return g["id"] == frame)[0]["position"].x
	check("boren graver seg inn (x %.1f)" % at.call(bore), await _until(func() -> bool: return at.call(bore) > 1.0, 60.0))
	var fx = main.addon_fx
	check("borhodet snurrer", fx.active_ids().any(func(i: String) -> bool: return ":bore" in i))
	await _shot("4_inne", Vector3(-11, Y + 6, 7), Vector3(3, Y + 3, 0.5))
	check("den graver gjennom kista og ovnen (x %.1f)" % at.call(bore), await _until(func() -> bool: return at.call(bore) > 24.0, 90.0))
	check("og de er borte", world.get_block(chest_at) == 0 and world.get_block(oven_at) == 0)
	await _stand(Vector3(-10, Y + 0.1, 6))
	await _wait(1.5)
	var left: float = at.call(bore)
	await _wait(3.0)
	check("uten noen om bord står den (x %.1f)" % left, absf(at.call(bore) - left) < 0.01)
	check("vogna følger med", absf(at.call(bore) - at.call(wagon) - 12.0) < 0.7)
	var inv = main._host.game.containers_net.containers.get_or_create(hatch, "chest", wagon).inv
	check("luka har fått %d stein og %d jernmalm" % [inv.count("base:stone"), inv.count("base:iron_ore") + inv.count("base:raw_iron")], inv.count("base:stone") > 500)
	check("innholdet fra kista og ovnen ligger i luka (%d kull, %d gullmalm)" % [inv.count("base:coal"), inv.count("base:gold_ore")], inv.count("base:coal") == 3 and inv.count("base:gold_ore") >= 5)
	var wet := 0
	for x in range(1, 22):
		for z in range(-2, 3):
			for y in range(Y, Y + 7):
				wet += int(world.get_block(Vector3i(x, y, z)) > 0)
	check("tunnelen er tom og tørr (%d blokker i den)" % wet, wet == 0)
	await _shot("5_tunnel", Vector3(-4, Y + 3, 0.5), Vector3(20, Y + 3, 0.5))
	main.queue_free()
	await process_frame
	worlds.selected = ""
	worlds.delete(id)
	print("nt_bore_spill_test: " + ("ALT OK" if failures == 0 else "%d FEIL" % failures))
	quit(1 if failures > 0 else 0)


## Høyreklikk med tom hånd på en celle om bord.
func _click(car: int, cell: Vector3i) -> void:
	_aim(car, cell)
	var action: StringName = root.get_node("Controls").action("place")
	Input.action_press(action)
	player._use_held()
	Input.action_release(action)
	await _wait(0.6)
