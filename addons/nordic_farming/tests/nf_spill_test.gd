extends SceneTree
## Nordic Farming i det ekte spillet (main.tscn, intern server, flat verden): vinduene til kverna, kjelen, røykeovnen og bikuba åpnes,
## råvarer dras inn fra sekken og blir til ferdige ting. Kjør: bash tests/kjor_godot_test.sh <terranovix-checkout> [mappe for bilder]
const P := "nordic_farming:"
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
	await _until(func() -> bool: return false, secs)


func _put(id: String, cell: Vector3i) -> void:
	server.set_block(cell, world.find_block(id))


func _machine(cell: Vector3i) -> Dictionary:
	var s = world.get_block_state(cell)
	return s.get("tnx:machine", {}) if s is Dictionary else {}


func _answer(window: String, data: Dictionary) -> void:
	data["window"] = P + window
	data["values"] = {}
	load("res://scripts/mod_ui.gd").answer(1, data)
	await _wait(0.8)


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
	await _wait(0.8)
	player.target = { "hit": true, "block": cell, "normal": Vector3i.BACK, "distance": 2.0, "point": Vector3(cell) + Vector3(0.5, 0.5, 1.0) }
	var action: StringName = root.get_node("Controls").action("place")
	Input.action_press(action)
	player._use_held()
	Input.action_release(action)
	await _until(func() -> bool: return _window()._shown != "", 4.0)
	await _wait(0.6)


