extends SceneTree
## Skorstein og filter i det ekte spillet (main.tscn, intern server, flat verden): sot i filteret, maska og luftmåleren fra Nordic Survival, og
## trinnene på skjermen til spilleren. Tallene prøves i chimney_test.cpp. Kjør: bash tests/kjor_godot_test.sh <terranovix-checkout> [mappe for bilder]
const P := "nordic_machines:"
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


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[args.find("--bilder") + 1] if "--bilder" in args else ""
	var worlds = root.get_node("Worlds")
	var id: String = load("res://scripts/workshop_world.gd").ensure(["base", "nordic_machines", "nordic_survival", "chimney_probe"])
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
	for item: String in ["nordic_machines:chimney", "nordic_machines:chimney_filter", "nordic_machines:soot_pile", "nordic_survival:mask", "nordic_survival:air_meter"]:
		check("gjenstanden %s finnes" % item, player.registry.has_item(item))
	var foot := Vector3i(0, Y, 0)
	_put("base:furnace", foot + Vector3i(-1, 0, 0))
	for y in 6:
		_put(P + ("chimney_filter" if y == 3 else "chimney"), foot + Vector3i(0, y, 0))
	await _stand(Vector3(0.5, Y + 0.1, 4.5))
	_probe("soot", foot + Vector3i(0, 3, 0), 5)
	var filter := foot + Vector3i(0, 3, 0)
	check("filteret er en maskin med sot i", await _until(func() -> bool: return _state(filter, "tnx:machine_buffers").get("b0", 0) == 5, 5.0))
	await _shot("1_skorstein", Vector3(4, Y + 4, 6), Vector3(0, Y + 3, 0))
	check("ingen linje i frisk luft", not _hud())
	_probe("emit", Vector3i(0, Y, 4), 1500)
	check("spilleren ser trinnet på skjermen", await _until(_hud, 10.0))
	if out != "":
		await _wait(1.0)
		root.get_texture().get_image().save_png(out.path_join("2_skjerm.png"))
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)


func _probe(what: String, cell: Vector3i, n: float) -> void:
	main.mods.emit_command("probe", PackedStringArray([what, str(cell.x), str(cell.y), str(cell.z), str(n)]), 1)


func _hud() -> bool:
	for l in main.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and ("air" in l.text.to_lower() or "luft" in l.text.to_lower()):
			return true
	return false
