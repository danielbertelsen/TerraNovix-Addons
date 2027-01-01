extends SceneTree
## Styringsluker på alle maskinene (punkt 877) i det ekte spillet: hjelperen `machines_probe` bygger dem med en signalluke i veggen eller inntil,
## ser at de står, at luka ser maskinen, og at den stopper og slipper den. Svarene står i loggen.
## Kjør: TEST=machines_spill_test bash tests/kjor_plc_test.sh <terranovix-checkout> [mappe for bilder]
const Y := 8 # overflaten i den flate verdenen
const NORTH := [1, 2, 3, 4, 5, 8, 9, 10, 25, 26, 27] # maskinene i lista som har forsiden mot nord
var failures := 0
var out := ""
var main
var player
var world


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
	await _until(func() -> bool: return false, secs if out == "" else secs * 3.0)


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
	var id: String = load("res://scripts/workshop_world.gd").ensure(["base", "nordic_ores", "nordic_machines", "nordic_logistics", "nordic_power", "nordic_oil", "nordic_rails", "nordic_farming", "nordic_nuclear", "nordic_circuits", "machines_probe"])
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
	await _until(func() -> bool: return player.body.on_ground and not world.is_busy(), 90.0)
	for n in main.find_children("*", "CanvasLayer", true, false):
		if n.get_script() == load("res://ui/structure_window.gd"):
			n._workshop = false
			n.close()

	for step in [["build", "1", "12"], ["build", "13", "24"], ["build", "25", "99"], ["look"]]:
		_probe(step)
		await _wait(5.0)
	await _pictures()
	_probe(["held"])
	await _wait(6.0)
	_probe(["free"])
	_probe(["chain"])
	await _wait(6.0)
	for step in ["fuel", "running", "generator_off", "both", "engine_off", "again"]:
		_probe([step])
		await _wait(4.0)
	for step in ["hydro", "water_on", "gate_shut", "gate_open", "turbine_held", "turbine_free"]:
		_probe([step])
		await _wait(10.0)
	main.queue_free()
	await process_frame
	worlds.selected = ""
	worlds.delete(id)
	print("machines_spill_test: " + ("ALT OK" if failures == 0 else "%d FEIL" % failures))
	quit(1 if failures > 0 else 0)


func _probe(args: Array) -> void:
	main.mods.emit_command("probe", PackedStringArray(args), 1)


func _pictures() -> void:
	if out == "":
		return
	for n in main.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	for i in 34:
		var at := Vector3((i % 7 - 3) * 14, Y + 1, -12 - i / 7 * 14)
		player.body.pos = at + Vector3(6.5, 3, 7)
		var side := -1.0 if i + 1 in NORTH else 1.0
		cam.look_at_from_position(at + Vector3(4.0, 3.5, 6.5 * side), at + Vector3(0.5, 0.8, 0))
		await _wait(0.5)
		await _shot("%02d" % (i + 1))
