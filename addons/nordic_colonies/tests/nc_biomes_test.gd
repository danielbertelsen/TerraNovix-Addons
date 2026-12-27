extends SceneTree
## Every colony building exists in the game, with and without Nordic Biomes (which switches off the birch of the base game).
## Run: TEST=nc_biomes_test.gd bash tests/kjor_godot_test.sh <terranovix>, and with BIOMES=1 in front.
var failures := 0


func _initialize() -> void:
	process_frame.connect(_start, CONNECT_ONE_SHOT)


func check(what: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FEIL ") + what)
	failures += int(not ok)


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	var src: String = args[args.find("--strukturer") + 1]
	var biomes := OS.get_environment("BIOMES") == "1"
	var addons := ["base", "nordic_villages", "nordic_building_blocks", "nordic_colonies"]
	if biomes:
		addons.append("nordic_biomes")
	root.get_node("Worlds").selected = load("res://scripts/workshop_world.gd").ensure(addons)
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	var end := Time.get_ticks_msec() + 300000
	while (main.player == null or main.world.is_busy()) and Time.get_ticks_msec() < end:
		await process_frame
	check("verdenen er lastet" + (" med Nordic Biomes" if biomes else ""), main.player != null)
	var have: Dictionary = main._host.game.entities.npcs.structures
	var birch := "nordic_biomes:birch_planks_stair" if biomes else "base:birch_planks_stair"
	check("bjørketrappa finnes: " + birch, main.world.find_block(birch) > 0)
	for f in DirAccess.get_files_at(src):
		if f.ends_with(".json"):
			var cells: Array = have.get("nordic_colonies:" + f.get_basename(), {}).get("cells", [])
			var unknown := {}
			for c in cells:
				if c != "" and c != "air" and main.world.find_block(c) <= 0:
					unknown[c] = true
			check("%s: bygget finnes og alle blokkene finnes %s" % [f.get_basename(), str(unknown.keys()) if not unknown.is_empty() else ""], not cells.is_empty() and unknown.is_empty())
	print("ALT OK" if failures == 0 else "%d FEIL" % failures)
	quit(1 if failures > 0 else 0)
