extends SceneTree
## Nordic Survival i det ekte spillet (main.tscn, intern server, flat slette, vinter): en natt ute uten klær, samme natt i et hus med
## ildsted, i en åpen dør, ved et bål, og til slutt i en snøstorm med og uten ullklær. Kjør: bash tests/kjor_godot_test.sh <terranovix-checkout> [mappe for bilder]
const P := "nordic_survival:"
const Y := 8 # overflaten i den flate verdenen
const FlatWorld := preload("res://scripts/flat_world.gd")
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
	server.set_block(cell, world.find_block(id) if id != "" else 0)


func _go(p: Vector3) -> void:
	player.body.pos = p
	player.body.vel = Vector3.ZERO


func _hud():
	return main.find_children("*", "", true, false).filter(func(n) -> bool: return n.get_script() == load("res://ui/addon_hud.gd"))[0]


func _bar(id: String) -> float:
	var it: Dictionary = _hud()._items.get(P + id, {})
	return float(it["def"]["value"]) if it.has("def") else -1.0


## Det stolpen sier det føles som.
func _felt() -> float:
	var it: Dictionary = _hud()._items.get(P + "warmth", {})
	return float(it["def"]["args"]["degrees"]) if it.has("def") else 999.0


func _mod(command: String, args: Array) -> void:
	main.mods.emit_command(command, PackedStringArray(args.map(func(a) -> String: return str(a))), 1)


func _shot(name: String) -> void:
	if out == "":
		return
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))


## Et bilde fra et annet sted enn øynene til spilleren, uten menyer.
func _look(name: String, from: Vector3, at: Vector3) -> void:
	if out == "":
		return
	var layers: Array = main.find_children("*", "CanvasLayer", true, false).filter(func(n) -> bool: return n.visible)
	for n in layers:
		n.visible = false
	var old: Camera3D = root.get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.look_at_from_position(from, at)
	cam.make_current()
	await _wait(2.0)
	await _shot(name)
	old.make_current()
	cam.queue_free()
	for n in layers:
		n.visible = true


## Et hus på 5 x 5 x 3 inni, av planker, med en dør på sørsiden (stengt med planker).
func _house(o: Vector3i) -> void:
	for x in range(-3, 4):
		for z in range(-3, 4):
			for y in 4:
				if y == 3 or absi(x) == 3 or absi(z) == 3:
					_put("base:oak_planks", o + Vector3i(x, y, z))


