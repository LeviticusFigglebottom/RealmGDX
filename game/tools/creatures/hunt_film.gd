extends "res://tools/creatures/wild_frames.gd"
## The beasts of the open country as a player meets them, through his own camera: a bear's warning and the way out of it, a
## deer brought down with the bow and dressed, and what feet leave in snow, mud and sand.
##   REALM_REGION=1 godot --path game --script res://tools/creatures/hunt_film.gd -- out=<dir> --saves-root=<dir> --prefs-dir=<dir>
##     [do=bear,hunt,prints,tour,fur,sand,pack,hill] [kinds=seal,crab,...] [seed=<n>]
## `tour`: the nearest group of each of the kinds in its own land, from where it does not mind him, near, and as he comes on.

## `fur`: a bear, a wolf and an elephant in the open country's own light, in the sun and in a shadow. `sand`: sand in the wind.

const SOILS := {1: "snow", 2: "mud", 3: "sand"}


func _film(lv: Node, world: ValleyWorld, _wm: WildMonsters, rider: RigActor, cam: Camera3D) -> bool:
	var what: PackedStringArray = ["bear", "hunt", "prints"]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("do="):
			what = a.substr(3).split(",", false)
	var dir: AiDirector = lv.get("ai_director")
	var view := dir.region_fauna
	var hunt := dir.hunt
	if view == null or hunt == null:
		print("FILM no fauna here")
		return true
	var own := rider.get_viewport().get_camera_3d()
	if what.has("bear"):
		await _bear(lv, world, rider, view, hunt)
	if what.has("hunt"):
		await _hunt(lv, world, rider, view, hunt)
	if what.has("tour"):
		await _tour(lv, world, rider, view, cam)
	if what.has("prints"):
		await _prints(lv, world, rider, dir, view, cam)
	if what.has("fur"):
		await _fur(lv, world, rider, cam)
	if what.has("sand"):
		await _sand(lv, world, rider, view, cam)
	if what.has("pack"):
		await _pack(lv, world, rider, cam)
	if what.has("hill"):
		await _hill(lv, world, rider, cam)
	if own != null:
		own.make_current()
	return true


