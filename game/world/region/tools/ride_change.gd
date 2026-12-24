extends "res://world/settlement/tools/tier_frames.gd"
## The step from a place's silhouette to its whole houses, as one sees it who comes to it: at a gallop and on foot, by day and at
## dusk. GPU:
##
##   REALM_REGION=1 godot --path game --script res://world/region/tools/ride_change.gd -- out=<dir> --saves-root=<dir> \
##       --prefs-dir=<dir> place=village:hearthfolk [quit_s=280]
##
## For each of the first two changes of an approach it writes four frames before and four after:
## <gallop|foot>_<hour>_<n>_<k>.png, k 0..3 the last frames with the silhouette, 4..7 one, two, six and twenty frames on.
const KEEP := 4
const AFTER := [1, 2, 6, 20]
const SMALL := Vector2i(1280, 720)

var _cam: Camera3D = null


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	SettlementPlanner.tool_facts = [Lab.facts_of(String(args.get("place", "village:hearthfolk")))]
	DirAccess.make_dir_recursive_absolute(_out)
	create_timer(String(args.get("quit_s", "280")).to_float()).timeout.connect(func() -> void:
		print("C stopped: watchdog")
		OS.kill(OS.get_process_id()))
	await _set_res(Vector2i(1920, 1080))
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	await _seconds(2.0)
	var t0 := Time.get_ticks_msec()
	_menu().call("start_new_game_flow", 1)
	await _seconds(0.5)
	_menu().call("set_world_seed", 1)
	_menu().call("launch_new_world")
	while _valley() == null:
		await process_frame
	print("C in the world after %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	await _seconds(4.0)
	var lv := _valley()
	var world: ValleyWorld = lv.get("world")
	var rg: RegionPager = world.region
	var orient := ValleyOrientation.of(lv)
	if orient != null:                     # no opening card before the picture
		if orient.has_method("_on_road_choice"):
			orient.call("_on_road_choice", "skip")
		orient.choose("skip")
		orient.choose("hide")
	var rider := lv.get("player_actor") as RigActor
	(lv.get("player_ctrl") as PlayerController).set("input_enabled", false)
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	lv.call("set_live_weather", "clear")
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	_cam = Camera3D.new()
	_cam.far = 1600.0
	_cam.fov = 62.0
	root.add_child(_cam)
	_cam.make_current()
	rider.visible = false
	# A silhouette grown for the first time takes its while: how long, and then nobody looks at a town that has none yet.
	await _until(func() -> bool: return rg.far_sites_ready(), 120.0)
	print("C silhouettes %s %.1f s after the start" % ["ready" if rg.far_sites_ready() else "NOT READY", (Time.get_ticks_msec() - t0) / 1000.0])
	var rec: Dictionary = rg.design.settlement_recs[0]
	var way := _way_to(rg.design, rec)
	print("C %s %s, %d buildings, a way of %d m" % [rec["culture"], rec.get("tier", "?"), (rec["buildings"] as Array).size(), int(SettlementPlanner.poly_len(way))])
	for hour: int in [12, 19]:
		var seen := await _approach(lv, world, rg, rider, rec, way, 0.0, 13.0, "gallop", hour)
		await _approach(lv, world, rg, rider, rec, way, maxf(seen - 6.0, 0.0), 1.9, "foot", hour)
	print("C done")
	OS.kill(OS.get_process_id())


## The region's road into the place, from as far as 430 m off to its arrival.
func _way_to(design: RegionDesign, rec: Dictionary) -> PackedVector2Array:
	var c: Vector2 = rec["pos"]
	var gate: Vector2 = rec["arrival"]
	var best := PackedVector2Array()
	for rd: Dictionary in design.plan["roads"]:
		var pts: PackedVector2Array = rd["points"]
		if SettlementPlanner.poly_dist(gate, pts) > 30.0:
			continue
		for turned in 2:
			var line := pts.duplicate()
			if turned == 1:
				line.reverse()
			var out := PackedVector2Array()
			var on := false
			for p in line:
				on = on or p.distance_to(c) < 440.0
				if on:
					out.append(p)
				if on and p.distance_to(c) < gate.distance_to(c) + 6.0:
					break
			if out.size() > 1 and out[0].distance_to(c) > 200.0 and out[out.size() - 1].distance_to(c) < 200.0 and SettlementPlanner.poly_len(out) > SettlementPlanner.poly_len(best):
				best = out
	return best if best.size() > 1 else PackedVector2Array([gate + (gate - c).normalized() * 330.0, gate])


## Comes along `way` from `k` metres on at `speed`; returns how far on the first change was.
func _approach(lv: Node, world: ValleyWorld, rg: RegionPager, rider: RigActor, rec: Dictionary, way: PackedVector2Array, k: float, speed: float, what: String, hour: int) -> float:
	var sid := String(rec["id"])
	var c: Vector2 = rec["pos"]
	var mine: Array = rg.site_runs.filter(func(run: Object) -> bool: return String((run.get("st") as Dictionary).get("settlement", "")) == sid)
	var far := way[0] + (way[0] - c).normalized() * 500.0
	world.teleport_player(rider, Vector3(far.x, world.ground_y_at(far.x, far.y) + 0.3, far.y))
	await _until(func() -> bool: return mine.all(func(run: Object) -> bool: return int(run.get("state")) != RegionPager.LIVE), 12.0)
	var L := SettlementPlanner.poly_len(way)
	var p: Vector2 = SettlementPlanner.poly_at(way, k)[0]
	world.teleport_player(rider, Vector3(p.x, world.ground_y_at(p.x, p.y) + 0.3, p.y))
	var snap: Dictionary = (lv.get("session").call("sync_weather_to_world", String(world.biome_id), -1, true) as Dictionary).duplicate(true)
	snap["hour"] = hour
	snap["minute"] = 0
	lv.get("atmosphere_rig").call("apply_snapshot", snap, {"target_center": Vector3(p.x, world.ground_y_at(p.x, p.y), p.y),
		"volume_radius": 18.0, "volume_height": 13.0, "apply_shader_globals": true, "precip_density_scale": 1.0})
	# Stand until the far form is there, as it is for one who has come from further off.
	var up := 2.9 if what == "gallop" else 1.7
	_look_on(world, way, k, L, c, up)
	await _seconds(5.0)
	var live := {}
	for run: Object in mine:
		live[run] = int(run.get("state")) == RegionPager.LIVE
	print("C %s %d h: starts %d m from the middle, %d of its %d parts whole already, %d with a silhouette" % [what, hour, int(p.distance_to(c)), live.values().count(true), mine.size(),
		mine.filter(func(run: Object) -> bool: return not (run.get("far") as Dictionary).is_empty()).size()])
	var ring: Array[Image] = []
	var first := -1.0
	var n := 0
	var shots := 0
	var since := 99
	var worst := 0.0
	var last := Time.get_ticks_usec()
	while k < L - 4.0 and n < 2:
		var now := Time.get_ticks_usec()
		var dt := minf(float(now - last) / 1000000.0, 0.05)
		worst = maxf(worst, float(now - last) / 1000.0)
		last = now
		k += speed * dt
		var q := _look_on(world, way, k, L, c, up)
		rider.global_position = Vector3(q.x, world.ground_y_at(q.x, q.y) + 0.05, q.y)
		await RenderingServer.frame_post_draw
		if since < 21:
			since += 1
			if AFTER.has(since):
				_shot().save_png("%s/%s_%d_%d_%d.png" % [_out, what, hour, n, KEEP + AFTER.find(since)])
				shots += 1
			if since == 20:
				n += 1
			continue
		var came: Array = mine.filter(func(run: Object) -> bool: return int(run.get("state")) == RegionPager.LIVE and not live[run])
		if came.is_empty():
			ring.append(_shot())
			if ring.size() > KEEP:
				ring.pop_front()
			continue
		if first < 0.0:
			first = k
		print("C %s %d h: change %d at %.0f m along, %.0f m from the middle: %s" % [what, hour, n, k, q.distance_to(c), came.map(func(run: Object) -> String: return String((run.get("st") as Dictionary)["id"]))])
		# The frame that shows the change is the first after; the silhouette's are those in the ring.
		_shot().save_png("%s/%s_%d_%d_%d.png" % [_out, what, hour, n, KEEP])
		for i in ring.size():
			ring[i].save_png("%s/%s_%d_%d_%d.png" % [_out, what, hour, n, i])
		since = 1
		for run2: Object in mine:
			live[run2] = int(run2.get("state")) == RegionPager.LIVE
	print("C %s %d h: %d changes, %d frames, slowest frame with the picture taking %.0f ms" % [what, hour, n, shots, worst])
	return first


func _shot() -> Image:
	var img := root.get_texture().get_image()
	img.resize(SMALL.x, SMALL.y, Image.INTERPOLATE_BILINEAR)
	return img


func _look_on(world: ValleyWorld, way: PackedVector2Array, k: float, L: float, c: Vector2, up: float) -> Vector2:
	var q: Vector2 = SettlementPlanner.poly_at(way, minf(k, L))[0]
	_cam.global_position = Vector3(q.x, world.ground_y_at(q.x, q.y) + up, q.y)
	_cam.look_at(Vector3(c.x, world.ground_y_at(c.x, c.y) + 4.0, c.y))
	return q
