extends SceneTree
## Nordic Recipes i en ekte verden: panelet åpnes når spilleren kommer inn, tasten skjuler og viser det, og et
## klikk i lista når frem til addonen.
## Kjør: bash tests/kjor_godot_test.sh <terranovix-checkout>
var failures := 0
var host


func _initialize() -> void:
	process_frame.connect(_main, CONNECT_ONE_SHOT)


func check(what: String, ok: bool) -> void:
	if ok:
		print("  ok   ", what)
	else:
		failures += 1
		print("  FEIL ", what)


## Handlingene addonen har sendt siden sist, av typen `type` for vinduet «items».
func _took(type: String) -> Array:
	return host.take_actions().filter(func(a) -> bool: return String(a.get("type", "")) == type and String(a.get("id", "")) == "nordic_recipes:items")


func _main() -> void:
	var world = ClassDB.instantiate("VoxelWorld")
	root.add_child(world)
	world.seed = 7
	world.view_distance = 2
	var ids := {}
	var bi = load("res://tools/tnx_test_support.gd").setup_base(world, ids)
	host = ClassDB.instantiate("ModHost")
	var info: Dictionary = host.load_mods(PackedStringArray([OS.get_cmdline_user_args()[0]]), PackedStringArray(), PackedStringArray(ids.keys()))
	check("lastes uten feil: %s" % str(info), info.get("errors", []).size() == 0 and int(info.get("failed", 1)) == 0 and int(info.get("loaded", 0)) == 1)
	load("res://scripts/mod_blocks.gd").register(host, bi, world)
	world.set_mod_host(host)
	world.host = true
	world.start()
	world.viewer_position = Vector3(40, 72, 40)
	for i in 30:
		await process_frame
	var opened := _took("ui_open")
	check("panelet åpnes når spilleren kommer inn", opened.size() == 1)
	if opened.size() == 1:
		var def: Dictionary = opened[0]
		var w: Dictionary = def["widgets"][0]
		check("det er et sidepanel til høyre med en katalog som fyller høyden", def.get("dock") == true and def.get("side") == "right" and w["type"] == "catalog" and int(w["rows"]) == 0 and int(w["cell"]) == 32)
	check("tasten skjuler panelet", host.ui_answer(1, { "key": "nordic_recipes:toggle" }) and _took("ui_close").size() == 1)
	check("og viser det igjen", host.ui_answer(1, { "key": "nordic_recipes:toggle" }) and _took("ui_open").size() == 1)
	check("et klikk i lista godtas", host.ui_answer(1, { "window": "nordic_recipes:items", "button": "items", "item": "base:stone", "right": false, "shift": false, "values": {} }))
	check("krysset skjuler panelet", host.ui_answer(1, { "window": "nordic_recipes:items", "button": "", "values": {} }))
	check("og tasten viser det igjen", host.ui_answer(1, { "key": "nordic_recipes:toggle" }) and _took("ui_open").size() == 1)
	world.queue_free()
	await process_frame
	print("FEIL: %d" % failures if failures else "ALT OK")
	quit(1 if failures > 0 else 0)