## The common beasts on a real hillside, laid along it as the game lays them: a herd that stands and walks, and one dead of each kind.
func _hill(lv: Node, world: ValleyWorld, rider: RigActor, cam: Camera3D) -> void:
	CreatureLibrary.use_baked = false
	var h := func(x: float, z: float) -> float: return world.region.design.sample_height(x, z)
	var from := Vector2(rider.global_position.x, rider.global_position.z)
	var best := Vector2.INF
	var least := 1e9
	for i in 4000:                          # an even slope of about seventeen degrees, thirty metres of it
		var p := from + Vector2.from_angle(i * 2.39996) * (60.0 + i * 0.35)
		var up := Vector2(h.call(p.x + 8, p.y) - h.call(p.x - 8, p.y), h.call(p.x, p.y + 8) - h.call(p.x, p.y - 8)) / 16.0
		var bent := 0.0
		for a in 8:
			var o := Vector2.from_angle(TAU * a / 8.0) * 11.0
			bent += absf(h.call(p.x + o.x, p.y + o.y) - h.call(p.x, p.y) - up.dot(o))
		var bad := absf(up.length() - 0.3) * 20.0 + bent
		if bad < least:
			least = bad
			best = p
	var c := best
	var up := Vector2(h.call(c.x + 8, c.y) - h.call(c.x - 8, c.y), h.call(c.x, c.y + 8) - h.call(c.x, c.y - 8)) / 16.0
	var along := up.normalized().orthogonal()
	_put(lv, world, rider, c - up.normalized() * 18.0, c)
	print("FILM hill at %s, rises %.2f, uneven %.1f, there %s" % [c, up.length(), least, await _here(lv, world, rider)])
	await _seconds(4.0)
	_clear_cards()
	(lv.get("ai_director") as AiDirector).set_hour(11.0)
	cam.make_current()
	var rows := [["herd", 4.0, ["deer", "deer", "wild_boar", "wolf", "cow", "sheep"], ["stand", "walk", "stand", "run", "stand", "walk"]],
		["dead", -1.0, ["deer", "wild_boar", "wolf", "cow", "sheep", "dog"], ["dead", "dead", "dead", "dead", "dead", "dead"]]]
	for row: Array in rows:
		for i in 6:
			var id := String((row[2] as Array)[i])
			var clip := String((row[3] as Array)[i])
			var p := c + along * (i - 2.5) * 2.9 + up.normalized() * float(row[1])
			var yaw := atan2(along.x, along.y) + float([0.0, PI, 0.5, -0.4, PI, 0.9][i])
			var crowd := CreatureCrowd.make("Hill", id, [], 1, true)
			world.add_child(crowd)
			var pl := CreatureCrowd.Play.new()
			pl.clip = maxi(0, crowd.model.clip_index(clip))
			pl.last = pl.clip
			pl.phase = 0.999 if clip == "dead" else 0.3
			var lean := preload("res://creatures/ground_lean.gd").follow({}, p, yaw, 1.0, clip == "dead", 1.0, h)
			crowd.begin()
			crowd.add(Transform3D(Basis(Vector3.UP, yaw) * lean, Vector3(p.x, world.ground_y_at(p.x, p.y), p.y)), pl, 0)
			crowd.finish()
	for row: Array in rows:
		for k in 3:
			var p := c + along * ((k - 1) * 5.8 if k != 1 else 0.0) + up.normalized() * float(row[1])
			var e := p - up.normalized() * (4.2 if k != 1 else 9.5)
			cam.global_position = Vector3(e.x, maxf(world.ground_y_at(e.x, e.y), world.ground_y_at(p.x, p.y) - 0.6) + 1.7, e.y)
			cam.look_at(Vector3(p.x, world.ground_y_at(p.x, p.y) + 0.4, p.y))
			await _seconds(0.7)
			await _save("hill_%s_%d" % [row[0], k])
	CreatureLibrary.use_baked = true


## The dogs' kin in a row beside him, for their coats and their height: three wolves, the farm dog, the fox; sun and shade.
func _pack(lv: Node, world: ValleyWorld, rider: RigActor, cam: Camera3D) -> void:
	var c := Vector2(rider.global_position.x, rider.global_position.z) + Vector2(0.0, 40.0)
	_put(lv, world, rider, c + Vector2(0.0, 1.6), c)
	print("FILM pack at %s, there %s" % [c, await _here(lv, world, rider)])
	await _seconds(3.0)
	_clear_cards()
	(lv.get("ai_director") as AiDirector).set_hour(13.0)
	cam.make_current()
	var row := [["wolf", 0, "stand", 0.0], ["wolf", 1, "alert", -1.9], ["wolf", 2, "stand", -3.8], ["dog", 0, "stand", -5.3], ["fox", 0, "stand", -6.5]]
	for q: Array in row:
		var crowd := CreatureCrowd.make("Pack", String(q[0]), [], 1, true)
		world.add_child(crowd)
		var pl := CreatureCrowd.Play.new()
		pl.clip = maxi(0, crowd.model.clip_index(String(q[2])))
		pl.last = pl.clip
		crowd.begin()
		crowd.add(Transform3D(Basis(Vector3.UP, 0.5), Vector3(c.x, world.ground_y_at(c.x, c.y + float(q[3])), c.y + float(q[3]))), pl, int(q[1]))
		crowd.finish()
	var board := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(60.0, 0.2, 60.0)
	board.mesh = slab
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	world.add_child(board)
	var y := world.ground_y_at(c.x, c.y)
	board.global_position = Vector3(c.x, y + 26.0, c.y)
	for shade: bool in [false, true]:
		board.visible = shade
		for shot: Array in [["row", 7.4, 1.5, -2.4, -2.4], ["wolf", 2.6, 0.95, -0.2, -0.1], ["dark", 2.6, 0.95, -2.1, -2.0], ["tawny", 2.6, 0.95, -4.0, -3.9], ["dogfox", 2.6, 0.8, -5.8, -5.9]]:
			cam.global_position = Vector3(c.x + float(shot[1]), y + float(shot[2]), c.y + float(shot[3]))
			cam.look_at(Vector3(c.x, y + (0.75 if String(shot[0]) == "row" else 0.42), c.y + float(shot[4])))
			await _seconds(0.7)
			await _save("pack_%s_%s" % [shot[0], "shade" if shade else "sun"])


