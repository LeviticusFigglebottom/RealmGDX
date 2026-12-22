extends "res://world/region/tools/region_journey.gd"
## The horse looked at from beside her where the ground is not smooth (lane prod-motion): through a gate, on and off a
## bridge, and up a bank with a jump. A camera at the roadside goes along with her; every `every`th frame is a picture.
##   REALM_REGION=1 godot --path game --fixed-fps 60 --script res://tools/motion/horse_film.gd -- out=<dir>
##     --saves-root=<dir> --prefs-dir=<dir> [every=4] [seed 1's places: at=<name>:x,z>x,z ...]

var _step_n := 4
var _cam: Camera3D = null


func _run() -> void:
	var places: Array = [["gate", Vector2(-446.0, 45.0), Vector2(-486.0, 41.5)], ["bridge_on", Vector2(-58.0, 5.0), Vector2(-104.0, 17.0)], ["bridge_off", Vector2(-104.0, 17.0), Vector2(-58.0, 5.0)]]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("every="):
			_step_n = int(a.get_slice("=", 1))
		elif a.begins_with("at="):
			var v := a.substr(3).split(":")
			var e := v[1].split(">")
			places.append([v[0], Vector2(e[0].split_floats(",")[0], e[0].split_floats(",")[1]), Vector2(e[1].split_floats(",")[0], e[1].split_floats(",")[1])])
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
	_cam = Camera3D.new()
	_cam.fov = 40.0
	root.add_child(_cam)
	for pl: Array in places:
		await _pass(vm, pl[0], pl[1], pl[2], false)
	var bank := await _find_bank()
	if bank.is_empty():
		print("HORSE_FILM: no bank of 0.75 to 1.0 m found")
	else:
		await _pass(vm, "bank", bank[0], bank[1], true)
	quit()


func _come(p: Vector2) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 90000:
		await process_frame
		if _world.ground_live_at(p.x, p.y) and (_rg.collision_live(p.x, p.y) or ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(p)):
			return


func _pass(vm: ValleyMounts, name: String, a: Vector2, b: Vector2, sprint: bool) -> void:
	if vm.is_mounted(0):
		vm.dismount(0, true)
	_world.teleport_player(_rider, Vector3(a.x, _world.ground_y_at(a.x, a.y) + 0.3, a.y))
	await _come(a)
	await _come(b)
	await _seconds(1.0)
	var d := (b - a).normalized()
	_horse.mode = &"idle"
	_horse.place(Vector3(a.x, _world.ground_y_at(a.x, a.y), a.y), atan2(d.x, d.y))
	await _seconds(0.3)
	print("HORSE_FILM: %s mount %s" % [name, vm.mount(0)])
	await _seconds(1.6)
	var side := Vector2(-d.y, d.x)
	var n := 0
	var f := 0
	var t := 0.0
	var worst := 0.0
	while t < 14.0 and _p2().distance_to(b) > 3.0:
		var way := (b - _p2()).normalized()
		_rider.move_dir = Vector3(way.x, 0.0, way.y)
		_rider.ahead = true
		_rider.sprint = sprint
		_cam.make_current()
		var at := _p2() + d * 1.0
		var eye := _p2() + side * 6.5 - d * 0.5
		_cam.look_at_from_position(Vector3(eye.x, maxf(_world.ground_y_at(eye.x, eye.y) + 1.4, _horse.global_position.y + 0.9), eye.y), Vector3(at.x, _horse.global_position.y + 1.1, at.y))
		await process_frame
		var y := _horse.global_position.y
		t += 1.0 / 60.0
		f += 1
		worst = maxf(worst, absf(_horse.global_position.y - y))
		if f % _step_n == 0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [_out, name, n], 0.9)
			print("HORSE_FILM: %s %03d at (%.1f, %.1f, y %.2f) %.1f m/s %s %s" % [name, n, _p2().x, _p2().y, _horse.global_position.y, _horse.speed, _horse.gait, _horse.refusal])
			n += 1
	_rider.move_dir = Vector3.ZERO
	print("HORSE_FILM: %s, %d pictures, ended %.1f m from the end" % [name, n, _p2().distance_to(b)])


## A bank of 0.75 to 1 m near the gate's road with twelve level metres before it and four beyond: [from, to].
func _find_bank() -> Array:
	for r in range(20, 300, 6):
		for k in 24:
			var p := Vector2(-440.0, 45.0) + Vector2.from_angle(k * TAU / 24.0) * r
			if _rg.page_field(p.x, p.y) == null:
				continue
			for h in 8:
				var d := Vector2.from_angle(h * TAU / 8.0)
				var y0 := float(_world.ground_y_at(p.x, p.y))
				var y1 := float(_world.ground_y_at(p.x + d.x * 0.6, p.y + d.y * 0.6))
				if y1 - y0 < 0.74 or y1 - y0 > 1.01:
					continue
				var ok := true
				for m in range(1, 13):
					ok = ok and absf(float(_world.ground_y_at(p.x - d.x * m, p.y - d.y * m)) - y0) < 0.55
				for m in range(1, 6):
					ok = ok and absf(float(_world.ground_y_at(p.x + d.x * (0.6 + m), p.y + d.y * (0.6 + m))) - y1) < 0.3
				if ok:
					await _come(p)
					var q := PhysicsRayQueryParameters3D.create(Vector3(p.x - d.x * 12.0, y0 + 1.4, p.y - d.y * 12.0), Vector3(p.x + d.x * 6.0, y1 + 1.4, p.y + d.y * 6.0), 1)
					if root.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
						print("HORSE_FILM: a bank of %.2f m at %s" % [y1 - y0, p])
						return [p - d * 12.0, p + d * 6.0]
	return []
