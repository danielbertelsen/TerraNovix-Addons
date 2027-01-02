extends SceneTree
## Nordic Villages i det ekte spillet (main.tscn, intern server, base:regions): beboerne kommer når spilleren er i landsbyen, er på
## jobb om dagen, ligger i senga om natta, handler, og kistene har loot. Kjør: bash tests/kjor_godot_test.sh <terranovix-checkout> [mappe for bilder]
const P := "nordic_villages:"
var failures := 0
var out := ""
var main
var player
var world
var game
var npcs
var centre := Vector3.ZERO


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


func _people() -> Array:
	return npcs.npcs.values().filter(func(n) -> bool: return String(n["id"]).begins_with(P) and n["mob"] != null)


func _moved(before: Dictionary) -> int:
	return _people().filter(func(n) -> bool: return before.has(n["id"]) and before[n["id"]].distance_to(n["mob"].body.pos) > 1.0).size()


func _places() -> Dictionary:
	var d := {}
	for n in _people():
		d[n["id"]] = n["mob"].body.pos
	return d


func _lying() -> Array:
	return _people().filter(func(n) -> bool: return String(n["mob"].clip.get("clip", "")) == "lie")


func _shot(name: String, from: Vector3, at: Vector3, fov := 60.0) -> void:
	if out == "":
		return
	root.disable_3d = false
	for n in root.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.far = 600.0
	cam.near = 0.05
	cam.fov = fov
	cam.look_at_from_position(from, at)
	cam.make_current()
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	cam.queue_free()
	root.disable_3d = true


