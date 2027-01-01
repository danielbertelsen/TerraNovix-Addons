extends SceneTree
## Nordic Maps i det ekte spillet (main.tscn, intern server, vanlig verden): minikartet, kartet på tasten, merker, lag, «vis alt» og teleport.
## Kjør: bash tests/kjor_godot_test.sh <terranovix-checkout> [mappe for bilder]
const M := "nordic_maps:"
var failures := 0
var out := ""
var main
var win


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


## Et felt i lista ved siden av kartet.
func _side(field: String) -> Control:
	return win._sides["right"]["controls"].get(field)


func _click(m: Control, at: Vector2, button: int) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = at
		e.button_index = button
		e.pressed = down
		m._gui_input(e)


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	if "--bilder" in args:
		out = args[args.find("--bilder") + 1]
		RenderingServer.render_loop_enabled = false
	var worlds = root.get_node("Worlds")
	var id: String = worlds.create("Maps", "7", { "mode": "creative", "cheats": true, "mobs_hostile": false, "day_speed": 0.0 },
		{ "enabled_folders": { "base": true, "nordic_maps": true } })
	worlds.selected = id
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	check("spilleren er laget", await _until(func() -> bool: return main.player != null, 90.0))
	await _until(func() -> bool: return main.player.body.on_ground and not main.world.is_busy(), 120.0)
	win = load("res://ui/addon_window.gd").current
	check("minikartet er på skjermen", await _until(func() -> bool: return _hud().has(M + "minimap"), 10.0))
	await _until(func() -> bool: return false, 3.0)
	await _shot("1_minikart")

	var key := InputEventKey.new()
	key.physical_keycode = KEY_M
	key.keycode = KEY_M
	key.pressed = true
	root.push_input(key)
	check("tasten åpner kartet og lista", await _until(func() -> bool: return win.control_of("map") != null and _side("layer_players") != null, 10.0))
	var m = win.control_of("map")
	await _until(func() -> bool: return false, 3.0)
	await _shot("2_kart")
	var pos: Vector3 = main.player.global_position
	var spot := Vector2(floorf(pos.x) + 40.5, floorf(pos.z) + 0.5)
	_click(m, m.to_screen(spot), MOUSE_BUTTON_RIGHT)
	check("høyreklikk lager et merke som kan få navn", await _until(func() -> bool: return _side("name") != null, 5.0))
	await _until(func() -> bool: return false, 2.0)
	await _shot("3_merke")
	main._host.game.world.get_mod_host().set_player_settings(1, { "nordic_maps": { "all_land": true } })
	check("minikartet viser alt landet", await _until(func() -> bool: return not _hud()[M + "minimap"]["node"]._def["fog"], 5.0))
	for i in 2: # kartet lukkes og åpnes igjen
		root.push_input(key)
		await _until(func() -> bool: return false, 1.0)
	check("«vis alt» tar bort tåka", await _until(func() -> bool: return win.control_of("map") != null and win.control_of("map") != m and not win.control_of("map")._def["fog"], 5.0))
	win.control_of("map")._radius = 900.0
	await _until(func() -> bool: return false, 12.0)
	await _shot("4_vis_alt")
	m = win.control_of("map")
	m._radius = 256.0
	_click(m, m.to_screen(spot), MOUSE_BUTTON_LEFT) # velger merket i det nye vinduet
	check("et klikk velger merket", await _until(func() -> bool: return _side("name") != null, 5.0))
	win._sides["right"]["box"].find_children("*", "Button", true, false).filter(func(b) -> bool: return b.text in ["Teleporter hit", "Teleport here"])[0].pressed.emit()
	check("teleport til merket", await _until(func() -> bool: return absf(main.player.global_position.x - spot.x) < 1.5, 10.0))
	check("og kartet er lukket", await _until(func() -> bool: return not win.is_open(), 5.0))
	main.queue_free()
	await process_frame
	worlds.delete(id)
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