func _wear(set_name: String, names: Array) -> void:
	for i in names.size():
		player.equipment.slots[i] = load("res://scripts/inventory.gd").ItemStack.new(P + set_name + "_" + names[i]) if names[i] != "" else null
	player.equipment.changed.emit()


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[args.find("--bilder") + 1] if "--bilder" in args else ""
	var worlds = root.get_node("Worlds")
	var id: String = worlds.create("Survival", "1", { "mode": "survival", "difficulty": "normal", "cheats": true, "mobs_passive": false, "mobs_hostile": false,
		"day_speed": 0.0, "spawn": "flat", "hunger": 0.0, "natural_regen": 0.0, "seasons": { "enabled": true, "days": 1 } },
		{ "world_type": FlatWorld.FLAT_TYPE, "flat": { "layers": [{ "block": "base:stone", "count": 4 }, { "block": "base:deepstone", "count": 4 }], "biome": "base:plains" },
			"enabled_folders": { "base": true, "nordic_survival": true, "nordic_ruins": true, "survival_probe": true } })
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
	main._host.game.weather.day_count = 3
	main._host.game._clock.set_hour(2.0)
	main._host.game.weather.set_weather("base:clear", 100000.0)
	if "--bare-vindu" in args:
		await _window()
		_done(worlds, id)
		return
	if "--bare-royk" in args:
		await _smoke()
		_done(worlds, id)
		return
	await _food_and_water()
	if "--bare-mat" in args:
		await _sleep_and_heat()
		_done(worlds, id)
		return
	var house := Vector3i(40, Y, 0)
	_house(house)
	_put(P + "hearth", house + Vector3i(0, 0, -2))
	_go(Vector3(20.5, Y + 0.1, 0.5))
	await _wait(4.0)

	var night := _felt()
	check("vinternatt ute: føles som %d grader" % night, night < 0.0 and night > -25.0)
	_mod("probe_warmth", [100])
	await _wait(20.0)
	check("du blir kaldere ute (%.1f)" % _bar("warmth"), _bar("warmth") < 98.0 and _bar("warmth") > 80.0)
	await _shot("1_ute")

	_mod("probe_fuel", [house.x, house.y, house.z - 2, "base:coal", 4])
	_go(Vector3(house) + Vector3(0.5, 0.1, 1.5))
	await _wait(3.0)
	var cold := _felt()
	check("inne i kaldt hus er det lunere enn ute: %d mot %d" % [cold, night], cold > night)
	await _look("2_ildsted", Vector3(house) + Vector3(1.6, 1.7, 2.3), Vector3(house) + Vector3(0.5, 0.5, -1.5))
	var t := Time.get_ticks_msec()
	for i in 12:
		_mod("probe_air", [house.x, house.y, house.z + 1, house.x, house.y, house.z - 2])
		if await _until(func() -> bool: return _felt() > 10.0, 30.0):
			break
	check("huset er varmt innen 3 minutter (%d s)" % ((Time.get_ticks_msec() - t) / 1000), _felt() > 10.0 and Time.get_ticks_msec() - t < 180000)
	print("  inne: %d grader" % _felt())
	_mod("probe_warmth", [50])
	await _wait(10.0)
	check("du blir varm igjen inne (%.1f)" % _bar("warmth"), _bar("warmth") > 51.0)
	await _shot("2_hus")
	var warm := _felt()
	for y in 2:
		_put("", house + Vector3i(0, y, 3))
	await _wait(30.0)
	check("en åpen dør slipper varmen ut: %d etter %d" % [_felt(), warm], _felt() < warm - 2.0)

	var fire := Vector3i(20, Y, 0)
	_put(P + "campfire", fire)
	await _wait(1.0)
	_mod("probe_fuel", [fire.x, fire.y, fire.z, "base:oak_log", 8])
	_go(Vector3(fire) + Vector3(0.5, 0.1, 1.8))
	await _wait(5.0)
	check("bålet varmer: %d mot %d" % [_felt(), night], _felt() > 15.0)
	_mod("probe_warmth", [20])
	await _wait(20.0)
	check("bålet varmer deg merkbart på 20 sekunder (20 til %.1f)" % _bar("warmth"), _bar("warmth") > 32.0)
	main._host.game.weather.set_weather("base:precipitation", 100000.0)
	await _wait(4.0)
	print("  snøvær ved bålet uten ly: %d grader" % _felt())
	for x in range(-1, 2):
		for z in range(-1, 3):
			_put("base:oak_planks", fire + Vector3i(x, 3, z))
	await _wait(4.0)
	check("under et tak hjelper bålet i snøvær: %d" % _felt(), _felt() > 10.0)
	for x in range(-1, 2):
		for z in range(-1, 3):
			_put("base:air", fire + Vector3i(x, 3, z))
	main._host.game.weather.set_weather("base:clear", 100000.0)
	await _wait(2.0)
	await _look("3_baal", Vector3(fire) + Vector3(1.9, 1.4, 2.2), Vector3(fire) + Vector3(0.5, 0.2, 0.5))

	main._host.game.weather.set_weather("base:storm", 100000.0)
	_go(Vector3(0.5, Y + 0.1, 20.5))
	await _wait(20.0)
	var storm := _felt()
	_wear("wool", ["hat", "sweater", "trousers", "socks"])
	await _wait(3.0)
	check("snøstorm: %d naken, %d i ull" % [storm, _felt()], storm < night and absf(_felt() - storm - 13.0) < 3.0)
	await _shot("4_storm")
	_mod("probe_warmth", [0])
	var hp: float = player.vitals.health
	await _wait(10.0)
	check("på 0 tar du skade (%.1f av %.1f)" % [player.vitals.health, hp], player.vitals.health < hp)
	await _shot("5_fryser")
	await _sleep_and_heat()
	await _smoke()
	_done(worlds, id)


