extends "res://tools/region/region_ride.gd"
## Lane prod-motion: what the owner saw, filmed. The real game (launcher, New Journey, High, 1920x1080) with the region
## on: at the hour when most of a settlement's people are on their way, a camera standing by the street films them pass,
## then the hero gallops through; MotionProbe watches everybody all the while.
##   REALM_REGION=1 godot --path game --fixed-fps 60 --script res://tools/motion/walk_film.gd -- out=<dir> \
##       --saves-root=<dir> --prefs-dir=<dir> [frames=16] [every=5] [only=mount|barrow|flora|roads] [switch=1]
## Writes side_<n>.png (the standing camera), ride_<n>.png (from the saddle), town_<n>.png (Belorgard's square) and
## probe.json. only=mount: the horse, mounted, down again, and a gallop along the highroad, and the barrow by its door. only=flora: FLORA lines,
## every MultiMesh of the valley looked at from above, whether its instances are drawn where they stand. Without --fixed-fps the frames come as fast as the machine makes them (numbers under real load; no film).

const Probe := preload("res://tools/motion/motion_probe.gd")

var _lv: Node = null
var _world: ValleyWorld = null
var _pc: PlayerController = null
var _probe: Node = null
var _n := 16
var _every := 5
var _film := true
var _only_mount := false
var _only_flora := false
var _only_barrow := false
var _only_roads := false
var _rows := []
var _by := {}


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("frames="):
			_n = int(a.get_slice("=", 1))
		elif a.begins_with("every="):
			_every = int(a.get_slice("=", 1))
		elif a == "film=0":
			_film = false
		elif a == "only=mount":
			_only_mount = true
		elif a == "only=barrow":
			_only_barrow = true
		elif a == "switch=1":              # the old fault, to look at: the tree's own switch thrown as the hero comes in
			node_added.connect(func(n: Node) -> void:
				if n is RigActor and not get(&"physics_interpolation"):
					set(&"physics_interpolation", true)
					print("FILM: the tree's switch thrown as ", n.name, " comes in"))
		elif a == "only=flora":
			_only_flora = true
		elif a == "only=roads":
			_only_roads = true
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _set_res(Vector2i(1920, 1080))
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	await _seconds(3.0)
	var menu := _menu()
	menu.call("start_new_game_flow", 1)
	await _seconds(1.0)
	var t0 := Time.get_ticks_msec()
	menu.call("launch_new_world")
	while _valley() == null and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	await _seconds(8.0)
	_lv = _valley()
	_world = _lv.get("world") if _lv != null else null
	if _world == null:
		print("FILM: no valley")
		quit(1)
		return
	_rg = _world.region
	_rider = _lv.get("player_actor") as RigActor
	_pc = _lv.get("player_ctrl") as PlayerController
	_pc.set("input_enabled", false)
	var orient := ValleyOrientation.of(_lv)
	if orient != null:
		if ValleyOrientation.is_asking(_lv):
			orient.call("_on_road_choice", "skip")
		else:
			orient.choose("skip")
		orient.choose("hide")
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", _lv, root)
	_lv.call("set_live_weather", "clear")
	_probe = Probe.new()
	_probe.set("on", false)
	root.add_child(_probe)
	var ai: AiDirector = _lv.get("ai_director")
	if _only_flora:
		quit(0 if await _flora() else 1)
		return
	if _only_barrow:
		await _barrow_film()
		quit()
		return
	if _only_roads:
		await _roads_film(ai)
		_write("probe.json", _rows)
		quit()
		return
	if _only_mount:
		await _mount_film()
		await _barrow_film()
		quit()
		return
	if _rg != null and ai.settlements != null:
		await _settlement(ai)
	await _belorgard(ai)
	_write("probe.json", _rows)
	quit()


func _hour(h: float) -> void:
	var rig: Object = _lv.get("atmosphere_rig")
	var snap: Dictionary = (_lv.get("session").call("sync_weather_to_world", String(_world.biome_id), -1, true) as Dictionary).duplicate(true)
	snap["hour"] = int(h)
	snap["minute"] = int((h - floorf(h)) * 60.0)
	var c := _rider.global_position
	rig.call("apply_snapshot", snap, {"target_center": Vector3(c.x, c.y - 1.2, c.z), "volume_radius": 18.0, "volume_height": 13.0,
		"apply_shader_globals": true, "precip_density_scale": 1.0})
	rig.set("clock_paused", false)            # an authored hour holds the clock; the people live by it running


