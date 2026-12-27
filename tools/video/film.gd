extends "bygg_film.gd"
## Filmer opptakene i en verden. --spec fil.json: {world, shots, corner, settings, stills}.
## Med --write-movie går hvert bilde rett i filmen; «FILM_SHOT navn første antall» sier hvor hvert opptak ligger i den.
## Med "stills" (mappe) tas bare ett bilde midt i hvert opptak, for prøving i skyen. "fps": true måler i stedet bildefrekvensen.
## Et opptak: {name, seconds, from, to, at, at_to, fov, hour, day, weather, steps (samme steg som når verdenen bygges),
## settle (sekunder å vente), stand, player (vis figuren), text, point, card, logo, dim,
## until ([[x, z], avstand, retning], steget «until» rett før opptaket), hud (vis spillets vinduer), screen (en skjerm fra game/ui),
## screen_scale, corner_at og text_at (flytter logoene og teksten, se overlay.gd), scroll (linjer som ruller bak kortet)}.

const Overlay := preload("overlay.gd")
var overlay: CanvasLayer
var cam: Camera3D
var _screen: CanvasLayer


func _go() -> void:
	var settings = root.get_node("Settings")
	for k in spec.get("settings", {}):
		settings.set_value(k, spec["settings"][k], false)
	root.disable_3d = true
	overlay = Overlay.new()
	root.add_child(overlay)
	overlay.setup(spec.get("corner", ""))
	overlay.visible = false
	if not await start_game(spec["world"]):
		return
	await until(func() -> bool: return not main._host.game.server.players().is_empty(), 60.0)
	cam = Camera3D.new()
	root.add_child(cam)
	cam.far = player.camera.far
	cam.near = 0.1
	var fps: Array[float] = []
	for shot: Dictionary in spec["shots"]:
		await _prepare(shot)
		if spec.has("stills"):
			await _still(shot)
		else:
			await _roll(shot, fps)
	if not fps.is_empty():
		fps.sort()
		var sum := 0.0
		for f in fps:
			sum += f
		print("FILM_FPS snitt %.0f, 1%% lav %.0f, %s %d x %d" % [sum / fps.size(), fps[fps.size() / 100],
			RenderingServer.get_video_adapter_name(), root.get_visible_rect().size.x, root.get_visible_rect().size.y])
	print("FILM_DONE")
	quit()


## Flytter spilleren dit kameraet skal (så verdenen lastes), setter tid og vær og venter på ro. Ingenting tegnes imens.
func _prepare(shot: Dictionary) -> void:
	overlay.visible = false
	if _screen != null:
		_screen.queue_free()
		_screen = null
	root.disable_3d = true
	var from := v3(shot["from"])
	var at := v3(shot["at"])
	stand(v3(shot["stand"]) if shot.has("stand") else from - (at - from).normalized() * 6.0)
	if shot.has("day"):
		main._host.game.weather.day_count = int(shot["day"])
		main.weather.day_count = int(shot["day"])
	if shot.has("hour"):
		main._host.set_hour(float(shot["hour"]))
	_cmd("weather %s 100000" % shot.get("weather", "clear"))
	await quiet(45.0)
	await _steps(shot.get("steps", []))
	if not shot.get("hud", false):
		_close()
		main.inventory_screen.close()
	if shot.has("hour"): # stegene kan ha stilt klokka (kolonien flytter inn om natta)
		main._host.set_hour(float(shot["hour"]))
	if shot.has("stand") or not shot.has("steps"):
		stand(v3(shot["stand"]) if shot.has("stand") else from - (at - from).normalized() * 6.0)
	await wait(float(shot.get("settle", 2.0)))
	await quiet(10.0)
	if shot.has("until"): # det siste før opptaket: toget er framme ved kameraet
		await _steps([["until"] + shot["until"]])
	for n in root.find_children("*", "CanvasLayer", true, false):
		if n != overlay:
			n.visible = bool(shot.get("hud", false))
	player.visible = bool(shot.get("player", false))
	var model = player.get("_model")
	if model is Node3D:
		model.visible = player.visible
	if shot.has("screen"): # en av spillets egne skjermer foran bildet
		_screen = CanvasLayer.new()
		_screen.layer = 100
		root.add_child(_screen)
		var view: Control = load(shot["screen"]).new()
		_screen.add_child(view)
		if shot.has("screen_scale"): # mindre, så logoene og teksten får plass ved siden av; skyggen bak (første barn) dekker fortsatt alt
			var k := float(shot["screen_scale"])
			_screen.scale = Vector2(k, k)
			_screen.offset = Vector2(0, root.get_visible_rect().size.y * 0.02)
			var shade: Control = view.get_child(0)
			shade.scale = Vector2.ONE / k
			shade.position = -_screen.offset / k
	cam.fov = float(shot.get("fov", 55))
	cam.make_current()


func _aim(shot: Dictionary, t: float) -> void:
	var k := smoothstep(0.0, 1.0, t)
	var from := v3(shot["from"]).lerp(v3(shot.get("to", shot["from"])), k)
	var at := v3(shot["at"]).lerp(v3(shot.get("at_to", shot["at"])), k)
	cam.look_at_from_position(from, at)
	var mark := Vector2.INF
	if shot.has("point") and not cam.is_position_behind(v3(shot["point"])):
		mark = cam.unproject_position(v3(shot["point"]))
	overlay.show_shot(shot, t * float(shot["seconds"]), mark)


func _roll(shot: Dictionary, fps: Array[float]) -> void:
	_aim(shot, 0.0)
	root.disable_3d = false
	overlay.visible = true
	for i in 30: # la bildet sette seg før opptaket teller
		await process_frame
	var seconds := float(shot["seconds"])
	var first := Engine.get_frames_drawn()
	var frames := 0
	var start := Time.get_ticks_usec()
	var last := start
	var t := 0.0
	while t < seconds:
		await process_frame
		frames += 1
		var now := Time.get_ticks_usec()
		if spec.get("fps", false):
			t = (now - start) / 1e6
			fps.append(1e6 / maxf(now - last, 1))
		else:
			t = frames / 60.0 # filmen går på 60 bilder i sekundet uansett hvor fort maskinen tegner
		last = now
		_aim(shot, minf(t / seconds, 1.0))
	print("FILM_SHOT %s %d %d" % [shot["name"], first, frames])


func _still(shot: Dictionary) -> void:
	_aim(shot, 0.5)
	root.disable_3d = false
	overlay.visible = true
	for i in int(shot.get("still_frames", 20)):
		await process_frame
	_aim(shot, 0.5)
	await process_frame
	var file: String = spec["stills"].path_join(shot["name"] + ".png")
	root.get_texture().get_image().save_png(file)
	say("bilde " + file)


func _cmd(line: String) -> void:
	var g = main._host.game
	var me: Dictionary = g.server.players()[0]
	say("/%s -> %s" % [line, g.server.commands.run(int(me["cid"]), String(me.get("pid", "")), line)])