## Vinduet (punkt 929), og bålet fra Nordic Ruins som blir til et ekte bål når det brukes.
func _window() -> void:
	main._host.game._clock.set_hour(13.0)
	player.inventory.add("base:oak_log", 8)
	var pit := Vector3i(3, Y, 0)
	_put("nordic_ruins:fire_pit", pit)
	_go(Vector3(pit) + Vector3(0.5, 0.1, 2.0))
	await _wait(2.0)
	check("pyntebålet står ikke i listene", not main.items.get_def("nordic_ruins:fire_pit").listed(true) and main.items.get_def(P + "campfire").listed(true))
	player.block_used.emit("nordic_ruins:fire_pit", pit, "", 0)
	var win := func() -> Array: return main.find_children("*", "", true, false).filter(func(n) -> bool: return n.get_script() == load("res://ui/addon_window.gd") and n.is_open())
	check("pyntebålet ble et ekte bål", await _until(func() -> bool: return world.get_block(pit) == world.find_block(P + "campfire"), 5.0))
	if not await _until(func() -> bool: return not win.call().is_empty(), 5.0):
		player.block_used.emit(P + "campfire", pit, "", 0)
	check("vinduet åpnes", await _until(func() -> bool: return not win.call().is_empty(), 5.0))
	await _wait(1.0)
	await _shot("9_vindu_kaldt")
	_mod("probe_fuel", [pit.x, pit.y, pit.z, "base:oak_log", 4])
	_mod("probe_fuel", [pit.x, pit.y, pit.z, "base:stick", 6])
	_mod("probe_fuel", [pit.x, pit.y, pit.z, P + "waterskin_water", 2])
	await _wait(12.0)
	await _shot("10_vindu_koker")


## Et bål i et lukket hus ryker det fullt, en åpen dør lufter ut, og ildstedet ryker ikke.
func _smoke() -> void:
	main._host.game.weather.set_weather("base:clear", 100000.0)
	_wear("wool", ["hat", "sweater", "trousers", "socks"])
	var o := Vector3i(-40, Y, 0)
	_house(o)
	_put(P + "campfire", o + Vector3i(0, 0, -2))
	_go(Vector3(o) + Vector3(0.5, 0.1, 1.5))
	_mod("probe_warmth", [100])
	await _wait(3.0)
	_mod("probe_fuel", [o.x, o.y, o.z - 2, "base:coal", 4])
	var t := Time.get_ticks_msec()
	var smoky: bool = await _until(func() -> bool: return _bar("smoke") >= 0.0 and _bar("smoke") < 90.0, 180.0)
	check("lukket hus med bål fylles med røyk (luft %.1f etter %d s)" % [_bar("smoke"), (Time.get_ticks_msec() - t) / 1000], smoky)
	await _shot("8_royk")
	for y in 2:
		_put("", o + Vector3i(0, y, 3))
	var low := _bar("smoke")
	check("med åpen dør blir lufta frisk igjen (fra %.1f)" % low, await _until(func() -> bool: return _bar("smoke") < 0.0, 180.0))
	for y in 2:
		_put("base:oak_planks", o + Vector3i(0, y, 3))
	_put(P + "hearth", o + Vector3i(0, 0, -2))
	await _wait(2.0)
	_mod("probe_fuel", [o.x, o.y, o.z - 2, "base:coal", 4])
	await _wait(100.0)
	check("ildstedet ryker ikke inne (%.1f)" % _bar("smoke"), _bar("smoke") < 0.0)


