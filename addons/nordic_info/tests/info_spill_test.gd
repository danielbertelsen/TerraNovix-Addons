extends SceneTree
## Nordic Info i det ekte spillet (main.tscn, intern server, vanlig verden): panelet med linjene, spilletiden, forurensing og F3 / Shift+F3.
## Kjør: bash tests/kjor_godot_test.sh <terranovix-checkout> [mappe for bilder]
const M := "nordic_info:"
var failures := 0
var out := ""
var main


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


func _shot(name: String) -> void:
	if out == "":
		return
	RenderingServer.render_loop_enabled = true # (av mens testen venter: programvaretegning er treg)
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	RenderingServer.render_loop_enabled = false


func _hud() -> Dictionary:
	return load("res://ui/addon_hud.gd").current._items


func _text(id: String) -> String:
	return load("res://ui/addon_hud.gd").current.element_text(M + id)


func _f3(shift: bool) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_F3
	key.physical_keycode = KEY_F3
	key.shift_pressed = shift
	key.pressed = true
	root.push_input(key)


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	if "--bilder" in args:
		out = args[args.find("--bilder") + 1]
		RenderingServer.render_loop_enabled = false
	var worlds = root.get_node("Worlds")
	var id: String = worlds.create("Info", "7", { "mode": "creative", "cheats": true, "mobs_hostile": false, "day_speed": 0.0 },
		{ "enabled_folders": { "base": true, "nordic_info": true } })
	worlds.selected = id
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 90.0))
	await _until(func() -> bool: return main.player.body.on_ground and not main.world.is_busy(), 120.0)
	check("panelet er på skjermen", await _until(func() -> bool: return _hud().has(M + "temperature"), 20.0))
	for line in ["position", "biome", "played", "weather", "temperature"]:
		print("       ", line, ": ", _text(line))
		check("linja «%s» har tekst uten nøkler eller hull" % line, _text(line) != "" and not "{" in _text(line) and not "biome." in _text(line) and not "weather." in _text(line) and not "mod.nordic" in _text(line))
	check("linjene står i en felles ramme", load("res://ui/addon_hud.gd").current._boxes["top_left"].get_node_or_null("Panel/Rows") != null)
	check("ingen forurensingslinje der det er rent", not _hud().has(M + "pollution"))
	await _until(func() -> bool: return false, 3.0)
	await _shot("1_panel")
	check("ingen romlinje ute", not _hud().has(M + "room"))
	var server = main._host.game.containers_net.world
	var at: Vector3 = main.player.global_position
	var o := Vector3i(floori(at.x) - 2, floori(at.y + 0.2) - 1, floori(at.z) - 2)
	var put := func(cell: Vector3i, id2: String) -> void:
		server.set_block(cell, main.world.find_block(id2) if id2 != "" else 0)
	for x in 5:
		for z in 5:
			for y in 5:
				put.call(o + Vector3i(x, y, z), "base:oak_planks" if x in [0, 4] or z in [0, 4] or y in [0, 4] else "")
	check("tett rom: godkjent", await _until(func() -> bool: return _hud().has(M + "room") and _text("room") in ["Godkjent rom", "Approved room"], 40.0))
	await _shot("4_rom")
	put.call(o + Vector3i(2, 2, 0), "")
	check("hull i veggen: ikke lenger godkjent", await _until(func() -> bool: return _text("room") not in ["Godkjent rom", "Approved room"], 40.0))
	print("       rom etter hull: ", _text("room"))
	main.overlay.toggle_info(false) if main.hud.visible else null
	_f3(false)
	check("F3 viser den korte teksten", await _until(func() -> bool: return main.hud.visible and "FPS" in main.hud.text, 5.0))
	print(main.hud.text)
	check("kort: få linjer, med versjon", main.hud.text.split("\n").size() <= 5 and "Core " in main.hud.text)
	await _until(func() -> bool: return false, 2.0)
	await _shot("2_f3")
	_f3(true)
	check("Shift+F3 viser alt", await _until(func() -> bool: return main.hud.visible and main.hud.text.split("\n").size() > 8, 5.0))
	await _until(func() -> bool: return false, 2.0)
	await _shot("3_shift_f3")
	_f3(true)
	check("Shift+F3 igjen skjuler", await _until(func() -> bool: return not main.hud.visible, 5.0))
	main.queue_free()
	await process_frame
	worlds.delete(id)
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