## Each beast stands on the meadow at three hours, in the sun and then under a board that keeps the sun off it and is not in the
## picture: its colour in the shade is the sky's light on its coat and nothing else.
func _fur(lv: Node, world: ValleyWorld, rider: RigActor, cam: Camera3D) -> void:
	var c := Vector2(rider.global_position.x, rider.global_position.z) + Vector2(0.0, 40.0)
	_put(lv, world, rider, c + Vector2(0.0, 30.0), c)
	print("FILM fur at %s, there %s" % [c, await _here(lv, world, rider)])
	await _seconds(3.0)
	_clear_cards()
	cam.make_current()
	for id: String in ["brown_bear", "wolf", "elephant"]:
		var st := CreatureLibrary.spec_of(id).get("stature", {}) as Dictionary
		var high := maxf(float(st.get("height", 1.0)), 0.8)
		var y := world.ground_y_at(c.x, c.y)
		var crowd := CreatureCrowd.make("Fur", id, [], 1, true)
		world.add_child(crowd)
		crowd.global_position = Vector3(c.x, y, c.y)
		var pl := CreatureCrowd.Play.new()
		pl.clip = maxi(0, crowd.model.clip_index("stand"))
		pl.last = pl.clip
		crowd.begin()
		crowd.add(Transform3D.IDENTITY, pl)
		crowd.finish()
		var board := MeshInstance3D.new()
		var slab := BoxMesh.new()
		slab.size = Vector3(60.0, 0.2, 60.0)
		board.mesh = slab
		board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		world.add_child(board)
		board.global_position = Vector3(c.x, y + 26.0, c.y)
		for hour: float in [9.0, 13.0, 18.0]:
			(lv.get("ai_director") as AiDirector).set_hour(hour)
			var snap: Dictionary = (lv.get("session").call("sync_weather_to_world", world.region.design.biome_at(c.x, c.y), -1, true) as Dictionary).duplicate(true)
			snap["hour"] = int(hour)
			snap["minute"] = 0
			lv.get("atmosphere_rig").call("apply_snapshot", snap, {"target_center": Vector3(c.x, y, c.y), "volume_radius": 30.0, "volume_height": 20.0, "apply_shader_globals": true, "precip_density_scale": 1.0})
			for shade: bool in [false, true]:
				board.visible = shade
				var away := maxf(high, float(st.get("length", 1.0)) * 0.7) * 2.3
				cam.global_position = Vector3(c.x + away, y + high * 0.95, c.y + away * 0.35)
				cam.look_at(Vector3(c.x, y + high * 0.5, c.y))
				await _seconds(0.7)
				await _save("fur_%s_%02d_%s" % [id, int(hour), "shade" if shade else "sun"])
		board.queue_free()
		crowd.queue_free()