## Until the ground is there, the hero stands on it and the veil is gone.
func _landed() -> void:
	await _until(func() -> bool: return not _world.is_held(_rider), 90.0)
	await _seconds(4.0)


func _put(p: Vector2, d: Vector2) -> void:
	_world.teleport_player(_rider, Vector3(p.x, _world.ground_y_at(p.x, p.y) + 0.3, p.y))
	_rider.set("face_yaw", atan2(d.x, d.y))
	_pc.set("cam_yaw", atan2(-d.x, -d.y))


func _watch(agents: Array) -> void:
	for a: Variant in agents:
		if a.rig == null or _by.has(a.rig):
			continue
		var ag: Variant = a
		var rig: CrowdRig = a.rig
		_by[rig] = _probe.call(&"watch", String(a.key), rig, func() -> float: return ag.speed_now,
			{"alive": func() -> bool: return ag.drawn, "dist": func() -> float: return Vector2(rig.global_position.x - _rider.global_position.x, rig.global_position.z - _rider.global_position.z).length()})


func _tell(label: String) -> void:
	var rows: Array = []
	for tr: Variant in _by.values():
		var q := Probe.analyse(tr)
		if int(q["walk_frames"]) > 0:
			rows.append(q)
	for k: Array in [["horse", _horse]]:
		if k[1] == null:
			continue
	var t := Probe.total(label, rows)
	t["each"] = rows
	_rows.append(t)
	print("FILM: " + Probe.line(t))
	(_probe.get("tracks") as Array).clear()
	_by.clear()


func _shoot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_out, name], 0.92)


## Into the saddle and down again from a standing camera, every second frame from the one before he is told to; then a
## few strides at the walk, the trot and the gallop from beside the road (mount_, down_, go_).
func _mount_film() -> void:
	var pts: PackedVector2Array = _world.get_road_splines()["east_caravan_highroad"]
	var i0 := 0
	while i0 < pts.size() - 3 and pts[i0].x < 45.0:
		i0 += 1
	var p := pts[i0]
	var d := (pts[i0 + 1] - p).normalized()
	_put(p, d)
	await _landed()
	_hour(11.0)
	var vm := ValleyMounts.of(_lv)
	vm.grant_horse(0)
	_horse = vm.body(0)
	var hp := p + Vector2(-d.y, d.x) * -1.3
	_horse.mode = &"idle"
	_horse.place(Vector3(hp.x, _world.ground_y_at(hp.x, hp.y), hp.y), atan2(d.x, d.y))
	await _frames(60)
	var cam := Camera3D.new()
	cam.fov = 45.0
	root.add_child(cam)
	var c3 := _horse.global_position
	for back: float in [-1.0, 1.0]:
		var eye := c3 + Vector3(-d.y, 0.0, d.x) * 4.6 * back * -1.0 + Vector3(d.x, 0.0, d.y) * -2.2 + Vector3(0.0, 1.7, 0.0)
		cam.look_at_from_position(eye, c3 + Vector3(0.0, 1.1, 0.0))
		if root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c3 + Vector3(0, 1.3, 0), eye, 1)).is_empty():
			break
	cam.make_current()
	await _frames(10)
	_rider.play_gesture(&"whistle")
	for k in 6:
		await _frames(8)
		await _shoot("whistle_%02d" % k)
	await _frames(40)
	await _shoot("mount_00")
	print("FILM: mount ", str(vm.mount(0)).left(120))
	for k in range(1, 40):
		if k > 6:
			await process_frame
			await process_frame
		await _shoot("mount_%02d" % k)
	await _frames(30)
	print("FILM: dismount ", str(vm.dismount(0, true)).left(120))
	for k in 40:
		if k > 6:
			await process_frame
			await process_frame
		await _shoot("down_%02d" % k)
	cam.queue_free()
	_pc.cam.make_current()
	await _frames(30)
	print("FILM: mount again ", str(vm.mount(0)).left(120))
	await _frames(80)
	_path = pts.slice(i0)
	_goal = 1
	physics_frame.connect(_drive)
	for k in 24:
		for _i in 10:
			await process_frame
			var f := _horse.forward()
			_pc.set("cam_yaw", atan2(-f.x, -f.z))
		await _shoot("go_%02d" % k)
	physics_frame.disconnect(_drive)
	_path = PackedVector2Array()
	_rider.move_dir = Vector3.ZERO