## En natt i en seng ute om vinteren, bandasje, og en sommerdag i ull.
func _sleep_and_heat() -> void:
	_wear("wool", ["", "", "", ""])
	main._host.game.weather.day_count = 3
	main._host.game.weather.set_weather("base:clear", 100000.0)
	main._host.game._clock.set_hour(23.0)
	_go(Vector3(0.5, Y + 0.1, 40.5))
	var bed := Vector3i(2, Y, 40)
	_put("base:bed", bed)
	_mod("probe_warmth", [80])
	await _wait(4.0)
	check("før natta er det kaldt i senga (%d)" % _felt(), _felt() < 5.0)
	player.interact_requested.emit(bed, "bed", 0)
	check("du legger deg", await _until(func() -> bool: return main.sleep_ctl.sleeping, 8.0))
	check("natta er over", await _until(func() -> bool: return not main.sleep_ctl.sleeping and absf(main.day_night.hour - 6.0) < 0.3, 20.0))
	await _wait(2.0)
	check("du våkner kald (80 til %.1f) og trøtt" % _bar("warmth"), _bar("warmth") > 40.0 and _bar("warmth") < 58.0)
	await _shot("6_morgen")

	for i in player.inventory.slots.size():
		player.inventory.slots[i] = null
	player.inventory.add(P + "herb_bandage", 2)
	player.select_slot(0)
	_mod("probe_warmth", [100])
	var lives = main._host.game.vitals_net.lives[1]["v"]
	lives.health = 8.0
	await _wait(2.0)
	await _use()
	await _wait(18.0)
	check("bandasjen helbreder (8 til %.1f) og én er brukt" % player.vitals.health, absf(player.vitals.health - 16.0) < 1.1 and player.inventory.count(P + "herb_bandage") == 1)

	main._host.game.weather.day_count = 1
	main._host.game.weather.set_weather("base:clear", 100000.0)
	main._host.game._clock.set_hour(14.0)
	await _wait(3.0)
	var bare := _felt()
	check("sommerdag uten klær går fint (%d)" % bare, bare > 20.0 and _bar("heat") < 0.0)
	_wear("wool", ["hat", "sweater", "trousers", "socks"])
	_mod("probe_cool", [35])
	await _wait(8.0)
	check("i ull om sommeren blir du overopphetet (%d grader, %.1f)" % [_felt(), _bar("heat")], _felt() > 36.0 and _bar("heat") > 60.0)
	await _shot("7_hete")
	var sun := [_felt(), _bar("heat")]
	for x in range(-3, 4):
		for z in range(-3, 4):
			_put("base:oak_planks", Vector3i(x, Y + 3, 40 + z))
	await _wait(12.0)
	check("under tak kjøler du deg: %d mot %d grader, stolpen %.1f mot %.1f" % [_felt(), sun[0], _bar("heat"), sun[1]], _felt() <= 31.0 and _bar("heat") < sun[1] - 4.0)


func _done(worlds, id: String) -> void:
	main.queue_free()
	await process_frame
	worlds.selected = ""
	worlds.delete(id)
	print("survival_spill_test: " + ("ALT OK" if failures == 0 else "%d FEIL" % failures))
	quit(1 if failures > 0 else 0)


## Samme mat om igjen, og drikke fra vannet og fra flaska.
func _food_and_water() -> void:
	for i in player.inventory.slots.size():
		player.inventory.slots[i] = null
	player.inventory.add("base:bread", 3)
	player.inventory.add(P + "waterskin", 2)
	player.select_slot(0)
	await _wait(2.0)
	var filled: Array = []
	for i in 2:
		main._host.game.vitals_net.lives[1]["v"].hunger = 5.0
		await _wait(1.5)
		var before: float = player.vitals.hunger
		player._eat_held()
		await _wait(2.5)
		filled.append(player.vitals.hunger - before)
	check("det andre brødet metter mindre: %.1f og %.1f" % filled, absf(filled[0] - 6.0) < 0.3 and absf(filled[1] - 5.4) < 0.3)
	await _shot("0_mat")

	_put("base:water", Vector3i(0, Y - 1, -2))
	_go(Vector3(0.5, Y + 0.1, 0.5))
	player.yaw = 0.0
	player.pitch = -0.75
	_mod("probe_thirst", [20])
	await _wait(2.0)
	_key("drink")
	await _wait(1.5)
	check("du drikker rett fra vannet (%.1f)" % _bar("thirst"), _bar("thirst") > 40.0)
	player.select_slot(1)
	await _wait(0.5)
	await _use()
	check("flaska er fylt", player.inventory.count(P + "waterskin_water") == 1 and player.inventory.count(P + "waterskin") == 1)
	player.pitch = 0.5
	_mod("probe_thirst", [20])
	await _wait(1.5)
	_key("drink")
	await _wait(1.5)
	check("du drikker av flaska og får den tomme igjen (%.1f)" % _bar("thirst"), _bar("thirst") > 75.0 and player.inventory.count(P + "waterskin") == 2)


func _key(id: String) -> void:
	load("res://scripts/mod_ui.gd").answer(1, { "key": P + id }) # det tasten sender (addon_keys.gd)


func _use() -> void:
	var action: StringName = root.get_node("Controls").action("place")
	Input.action_press(action)
	player._use_held()
	Input.action_release(action)
	await _wait(1.5)
