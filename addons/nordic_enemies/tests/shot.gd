extends SceneTree
## Pictures of the enemies standing in a row (for looking at the models). Needs xvfb:
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --rendering-driver vulkan --path <core>/game --script tests/shot.gd -- --intern-server --ut <folder>
const P := "nordic_enemies:"
const ROWS := [["boar", "wolverine", "lynx", "muskox", "viper"], ["robber", "archer", "chief", "draug"], ["forest_troll", "mountain_troll", "robber"],
	["werewolf", "barrow_dweller", "nokken"]]
var main


func _initialize() -> void:
	process_frame.connect(_start, CONNECT_ONE_SHOT)


func _wait(secs: float) -> void:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[args.find("--ut") + 1]
	var w = root.get_node("Worlds")
	var flat = load("res://scripts/flat_world.gd")
	w.selected = w.create("ne_shot", "1", { "mode": "creative", "cheats": true, "mobs_passive": false, "mobs_hostile": true, "day_speed": 0.0, "spawn": "flat", "wind_items": false },
		{ "world_type": flat.FLAT_TYPE, "flat": { "layers": [{ "block": "base:stone", "count": 8 }], "biome": "base:plains" }, "enabled_folders": { "base": true, "nordic_enemies": true } })
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	while main.player == null or not main.player.body.on_ground or main.world.is_busy():
		await process_frame
	var sim = main._host.game.entities.sim
	sim.think_native = false
	main._host.set_hour(23.0) # trolls stay out at night
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(-0.8, -2.3, 0)
	light.light_energy = 1.2
	root.add_child(light)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.6, 0.72, 0.85)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.8
	cam.environment = env
	var i := 0
	for row in ROWS:
		for m in sim.mobs.duplicate():
			sim._remove(sim.mobs.find(m))
		var base: Vector3 = main.player.body.pos + Vector3(0, 0.1, -12)
		var spread := 2.2 if i < 2 else 4.0
		var made := []
		for k in row.size():
			var m = sim.spawn(P + row[k], base + Vector3((k - (row.size() - 1) / 2.0) * spread, 0, 0), PI * 0.8)
			made.append(m)
		var tall := 1.0 if i == 0 else (1.3 if i == 1 else 2.6)
		var back := 6.0 if i == 0 else (6.0 if i == 1 else 9.0)
		# by time, not frames: on a fast machine 30 frames are over before the client has been sent the animals
		var end := Time.get_ticks_msec() + 2000
		while Time.get_ticks_msec() < end:
			for n in made.size():
				made[n].yaw = PI * 0.78
				made[n].body.vel = Vector3.ZERO
				made[n].body.pos = base + Vector3((n - (made.size() - 1) / 2.0) * spread, 0, 0)
				made[n].intent = {}
			cam.global_position = base + Vector3(0.5, tall + 0.8, back)
			cam.look_at(base + Vector3(0, tall * 0.6, 0))
			await process_frame
		root.get_texture().get_image().save_png("%s/row%d.png" % [out, i])
		i += 1
	quit()
