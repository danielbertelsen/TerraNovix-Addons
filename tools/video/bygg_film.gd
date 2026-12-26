extends "../benchmark/bygg.gd"
## Stegene bygg.gd mangler for filmscenene:
## ["mast", "navn", kv, [x,z], "_rw"|""] (en mast på bakken, armene langs x uten «_rw»), ["line", kv, "navn", "navn"] (luftspenn),
## ["event", "navn", {..}] (en hendelse rett til addonene), ["blockfile", "fil"] (json [[x,y,z,id]...] for store mengder),
## ["yaw", grader], ["until", [x,z], avstand, retning], ["scrap"], ["empty"], ["inventory", true|false], ["lift", lav, høy] og ["drop"],
## ["fill", "vogn", [x0,y0,z0], [x1,y1,z1], "id"], ["labels"] (skriver det som står på skjermen i loggen), ["ground", "id", [x,z], dy] (en blokk oppå bakken), ["set", "navn", [x0,y0,z0], [x1,y1,z1], "id"] (boks av blokker).

const HEIGHT := { 22: 6, 132: 10, 420: 14 }
var _heads := {}
var _lifted := PackedInt32Array()


func _extra(step: Array) -> void:
	match step[0]:
		"mast":
			var kv := int(step[2])
			var at := _top(int(step[3][0]), int(step[3][1]))
			await _near(at)
			world.set_block(at, _block("nordic_power:mast_foot_%d_wide%s" % [kv, step[4]]))
			await wait(0.8)
			_heads[step[1]] = at + Vector3i(0, HEIGHT[kv] - 1, 0)
			say("mast %s ved %s: %s" % [step[1], at, world.block_name(world.get_block(_heads[step[1]]))])
		"line":
			var item := "nordic_power:air_line_%d" % int(step[1])
			var a: Vector3i = _heads[step[2]]
			var b: Vector3i = _heads[step[3]]
			await _near((a + b) / 2)
			player.inventory.set_stack(player.selected, null)
			player.inventory.add(item, 1, 0, player.selected, player.selected + 1)
			await wait(0.6)
			load("res://scripts/mod_ui.gd").answer(1, { "curve_place": { "item": item, "frame": 0, "from": _xyz(a, 0.5), "to": _xyz(b, 0.5),
				"from_block": _xyz(a, 0), "to_block": _xyz(b, 0) } })
			await wait(1.0)
		"yaw":
			player.yaw = deg_to_rad(float(step[1]))
		"lift": # tar vekk blokkene i boksen til «drop», så et kjøretøy får plass når det settes ut
			var list := PackedInt32Array()
			for x in range(int(step[1][0]), int(step[2][0]) + 1):
				for y in range(int(step[1][1]), int(step[2][1]) + 1):
					for z in range(int(step[1][2]), int(step[2][2]) + 1):
						var id := maxi(world.get_block(Vector3i(x, y, z)), 0)
						if id > 0:
							_lifted.append_array([x, y, z, id])
							list.append_array([x, y, z, 0])
			world.sys_set_blocks(list, 0)
			await wait(1.0)
		"drop":
			world.sys_set_blocks(_lifted, 0)
			_lifted = PackedInt32Array()
			await wait(0.5)
		"until": # venter til lokomotivet (kjøretøy på mer enn 300 celler) er nærmere enn step[2] fra [x, z] på vei mot større (1) eller mindre (-1) z
			var last := {}
			var end := Time.get_ticks_msec() + 300000
			while Time.get_ticks_msec() < end:
				for g: Dictionary in world.get_subgrids():
					var size: Vector3i = g["size"]
					if size.x * size.y * size.z <= 300:
						continue
					var at := Vector2(g["position"].x, g["position"].z)
					var way: float = at.y - last.get(g["id"], at).y
					last[g["id"]] = at
					if way * float(step[3]) > 0.0 and at.distance_to(Vector2(step[1][0], step[1][1])) < float(step[2]):
						return
				await process_frame # hvert bilde: når det filmes, går spillet fortere enn klokka
			say("FEIL: ingen kjøretøy kom til %s" % [step[1]])
		"inventory": # åpner eller lukker inventaret
			if bool(step[1]):
				main.inventory_screen.open()
			else:
				main.inventory_screen.close()
			await wait(0.5)
		"empty": # tom hånd
			player.inventory.set_stack(player.selected, null)
			await wait(0.5)
		"scrap": # alle kjøretøyene i verdenen
			for g: Dictionary in world.get_subgrids():
				var size: Vector3i = g["size"]
				for x in size.x:
					for y in size.y:
						for z in size.z:
							world.subgrid_set_block(int(g["id"]), Vector3i(x, y, z), 0)
			await wait(3.0)
			say("igjen etter opprydding: %d kjøretøy" % world.get_subgrids().size())
		"fill": # boks av blokker om bord
			if _cars.has(step[1]):
				var from := v3i(step[2])
				var to := v3i(step[3])
				for x in range(from.x, to.x + 1):
					for y in range(from.y, to.y + 1):
						for z in range(from.z, to.z + 1):
							world.subgrid_set_block(_cars[step[1]], Vector3i(x, y, z), _block(step[4]))
				await wait(0.1)
		"labels": # det som står på skjermen nå, for feilsøking
			var out := []
			for l in main.find_children("*", "Label", true, false):
				if l.is_visible_in_tree() and l.text.length() > 2:
					out.append(l.text.replace("\n", " / ").left(120))
			say("tekst: %s" % " | ".join(PackedStringArray(out)))
		"event":
			main._host.game.server.commands.mods.emit_event(step[1], _whole(step[2]))
			await wait(0.5)
		"blockfile":
			await _blocks(JSON.parse_string(FileAccess.get_file_as_string(step[1])))
		"ground":
			world.set_block(_top(int(step[2][0]), int(step[2][1])) + Vector3i(0, int(step[3]), 0), _block(step[1]))
		"set":
			var lo := v3i(step[1])
			var hi := v3i(step[2])
			var list := []
			for x in range(lo.x, hi.x + 1):
				for y in range(lo.y, hi.y + 1):
					for z in range(lo.z, hi.z + 1):
						list.append([x, y, z, step[3]])
			await _blocks(list)
		_:
			await super(step)


## Json gir flyttall for alt, og addonene får «player:1.0» om de ikke gjøres hele igjen.
func _whole(data: Dictionary) -> Dictionary:
	var out := {}
	for k in data:
		out[k] = int(data[k]) if data[k] is float and data[k] == floorf(data[k]) else data[k]
	return out


func _near(at: Vector3i) -> void:
	stand(Vector3(at) + Vector3(2.5, 3, 3.5))
	await wait(1.0)


func _xyz(v: Vector3i, d: float) -> Dictionary:
	return { "x": v.x + d, "y": v.y + d, "z": v.z + d }


## Første ledige celle over bakken: planter, snø og løv teller ikke som bakke.
func _top(x: int, z: int) -> Vector3i:
	stand(Vector3(x, player.body.pos.y, z))
	for y in range(300, 0, -1):
		var n: String = world.block_name(maxi(world.get_block(Vector3i(x, y, z)), 0))
		if world.get_block(Vector3i(x, y, z)) > 0 and not (n.contains("leaves") or n.contains("needles") or n.contains("snow_layer") or n.contains("grass") and n != "base:grass" and n != "base:snowy_grass"
				or n.contains("litter") or n.contains("branch") or n.contains("water")):
			return Vector3i(x, y + 1, z)
	return Vector3i(x, 100, z)
