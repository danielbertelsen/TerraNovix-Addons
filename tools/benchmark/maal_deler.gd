extends "felles.gd"
## Deler opp hva bildetiden går til (punkt 771): hver effekt av for seg fra faste kameraer, og flyturer med én linje per bilde.
## Kjøres av deler.py. --spec fil.json --ut mappe. «passes» i spec-en gir GPU- og CPU-tid per tegnepass (deler.py svarer da som Godots feilsøker).
## I mappa: resultat.json, ett bilde per kamera og variant, og en CSV per flytur (kolonnene står i HEAD).

const Proto := preload("res://scripts/net/net_protocol.gd")
const FrameBudget := preload("res://scripts/frame_budget.gd")
const PIPES := [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE,
	Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]
const HEAD := "t_ms,ms,prosess,core,opplasting,gdscript,lua_base,lua_addons,tegning,tegnetraad_cpu,gpu,tegnekall,noder,nye_shadere,x,z,hendelse,tikk,opplastinger,frigjort,frigjoring,fjern_venter,skript"

var out := ""
var replies := PackedStringArray()
var result := { "effekter": [], "turer": [] }
# flytur
var rows := PackedStringArray()
var recording := false
var event := ""
var t0 := 0
var last_us := 0
var pre_us := 0
var draw_ms := 0.0
var times := []
var probes := {}      # skript -> µs i bildet
var probe_sum := {}
var mark_us := 0
var pipes_before := 0


## Først i hvert bilde, rett etter FrameBudget: FrameBudget.last er da bildet som nettopp ble ferdig.
class Clock extends Node:
	var tool
	func _process(_d: float) -> void: tool.tick()
	func _physics_process(_d: float) -> void: tool.mark_us = Time.get_ticks_usec()


class Probe extends Node:
	var tool
	var label: String
	func _process(_d: float) -> void: tool.mark(label)
	func _physics_process(_d: float) -> void: tool.mark(label)


## Venter til landet er lastet, også det fjerne. Tegner ikke imens: da laster det fortere.
func quiet(secs := 120.0) -> void:
	root.disable_3d = true
	await _still_world(secs)
	root.disable_3d = false


func _still_world(secs: float) -> void:
	var still := Time.get_ticks_msec(); var end := still + int(secs * 1000.0); var had := -1
	while Time.get_ticks_msec() < end:
		await process_frame
		var w: Dictionary = world.get_stats()
		# I en levende by meshes det alltid litt (dører, tog, maskiner), så is_busy blir aldri ferdig: se etter nytt land og kø
		if int(w["client_chunks"]) != had or int(w["mesh_in_flight"]) > 8 or int(w["upload_queue"]) > 4 or int(world.get_far_stats()["waiting"]) > 0:
			still = Time.get_ticks_msec(); had = int(w["client_chunks"])
		elif Time.get_ticks_msec() - still > 3000: return
	say("OBS: ikke i ro etter %d s" % secs)


func cmd(line: String) -> void:
	main.net_client.send_dict(Proto.C_COMMAND, { "line": line })


