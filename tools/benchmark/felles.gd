extends SceneTree
## Felles for bygg.gd og maal.gd: argumenter, venting og start av spillet på en verden.

var main
var world
var player
var spec := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	spec = JSON.parse_string(FileAccess.get_file_as_string(args[args.find("--spec") + 1]))
	process_frame.connect(_go, CONNECT_ONE_SHOT)


func _go() -> void:
	pass


func say(text: String) -> void:
	print("[bench %.0f s] %s" % [Time.get_ticks_msec() / 1000.0, text])


func fail(text: String) -> void:
	say("FEIL: " + text)
	quit(1)


func until(test: Callable, secs: float) -> bool:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		if test.call():
			return true
		await process_frame
	return test.call()


func wait(secs: float) -> void:
	await until(func() -> bool: return false, secs)


func v3(a) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func v3i(a) -> Vector3i:
	return Vector3i(int(a[0]), int(a[1]), int(a[2]))


## Venter til verdenen ikke har lastet eller bygd noe på tre sekunder.
func quiet(secs := 120.0) -> void:
	var still := Time.get_ticks_msec()
	var end := still + int(secs * 1000.0)
	while Time.get_ticks_msec() < end and Time.get_ticks_msec() - still < 3000:
		await process_frame
		if world.is_busy() or int(world.get_stats()["upload_queue"]) > 0:
			still = Time.get_ticks_msec()


## Starter spillet. Med `--connect` på kommandolinjen kobler det til en server, ellers åpnes verdenen `world_id`.
func start_game(world_id := "") -> bool:
	if world_id != "":
		root.get_node("Worlds").selected = world_id
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	if not await until(func() -> bool: return main.player != null, 600.0):
		fail("spilleren ble aldri laget")
		return false
	world = main.world
	player = main.player
	return true


func stand(at: Vector3) -> void:
	player.body.flying = true
	player.body.noclip = true
	player.body.pos = at
	player.body.vel = Vector3.ZERO
