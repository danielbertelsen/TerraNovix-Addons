extends "felles.gd"
## Måler en testverden: står på et fast sted og snur seg, flyr så en sirkel. Skriver tallene til --ut fil.json.
## Uten --ut er spillet en «bot» (flerspiller): står der spec sier og holder området rundt seg i gang til det drepes.
## spec: { "world": id (ikke ved --connect), "stand": [x,y,z], "circle": radius, "seconds": sekunder per del,
##         "settle": sekunder før målingen, "bot_stand": [x,y,z] }

const Proto := preload("res://scripts/net/net_protocol.gd")
const FrameBudget := preload("res://scripts/frame_budget.gd")
const HitchLog := preload("res://scripts/hitch_log.gd")

var replies := PackedStringArray()
var _before := {}
var _moved := {}


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[args.find("--ut") + 1] if "--ut" in args else ""
	var connected := "--connect" in args
	if not await start_game("" if connected else String(spec["world"])):
		return
	var client = main.get("net_client")
	if client != null:
		client.command_reply.connect(func(t: String) -> void: replies.append(t))
	if out == "":
		root.disable_3d = true
		cmd("tp %f %f %f" % spec["bot_stand"])
		stand(v3(spec["bot_stand"]))
		say("bot står")
		return
	var at := v3(spec["stand"])
	cmd("tp %f %f %f" % spec["stand"])
	stand(at)
	await quiet(600.0)
	await wait(float(spec.get("settle", 30.0)))
	stand(at)
	say("måler")
	cmd("simstats reset")
	await wait(1.0)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var result := { "gpu": RenderingServer.get_video_adapter_name(), "cpu": OS.get_processor_name(), "threads": OS.get_processor_count() }
	var secs := float(spec.get("seconds", 60.0))
	_before = _cars()
	result["snu"] = await measure(secs, at, 0.0)
	result["sirkel"] = await measure(secs, at, float(spec.get("circle", 40.0)))
	replies.clear()
	cmd("simstats")
	await until(func() -> bool: return not replies.is_empty(), 10.0)
	await wait(1.0)
	result["simstats"] = "\n".join(replies)
	result["vehicles"] = _before.size()
	result["vehicles_moved"] = _moved.size()
	result["vehicles_still"] = _before.keys().filter(func(id) -> bool: return not _moved.has(id)).map(func(id) -> String: return "%d %s" % [id, _before[id]])
	var w: Dictionary = world.get_stats()
	result["chunks"] = { "client": w.get("client_chunks"), "gfx": w.get("gfx_chunks"), "triangles": w.get("triangles") }
	result["memory_mb"] = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(result, "  "))
	f.close()
	say("ferdig")
	quit()


func _cars() -> Dictionary:
	var out := {}
	for g: Dictionary in world.get_subgrids():
		out[int(g["id"])] = g["position"]
	return out


## En juks-kommando slik spilleren skriver den, på intern server eller over nettet.
func cmd(line: String) -> void:
	if main.get("net_client") != null:
		main.net_client.send_dict(Proto.C_COMMAND, { "line": line })
		return
	var g = main._host.game
	var me: Dictionary = g.server.players()[0]
	replies.append(str(g.server.commands.run(int(me["cid"]), String(me.get("pid", "")), line)))


func _pct(sorted: Array, p: float) -> float:
	return 0.0 if sorted.is_empty() else sorted[mini(sorted.size() - 1, int(sorted.size() * p))]


func measure(secs: float, center: Vector3, radius: float) -> Dictionary:
	FrameBudget.reset()
	HitchLog.start(self)
	var frames: Array = []
	var server := []
	var ask := 0.0
	var t := 0.0
	var last := Time.get_ticks_usec()
	var draws := 0.0
	while t < secs:
		await process_frame
		var now := Time.get_ticks_usec()
		var dt := (now - last) / 1000000.0
		last = now
		t += dt
		frames.append(dt * 1000.0)
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var turn := TAU * t / secs
		if radius > 0.0:
			player.body.pos = center + Vector3(sin(turn) * radius, 0, (1.0 - cos(turn)) * radius)
			player.yaw = -turn - PI / 2.0
		else:
			player.body.pos = center
			player.yaw = turn
		player.body.vel = Vector3.ZERO
		ask += dt
		if ask >= 1.0:
			var now_at := _cars() # et tog som går fram og tilbake, kan være tilbake der det startet til slutt
			for id in now_at:
				if _before.has(id) and _before[id].distance_to(now_at[id]) > 1.0:
					_moved[id] = now_at[id]
		var host = main.get("_host")
		if ask >= 1.0:
			ask = 0.0
		else:
			continue
		if host != null and host.has_method("server_stats"):
			var s: Dictionary = host.server_stats()
			if not s.is_empty():
				server.append(s)
	frames.sort()
	var total := 0.0
	var over16 := 0
	var over33 := 0
	for f in frames:
		total += f
		over16 += int(f > 16.7)
		over33 += int(f > 33.3)
	var row := {
		"fps": 1000.0 * frames.size() / maxf(total, 0.001), "fps_1pct_low": 1000.0 / maxf(_pct(frames, 0.99), 0.001),
		"p50_ms": _pct(frames, 0.5), "p99_ms": _pct(frames, 0.99), "worst_ms": frames.back(), "over_16ms": over16, "over_33ms": over33,
		"frames": frames.size(), "draw_calls": draws / maxf(frames.size(), 1.0),
		"budget": FrameBudget.summary(), "hitches": HitchLog.summary(),
	}
	if not server.is_empty():
		var sum := { "fps": 0.0, "core_ms": 0.0, "gdscript_ms": 0.0, "lua_base_ms": 0.0, "lua_addons_ms": 0.0, "cpu_ms": 0.0 }
		var worst := 0.0
		for s in server:
			sum["fps"] += float(s["fps"])
			for k in sum:
				if k != "fps":
					sum[k] += float(s["budget"].get(k, 0.0))
			worst = maxf(worst, float(s["worst"]))
		for k in sum:
			sum[k] /= server.size()
		sum["worst_ms"] = worst
		row["server"] = sum
	return row