func _go() -> void:
	out = OS.get_cmdline_user_args()[OS.get_cmdline_user_args().find("--ut") + 1]
	var S = root.get_node("Settings"); var worlds = root.get_node("Worlds")
	S.set_value("own_server_process", true, false)
	for k in spec.get("settings", {}): S.set_value(k, spec["settings"][k], false)
	var id := String(spec.get("world", ""))
	if spec.has("create"):
		var c: Dictionary = spec["create"]; var mods := {"base": true} # base ligger i spillet, ikke i user://mods
		for m in DirAccess.get_directories_at("user://mods"): mods[m] = true
		id = worlds.create("Deler", str(int(c["seed"])), c["rules"], { "enabled_folders": mods, "world_type": "base:regions" })
	if not await start_game(id): return
	await until(func(): return get_nodes_in_group("loading_screen").is_empty(), 600.0)
	main.net_client.command_reply.connect(func(t: String) -> void: replies.append(t))
	var size := Vector2i(spec["size"][0], spec["size"][1])
	root.borderless = true # ellers får ikke et 4K-vindu plass på en 4K-skjerm
	root.size = size
	await wait(1.0)
	if root.size != size:
		fail("vinduet er %s, ikke %s" % [root.size, size]); return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	result.merge({ "navn": spec.get("name", ""), "gpu": RenderingServer.get_video_adapter_name(), "cpu": OS.get_processor_name(), "godot": Engine.get_version_info()["string"],
		"piksler": [root.size.x, root.size.y], "egen_server": "pid" in main._host and main._host.pid > 0, "addons": Array(DirAccess.get_directories_at("user://mods")), "innstillinger": S.values.duplicate() })
	say("vindu %s, %s" % [root.size, result["gpu"]])
	if spec.has("stand"): await go_to(v3(spec["stand"]))
	else: spec["stand"] = [player.body.pos.x, player.body.pos.y + 40.0, player.body.pos.z]; await go_to(v3(spec["stand"]))
	cmd("weather clear 1000000"); cmd("time set %s" % spec.get("hour", 13))
	await wait(2.0); await quiet(300.0)
	if spec.get("passes", false): EngineDebugger.profiler_enable("visual", true)
	if spec.has("shots"): await _effects()
	for f in spec.get("flights", []): await _flight(f)
	var file := FileAccess.open(out.path_join("resultat.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(result, " ")); file.close()
	say("FERDIG"); quit()


func go_to(at: Vector3) -> void:
	cmd("tp %f %f %f" % [at.x, at.y, at.z])
	stand(at)
	await wait(1.0)
	stand(at)


# --- Effektene, stillestående ---

func _effects() -> void:
	var S = root.get_node("Settings")
	var base := {}
	for v in spec["variants"]:
		for k in v.get("set", {}): base[k] = S.get_value(k)
	for s in spec["shots"]:
		if s.get("forest", false) and not await _forest(s): continue
		if s.has("lake") and not await _lake(s): continue
		await go_to(v3(s["from"])); cmd("time set %s" % s.get("hour", 13)); await wait(1.0); await quiet()
		var cam := Camera3D.new(); root.add_child(cam)
		cam.far = player.camera.far; cam.near = player.camera.near; cam.fov = float(s.get("fov", 75))
		cam.look_at_from_position(v3(s["from"]), v3(s["at"])); cam.make_current()
		await wait(5.0) # skjermkortprogrammene for dette bildet blir ferdige
		var first := {}; var weather := "clear"
		for round_no in int(spec.get("rounds", 2)):
			var order: Array = spec["variants"].duplicate()
			if round_no % 2 == 1: # motsatt vei, og bare det som skilte seg fra grunnoppsettet. Resten er støy
				order.reverse()
				if not spec.get("all_rounds", false): order = order.filter(func(v): return absf(first[v["name"]] / maxf(first[spec["variants"][0]["name"]], 0.001) - 1.0) > 0.02 or v == spec["variants"][0])
			for v in order:
				_restore_code()
				var sky := String(v.get("weather", "clear"))
				if sky != weather:
					weather = sky; cmd("weather %s 1000000" % sky)
					await wait(45.0) # været tones inn
				for k in base: # alltid tilbake til grunnoppsettet først
					var want = v.get("set", {}).get(k, base[k])
					if S.get_value(k) != want: S.set_value(k, want, false)
				for c in v.get("code", []): _change_code(c)
				for line in v.get("run", []): _run(line)
				await wait(1.5)
				if v.get("reload", false):
					await quiet()
					await wait(1.0) # quiet() slår 3D av. Uten ventingen blir bildet tomt
				if v.get("no_3d", false): root.disable_3d = true
				if round_no == 0: # også et bilde per variant, så vi ser at effekten virkelig ble slått av
					root.get_texture().get_image().save_jpg(out.path_join("%s_%s.jpg" % [s["tag"], v["name"]]), 0.85)
					if spec.get("moving", false): await _moving(cam, out.path_join("%s_%s_bevegelse.png" % [s["tag"], v["name"]]))
				await wait(0.3)
				var row := await _still(float(spec.get("seconds", 4.0)))
				root.disable_3d = false
				for line in v.get("undo", []): _run(line)
				if round_no == 0: first[v["name"]] = row["gpu_p50"]
				row.merge({ "sted": s["tag"], "variant": v["name"], "runde": round_no + 1 })
				result["effekter"].append(row)
				print("MAALT ", JSON.stringify(row))
		cmd("weather clear 1000000")
		_restore_code()
		for k in base: S.set_value(k, base[k], false)
		cam.queue_free(); player.camera.make_current()


## Finner åpent og dypt vann nærmest «stand» og setter kameraet s["lake"] blokker over (eller under) flata.
func _lake(s: Dictionary) -> bool:
	for n in 24:
		var hit := _find_lake(v3(spec["stand"]))
		if hit.is_empty(): break
		var at: Vector3 = hit["at"]; var dir: Vector3 = hit["dir"]
		await go_to(at + Vector3(0, 20, 0)); await quiet()
		# get_terrain_info på klienten kan ta feil, så se etter ekte vann: samme blokk i flata, 3 blokker ned og 40 blokker fram
		var wet: int = world.get_block(Vector3i(at.floor()) - Vector3i(0, 1, 0)); var ahead := Vector3i((at + dir * 40.0).floor())
		if wet > 0 and world.get_block(Vector3i(at.floor())) == 0 and world.get_block(Vector3i(at.floor()) - Vector3i(0, 4, 0)) == wet and world.get_block(ahead - Vector3i(0, 1, 0)) == wet:
			s["from"] = [at.x, at.y + float(s["lake"]), at.z]
			s["at"] = [at.x + dir.x * 80, at.y + (0.0 if s["lake"] > 0 else -4.0), at.z + dir.z * 80]
			say("vann ved %s" % [s["from"]])
			return true
		say("ikke vann ved %s, leter videre" % at)
		_dry.append(at)
	say("FEIL: fant ikke vann")
	return false


var _dry := [] # innsjøer som finnes på kartet til klienten, men ikke i verdenen


func _find_lake(from: Vector3) -> Dictionary:
	for radius in range(0, 8000, 50):
		for i in 24:
			var dir := Vector3(1, 0, 0).rotated(Vector3.UP, TAU * i / 24.0)
			var at := (from + dir * radius).floor() + Vector3(0.5, 0, 0.5)
			at.y = int(world.get_terrain_info(int(at.x), int(at.z))["water"])
			var ok := at.y > 0 and not _dry.any(func(d): return at.distance_to(d) < 700.0)
			for n in 7: # 90 blokker vann foran kameraet, i samme høyde
				var t: Dictionary = world.get_terrain_info(floori(at.x + dir.x * 15 * n), floori(at.z + dir.z * 15 * n))
				ok = ok and int(t["water"]) == int(at.y) and at.y - int(t["height"]) >= (6 if n < 3 else 1)
			if ok: return {"at": at, "dir": dir}
	return {}


## Finner tett skog nærmest «stand», og setter kameraet lavt mellom trærne.
func _forest(s: Dictionary) -> bool:
	var from := v3(spec["stand"])
	for radius in range(200, 6000, 50):
		for i in 24:
			var at := from + Vector3(radius, 0, 0).rotated(Vector3.UP, TAU * i / 24.0)
			var ok := true
			for d in [Vector2i.ZERO, Vector2i(60, 24), Vector2i(-40, 0), Vector2i(0, -40)]:
				var t: Dictionary = world.get_terrain_info(int(at.x) + d.x, int(at.z) + d.y)
				ok = ok and "forest" in String(t["biome"]) and int(t["water"]) <= int(t["height"])
			if not ok: continue
			await go_to(Vector3(at.x, float(world.get_terrain_info(int(at.x), int(at.z))["height"]) + 30.0, at.z)); await quiet()
			for n in 200: # et sted med luft foran øynene
				var x := int(at.x) + n % 20; var z := int(at.z) + n / 20
				var h := int(world.get_terrain_info(x, z)["height"])
				var open := true
				for k in 6: open = open and world.get_block(Vector3i(x + k, h + 3, z + k / 3)) == 0
				if not open: continue
				s["from"] = [x + 0.5, h + 3.4, z + 0.5]; s["at"] = [x + 30.5, h + 5.0, z + 12.5]
				say("skog ved %s" % [s["from"]])
				return true
	say("FEIL: fant ingen skog")
	return false


var _changed := {} # materiale -> shaderen det hadde


func _material(target: String) -> ShaderMaterial:
	return main.day_night._sky_mat if target == "sky" else world.get(target + "_material" if target != "block" else "material")


## [materiale, gammel tekst, ny tekst]: samme shader med én ting tatt ut, også når teksten står i en fil den tar inn.
func _change_code(c: Array) -> void:
	var mat := _material(c[0])
	var code: String = mat.shader.code
	var at := code.find("#include \"")
	while at >= 0:
		var file := code.substr(at + 10, code.find("\"", at + 10) - at - 10)
		code = code.replace("#include \"%s\"" % file, load(file).code)
		at = code.find("#include \"")
	code = code.replace("\r\n", "\n") # git på Windows
	if not code.contains(c[1]):
		say("FEIL: fant ikke «%s» i shaderen %s" % [c[1], c[0]]); return
	if not _changed.has(c[0]): _changed[c[0]] = mat.shader
	var sh := Shader.new(); sh.code = code.replace(c[1], c[2])
	mat.shader = sh
	_tell_world()


func _restore_code() -> void:
	if _changed.is_empty(): return
	for t in _changed: _material(t).shader = _changed[t]
	_changed.clear()
	_tell_world()


## VoxelWorld lager kopier av disse (inntoning, fjernland) når de settes.
func _tell_world() -> void:
	world.solid_material = world.solid_material
	world.far_material = world.far_material


## Et uttrykk mot main.gd, for eksempel "RS.directional_shadow_atlas_set_size(1024, true)".
func _run(line: String) -> void:
	var ex := Expression.new()
	if ex.parse(line, ["RS"]) != OK: say("FEIL i uttrykk: " + line); return
	ex.execute([RenderingServer], main)
	if ex.has_execute_failed(): say("FEIL i uttrykk: " + line)


## Et bilde midt i en bevegelse, som når man går sidelengs og ser seg rundt: her synes spor etter oppskalering som husker bildene før.
func _moving(cam: Camera3D, path: String) -> void:
	var start := cam.global_transform
	for f in 60:
		cam.global_position += start.basis.x * (4.0 / 60.0)
		cam.rotate_y(deg_to_rad(0.25))
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	cam.global_transform = start
	await wait(1.0)


func _still(secs: float) -> Dictionary:
	var vp := root.get_viewport_rid()
	var ft := []; var gpu := []; var cpu := []; var parts := {}
	var gpu_pass := {}; var cpu_pass := {}
	var last := Time.get_ticks_usec(); var end := last + int(secs * 1e6)
	while last < end:
		await process_frame
		if spec.get("passes", false): _passes(gpu_pass, cpu_pass)
		var now := Time.get_ticks_usec(); ft.append((now - last) / 1000.0); last = now
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
		for k in FrameBudget.last: parts[k] = parts.get(k, 0.0) + float(FrameBudget.last[k])
	var row := { "fps": snappedf(1000.0 * ft.size() / _sum(ft), 0.1), "ms_p50": _pct(ft, 0.5), "ms_p99": _pct(ft, 0.99), "gpu_p50": _pct(gpu, 0.5), "gpu_p95": _pct(gpu, 0.95), "tegning_cpu_p50": _pct(cpu, 0.5),
		"tegnekall": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "trekanter": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"vram_mb": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0) }
	for k in parts: row[k] = snappedf(parts[k] / ft.size(), 0.001)
	row["server"] = _server()
	if not gpu_pass.is_empty(): row.merge({ "pass_gpu_ms": _top(gpu_pass, 40, ft.size()), "pass_cpu_ms": _top(cpu_pass, 40, ft.size()) })
	return row


## Legger til µs per tegnepass: tida fra et merke i Godots tegning til det neste.
func _passes(gpu: Dictionary, cpu: Dictionary) -> void:
	var rd := RenderingServer.get_rendering_device()
	for i in rd.get_captured_timestamps_count() - 1:
		var pass_name := rd.get_captured_timestamp_name(i)
		if pass_name.begins_with("vp_"): pass_name = pass_name.left(6) # resten er en id
		gpu[pass_name] = gpu.get(pass_name, 0.0) + (rd.get_captured_timestamp_gpu_time(i + 1) - rd.get_captured_timestamp_gpu_time(i)) / 1000.0
		cpu[pass_name] = cpu.get(pass_name, 0.0) + float(rd.get_captured_timestamp_cpu_time(i + 1) - rd.get_captured_timestamp_cpu_time(i))


func _sum(a: Array) -> float: return maxf(a.reduce(func(x, y): return x + y, 0.0), 0.001)


func _pct(a: Array, p: float) -> float:
	if a.is_empty(): return 0.0
	var s := a.duplicate(); s.sort()
	return snappedf(s[mini(s.size() - 1, int(s.size() * p))], 0.001)


func _server() -> Dictionary:
	return main._host.server_stats().duplicate(true) if main._host != null and main._host.has_method("server_stats") else {} # svaret er fra forrige spørsmål


# --- Flytur eller hendelser, én linje per bilde ---

func _flight(f: Dictionary) -> void:
	var S = root.get_node("Settings"); var before := {}
	for k in f.get("set", {}):
		before[k] = S.get_value(k); S.set_value(k, f["set"][k], false)
	for turn in int(f.get("rounds", 1)):
		await _one_flight(f, turn + 1)
	for k in before: S.set_value(k, before[k], false)


func _one_flight(f: Dictionary, turn: int) -> void:
	var tag := "%s_%d" % [f["tag"], turn]
	await go_to(v3(f.get("from", spec["stand"]))); await wait(2.0); await quiet(300.0)
	var dir := v3(f.get("dir", [0, 0, 0])).normalized(); var speed := float(f.get("speed", 0.0))
	player.yaw = atan2(-dir.x, -dir.z) if dir != Vector3.ZERO else float(f.get("yaw", 0.0)); player.pitch = deg_to_rad(float(f.get("pitch", -10)))
	var todo: Array = f.get("commands", []).duplicate(true) # [[sekund, "linje"] ...], {foran} = ti blokker foran spilleren
	var clock := Clock.new(); clock.tool = self; clock.process_priority = -999999; clock.process_physics_priority = -999999
	root.add_child(clock)
	var on_pre := func() -> void: pre_us = Time.get_ticks_usec()
	var on_post := func() -> void: draw_ms = (Time.get_ticks_usec() - pre_us) / 1000.0
	RenderingServer.frame_pre_draw.connect(on_pre); RenderingServer.frame_post_draw.connect(on_post)
	if f.get("probe", false): _probe_all(); _probe_packets(true)
	rows = PackedStringArray([HEAD]); times = []; probes = {}; probe_sum = {}; event = ""
	cmd("simstats reset")
	await wait(3.0)
	pipes_before = _pipes()
	t0 = Time.get_ticks_usec(); last_us = t0; recording = true
	var servers := []; var ask := 0; var last := t0
	var end := float(f.get("seconds", 18.0))
	while true:
		await process_frame
		var now := Time.get_ticks_usec(); var dt := (now - last) / 1e6; last = now
		var t := (now - t0) / 1e6
		if t > end: break
		if speed > 0.0: player.body.pos += dir * speed * dt
		if f.get("turn", false): player.yaw = TAU * t / end
		player.body.vel = Vector3.ZERO
		while not todo.is_empty() and t >= float(todo[0][0]):
			var p: Vector3 = player.body.pos - Basis(Vector3.UP, player.yaw).z * 10.0
			var line := String(todo.pop_front()[1]).replace("{foran}", "%d %d %d" % [p.x, p.y, p.z])
			cmd(line); event = line.replace(",", ";")
		if int(t) > ask:
			ask = int(t); servers.append(_server())
	recording = false; _probe_packets(false)
	RenderingServer.frame_pre_draw.disconnect(on_pre); RenderingServer.frame_post_draw.disconnect(on_post)
	clock.free()
	for n in root.find_children("*", "", true, false):
		if n is Probe: n.queue_free()
	for n in get_nodes_in_group("maal_deler"): n.queue_free()
	var file := FileAccess.open(out.path_join(tag + ".csv"), FileAccess.WRITE); file.store_string("\n".join(rows)); file.close()
	var row := { "tur": tag, "bilder": times.size(), "fps": snappedf(1000.0 * times.size() / _sum(times), 0.1), "p50": _pct(times, 0.5), "p99": _pct(times, 0.99), "verst": _pct(times, 1.0),
		"over_8": times.filter(func(x): return x > 8.0).size(), "over_16": times.filter(func(x): return x > 16.7).size(), "over_33": times.filter(func(x): return x > 33.3).size(),
		"nye_shadere": _pipes() - pipes_before, "server": servers, "skript_ms_per_bilde": _top(probe_sum, 20, maxf(times.size(), 1.0)) }
	replies.clear(); cmd("simstats"); await wait(2.0)
	row["simstats"] = "\n".join(replies)
	result["turer"].append(row)
	row = row.duplicate(); row.erase("server"); row.erase("simstats")
	print("MAALT ", JSON.stringify(row))


func _pipes() -> int:
	var n := 0
	for p in PIPES: n += int(Performance.get_monitor(p))
	return n


func mark(label: String) -> void:
	var now := Time.get_ticks_usec()
	probes[label] = probes.get(label, 0) + now - mark_us
	mark_us = now


## Tid per pakke fra serveren. De som tar over 3 ms, skrives i loggen med typen, så vi ser hva et hakk i net_client.gd er.
func _probe_packets(on: bool) -> void:
	var net = main.net_client; var old := Callable(net, "_on_packet")
	if on and net.mp.peer_packet.is_connected(old):
		net.mp.peer_packet.disconnect(old); net.mp.peer_packet.connect(_timed_packet)
	elif not on and net.mp.peer_packet.is_connected(_timed_packet):
		net.mp.peer_packet.disconnect(_timed_packet); net.mp.peer_packet.connect(old)


func _timed_packet(from: int, packet: PackedByteArray) -> void:
	var a := Time.get_ticks_usec()
	main.net_client._on_packet(from, packet)
	var us := Time.get_ticks_usec() - a
	if us < 3000 or packet.is_empty(): return
	var what := ""
	if packet[0] not in [Proto.S_WORLD, Proto.S_WORLD_Z, Proto.S_PLAYERS, Proto.S_DROP_POS, Proto.S_MOB_STATE]:
		what = str(Proto.unpack_dict(packet)).left(300)
	print("PAKKE %.1f ms etter %.1f s, type %d, %d byte %s" % [us / 1000.0, (a - t0) / 1e6, packet[0], packet.size(), what])


func _probe_all() -> void:
	var todo: Array = [root]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children(true))
		if n is Clock or n is Probe or n.name == "FrameBudget" or n.get_parent() != null and n.get_parent().name == "FrameBudget" or not (n.is_processing() or n.is_physics_processing() or n.is_processing_internal() or n.is_physics_processing_internal()): continue
		var p := Probe.new(); p.tool = self
		p.label = n.get_script().resource_path.get_file() if n.get_script() != null and n.get_script().resource_path != "" else n.get_class()
		p.process_priority = n.process_priority; p.process_physics_priority = n.process_physics_priority
		n.add_child(p, false, Node.INTERNAL_MODE_FRONT); p.add_to_group("maal_deler")