func _sand(lv: Node, world: ValleyWorld, rider: RigActor, view: RegionFaunaView, cam: Camera3D) -> void:
	var f := view.fauna
	var best := {}
	var c0 := f.cell_at(-f.design.half, -f.design.half)
	var c1 := f.cell_at(f.design.half, f.design.half)
	for cz in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			for g: Dictionary in f.cell_plan(Vector2i(cx, cz)):
				if String(g["kind"]) == "blowing_sand" and float(f.look.weights_at(Vector3((g["c"] as Vector2).x, 0.0, (g["c"] as Vector2).y)).get("desert_dunes", 0.0)) * (1.0 - f.look.belorgard_weight((g["c"] as Vector2).x, (g["c"] as Vector2).y)) > 0.9 and (best.is_empty() or (g["c"] as Vector2).length() < (best["c"] as Vector2).length()):
					best = g
	if best.is_empty():
		print("FILM no sand in the wind in this land")
		return
	var c := best["c"] as Vector2
	_put(lv, world, rider, c + Vector2(12.0, 0.0), c)
	print("FILM sand at %s, there %s" % [c, await _here(lv, world, rider)])
	(lv.get("ai_director") as AiDirector).set_hour(14.0)
	await _seconds(4.0)
	_clear_cards()
	cam.make_current()
	var y := world.ground_y_at(c.x, c.y)
	for shot: Array in [["wide", 20.0, 6.0], ["eye", 13.0, 1.7], ["low", 7.0, 0.5]]:
		cam.global_position = Vector3(c.x + float(shot[1]), maxf(world.ground_y_at(c.x + float(shot[1]), c.y), y - 2.0) + float(shot[2]), c.y)
		cam.look_at(Vector3(c.x, y + 0.5, c.y))
		await _seconds(0.5)
		await _save("sand_%s" % shot[0])
	print("FILM sand: %d hairs of it drawn" % view._streak_n)


## The nearest group of these kinds that shows by day: the plan's own group.
func _group(view: RegionFaunaView, kinds: Array, ok := Callable()) -> Dictionary:
	var f := view.fauna
	var best := {}
	var h := f.design.half
	var c0 := f.cell_at(-h, -h)
	var c1 := f.cell_at(h, h)
	for cz in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			for g: Dictionary in f.cell_plan(Vector2i(cx, cz)):
				if String(g["cls"]) != "ground" or not (kinds.is_empty() or String(g["kind"]) in kinds) or not f.group_shows(g, "day", "clear"):
					continue
				if not best.is_empty() and (g["c"] as Vector2).length() >= (best["c"] as Vector2).length():
					continue
				if not ok.is_valid() or bool(ok.call(g)):
					best = g
	return best