## The walker on the longest straight ahead, and a camera a few metres to the side of where they will pass.
func _side_camera(agents: Array) -> Camera3D:
	var space := root.get_world_3d().direct_space_state
	var best: Variant = null
	var best_d := INF
	var at := Vector3.ZERO
	var p := Vector3.ZERO
	for a: Variant in agents:
		if a.rig == null or a.speed_now < 0.5:
			continue
		var d := Vector2(a.rig.global_position.x, a.rig.global_position.z).distance_to(Vector2(_rider.global_position.x, _rider.global_position.z))
		if d >= best_d:
			continue
		var f := Vector3(sin(float(a.yaw)), 0.0, cos(float(a.yaw)))
		var mid: Vector3 = a.rig.global_position + f * 1.0
		for side: float in [1.0, -1.0]:
			var eye := mid + Vector3(f.z, 0.0, -f.x) * 4.2 * side
			eye.y = _world.ground_y_at(eye.x, eye.z) + 1.2
			var clear := true
			for k: float in [-1.0, 0.0, 1.0, 2.0]:           # their way in full view
				clear = clear and space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, mid + f * k + Vector3(0, 0.7, 0), 1)).is_empty()
			if clear:
				best_d = d
				best = a
				at = eye
				p = mid
				break
	if best == null:
		return null
	var cam := Camera3D.new()
	cam.fov = 50.0
	root.add_child(cam)
	cam.global_position = at
	cam.look_at(p + Vector3(0.0, 0.85, 0.0))
	cam.make_current()
	print("FILM: side camera on %s, %.1f m from the player, speed %.2f" % [String(best.key), best_d, float(best.speed_now)])
	return cam


func _roll(name: String, agents: Callable) -> void:
	_probe.set("on", true)
	for i in _n * _every:
		await process_frame
		_watch(agents.call())
		if _film and i % _every == 0:
			await _shoot("%s_%02d" % [name, i / _every])
	_probe.set("on", false)


func _settlement(ai: AiDirector) -> void:
	var sc := ai.settlements
	var rec: Dictionary = _rg.design.settlement_recs[0]
	for r: Dictionary in _rg.design.settlement_recs:
		if (r["buildings"] as Array).size() > (rec["buildings"] as Array).size():
			rec = r
	var c: Vector2 = rec["pos"]
	_put(c + Vector2(3, 3), Vector2(1, 0))
	await _until(func() -> bool: return _rg.collision_live(c.x, c.y), 60.0)
	await _landed()
	var best := 8.0
	var most := -1
	for q in range(6 * 6, 19 * 6):
		var n := 0
		for r: Dictionary in sc.roster_at(float(q) * 10.0):
			if String(r["phase"]) == "walk":
				n += 1
		if n > most:
			most = n
			best = float(q) / 6.0
	print("FILM: %s at %s, %d residents, most walk at %.2f h: %d" % [String(rec["id"]), str(c), int(sc.counts["agents"]), best, most])
	_hour(best)
	await _frames(240)
	var cam := _side_camera(sc.drawn_agents())
	if cam != null:
		await _frames(20)
		await _roll("side", func() -> Array: return sc.drawn_agents())
		_tell("settlement, standing camera")
		cam.queue_free()
		_pc.cam.make_current()
	# the ride through
	var dir := Vector2(1, 0)
	var longest := 0.0
	var poly := PackedVector2Array()
	for st: Dictionary in rec["streets"]:
		var pts: PackedVector2Array = st["points"]
		var len := 0.0
		for i in pts.size() - 1:
			len += pts[i].distance_to(pts[i + 1])
		if len > longest:
			longest = len
			poly = pts
	if poly.size() > 1:
		dir = (poly[1] - poly[0]).normalized()
		_put(poly[0], dir)
		await _landed()
		_hour(best)
		await _frames(200)
		var vm := ValleyMounts.of(_lv)
		vm.grant_horse(0)
		_horse = vm.body(0)
		_horse.mode = &"idle"
		_horse.place(Vector3(poly[0].x + 1.4, _world.ground_y_at(poly[0].x + 1.4, poly[0].y), poly[0].y), atan2(dir.x, dir.y))
		await _frames(20)
		print("FILM: mount ", str(vm.mount(0)).left(120))
		_path = poly
		_goal = 1
		physics_frame.connect(_drive)
		_probe.set("on", true)
		var th: Variant = _probe.call(&"watch", "horse", null, func() -> float: return absf(_horse.speed), {"body": _horse})
		var tr: Variant = _probe.call(&"watch", "rider", _rider.rig, func() -> float: return absf(_horse.speed))
		for i in int(minf(longest / 9.0, 9.0) * 60.0):
			await process_frame
			_watch(sc.drawn_agents())
			var f := _horse.forward()
			_pc.set("cam_yaw", atan2(-f.x, -f.z))
			if _film and i % _every == 0 and i / _every < _n * 3:
				await _shoot("ride_%02d" % (i / _every))
		_probe.set("on", false)
		for q: Variant in [th, tr]:
			print("FILM: " + Probe.line(Probe.analyse(q)))
			_rows.append(Probe.analyse(q))
		_tell("settlement, riding through")
		_path = PackedVector2Array()
		physics_frame.disconnect(_drive)
		vm.dismount(0, true)
		_horse = null


