extends "res://tools/visual_audit/route_perf.gd"
## Photographs of every outlying settlement in the real game (launcher, New Journey, High, 1920x1080), for the PC lead
## (docs/slice/b1/SETTLEMENTS.md section 17):
##   REALM_REGION=1 godot --path game --script res://world/settlement/tools/settlement_photos.gd -- out=<dir> \
##       --saves-root=<dir> --prefs-dir=<dir> [hours=12,21] [only=hamlet_1]
## Per settlement and hour, three pictures from an eye 1.7 m up (a free camera; the player stands 3 m behind it, so the
## pager, the people and the animals wake as for a visitor):
##   <hamlet>_<hh>_a_entrance  from the arrival point on its road, looking at the centre;
##   <hamlet>_<hh>_b_square    from the centre's near edge, looking at the landmark (the thing worth the ride);
##   <hamlet>_<hh>_c_inn       9 m out from the inn's door, looking at it.
## The Road In's start choice is answered (skip) and its card stepped aside before the first picture, as region_ride.gd
## does; each picture waits until the ground under the eye is live and the arrival hold is over. Prints one line per
## picture with its place, the blocks live and the draw calls of that frame, and writes photos.json.

const EYE_M := 1.7

var _hours: Array[int] = [12, 21]
var _only := ""


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("hours="):
			_hours.clear()
			for h: String in a.get_slice("=", 1).split(",", false):
				_hours.append(int(h))
		elif a.begins_with("only="):
			_only = a.get_slice("=", 1)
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
	while _valley() == null and Time.get_ticks_msec() - t0 < 90000:
		await process_frame
	await _seconds(8.0)
	var lv := _valley()
	if lv == null:
		print("settlement_photos: no valley")
		quit(1)
		return
	var world: ValleyWorld = lv.get("world")
	var rg: RegionPager = world.region
	if rg == null or rg.design == null or rg.design.settlement_recs.is_empty():
		print("settlement_photos: no settlements (set REALM_REGION=1)")
		quit(1)
		return
	var rider := lv.get("player_actor") as RigActor
	var pc := lv.get("player_ctrl") as PlayerController
	pc.set("input_enabled", false)
	var orient := ValleyOrientation.of(lv)
	if orient != null:
		if ValleyOrientation.is_asking(lv):
			orient.call("_on_road_choice", "skip")
		else:
			orient.choose("skip")
		orient.choose("hide")
		await _seconds(0.5)
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	lv.call("set_live_weather", "clear")
	var cam := Camera3D.new()
	cam.far = 1200.0
	cam.fov = 62.0
	root.add_child(cam)
	var rows: Array = []
	for rec: Dictionary in rg.design.settlement_recs:
		var hid := String(rec["hamlet_id"])
		if _only != "" and hid != _only:
			continue
		var c: Vector2 = rec["pos"]
		var arr: Vector2 = rec["arrival"]
		var inn := {}
		var mark := {}
		for b: Dictionary in rec["buildings"]:
			if String(b["role"]) == "inn" and inn.is_empty():
				inn = b
			elif String(b["role"]) == "landmark" and mark.is_empty():
				mark = b
		var to_c := (c - arr).normalized()
		var views: Array = [["a_entrance", arr, c]]
		var look_m: Vector2 = (mark["pos"] as Vector2) if not mark.is_empty() else c + to_c * 20.0
		var sq_from := c - (look_m - c).normalized() * 6.0
		views.append(["b_square", sq_from, look_m])
		if not inn.is_empty():
			var dv: Vector2 = inn["door"]
			var out_d := (dv - (inn["pos"] as Vector2)).normalized()
			views.append(["c_inn", dv + out_d * 9.0, dv])
		for hour: int in _hours:
			var snap: Dictionary = (lv.get("session").call("sync_weather_to_world", String(world.biome_id), -1, true) as Dictionary).duplicate(true)
			snap["hour"] = hour
			snap["minute"] = 0
			for v: Array in views:
				var at: Vector2 = v[1]
				var tgt: Vector2 = v[2]
				var d := (tgt - at).normalized()
				var stand := at - d * 3.0
				world.teleport_player(rider, Vector3(stand.x, world.ground_y_at(stand.x, stand.y) + 0.3, stand.y))
				rider.set("face_yaw", atan2(d.x, d.y))
				pc.set("cam_yaw", atan2(-d.x, -d.y))
				await _until(func() -> bool: return rg.collision_live(at.x, at.y) and rg.collision_live(tgt.x, tgt.y), 60.0)
				await _seconds(2.0)
				lv.get("atmosphere_rig").call("apply_snapshot", snap, {"target_center": Vector3(at.x, world.ground_y_at(at.x, at.y), at.y),
					"volume_radius": 18.0, "volume_height": 13.0, "apply_shader_globals": true, "precip_density_scale": 1.0})
				var eye := Vector3(at.x, world.ground_y_at(at.x, at.y) + EYE_M, at.y)
				cam.global_position = eye
				cam.look_at(Vector3(tgt.x, world.ground_y_at(tgt.x, tgt.y) + 2.0, tgt.y))
				cam.make_current()
				await _seconds(1.5)
				var name := "%s_%02d_%s" % [hid, hour, v[0]]
				var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
				print("settlement_photos: %s at (%.1f, %.1f) looking at (%.1f, %.1f), live %d, calls %d" % [name, at.x, at.y, tgt.x,
					tgt.y, int(rg.stats["blocks_live"]), calls])
				rows.append({"name": name, "at": [at.x, at.y], "look": [tgt.x, tgt.y], "hour": hour, "calls": calls,
					"trade": rec["trade"], "centre": rec["centre"], "pattern": rec["pattern"]})
				await _save(name)
	_write("photos.json", {"gpu": RenderingServer.get_video_adapter_name(), "rows": rows})
	quit()


func _until(done: Callable, seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end and not bool(done.call()):
		await process_frame