func _tour(lv: Node, world: ValleyWorld, rider: RigActor, view: RegionFaunaView, cam: Camera3D) -> void:
	var kinds: PackedStringArray = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("kinds="):
			kinds = a.substr(6).split(",", false)
	var f := view.fauna
	for k: String in kinds:
		var kd: Dictionary = f.kinds.get(k, {})
		var best := {}
		var when: Array = kd.get("when", ["day"])
		var phase := "day" if when.has("day") else String(when[0])
		var c0 := f.cell_at(-f.design.half, -f.design.half)
		var c1 := f.cell_at(f.design.half, f.design.half)
		for cz in range(c0.y, c1.y + 1):
			for cx in range(c0.x, c1.x + 1):
				for g: Dictionary in f.cell_plan(Vector2i(cx, cz)):
					if String(g["kind"]) == k and f.group_shows(g, phase, "clear") and (best.is_empty() or (g["c"] as Vector2).length() < (best["c"] as Vector2).length()):
						best = g
		if best.is_empty():
			print("FILM tour: no %s in this land" % k)
			continue
		var hour: float = {"day": 10.5, "dusk": 19.0, "night": 22.0}[phase]
		(lv.get("ai_director") as AiDirector).set_hour(hour)
		var c := best["c"] as Vector2
		var said_from := (lv.get("ai_director") as AiDirector).voices.now
		var bird := String(best["cls"]) != "ground"
		_put(lv, world, rider, c + Vector2(30.0, 0.0), c)
		print("FILM tour %s at %s (%s), there %s" % [k, c, phase, await _here(lv, world, rider)])
		var snap: Dictionary = (lv.get("session").call("sync_weather_to_world", world.region.design.biome_at(c.x, c.y), -1, true) as Dictionary).duplicate(true)
		snap["hour"] = int(hour)
		snap["minute"] = 0
		lv.get("atmosphere_rig").call("apply_snapshot", snap, {"target_center": Vector3(c.x, world.ground_y_at(c.x, c.y), c.y), "volume_radius": 30.0, "volume_height": 20.0, "apply_shader_globals": true, "precip_density_scale": 1.0})
		await _seconds(4.0)
		c = c if bird else _at(view, best)
		var life := kd.get("life", {}) as Dictionary
		var far := maxf(float(life.get("stand_m", 0.0)), float(kd.get("flee_m", 6.0))) + 2.0
		_put(lv, world, rider, c + Vector2(far, 0.0), c)
		await _seconds(2.0)
		_clear_cards()
		var spec := CreatureLibrary.spec_of(String(kd["creature"]))
		var st := spec.get("stature", {}) as Dictionary
		var big := maxf(float(st.get("height", 0.6)), float(st.get("length", 0.8)) * 0.6)
		var y := maxf(world.ground_y_at(c.x, c.y), f.design.water_at(c.x, c.y)) + (4.0 if bird else 0.0)
		cam.make_current()
		for shot: Array in [["land", 7.0 + big * 4.0, 1.7], ["near", 1.0 + big * 2.6, 0.35 + big * 0.9]]:
			for i in 3:
				var way := Vector2.from_angle(0.5 + float(i) * 0.5)
				var p := c + way * float(shot[1])
				cam.global_position = Vector3(p.x, maxf(world.ground_y_at(p.x, p.y), y - 3.0) + float(shot[2]), p.y)
				cam.look_at(Vector3(c.x, y + float(st.get("height", 0.5)) * 0.45, c.y))
				await _seconds(0.5)
				await _save("tour_%s_%s%d" % [k, shot[0], i])
		if not bird:
			_put(lv, world, rider, c + Vector2(maxf(float(life.get("stand_m", 0.0)) * 0.75, float(kd.get("flee_m", 6.0)) * 0.6), 0.0), c)
			for i in 4:
				await _seconds(0.5)
				await _save("tour_%s_met%d" % [k, i])
		var heard: Array[String] = []
		for e: Dictionary in (lv.get("ai_director") as AiDirector).voices.said:
			if float(e["t"]) >= said_from:
				heard.append("%s %s %s %.0f m" % [e["species"], e["kind"], e["cue"], e["dist"]])
		print("FILM tour %s: %d in the group, %d of them young; heard: %s" % [k, (best["m"] as Array).size(), int(best.get("kids", 0)), ", ".join(heard) if not heard.is_empty() else "nothing"])


func _at(view: RegionFaunaView, g: Dictionary) -> Vector2:
	return (g["m"][0]["p"] as Vector2) + (view.herd_state(int(g["id"])).get("off", Vector2.ZERO) as Vector2)


## He looks at that point through his own camera.
func _look(lv: Node, rider: RigActor, to: Vector3, beside := -0.16) -> void:
	var c := rider.get_viewport().get_camera_3d()
	var from := c.global_position if c != null else rider.global_position + Vector3.UP * 1.6
	var d := (to - from).rotated(Vector3.UP, beside)          # a little beside it: he is not to stand in front of what is filmed
	rider.set("face_yaw", atan2(d.x, d.z))
	var pc := lv.get("player_ctrl") as Node
	pc.set("cam_yaw", atan2(-d.x, -d.z))
	pc.set("cam_pitch", atan2(d.y, Vector2(d.x, d.z).length()))