func _belorgard(ai: AiDirector) -> void:
	_put(Vector2(0, 7), Vector2(0, -1))
	await _landed()
	_hour(6.9)
	await _frames(300)
	for _i in 40:
		var n := 0
		for a: ValleyResidents.Agent in ai.residents.agents:
			if a.rig != null and a.drawn and a.speed_now > 0.5 and a.pos.distance_to(_rider.global_position) < 30.0:
				n += 1
		if n > 0:
			break
		await _frames(30)
	var cam := _side_camera(ai.residents.agents.filter(func(a: Variant) -> bool: return a.drawn))
	if cam != null:
		await _frames(6)
	await _roll("town", func() -> Array: return ai.residents.agents)
	_tell("Belorgard's square")



## The people of the highroad going past a camera at the roadside, one kind after another, and a merchants' caravan of the
## road traffic: road_<kind>_NN.jpg.
func _roads_film(ai: AiDirector) -> void:
	var rl: RoadLife = ValleyLife.of(_lv).provider("roadlife") as RoadLife
	var road: Dictionary = rl.roads(_lv).get("east_caravan_highroad", {})
	if road.is_empty():
		print("FILM: no highroad")
		return
	rl.visuals = false                       # the road to ourselves
	if rl.view != null and is_instance_valid(rl.view):
		rl.view.teardown()
		rl.view.queue_free()
		rl.view = null
	_hour(10.0)
	var cam := Camera3D.new()
	cam.fov = 42.0
	root.add_child(cam)
	var kinds: Dictionary = RoadLifeMix.doc()["kinds"]
	var at_s := float(road["len"]) * 0.5
	for kind: String in ["carter", "pilgrim", "rider", "shepherd", "patrol", "family"]:
		var spec: Dictionary = kinds[kind]
		var view := RoadLifeView.new()
		root.add_child(view)
		view.setup(ai.rigs, {"world_seed": ai.world_seed, "culture": String(_world.culture_id), "npc_mat": _world.get("_npc_mat"), "npc_glow": _world.get("_npc_glow"),
			"ground": func(x: float, z: float) -> float: return _world.ground_y_at(x, z)})
		var beasts: Dictionary = spec.get("animals", {}) if spec.get("animals") is Dictionary else {}
		var v := float(spec.get("speed_mps", 1.1))
		var p := {"sid": "film_" + kind, "id": hash(kind) & 0xFFFF, "kind": kind, "role": String(spec.get("role", "commoner")), "people": int((spec["people"] as Array)[1]), "names": [],
			"speed_mps": v, "rides": bool(spec.get("rides", false)), "prop": String(spec.get("prop", "")), "walk_pose": String(spec.get("walk_pose", "")),
			"walk_pose_all": bool(spec.get("walk_pose_all", false)), "state": "moving", "species": String(beasts.get("species", "")), "outfit": String(beasts.get("outfit", "")),
			"animals": int((beasts["count"] as Array)[1]) if beasts.has("count") else 0, "dog": bool(beasts.get("dog", false))}
		var s := at_s - v * 5.0
		var mid := rl.road_point(road, at_s)
		var d: Vector2 = mid["d"]
		var m2: Vector2 = mid["p"]
		var side := -1.0 if kind in ["pilgrim", "shepherd"] else 1.0        # the staff is in the right hand
		var stand := m2 + Vector2(d.y, -d.x) * (5.5 + 1.0 * side) * side + d * 1.0
		_put(m2 + Vector2(d.y, -d.x) * 14.0, -Vector2(d.y, -d.x))
		await _landed()
		var tread := 0.0
		var shot := 0
		var wait := 0
		while shot < _n:
			await process_frame
			var dt := root.get_process_delta_time()
			var body: RoadLifeView.Body = view._bodies.get(p["sid"])
			var there := body != null and body.rigs.size() >= int(p["people"])
			if there:
				s += v * dt
				tread += dt
			else:
				wait += 1
				OS.delay_msec(4)
				if wait > 4000:
					break
			var q := rl.road_point(road, s)
			var qd: Vector2 = q["d"]
			var at: Vector2 = (q["p"] as Vector2) + Vector2(-qd.y, qd.x) * 1.0
			p["pos"] = Vector3(at.x, _world.ground_y_at(at.x, at.y), at.y)
			p["yaw"] = atan2(qd.x, qd.y)
			view.update(dt, [p], Vector3(stand.x, 0.0, stand.y), Vector3(-d.y, 0.0, d.x))
			var look := (p["pos"] as Vector3) - Vector3(qd.x, 0.0, qd.y) * 1.6 + Vector3(0.0, 0.9, 0.0)
			cam.make_current()
			cam.look_at_from_position(Vector3(stand.x, _world.ground_y_at(stand.x, stand.y) + 1.5, stand.y), look)
			if there and tread > 2.0 and int(tread * 60.0) % maxi(1, _every) == 0:
				await _shoot("road_%s_%02d" % [kind, shot])
				shot += 1
		print("FILM: %s, %d of %d pictures" % [kind, shot, _n])
		view.teardown()
		view.queue_free()
	cam.queue_free()


