extends SceneTree
## Nordic Circuits i en ekte verden (Godot + modmotor + signalnett i C++): ledning uten tap, spak, knapp, trykkplate, lamper,
## logikkporter, forsinker,
## stempel, plassering opp/ned (punkt 518) og dispenserens eget lager (519; kistene kobles til som i spillserveren).
## Kjør fra spillrepoet: godot --headless --path game --script <denne filen> -- <mappe med addon-mapper (id som navn)>
const X := 40
const M := "nordic_circuits:"
var failures := 0
var ids := {}
var world
var host
var top := 0


func _initialize() -> void:
	process_frame.connect(_main, CONNECT_ONE_SHOT)


func check(what: String, ok: bool) -> void:
	if ok:
		print("  ok   ", what)
	else:
		failures += 1
		print("  FEIL ", what)


func _until(cond: Callable, ms := 8000) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ms:
		if cond.call():
			return true
		await process_frame
	return cond.call()


func _name(c: Vector3i) -> String:
	return world.block_name(world.get_block(c))


func put(c: Vector3i, name: String) -> void:
	world.set_block(c, world.find_block(name) if name != "base:air" else 0)


func use(c: Vector3i) -> void:
	host.emit_event("block_used", { "player": 1, "block": _name(c), "x": c.x, "y": c.y, "z": c.z, "item": "" })


func lit(c: Vector3i, color := "red") -> bool:
	return _name(c) == M + "lamp_" + color + "_on"