func _bear(lv: Node, world: ValleyWorld, rider: RigActor, view: RegionFaunaView, hunt: BeastHunt) -> void:
	var g := _group(view, ["brown_bear"])
	if g.is_empty():
		print("FILM no bear in this land")
		return
	var c := g["c"] as Vector2
	_put(lv, world, rider, c + Vector2(46.0, 0.0), c)
	print("FILM bear at %s, there %s" % [c, await _here(lv, world, rider)])
	await _seconds(5.0)
	c = _at(view, g)
	_put(lv, world, rider, c + Vector2(24.0, 0.0), c)
	await _here(lv, world, rider)
	await _seconds(1.0)
	_clear_cards()
	await _save("bear_0_far")
	c = _at(view, g)
	_put(lv, world, rider, c + Vector2(8.5, 0.0), c)
	for i in 14:
		var b: WildBestiary = null
		for o: Dictionary in hunt._out.values():
			b = o.b as WildBestiary
		var to := Vector3(c.x, world.ground_y_at(c.x, c.y) + 1.1, c.y)
		if b != null and is_instance_valid(b) and not b.occupants.is_empty():
			to = b._visual_pos(b.occupants[0]) + Vector3.UP * 1.1
			print("FILM bear %02d mood %s, clip %s, %.1f m" % [i, b.mood, String(b.occupants[0].get("shows", "")), to.distance_to(rider.global_position)])
		_look(lv, rider, to)
		await _frames(2)
		await _save("bear_1_%02d" % i)
		await _seconds(0.45)
	# the way out: he backs off, slowly, and looks at it all the time
	var away := Vector2(rider.global_position.x, rider.global_position.z) - c
	for i in 6:
		var p := c + away.normalized() * (8.5 + 5.0 * float(i + 1))
		_put(lv, world, rider, p, c)
		_look(lv, rider, Vector3(c.x, world.ground_y_at(c.x, c.y) + 1.1, c.y))
		await _seconds(1.2)
		await _save("bear_2_%02d" % i)
	print("FILM bear let him go: %s" % hunt._out.is_empty())


func _hunt(lv: Node, world: ValleyWorld, rider: RigActor, view: RegionFaunaView, hunt: BeastHunt) -> void:
	var g := _group(view, ["deer", "red_deer", "elk"], func(q: Dictionary) -> bool: return (q["m"] as Array).size() >= 2)
	if g.is_empty():
		print("FILM no deer")
		return
	lv.call("action_equip_weapon_in_slot", 1, "recurve_bow", "steel")
	lv.call("action_select_weapon_slot", 1)
	var c := g["c"] as Vector2
	_put(lv, world, rider, c + Vector2(40.0, 0.0), c)
	print("FILM %s at %s, there %s" % [g["kind"], c, await _here(lv, world, rider)])
	await _seconds(5.0)
	c = _at(view, g)
	_put(lv, world, rider, c + Vector2(26.0, 0.0), c)
	await _here(lv, world, rider)
	await _seconds(1.0)
	_clear_cards()
	await _save("hunt_0")
	for shot in 5:
		var near := hunt.beasts_near(rider.global_position, Vector3(c.x, rider.global_position.y, c.y), 30.0)
		if near.is_empty():
			break
		near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.at as Vector3).distance_to(rider.global_position) < (b.at as Vector3).distance_to(rider.global_position))
		var at := near[0].at as Vector3
		var ribs := at + Vector3.UP * (near[0].size as Vector2).y * 0.62
		_look(lv, rider, ribs, 0.0)
		var pc := lv.get("player_ctrl") as Node
		for settle in 60:                       # the lens swings after his hand: as a player does, he turns until the cross lies on the beast
			await _frames(2)
			var now: Dictionary = lv.call("_player_aim_ray")
			var is_at := now["forward"] as Vector3
			var wants := ribs - (now["origin"] as Vector3)
			pc.set("cam_yaw", float(pc.get("cam_yaw")) + 0.3 * wrapf(atan2(-wants.x, -wants.z) - atan2(-is_at.x, -is_at.z), -PI, PI))
			pc.set("cam_pitch", float(pc.get("cam_pitch")) + 0.3 * (atan2(wants.y, Vector2(wants.x, wants.z).length()) - atan2(is_at.y, Vector2(is_at.x, is_at.z).length())))
			rider.set("face_yaw", atan2(wants.x, wants.z))
		await _save("hunt_1_%d_aim" % shot)
		var ray: Dictionary = lv.call("_player_aim_ray")
		var off := rad_to_deg((ray["forward"] as Vector3).angle_to(ribs - (ray["origin"] as Vector3)))
		var r: Dictionary = lv.call("action_fire_recurve_bow", 1.0)
		var flying: Array = lv.get("_active_projectiles")
		var arrow := flying.back() as Node3D if not flying.is_empty() else null
		print("FILM shot %d at %s %.1f m: %s, the crosshair %.2f degrees off it" % [shot, near[0].get("key", ""), at.distance_to(rider.global_position), r.get("ok", false), off])
		var pass_m := INF
		var last := arrow.global_position if arrow != null else Vector3.INF
		for fr in 60:
			await _frames(1)
			if not is_instance_valid(arrow):
				break
			pass_m = minf(pass_m, Geometry3D.get_closest_point_to_segment(ribs, last, arrow.global_position).distance_to(ribs))
			last = arrow.global_position
			if fr == 6:
				await _save("hunt_1_%d_flies" % shot)
		print("FILM shot %d: the arrow passed %.2f m from its ribs, last seen at %s, he stands at %s" % [shot, pass_m, last, ribs])
		await _save("hunt_1_%d_after" % shot)
		var fh := hunt.store(false)
		if fh != null and not fh.down.is_empty():
			break
	await _seconds(2.0)
	var fh2 := hunt.store(false)
	if fh2 == null or fh2.down.is_empty():
		print("FILM nothing fell")
		return
	var id: int = fh2.down.keys()[0]
	var lies: Dictionary = fh2.down[id]
	print("FILM fell: %s" % JSON.stringify(lies))
	var p := Vector2((lies.pos as Vector3).x, (lies.pos as Vector3).z)
	_put(lv, world, rider, p + Vector2(2.4, 0.6), p)
	await _here(lv, world, rider)
	_look(lv, rider, Vector3(p.x, world.ground_y_at(p.x, p.y) + 0.2, p.y))
	await _seconds(0.8)
	await _save("hunt_2_lies")
	print("FILM dressed: %s" % JSON.stringify(hunt.dress(id, int(lv.get("local_slot")), lv.get("session"), rider.global_position)))
	await _seconds(0.8)
	await _save("hunt_3_dressed")


