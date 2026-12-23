extends "res://world/region/tools/region_journey.gd"
## The horse looked at from beside her where the ground is not smooth (lane prod-motion): through a gate, on and off a
## bridge, and up a bank with a jump. A camera at the roadside goes along with her; every `every`th frame is a picture.
##   REALM_REGION=1 godot --path game --fixed-fps 60 --script res://tools/motion/horse_film.gd -- out=<dir>
##     --saves-root=<dir> --prefs-dir=<dir> [every=4] [only=gate] [to=<settlement>: a real ride there, see _real_ride] [seed 1's places: at=<name>:x,z>x,z ...]

var _step_n := 4
var _gate_only := false
var _to := ""
var _stood := 0.0
var _mark := Vector2.INF
var _stands_n := 0
var _cam: Camera3D = null


func _run() -> void:
	# Seed 1's own: Fenothas's gate from outside, Belorgard's bridge both ways, along the road ([name, way, seen from behind]).
	var over := [Vector2(-50.0, 5.0), Vector2(-66.0, 5.5), Vector2(-82.0, 7.0), Vector2(-90.0, 11.0), Vector2(-104.0, 20.0)]
	var backwards := over.duplicate()
	backwards.reverse()
	var places: Array = [["gate", [Vector2(-446.0, 45.0), Vector2(-459.2, 43.8), Vector2(-470.5, 42.7), Vector2(-478.5, 41.6)], true], ["bridge_on", over, false], ["bridge_off", backwards, false]]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("every="):
			_step_n = int(a.get_slice("=", 1))
		elif a.begins_with("to="):
			_to = a.substr(3)
		elif a == "only=gate":
			places = places.slice(0, 1)
			_gate_only = true
		elif a.begins_with("at="):
			var v := a.substr(3).split(":")
			var e := v[1].split(">")
			places.append([v[0], Array(e).map(func(q: String) -> Vector2: return Vector2(q.split_floats(",")[0], q.split_floats(",")[1])), false])
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _set_res(Vector2i(1920, 1080))
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	await _seconds(3.0)
	var menu := _menu()
	menu.call("start_new_game_flow", 1)
	await _seconds(1.0)
	menu.call("launch_new_world")
	var t0 := Time.get_ticks_msec()
	while _valley() == null and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	await _seconds(8.0)
	_lv = _valley()
	_world = _lv.get("world") if _lv != null else null
	_rg = _world.region if _world != null else null
	if _rg == null:
		print("HORSE_FILM: no country (set REALM_REGION=1)")
		quit(1)
		return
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
	var hud: Variant = _lv.get("hud")
	if hud is CanvasItem:
		(hud as CanvasItem).visible = false
	_lv.call("set_live_weather", "clear")
	var sky: Variant = _lv.get("atmosphere_rig")
	if sky is AtmosphereRig:
		(sky as AtmosphereRig).set_hour(10.5, true)
	var vm := ValleyMounts.of(_lv)
	vm.grant_horse(0)
	_horse = vm.body(0)
	if _to != "":
		await _real_ride(vm)
		quit()
		return
	_cam = Camera3D.new()
	_cam.fov = 40.0
	root.add_child(_cam)
	for pl: Array in places:
		await _pass(vm, pl[0], pl[1], pl[2], false)
	var bank := await _find_bank() if not _gate_only else []
	if _gate_only:
		pass
	elif bank.is_empty():
		print("HORSE_FILM: no bank of 0.75 to 1.0 m found")
	else:
		await _pass(vm, "bank", bank, false, true)
	quit()


func _come(p: Vector2) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 90000:
		await process_frame
		if _world.ground_live_at(p.x, p.y) and (_rg.collision_live(p.x, p.y) or ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(p)):
			return