func _main() -> void:
	world = ClassDB.instantiate("VoxelWorld")
	root.add_child(world)
	world.seed = 7
	world.view_distance = 2
	var bi = load("res://tools/tnx_test_support.gd").setup_base(world, ids)
	host = ClassDB.instantiate("ModHost")
	var info: Dictionary = host.load_mods(PackedStringArray([OS.get_cmdline_user_args()[0]]), PackedStringArray(), PackedStringArray(ids.keys()))
	check("lastes uten feil: %s" % str(info), info.get("errors", []).size() == 0 and int(info.get("failed", 1)) == 0 and int(info.get("loaded", 0)) == 1)
	# server og klient laster hver for seg: samme rekkefølge hver gang, ellers slipper ingen inn i flerspiller
	var order: Array = host.get_blocks().map(func(b): return b["id"])
	var same := order.size() > 40
	for i in 8:
		var other = ClassDB.instantiate("ModHost")
		other.load_mods(PackedStringArray([OS.get_cmdline_user_args()[0]]), PackedStringArray(), PackedStringArray(ids.keys()))
		same = same and other.get_blocks().map(func(b): return b["id"]) == order
		if not other is RefCounted:
			other.free()
	check("blokkene registreres i samme rekkefølge ved ni lastinger", same)
	load("res://scripts/mod_blocks.gd").register(host, bi, world)
	world.set_mod_host(host)
	world.host = true
	world.start()
	top = int(world.get_terrain_info(X, X)["height"]) + 6
	world.viewer_position = Vector3(X, top + 2, X)
	check("chunken lastes", await _until(func(): return world.is_block_loaded(Vector3i(X - 4, top, X - 4)) and world.is_block_loaded(Vector3i(X + 12, top, X + 16)), 20000))
	for x in range(X - 4, X + 13):
		for z in range(X - 4, X + 17):
			world.set_block(Vector3i(x, top - 1, z), ids["base:stone"])
			for y in range(top, top + 3):
				world.set_block(Vector3i(x, y, z), 0)
	await _until(func(): return world.get_block(Vector3i(X + 12, top - 1, X + 16)) == ids["base:stone"])

	# 1) spak -> 12 ledninger -> lampe: ingen tap underveis
	var lever := Vector3i(X - 4, top, X - 4)
	put(lever, M + "lever")
	for i in range(1, 13):
		put(lever + Vector3i(i, 0, 0), M + "wire")
	var lamp := lever + Vector3i(13, 0, 0)
	put(lamp, M + "lamp_red")
	await _until(func(): return _name(lamp) == M + "lamp_red", 3000)
	check("lampa er av", not await _until(func(): return lit(lamp), 1500))
	use(lever)
	check("spaken slås på", await _until(func(): return _name(lever) == M + "lever_on"))
	check("lampa lyser etter 12 ruter ledning", await _until(func(): return lit(lamp)))
	check("ledningen har full styrke ved lampa", int(world.get_block_state(lamp + Vector3i(-1, 0, 0)).get("tnx:signal_node", {}).get("output", 0)) == 15)
	use(lever)
	check("spaken av, lampa slukker", await _until(func(): return _name(lamp) == M + "lamp_red"))

	# 2) knapp: på en stund, så av av seg selv
	var btn := Vector3i(X - 4, top, X - 2)
	var blamp := btn + Vector3i(1, 0, 0)
	put(btn, M + "stone_button")
	put(blamp, M + "lamp_blue")
	await _until(func(): return _name(blamp) == M + "lamp_blue", 3000)
	use(btn)
	check("knappen trykkes og lampa lyser", await _until(func(): return lit(blamp, "blue")))
	check("knappen går tilbake og lampa slukker", await _until(func(): return _name(btn) == M + "stone_button" and _name(blamp) == M + "lamp_blue", 5000))

	# 3) trykkplate (hendelsen kommer ellers fra kjernens kontaktsjekk)
	var plate := Vector3i(X - 4, top, X)
	var plamp := plate + Vector3i(1, 0, 0)
	put(plate, M + "stone_plate")
	put(plamp, M + "lamp_green")
	await _until(func(): return _name(plamp) == M + "lamp_green", 3000)
	var ev := { "block": M + "stone_plate", "x": plate.x, "y": plate.y, "z": plate.z, "frame": 0, "kind": "player", "ref": "player:1", "uid": 1, "type": "player" }
	host.emit_event("block_entered", ev)
	check("plata trykkes", await _until(func(): return lit(plamp, "green")))
	host.emit_event("block_left", ev)
	check("plata slippes", await _until(func(): return _name(plamp) == M + "lamp_green"))
	ev["kind"] = "item"
	host.emit_event("block_entered", ev)
	check("steinplate bryr seg ikke om gjenstander", not await _until(func(): return lit(plamp, "green"), 1500))

	# 4) porter vendt mot nord (_rn; en port uten dreining snus mot spilleren): baksiden sør, venstre vest, høyre øst.
	# Utgang -> ledning -> lampe.
	var gates := {}
	var gx := X - 2
	for kind in ["not_gate", "and_gate", "or_gate", "rs_latch", "delay"]:
		var g := Vector3i(gx, top, X + 4)
		gates[kind] = g
		put(g + Vector3i(0, 0, 1), M + "lever")    # bak
		put(g + Vector3i(-1, 0, 0), M + "lever")   # venstre
		put(g + Vector3i(1, 0, 0), M + "lever")    # høyre
		put(g, M + kind + "_rn")
		put(g + Vector3i(0, 0, -1), M + "wire")
		put(g + Vector3i(0, 0, -2), M + "lamp_yellow")
		gx += 3
	var out := func(k: String) -> bool: return lit(gates[k] + Vector3i(0, 0, -2), "yellow")
	var lv := func(k: String, d: Vector3i) -> void: use(gates[k] + d)
	var B := Vector3i(0, 0, 1)
	var L := Vector3i(-1, 0, 0)
	var R := Vector3i(1, 0, 0)
	check("IKKE uten inngang lyser", await _until(func(): return out.call("not_gate")))
	check("OG uten inngang er av", not out.call("and_gate"))
	check("ELLER uten inngang er av", not out.call("or_gate"))
	lv.call("not_gate", B)
	check("IKKE med inngang slukker", await _until(func(): return not out.call("not_gate")))
	lv.call("and_gate", L)
	check("OG med én av tre er av", not await _until(func(): return out.call("and_gate"), 1500))
	lv.call("and_gate", R)
	lv.call("and_gate", B)
	check("OG med alle tre lyser", await _until(func(): return out.call("and_gate")))
	lv.call("or_gate", R)
	check("ELLER med én lyser", await _until(func(): return out.call("or_gate")))
	lv.call("rs_latch", L)
	check("RS settes", await _until(func(): return out.call("rs_latch")))
	lv.call("rs_latch", L)
	check("RS holder etter at sett går av", not await _until(func(): return not out.call("rs_latch"), 1500))
	lv.call("rs_latch", R)
	check("RS nullstilles", await _until(func(): return not out.call("rs_latch")))
	lv.call("delay", B)
	check("forsinkeren følger etter", await _until(func(): return out.call("delay")))
	var dg: Vector3i = gates["delay"]
	for name in ["delay_2", "delay_3", "delay_4", "delay_5", "delay"]:
		use(dg)
		check("høyreklikk gir %s, fortsatt mot nord" % name, await _until(func(): return _name(dg) == M + name + "_rn"))
	for i in 4:
		use(dg)
		await _until(func(): return _name(dg) != M + ("delay" if i == 0 else "delay_%d" % (i + 1)) + "_rn")
	check("1 s: utgangen lyser fortsatt", await _until(func(): return _name(dg) == M + "delay_5_rn" and out.call("delay")))

	# 5) isolerte ledninger og buntkabel (API 1.195): spak -> rød -> hvit -> bunt -> bunt -> hvit -> lampe; blå av bunten -> lampe
	var s := Vector3i(X - 4, top, X + 13)
	put(s, M + "lever")
	put(s + Vector3i(1, 0, 0), M + "wire")
	put(s + Vector3i(2, 0, 0), M + "insulated_white")
	put(s + Vector3i(3, 0, 0), M + "bundled")
	put(s + Vector3i(4, 0, 0), M + "bundled")
	put(s + Vector3i(5, 0, 0), M + "insulated_white")
	put(s + Vector3i(6, 0, 0), M + "lamp_white")
	put(s + Vector3i(4, 0, 1), M + "insulated_blue")
	put(s + Vector3i(4, 0, 2), M + "lamp_blue")
	await _until(func(): return _name(s + Vector3i(4, 0, 2)) == M + "lamp_blue", 3000)
	use(s)
	check("hvit går gjennom buntkabelen", await _until(func(): return lit(s + Vector3i(6, 0, 0), "white")))
	check("blå i samme bunt er av", not await _until(func(): return lit(s + Vector3i(4, 0, 2), "blue"), 1500))

	# 6) stempel: skyver to steiner, setter hodet, trekker inn
	var p := Vector3i(X + 2, top, X + 8)
	put(p, M + "piston")
	put(p + Vector3i(0, 0, 1), "base:stone")
	put(p + Vector3i(0, 0, 2), "base:stone")
	put(p + Vector3i(1, 0, 0), M + "lever")
	await _until(func(): return _name(p + Vector3i(1, 0, 0)) == M + "lever", 3000)
	use(p + Vector3i(1, 0, 0))
	check("stempelet skyver steinene", await _until(func(): return _name(p + Vector3i(0, 0, 3)) == "base:stone" and _name(p + Vector3i(0, 0, 2)) == "base:stone"))
	check("hodet står foran", await _until(func(): return _name(p + Vector3i(0, 0, 1)) == M + "piston_head"))
	use(p + Vector3i(1, 0, 0))
	check("hodet trekkes inn", await _until(func(): return _name(p + Vector3i(0, 0, 1)) == "base:air"))

	# 7) knapp, stempel og dispenser på gulv, tak og vegger (518/525); spaken på alle fire vegger
	for kind in ["stone_button", "wood_button", "piston", "dispenser", "lever"]:
		var bl = bi.get_info(world.find_block(M + kind))
		var at := func(normal: Vector3i, yaw: float) -> String:
			return world.block_name(bi.placement_id(bl, Vector3i.ZERO, normal, Vector3(0.5, 0.5, 0.5), yaw))
		var walls := {}
		for i in 4:
			walls[at.call(Vector3i(1, 0, 0), i * PI / 2.0)] = true
		check("%s: fire veggretninger %s" % [kind, str(walls.keys())], walls.size() == 4)
		if kind != "lever":
			check(kind + ": gulv gir _ru, tak _rd", at.call(Vector3i.UP, 0.0) == M + kind + "_ru" and at.call(Vector3i.DOWN, 0.0) == M + kind + "_rd")

	# knapp på gulvet: virker og går tilbake som gulvknapp
	var fb := Vector3i(X + 7, top, X - 3)
	put(fb, M + "stone_button_ru")
	put(fb + Vector3i(1, 0, 0), M + "lamp_red")
	await _until(func(): return _name(fb + Vector3i(1, 0, 0)) == M + "lamp_red", 3000)
	use(fb)
	check("gulvknappen tenner lampa", await _until(func(): return lit(fb + Vector3i(1, 0, 0))))
	check("gulvknappen går tilbake", await _until(func(): return _name(fb) == M + "stone_button_ru", 5000))

	# stempel opp og ned
	var up := Vector3i(X + 9, top, X + 8)
	put(up, M + "piston_ru")
	put(up + Vector3i(0, 1, 0), "base:stone")
	put(up + Vector3i(1, 0, 0), M + "lever")
	await _until(func(): return _name(up + Vector3i(1, 0, 0)) == M + "lever", 3000)
	use(up + Vector3i(1, 0, 0))
	check("stempelet skyver opp", await _until(func(): return _name(up + Vector3i(0, 2, 0)) == "base:stone" and _name(up + Vector3i(0, 1, 0)) == M + "piston_head_ru"))
	use(up + Vector3i(1, 0, 0))
	check("hodet trekkes ned igjen", await _until(func(): return _name(up + Vector3i(0, 1, 0)) == "base:air"))
	var down := Vector3i(X + 9, top + 2, X + 12)
	put(down, M + "piston_rd")
	put(down + Vector3i(1, 0, 0), M + "lever")
	await _until(func(): return _name(down + Vector3i(1, 0, 0)) == M + "lever", 3000)
	use(down + Vector3i(1, 0, 0))
	check("stempelet setter hodet ned", await _until(func(): return _name(down + Vector3i(0, -1, 0)) == M + "piston_head_rd"))

	# 8) dispenser: eget lager; inn i kista foran, ellers ut som drop
	var items = load("res://scripts/items.gd").load_base()
	items.add_blocks(bi)
	var cont = load("res://scripts/containers.gd").new()
	root.add_child(cont)
	cont.setup(items, load("res://scripts/recipes.gd").load_base(items))
	cont.slots_at = func(c: Vector3i, _f: int) -> int: return bi.get_info(world.get_block(c)).storage_slots
	var drops = load("res://scripts/drops.gd").new()
	root.add_child(drops)
	drops.setup(world, bi, items, null, JSON.parse_string(FileAccess.get_file_as_string("res://data/inventory.json")))
	var q = load("res://scripts/game_query.gd").new()
	q.setup(cont, drops, items, func(c: Vector3i) -> String:
		var k = bi.get_info(world.get_block(c))
		return k.interact if k != null else "")
	host.set_game_query(q.handle)
	var count := func(c: Vector3i) -> int:
		return int(q.handle({ "op": "containers_count", "x": c.x, "y": c.y, "z": c.z, "item": "base:stick" }).get("count", -1))
	for suf in ["_ru", ""]:
		var d := Vector3i(X + 4 + (3 if suf == "" else 0), top, X + 13)
		var front: Vector3i = d + (Vector3i(0, 1, 0) if suf == "_ru" else Vector3i(0, 0, 1))
		put(d, M + "dispenser" + suf)
		if suf == "_ru":
			put(front, "base:chest")
		put(d + Vector3i(1, 0, 0), M + "lever")
		await _until(func(): return _name(d + Vector3i(1, 0, 0)) == M + "lever", 3000)
		q.handle({ "op": "containers_insert", "x": d.x, "y": d.y, "z": d.z, "item": "base:stick", "count": 3 })
		check("dispenser%s har 9 plasser" % suf, int(q.handle({ "op": "containers_list", "x": d.x, "y": d.y, "z": d.z }).get("size", 0)) == 9)
		use(d + Vector3i(1, 0, 0))
		check("dispenser%s gir fra seg én" % suf, await _until(func(): return count.call(d) == 2))
		if suf == "_ru":
			check("pinnen havnet i kista over", count.call(front) == 1)
		else:
			check("pinnen ble kastet ut", not q.handle({ "op": "drops_list", "x": front.x, "y": front.y, "z": front.z, "radius": 8, "max": 10 }).get("items", []).is_empty())

	# 9) porter på vegg (798): alle porter og vegger finnes; på hver vegg går spak -> flateledning -> IKKE -> ledning -> lampe
	var missing := []
	for kind in ["and_gate", "or_gate", "not_gate", "rs_latch", "delay", "delay_2", "delay_3", "delay_4", "delay_5"]:
		for side in "nesw":
			for dir in "udlr":
				if world.find_block(M + kind + "_w" + side + dir) <= 0:
					missing.append(kind + "_w" + side + dir)
	check("alle veggporter er registrert %s" % str(missing), missing.is_empty())
	var sides := { "n": [Vector3i(0, 0, -1), "_f20"], "e": [Vector3i(1, 0, 0), "_f01"], "s": [Vector3i(0, 0, 1), "_f10"], "w": [Vector3i(-1, 0, 0), "_f02"] }
	var wg := Vector3i(X - 2, top + 8, X + 2)
	for side in sides:
		var back: Vector3i = sides[side][0]
		var wire: String = M + "wire" + sides[side][1]
		var right := Vector3i(-back.z, 0, back.x) # høyre for den som ser på veggen
		for dir in [["u", Vector3i(0, 1, 0)], ["d", Vector3i(0, -1, 0)], ["l", -right], ["r", right]]:
			var o: Vector3i = dir[1]
			for d in range(-2, 3):
				put(wg + o * d + back, "base:stone")
			put(wg + o * -2, M + "lever")
			put(wg - o, wire)
			put(wg, M + "not_gate_w" + side + dir[0])
			put(wg + o, wire)
			put(wg + o * 2, M + "lamp_yellow")
			var far: Vector3i = wg + o * 2
			var on := await _until(func(): return lit(far, "yellow"), 4000)
			use(wg + o * -2)
			var off := await _until(func(): return not lit(far, "yellow"), 4000)
			check("vegg %s, utgang %s: IKKE virker" % [side, dir[0]], on and off)
			for d in range(-2, 3):
				put(wg + o * d, "base:air")
				put(wg + o * d + back, "base:air")
			await _until(func(): return _name(wg) == "base:air", 3000)

	# 10) plassering: spilleren sikter fra øyet (1,62 over føttene) gjennom ruta mot blokka det klikkes på
	var here := Vector3(wg)
	var place := func(block: String, eye: Vector3, at: Vector3, want: String) -> void:
		put(wg, "base:air")
		await _until(func(): return _name(wg) == "base:air", 3000)
		put(wg, M + block)
		var d := (at - eye).normalized()
		host.set_game_state({ "players": { "1": { "yaw": atan2(-d.x, -d.z), "pitch": asin(d.y) } } })
		world.viewer_position = here + eye - Vector3(0, 1.62, 0) # verdenen sender dette som spiller 1
		host.emit_event("block_changed", { "x": wg.x, "y": wg.y, "z": wg.z, "old": "base:air", "new": M + block, "player": 1 })
		check("satt %s -> %s" % [block, want], await _until(func(): return _name(wg) == M + want, 3000))
	put(wg + Vector3i(0, 0, -1), "base:stone")
	put(wg + Vector3i(1, 0, 0), "base:stone")
	put(wg + Vector3i(0, -1, 0), "base:stone")
	var south := Vector3(0.5, 0.5, 3.5)
	await place.call("and_gate", south, Vector3(0.5, 0.85, 0), "and_gate_wnu")
	await place.call("and_gate", south, Vector3(0.5, 0.15, 0), "and_gate_wnd")
	await place.call("and_gate", south, Vector3(0.85, 0.5, 0), "and_gate_wnr")
	await place.call("delay", south, Vector3(0.15, 0.5, 0), "delay_wnl")
	await place.call("and_gate", Vector3(0.5, 2.5, 1.5), Vector3(0.5, 0, 0.5), "and_gate") # gulvet: snus mot spilleren som før
	await place.call("lever", Vector3(-2.0, 0.5, 1.5), Vector3(1, 0.5, 0.5), "lever_rw") # skrått mot østveggen

	world.stop()
	world.queue_free()
	print("FEIL: %d" % failures if failures else "ALT OK")
	quit(1 if failures else 0)