## Into the Hollowbone Barrow by its door in the valley (the door's own function), looked at on four sides.
func _barrow_film() -> void:
	var vm := ValleyMounts.of(_lv)
	if vm.is_mounted(0):
		vm.dismount(0, true)
	_horse = null
	var door := _world.world_pos(Vector3(_world.anchors.dungeon_portal))
	_put(Vector2(door.x - 3.0, door.z), Vector2(1, 0))
	await _landed()
	await _shoot("barrow_0_door")
	_lv.call("action_toggle_dungeon")
	await _seconds(6.0)
	var from := _rider.face_yaw
	for k in 4:
		_rider.face_yaw = from + k * PI * 0.5
		_pc.set("cam_yaw", _rider.face_yaw + PI)
		await _frames(30)
		await _shoot("barrow_%d" % (k + 1))
	print("FILM: barrow at ", _rider.global_position)


# ------------------------------------------------------------------ is the wood where it stands?

const LOOK_LAYER := 1 << 18
const LOOK_PX := 48


## Every MultiMesh of the world (flora, crops, stones), up to three instances of each: a small camera above the place
## where the instance says it stands sees that MultiMesh and nothing else, and must see something there. The server's
## own copy is what is drawn and cannot be read back, so it is looked at (12-22: every tree of the valley said it stood
## in the woods and was drawn on the square). Planted: one of them is moved in the server only, and must be missed.
func _flora() -> bool:
	await _until(func() -> bool: return not _world.is_held(_rider), 90.0)
	await _seconds(6.0)
	var vp := SubViewport.new()
	vp.size = Vector2i(LOOK_PX, LOOK_PX)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.world_3d = root.get_world_3d()
	root.add_child(vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.cull_mask = LOOK_LAYER
	cam.near = 0.1
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 1.0
	cam.environment = env
	vp.add_child(cam)
	cam.current = true
	var seen := 0
	var missed: Array = []
	var kinds := {}
	var skipped := 0
	var victim: MultiMeshInstance3D = null
	for n: Node in root.find_children("*", "MultiMeshInstance3D", true, false):
		var m := n as MultiMeshInstance3D
		var mm := m.multimesh
		if mm == null or mm.mesh == null or not m.is_visible_in_tree() or m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY \
				or m.visibility_range_begin > 0.0 or mm.instance_count == 0 or mm.visible_instance_count == 0 or not _is_flora(m):
			skipped += 1
			continue
		var hits := await _look(vp, cam, m)
		if hits.is_empty():
			skipped += 1
			continue
		for h: Array in hits:
			seen += 1
			if not bool(h[0]):
				missed.append("%s #%d at %s" % [m.name, h[1], str(h[2])])
		kinds[String(m.name).rstrip("0123456789@_")] = true
		if victim == null and hits.all(func(h: Array) -> bool: return bool(h[0])):
			victim = m
	print("FLORA: %d instances of %d kinds looked at, %d not drawn where they stand (%d other sets left out)" % [seen, kinds.size(), missed.size(), skipped])
	for l: String in missed.slice(0, 20):
		print("FLORA: missed ", l)
	var caught := false
	if victim != null:
		RenderingServer.instance_set_transform(victim.get_instance(), victim.global_transform.translated(Vector3(0.0, -400.0, 0.0)))
		var bad := await _look(vp, cam, victim)
		RenderingServer.instance_set_transform(victim.get_instance(), victim.global_transform)
		caught = bad.any(func(h: Array) -> bool: return not bool(h[0]))
	print("FLORA: planted fault (%s moved in the server only) %s" % [victim.name if victim != null else "none", "caught" if caught else "NOT caught"])
	var ok := seen >= 60 and missed.is_empty() and caught
	print("FLORA: ", "PASS" if ok else "FAIL")
	return ok


## The world's own standing sets: not animals, sparks, flames or water that move or come and go.
func _is_flora(m: MultiMeshInstance3D) -> bool:
	var p: Node = m
	while p != null and p != _world:
		if p is CreatureCrowd or p is AiDirector:
			return false
		p = p.get_parent()
	if p == null:
		return false
	for w: String in ["Smoke", "Fire", "Flame", "Mist", "Dust", "Drip", "Spark", "Rain", "Critter", "Moth", "Vfx", "VFX"]:
		if String(m.name).contains(w):
			return false
	return true


## [[seen, index, place]] for the first, the middle and the last instance.
func _look(vp: SubViewport, cam: Camera3D, m: MultiMeshInstance3D) -> Array:
	var mm := m.multimesh
	var n := mm.visible_instance_count if mm.visible_instance_count > 0 else mm.instance_count
	var out: Array = []
	var was := m.layers
	m.layers = was | LOOK_LAYER
	var box := mm.mesh.get_aabb()
	var asked := {}
	for i: int in [0, n / 2, n - 1]:
		if asked.has(i):
			continue
		asked[i] = true
		var x := m.global_transform * mm.get_instance_transform(i)
		if absf(x.basis.determinant()) < 1e-6:
			continue                          # hidden on purpose
		var b := x * box
		var c := b.get_center()
		cam.size = maxf(maxf(b.size.x, b.size.z) * 1.1, 0.1)
		cam.far = b.size.y + 60.0
		cam.look_at_from_position(Vector3(c.x, b.end.y + 30.0, c.z), c, Vector3.FORWARD)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		var lit := 0
		for px in LOOK_PX * LOOK_PX:
			if img.get_pixel(px % LOOK_PX, px / LOOK_PX).get_luminance() > 0.004:
				lit += 1
		out.append([lit >= LOOK_PX * LOOK_PX / 100, i, c.snapped(Vector3.ONE * 0.1)])
	m.layers = was
	return out