func _top(d: Dictionary, n: int, per: float) -> Dictionary:
	var keys := d.keys(); keys.sort_custom(func(a, b): return d[a] > d[b])
	var r := {}
	for k in keys.slice(0, n): r[k] = snappedf(d[k] / 1000.0 / per, 0.001)
	return r


func tick() -> void:
	var now := Time.get_ticks_usec(); mark_us = now
	if not recording: return
	var ms := (now - last_us) / 1000.0; last_us = now
	times.append(ms)
	var b: Dictionary = FrameBudget.last
	var vp := root.get_viewport_rid()
	var extra := ",,,,,"
	if ms > 12.0 or float(b.get("gdscript_ms", 0.0)) > 3.5: # get_stats koster selv, så den leses bare i de trege bildene og skripttoppene (852)
		var w: Dictionary = world.get_stats()
		var top := PackedStringArray()
		var by := _top(probes, 6, 1.0)
		for k in by: top.append("%s=%.2f" % [k, by[k]])
		extra = "%.2f,%d,%d,%.2f,%d,%s" % [w["frame_tick_ms"], w["frame_uploads"], w["frame_frees"], w["frame_free_ms"], world.get_far_stats()["waiting"], " ".join(top)]
	for k in probes: probe_sum[k] = probe_sum.get(k, 0) + probes[k]
	probes.clear()
	rows.append("%.1f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%d,%d,%d,%d,%d,%s,%s" % [(now - t0) / 1000.0, ms, b.get("cpu_ms", 0.0), b.get("core_ms", 0.0), b.get("upload_ms", 0.0), b.get("gdscript_ms", 0.0),
		b.get("lua_base_ms", 0.0), b.get("lua_addons_ms", 0.0), draw_ms, RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu(), RenderingServer.viewport_get_measured_render_time_gpu(vp),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), _pipes() - pipes_before,
		int(player.body.pos.x), int(player.body.pos.z), event, extra])
	event = ""