func _pass(vm: ValleyMounts, name: String, way_pts: Array, behind: bool, sprint: bool) -> void:
	var a: Vector2 = way_pts[0]
	var b: Vector2 = way_pts[-1]
	var goal := 1
	if vm.is_mounted(0):
		vm.dismount(0, true)
	_world.teleport_player(_rider, Vector3(a.x, _world.ground_y_at(a.x, a.y) + 0.3, a.y))
	await _come(a)
	await _come(b)
	for q: Vector2 in way_pts:
		await _come(q)
	await _seconds(6.0)                       # a settlement still being set down has a fence round it (RegionPager._site_fence)
	var d := ((way_pts[1] as Vector2) - a).normalized()
	_horse.mode = &"idle"
	_horse.place(Vector3(a.x, _world.ground_y_at(a.x, a.y), a.y), atan2(d.x, d.y))
	await _seconds(0.3)
	print("HORSE_FILM: %s mount %s" % [name, vm.mount(0)])
	await _seconds(1.6)
	var n := 0
	var f := 0
	var t := 0.0
	var worst := 0.0
	while t < 14.0 and _p2().distance_to(b) > 3.0:
		while goal < way_pts.size() - 1 and _p2().distance_to(way_pts[goal]) < 4.0:
			goal += 1
		var way := ((way_pts[goal] as Vector2) - _p2()).normalized()
		d = d.lerp(way, 0.05).normalized()
		var side := Vector2(-d.y, d.x)
		_rider.move_dir = Vector3(way.x, 0.0, way.y)
		_rider.ahead = true
		_rider.sprint = sprint
		_cam.make_current()
		var at := _p2() + d * 1.0
		var eye := _p2() + (side * 1.6 - d * 6.0 if behind else side * 6.5 - d * 0.5)
		_cam.look_at_from_position(Vector3(eye.x, maxf(_world.ground_y_at(eye.x, eye.y) + 1.4, _horse.global_position.y + (2.2 if behind else 0.9)), eye.y), Vector3(at.x, _horse.global_position.y + 1.1, at.y))
		await process_frame
		var y := _horse.global_position.y
		t += 1.0 / 60.0
		f += 1
		worst = maxf(worst, absf(_horse.global_position.y - y))
		if _horse.refusal == &"wall":
			for k: float in [0.0, -0.42, 0.42]:
				var h := Vector3(d.x, 0.0, d.y)
				var from := _horse.global_position + Vector3(d.y, 0.0, -d.x) * k + Vector3(0.0, HorseBody.WALL_RAY_Y, 0.0)
				var hit := root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + h * 2.0 + Vector3(0.0, _world.ground_y_at(from.x + h.x * 2.0, from.z + h.z * 2.0) + HorseBody.WALL_RAY_Y - from.y, 0.0), 1, _horse.exclude))
				if not hit.is_empty():
					print("HORSE_FILM: stands before %s, %.2f m on, normal %s" % [(hit["collider"] as Node).get_path(), from.distance_to(hit["position"]), (hit["normal"] as Vector3).snappedf(0.01)])
		if f % _step_n == 0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [_out, name, n], 0.9)
			print("HORSE_FILM: %s %03d at (%.1f, %.1f, y %.2f) %.1f m/s %s %s" % [name, n, _p2().x, _p2().y, _horse.global_position.y, _horse.speed, _horse.gait, _horse.refusal])
			n += 1
	_rider.move_dir = Vector3.ZERO
	print("HORSE_FILM: %s, %d pictures, ended %.1f m from the end" % [name, n, _p2().distance_to(b)])


## A bank of 0.75 to 1 m near the gate's road with twelve level metres before it and four beyond: [from, to].
func _find_bank() -> Array:
	for home: Vector2 in [Vector2(-440.0, 45.0), Vector2(0.0, 0.0), Vector2(-100.0, 120.0)]:
		for r in range(16, 400, 4):
			for k in 40:
				var p := home + Vector2.from_angle(k * TAU / 40.0) * r
				if not _world.ground_live_at(p.x, p.y):
					continue
				var y0 := float(_world.ground_y_at(p.x, p.y))
				for h in 8:
					var d := Vector2.from_angle(h * TAU / 8.0)
					var y1 := float(_world.ground_y_at(p.x + d.x * 0.5, p.y + d.y * 0.5))
					if y1 - y0 < 0.74 or y1 - y0 > 1.01:
						continue
					var ok := true
					for m in range(1, 12):
						ok = ok and absf(float(_world.ground_y_at(p.x - d.x * m, p.y - d.y * m)) - y0) < 0.8
					for m in range(1, 5):
						ok = ok and absf(float(_world.ground_y_at(p.x + d.x * (0.5 + m), p.y + d.y * (0.5 + m))) - y1) < 0.45
					if not ok:
						continue
					var q := PhysicsRayQueryParameters3D.create(Vector3(p.x - d.x * 12.0, y0 + 1.6, p.y - d.y * 12.0), Vector3(p.x + d.x * 5.0, y1 + 1.6, p.y + d.y * 5.0), 1)
					if root.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
						print("HORSE_FILM: a bank of %.2f m at %s" % [y1 - y0, p])
						return [p - d * 11.0, p, p + d * 6.0]
	return []