## Drar en stabel fra sekken inn i råvareplassene.
func _drag(id: String, n: int) -> void:
	for i in player.inventory.slots.size():
		var s = player.inventory.slots[i]
		if s != null and s.id == id:
			await _answer("station", { "move": { "from": { "field": "bag", "slot": i + 1 }, "to": { "field": "input", "slot": 8 }, "count": n } })
			return
	check("har " + id, false)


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
	var id: String = load("res://scripts/workshop_world.gd").ensure(["base", "nordic_farming", "nordic_boats"])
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
	for i in player.inventory.slots.size():
		player.inventory.slots[i] = null
	for g in [["rye", 32], ["potato", 12], ["carrot", 9], ["turnip", 7], ["onion", 8], ["bowl", 6], ["honeycomb", 10], ["bee_swarm", 1], ["honey_cake", 2], ["beeswax", 4]]:
		player.inventory.add(P + g[0], g[1])
	player.inventory.add("base:oak_planks", 20)
	player.inventory.add("nordic_boats:cod", 5) # fisken er Nordic Boats sin (809)
	var quern := Vector3i(0, Y, 0)
	var kitchen := Vector3i(3, Y, 0)
	var smoke := Vector3i(6, Y, 0)
	var hive := Vector3i(9, Y, 0)
	_put(P + "quern", quern)
	_put(P + "kitchen", kitchen)
	_put(P + "smokehouse", smoke)
	_put(P + "beehive", hive)
	_put(P + "beeswax_candle", Vector3i(11, Y, 1))
	for x in range(7, 13):
		for z in [-1, -2]:
			_put(P + ("flax_3" if x % 2 == 0 else "pea_3"), Vector3i(x, Y, z))
			_put("base:farmland", Vector3i(x, Y - 1, z))
	await _wait(2.0)

	await _open(quern)
	check("vinduet til kverna", _window()._shown == P + "station")
	await _drag(P + "rye", 32)
	check("kverna maler", await _until(func() -> bool: return _machine(quern).get("state") == "working", 4.0))
	await _wait(1.0)
	await _shot("1_kvern")

	await _open(kitchen)
	await _shot("2_kjel_tom")
	await _answer("station", { "button": "recipes", "row": "cook_vegetable_stew" })
	for g in ["potato", "carrot", "turnip", "onion", "bowl"]:
		await _drag(P + g, 6)
	check("kjelen koker", await _until(func() -> bool: return _machine(kitchen).get("state") == "working", 4.0))
	await _wait(8.0)
	await _shot("3_kjel")

	await _open(smoke)
	await _drag("nordic_boats:cod", 5)
	await _drag("base:oak_planks", 20)
	check("røykeovnen ryker", await _until(func() -> bool: return _machine(smoke).get("state") == "working", 4.0))
	await _wait(5.0)
	await _shot("4_roykeovn")

	await _open(hive)
	check("vinduet til bikuba", _window()._shown == P + "hive")
	await _shot("5_bikube_tom")
	await _answer("hive", { "button": "swarm" })
	check("bisvermen er i kuba og ute av sekken", await _until(func() -> bool:
		return _machine(hive).get("state") == "working" and not player.inventory.slots.any(func(s) -> bool: return s != null and s.id == P + "bee_swarm"), 6.0))
	await _wait(2.0)
	await _shot("6_bikube")
	for extra in [["composter", "station", 12], ["loom", "station", 15], ["harvester", "harvester", 18], ["drying_rack", "station", 21], ["mead_barrel", "station", 24]]:
		var cell := Vector3i(extra[2], Y, 0)
		_put(P + extra[0], cell)
		await _wait(1.0)
		await _open(cell)
		check("vinduet til " + extra[0], _window()._shown == P + extra[1])
		await _shot("8_" + extra[0])
	_window().close_all()
	player.ui_open = false
	# Punkt 928: det som ligger til tørk henger på stativet, også på et dreid.
	var rack := Vector3i(21, Y, 0)
	var turned := Vector3i(23, Y, 0)
	_put(P + "drying_rack_rw", turned)
	player.inventory.add("base:apple", 6)
	player.inventory.add("base:raw_meat", 3)
	for c: Vector3i in [rack, turned]:
		await _open(c)
		# stativet har få råvareplasser: prøv dem etter tur til en tar imot
		var raw := "base:apple" if c == turned else "base:raw_meat"
		var held: int = player.inventory.count(raw)
		for slot in range(1, 9):
			for i in player.inventory.slots.size():
				var s = player.inventory.slots[i]
				if s != null and s.id == raw and player.inventory.count(raw) == held:
					await _answer("station", { "move": { "from": { "field": "bag", "slot": i + 1 }, "to": { "field": "input", "slot": slot }, "count": 3 } })
		check("tingene ligger på stativet", player.inventory.count(raw) < held)
		_window().close_all()
	player.ui_open = false
	await _wait(3.0)
	for c: Array in [[rack, Vector3(0.3, 0.1, 2.6), "9_stativ"], [turned, Vector3(-0.9, 0.1, 0.9), "9_stativ_dreid"]]:
		player.body.pos = Vector3(c[0]) + c[1]
		player.body.vel = Vector3.ZERO
		var to: Vector3 = Vector3(c[0]) + Vector3(0.5, 0.6, 0.5) - (player.body.pos + Vector3(0, 1.62, 0))
		player.yaw = atan2(-to.x, -to.z)
		player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
		await _wait(1.5)
		await _shot(c[2])
	# Punkt 806: et måltid gir en virkning (gryta gir mer helse), gjennom det ekte spisesteget. Serveren eier helsa.
	var vitals = main._host.game.vitals_net
	var lives: Array = vitals.lives.values()
	for life in lives:
		life["v"].creative = false
		life["v"].hunger = 5.0
	player.inventory.slots[0] = null
	player.inventory.add(P + "vegetable_stew", 1)
	player.selected = 0
	await _wait(3.0)
	var creative: bool = player.creative
	player.creative = false
	player.vitals.hunger = 5.0
	check("gryta blir spist", player._eat_held())
	check("gryta gir mer helse", await _until(func() -> bool: return lives[0]["v"].max_health > 21.0, 5.0))
	player.creative = creative
	# Veksten (crops.json) går i motoren: hopp fram i tid, som når en natt soves bort, til rekka er moden.
	for x in 5:
		_put("base:farmland", Vector3i(x, Y, -6))
		_put(P + "rye_1", Vector3i(x, Y + 1, -6))
	_put("base:stone", Vector3i(6, Y, -6))
	_put(P + "rye_1", Vector3i(6, Y + 1, -6))
	await _wait(1.0)
	var ripe := func() -> bool:
		return range(5).all(func(x) -> bool: return world.get_block(Vector3i(x, Y + 1, -6)) == world.find_block(P + "rye_3"))
	for i in 10:
		server.skip_time(1000.0)
		if await _until(ripe, 1.0):
			break
	check("rugen på åker blir moden", ripe.call())
	check("rug på stein vokser ikke", world.get_block(Vector3i(6, Y + 1, -6)) == world.find_block(P + "rye_1"))
	if out != "":
		for n in main.find_children("*", "CanvasLayer", true, false):
			n.visible = false
		var cam := Camera3D.new()
		root.add_child(cam)
		cam.look_at_from_position(Vector3(10.5, Y + 1.7, 3.6), Vector3(9.6, Y + 0.5, 0.0))
		cam.make_current()
		await _wait(3.0)
		await _shot("7_bikube_ute")
	main.queue_free()
	await process_frame
	worlds.selected = ""
	worlds.delete(id)
	print("nf_spill_test: " + ("ALT OK" if failures == 0 else "%d FEIL" % failures))
	quit(1 if failures > 0 else 0)