## In each soil the land has: a herd on it is driven off, and the ground it ran over is looked at from a man's height and near.
func _prints(lv: Node, world: ValleyWorld, rider: RigActor, dir: AiDirector, view: RegionFaunaView, cam: Camera3D) -> void:
	for on: int in SOILS:
		var g := _group(view, [], func(q: Dictionary) -> bool:
			var kd: Dictionary = view.fauna.kinds[String(q["kind"])]
			var p := q["c"] as Vector2
			return not view.tracks.rule(String(kd.get("creature", ""))).is_empty() and int(dir._soil_for_prints(p.x, p.y)[0]) == on)
		if g.is_empty():
			print("FILM no herd on %s" % SOILS[on])
			continue
		var c := g["c"] as Vector2
		_put(lv, world, rider, c + Vector2(34.0, 0.0), c)
		print("FILM %s: %s at %s, there %s" % [SOILS[on], g["kind"], c, await _here(lv, world, rider)])
		await _seconds(4.0)
		c = _at(view, g)
		_put(lv, world, rider, c + Vector2(7.0, 0.0), c)
		await _seconds(3.0)
		_clear_cards()
		var y := world.ground_y_at(c.x, c.y)
		cam.make_current()
		cam.global_position = Vector3(c.x + 3.4, y + 1.7, c.y + 0.6)
		cam.look_at(Vector3(c.x - 0.6, y, c.y))
		await _seconds(0.6)
		await _save("prints_%s_eye" % SOILS[on])
		cam.global_position = Vector3(c.x + 0.7, y + 0.75, c.y + 0.3)
		cam.look_at(Vector3(c.x, y, c.y))
		await _seconds(0.3)
		await _save("prints_%s_near" % SOILS[on])
		print("FILM prints down: %d" % view.tracks._n)
