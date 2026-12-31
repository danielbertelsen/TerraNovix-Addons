extends SceneTree
## Loads the real game (flat world, server inside) with every addon and the dump hook, and waits until the hook has logged it all.
## Run by dump.sh. The addon folders are read from the game's mods folder.
var main


func _initialize() -> void:
	process_frame.connect(_start, CONNECT_ONE_SHOT)


func _start() -> void:
	var ww = load("res://scripts/workshop_world.gd")
	var folders := ["base"]
	folders.append_array(Array(DirAccess.get_directories_at("user://mods")))
	root.get_node("Worlds").selected = ww.ensure(folders)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	root.disable_3d = true
	var end := Time.get_ticks_msec() + 200000
	while main.player == null and Time.get_ticks_msec() < end:
		await process_frame
	end = Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < end:
		await process_frame
	quit()