## to=<settlement>: from Belorgard along the roads to it at the gallop, as a player rides, nothing waited for: every stand of
## more than 0.3 s is printed with what stands before her. In real time (no --fixed-fps), with a user folder of its own
## (APPDATA) for a cold cache.
func _real_ride(vm: ValleyMounts) -> void:
	var pts := PackedVector2Array()
	var adj: Array = []
	for id: Variant in _rg.design.road_splines:
		_add_poly(pts, adj, _rg.design.road_splines[id] as PackedVector2Array)
	for rec0: Dictionary in _rg.design.settlement_recs:
		for st: Dictionary in rec0["streets"]:
			_add_poly(pts, adj, st["points"] as PackedVector2Array)
	for i in pts.size():
		for j in range(i + 1, pts.size()):
			if not (adj[i] as Array).has(j) and pts[i].distance_to(pts[j]) < 14.0:
				(adj[i] as Array).append(j)
				(adj[j] as Array).append(i)
	var goal := Vector2.INF
	for rec: Dictionary in _rg.design.settlement_recs:
		if String(rec.get("name", "")) == _to:
			goal = rec["pos"]
	if goal == Vector2.INF:
		print("HORSE_RIDE: no such place: ", _to)
		return
	var tree := _dijkstra(pts, adj, _nearest(pts, _p2()))
	var prev: PackedInt32Array = tree[1]
	var k := _nearest(pts, goal)
	var path := PackedVector2Array()
	while k >= 0:
		path.append(pts[k])
		k = prev[k]
	path.reverse()
	var d := (path[2] - path[0]).normalized()
	_horse.mode = &"idle"
	_horse.place(Vector3(path[0].x, _world.ground_y_at(path[0].x, path[0].y), path[0].y), atan2(d.x, d.y))
	await _seconds(0.4)
	vm.mount(0)
	await _seconds(1.5)
	physics_frame.connect(_drive)
	physics_frame.connect(_watch_stand)
	var t0 := Time.get_ticks_msec()
	var ok := await _go(path, true, "", 9.0)
	print("HORSE_RIDE: %s to %s in %.0f s, %d points, %d stands of more than 0.3 s, stuck %d" % ["reached" if ok else "NOT reached", _to, (Time.get_ticks_msec() - t0) / 1000.0, path.size(), _stands_n, _stuck_n])


func _watch_stand() -> void:
	var p := _p2()
	if _mark == Vector2.INF or p.distance_to(_mark) > 0.4:
		if _stood > 0.3:
			print("HORSE_RIDE: went on after %.1f s" % _stood)
		_mark = p
		_stood = 0.0
		return
	var was := _stood
	_stood += 1.0 / Engine.physics_ticks_per_second
	if was <= 0.3 and _stood > 0.3:
		_stands_n += 1
		var h := _horse.forward()
		var from := _horse.global_position + Vector3(0.0, HorseBody.WALL_RAY_Y, 0.0)
		var hit := root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + h * 2.4, 1, _horse.exclude))
		var fence := false
		for run: Variant in _rg.site_runs:
			fence = fence or (run.fence != null and not hit.is_empty() and run.fence == hit["collider"])
		var bl: Variant = _rg.block_at(from.x + h.x * 2.4, from.z + h.z * 2.4)
		if bl != null and bl.fence != null and not hit.is_empty() and bl.fence == hit["collider"]:
			fence = true                       # a whole block of ground that is not live yet
		print("HORSE_RIDE: stands at (%.1f, %.1f), %s, before %s%s" % [p.x, p.y, _horse.refusal_was, (hit["collider"] as Node).get_path() if not hit.is_empty() else "nothing", " (a fence of the pager's)" if fence else ""])