func _window():
	for n in main.find_children("*", "", true, false):
		if n.get_script() == load("res://ui/addon_window.gd"):
			return n
	return null


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[args.find("--bilder") + 1] if "--bilder" in args else ""
	var extra: Array = String(args[args.find("--addons") + 1]).split(",", false) if "--addons" in args else []
	var worlds = root.get_node("Worlds")
	var on := {}
	for m in ["base", "nordic_villages", "nv_probe"] + extra:
		on[m] = true
	var id: String = worlds.create("NV-test", "3", { "mode": "creative", "cheats": true, "mobs_passive": false, "mobs_hostile": false, "day_speed": 0.0, "noclip": true },
		{ "enabled_folders": on, "world_type": "base:regions" })
	worlds.selected = id
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	world = main.world
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 200.0))
	if main.player == null:
		quit(1)
		return
	player = main.player
	game = main._host.game
	npcs = game.entities.npcs
	root.disable_3d = out != ""
	player.body.flying = true
	player.body.noclip = true
	main._host.set_hour(9.5)
	var from: Vector3 = player.body.pos
	check("spilleren er satt ved landsbyen", await _until(func() -> bool: return player.body.pos.distance_to(from) > 60.0, 60.0))
	centre = player.body.pos - Vector3(0, 30, 0)
	player.body.vel = Vector3.ZERO
	check("beboerne kommer", await _until(func() -> bool: return _people().size() >= 6, 90.0))
	await _wait(12.0)
	var there := _people()
	print("  beboere: ", there.size(), " ", there.map(func(n) -> String: return n["name"] + " " + String(n["type"]).get_slice(":", 1)))
	var first := _places()
	await _wait(15.0)
	print("  gikk på 15 s: ", _moved(first))
	check("noen går rundt", _moved(first) >= 2)
	if out != "":
		await _until(func() -> bool: return not world.is_busy(), 60.0)
		await _shot("1_ovenfra", centre + Vector3(45, 40, 45), centre)
		await _shot("2_torget", centre + Vector3(12, 5, 12), centre + Vector3(0, 1, 0))
		var i := 0
		for n in there.slice(0, 5):
			i += 1
			var p: Vector3 = n["mob"].body.pos
			await _shot("3_beboer_%d" % i, p + Vector3(1.6, 1.8, 1.6), p + Vector3(0, 1.1, 0))

	# Høyreklikk: vinduet til en som handler, og et kjøp for kobberbarrer
	var seller = null
	for n in there:
		if String(n["type"]).contains("farmer") or String(n["type"]).contains("trader"):
			seller = n
	check("en bonde eller kjøpmann bor her", seller != null)
	if seller != null:
		for i in player.inventory.slots.size():
			player.inventory.slots[i] = null
		player.inventory.add("base:copper_ingot", 20)
		player.body.pos = seller["mob"].body.pos + Vector3(1.0, 0.5, 0)
		await _wait(1.0)
		game.mod_bridge.mob_used(1, seller["mob"], "", 0)
		check("handelsvinduet åpnes", await _until(func() -> bool: return _window()._shown == P + "trade", 5.0))
		if out != "":
			for n in root.find_children("*", "CanvasLayer", true, false):
				n.visible = true
			await _wait(0.5)
			root.get_texture().get_image().save_png(out.path_join("4_handel.png"))
		load("res://scripts/mod_ui.gd").answer(1, { "window": P + "trade", "button": "sells", "row": "1", "values": {} })
		check("kjøpet går", await _until(func() -> bool: return player.inventory.count("base:copper_ingot") < 20, 6.0))
		_window().close_all()
		player.ui_open = false
		# Den du snakker med, står stille og ser på deg (punkt 924), også når du går rundt.
		var talker = seller["mob"]
		var stood: Vector3 = talker.body.pos
		var looks := func() -> bool:
			var d: Vector3 = player.body.pos - talker.body.pos
			return absf(angle_difference(talker.yaw, atan2(-d.x, -d.z))) < 0.4
		player.body.pos = stood + Vector3(-1.5, 0.5, 1.0)
		await _wait(6.0)
		check("den som snakker står stille", talker.body.pos.distance_to(stood) < 0.8)
		check("og ser på deg", looks.call())
		player.body.pos = centre + Vector3(0, 30, 0)

	# Kistene i husene: loot første gang de åpnes. Senger og ovner står der.
	var found := {}
	var with_loot := 0
	var server = game.containers_net.world
	for x in range(-50, 51):
		for z in range(-50, 51):
			for y in range(-6, 14):
				var cell := Vector3i(centre.floor()) + Vector3i(x, y, z)
				var b: String = server.block_name(server.net_block(cell, 0))
				if b.begins_with("base:chest"):
					found["kister"] = int(found.get("kister", 0)) + 1
					with_loot += int(game.containers_net.containers.get_or_create(cell, "chest", 0).inv.slots.any(func(q) -> bool: return q != null))
				elif b.begins_with("base:furnace"):
					found["ovner"] = int(found.get("ovner", 0)) + 1
				elif b.begins_with("base:bed_h"):
					found["senger"] = int(found.get("senger", 0)) + 1
	print("  i husene: ", found, ", kister med loot ", with_loot)
	check("kister, ovner og senger", int(found.get("kister", 0)) >= 6 and int(found.get("ovner", 0)) >= 4 and int(found.get("senger", 0)) >= 6)
	check("alle kistene har loot", with_loot == int(found.get("kister", 0)))

	# Den som dør, er borte (en ny flytter inn etter tre dager)
	var dead: String = there.back()["id"]
	game.entities.sim.damage(there.back()["mob"], 100.0, centre)
	check("den døde blir borte", await _until(func() -> bool: return not npcs.npcs.has(dead), 10.0))
	await _wait(5.0)
	check("og kommer ikke igjen samme dag", not npcs.npcs.has(dead))
	there.pop_back()

	main._host.set_hour(23.5)
	var guards: int = there.filter(func(n) -> bool: return String(n["type"]).contains("guard")).size()
	check("alle (uten vakta) ligger i senga", await _until(func() -> bool: return _lying().size() >= _people().size() - guards, 120.0))
	for n in _people():
		var m = n["mob"]
		print("  ", n["type"], " ", m.body.pos, " ", m.clip.get("clip", "oppe"), " yaw ", snappedf(m.yaw, 0.01), " under: ", world.block_name(world.net_block(Vector3i((m.body.pos - Vector3(0, 0.1, 0)).floor()), 0)))
	var head_of := func(m) -> Vector3i: return Vector3i((m.body.pos + Vector3(sin(m.yaw), 0.1, cos(m.yaw))).floor())
	var on_pillow := _lying().filter(func(n) -> bool: return world.block_name(world.net_block(head_of.call(n["mob"]), 0)).begins_with("base:bed_h"))
	check("hodet ligger mot hodeenden av senga (%d av %d)" % [on_pillow.size(), _lying().size()], on_pillow.size() == _lying().size())
	# Uten seng legger man seg ikke på gulvet: hodeblokka og foten brytes, og den som lå der står opp og blir hjemme.
	var robbed: Dictionary = _lying()[0]
	var head: Vector3i = head_of.call(robbed["mob"])
	var foot := Vector3i((robbed["mob"].body.pos + Vector3(0, 0.1, 0)).floor())
	world.set_block(head, 0)
	world.set_block(foot, 0)
	check("uten seng står hen opp", await _until(func() -> bool: return not _lying().any(func(n) -> bool: return n["id"] == robbed["id"]), 20.0))
	await _wait(10.0)
	check("og legger seg ikke igjen", not _lying().any(func(n) -> bool: return n["id"] == robbed["id"]))
	if out != "":
		await _wait(2.0)
		var i := 0
		for n in _lying().slice(0, 4):
			i += 1
			var p: Vector3 = n["mob"].body.pos
			await _shot("5_senga_%d" % i, p + Vector3(0.9, 1.9, 0.9), p, 80.0)
		await _shot("6_natt", centre + Vector3(25, 12, 25), centre)
	main._host.set_hour(8.0)
	check("alle står opp", await _until(func() -> bool: return _lying().is_empty(), 20.0))

	player.body.pos = centre + Vector3(400, 60, 0)
	check("beboerne er borte når ingen er der", await _until(func() -> bool: return npcs.npcs.keys().filter(func(k) -> bool: return String(k).begins_with(P)).is_empty(), 30.0))
	main.queue_free()
	await process_frame
	worlds.selected = ""
	worlds.delete(id)
	print("nv_spill_test: " + ("ALT OK" if failures == 0 else "%d FEIL" % failures))
	quit(1 if failures > 0 else 0)
