extends SceneTree
## Lane mount-b frames (docs/prod/mount-b/README.md), from the real Living Valley (seed 1), windowed 1920x1080:
##   godot --path game --script res://tools/visual_audit/mount_b_frames.gd -- out=<dir>
## The shots the brief leaves to this lane (M2-M6 and M12 wait on the combat-anim lane's riding pose):
##   mb_m9_stable_0900 / _2000   the stable from the road: Maud in the yard by day, at the stalls with her lantern at dusk
##   mb_solid_rail / _stall       the player walked into the rail from the road, and to the back of the left stall:
##                                stopped at the rail / at the manger, not through them
##   mb_m10_card / mb_night_card  the stable's card by day (120 cp) and at 23:00 (shut, in her voice)
##   mb_maud_talk                 the valley talk with Maud: her greeting and her own topics
##   mb_m1_turn_<deg>             Bramble tied at the ring, 4.5 m circle at 1.6 m, every 45 degrees
##   mb_m11_call_<s>              whistled for from 60 m: camera behind the player looking at her, every second
##   mb_dust_gallop_<n> / mb_dust_rain   side-on 6 m at the gallop on dry ground, and in the rain (no dust)
##   mb_m7_turn_<n>               above and behind (8 m up) galloping and steering hard: a wide arc
##   mb_m8_fp_trot                first person from the saddle at the trot on the south road
##   mb_m13_people_<n> / mb_m13_deer_<n>  trotting at a resident (they step aside, remark), galloping at deer (they bolt)
## Also writes mount_b_measures.json (per shot: what the scene measured). Headless it runs the steps, saves no PNGs.

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var _out := "user://mount_b_frames"
var _part := "all"                    # part=redo: only the dusk stable, the call, the dust and the deer
var _measures: Dictionary = {}
var _saved := 0
var lv: LivingValley = null
var vm: ValleyMounts = null
var cam: Camera3D = null
var _follow: Callable = Callable()


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("part="):
			_part = a.substr(5)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out) if _out.begins_with("user://") else _out)
	call_deferred(&"_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame
		if _follow.is_valid():
			_follow.call()


func _seconds(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(s * 1000.0):
		await _frames(1)


func _shot(file_name: String, info: Dictionary = {}) -> void:
	_measures[file_name] = info
	print("  %s: %s" % [file_name, JSON.stringify(info)])
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img != null and img.save_png(_out.path_join(file_name)) == OK:
		_saved += 1


func _hour(h: float) -> void:
	lv.ai_director.set_hour(h)
	if lv.atmosphere_rig != null:
		lv.atmosphere_rig.set_hour(h, true)


func _own_cam(from: Vector3, to: Vector3) -> void:
	if cam == null:
		cam = Camera3D.new()
		cam.fov = 60.0
		cam.far = 600.0
		lv.add_child(cam)
	cam.global_position = from
	cam.look_at(to, Vector3.UP)
	cam.make_current()


func _player_cam() -> void:
	_follow = Callable()
	if lv.player_ctrl != null and lv.player_ctrl.cam != null:
		lv.player_ctrl.cam.make_current()


func _stand(p: Vector3, yaw := 0.0) -> void:
	var y := float(lv.world.ground_y_at(p.x, p.z)) + 0.05
	lv.world.teleport_player(lv.player_actor, Vector3(p.x, y, p.z))
	lv.player_actor.face_yaw = yaw
	lv.player_ctrl.cam_yaw = yaw + PI


func _release() -> void:
	for a: StringName in [&"move_forward", &"move_back", &"move_left", &"move_right", &"sprint", &"crouch"]:
		if InputMap.has_action(a):
			Input.action_release(a)


func _sp(local_vox: Vector3) -> Vector3:
	return vm._stable_point(local_vox)


func _local(p: Vector3) -> Vector3:
	return ((vm.stable["xf"] as Transform3D).affine_inverse() * p / ValleyMounts.S).snapped(Vector3.ONE * 0.1)


func _run() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(1920, 1080))
	root.size = Vector2i(1920, 1080)
	var tmp := OS.get_user_data_dir().path_join("mount_b_frames_valley")
	DirAccess.make_dir_recursive_absolute(tmp)
	lv = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _frames(240)
	vm = ValleyMounts.of(lv)
	var slot := lv.local_slot
	var ws := lv.session.weather_sim
	ws.weather_state = "clear"
	ws.precipitation_bps = 0
	await _stable_shots(slot)
	await _horse_shots(slot)
	var f := FileAccess.open(_out.path_join("mount_b_measures.json"), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_measures, "  "))
		f.close()
	print("MOUNT_B_FRAMES saved=%d" % _saved)
	_release()
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	quit(0)


func _stable_shots(slot: int) -> void:
	# M9: the stable from the road, by day and at dusk.
	var eye := _sp(Vector3(-30, 0, 150)) + Vector3(0, 3.6, 0)
	var at := _sp(Vector3(0, 0, -12)) + Vector3(0, 1.2, 0)
	_stand(_sp(Vector3(60, 0, 160)))
	for h: float in ([20.0] if _part == "redo" else [9.0, 20.0]):
		_hour(h)
		await _seconds(6.0)                 # Maud walks to where the hour has her
		_own_cam(eye, at)
		await _frames(8)
		await _shot("mb_m9_stable_%04d.png" % int(h * 100), {"maud": String(vm.master_entry.get("activity", "")), "maud_at": _local(vm.stablemaster_pos()),
			"bramble": String(vm.body(slot).mode)})
	_hour(11.0)
	if _part == "redo":
		return
	# Solid: walk into the rail from the road, and into the left stall to the back.
	_stand(_sp(Vector3(-8, 0, 40)), float(vm.stable["yaw"]) + PI)
	_player_cam()
	await _frames(4)
	Input.action_press(&"move_forward")
	await _seconds(2.5)
	_release()
	await _frames(10)
	await _shot("mb_solid_rail.png", {"player_at": _local(lv.player_actor.global_position), "rail_z": "14..15 (+0.28 m body)"})
	_stand(_sp(Vector3(-7, 0, 9)), float(vm.stable["yaw"]) + PI)
	lv.player_ctrl.cam_yaw = float(vm.stable["yaw"])
	await _frames(4)
	Input.action_press(&"move_forward")
	await _seconds(3.5)
	_release()
	await _frames(10)
	await _shot("mb_solid_stall.png", {"player_at": _local(lv.player_actor.global_position), "manger_z": "-42..-46 (back wall -47)"})
	# M10: the card by day, then at night.
	_stand(vm.stable_anchor() + Vector3(0, 0, 0), float(vm.stable["yaw"]) + PI)
	lv.player_ctrl.cam_yaw = float(vm.stable["yaw"])
	await _frames(6)
	vm.try_interact(slot)
	await _frames(10)
	await _shot("mb_m10_card.png", {"choices": vm.card_choices(slot).map(func(c: Dictionary) -> String: return "%s:%s" % [c["id"], c["enabled"]])})
	vm._card.dismiss()
	_hour(23.0)
	await _seconds(1.0)
	vm.try_interact(slot)
	await _frames(10)
	await _shot("mb_night_card.png", {"awake": vm.master_awake(), "choices": vm.card_choices(slot).map(func(c: Dictionary) -> String: return "%s:%s" % [c["id"], c["enabled"]])})
	vm._card.dismiss()
	# Maud's talk at 10:00, beside her in the yard.
	_hour(10.0)
	await _seconds(6.0)
	var mp := vm.stablemaster_pos()
	var toward := (vm.stable_anchor() - mp).normalized()
	_stand(mp + toward * 0.7, atan2(-toward.x, -toward.z))
	await _frames(6)
	vm.try_interact(slot)
	await _frames(20)
	var vt := ValleyTalk.of(lv)
	await _shot("mb_maud_talk.png", {"open": vt.is_open(), "menu": (vt.last_response.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m["id"]))})
	vt.choose("maud:road")
	await _frames(10)
	await _shot("mb_maud_talk_road.png", {"line": String((vt.last_response.get("lines", [{}]) as Array)[0].get("text", ""))})
	vt.close()
	await _frames(4)


func _horse_shots(slot: int) -> void:
	_hour(11.0)
	vm.grant_horse(slot, "bramble", "earned")
	vm.saddle_horse(slot)
	var hb := vm.body(slot)
	_stand(vm.stable_anchor() + Vector3(0, 0, 0))
	await _frames(20)
	# M1: turnaround at the ring.
	for k in (0 if _part == "redo" else 8):
		var ang := float(k) * TAU / 8.0 + hb.heading
		var c := hb.global_position + Vector3(sin(ang), 0.0, cos(ang)) * 4.5 + Vector3(0, 1.6, 0)
		_own_cam(c, hb.global_position + Vector3(0, 1.0, 0))
		await _frames(3)
		await _shot("mb_m1_turn_%03d.png" % (k * 45), {"solid": hb.solid, "at": _local(hb.global_position)})
	# M11: called from 60 m, the player at the rail.
	var road := vm.stable_anchor() + Vector3(-6.0, 0.0, 12.0)
	_stand(vm.stable_anchor())
	var xf: Transform3D = vm.stable["xf"]
	var front := Vector3(xf.basis.z.x, 0.0, xf.basis.z.z).normalized()
	var along := Vector3(xf.basis.x.x, 0.0, xf.basis.x.z).normalized()
	var far := lv.player_actor.global_position + front * 25.0 - along * 55.0
	hb.place(Vector3(far.x, lv.world.ground_y_at(far.x, far.z), far.z), 0.0)
	await _frames(4)
	var pa := lv.player_actor
	vm.call_horse(slot)
	_follow = func() -> void:
		var dir := (hb.global_position - pa.global_position)
		dir.y = 0.0
		dir = dir.normalized()
		_own_cam(pa.global_position - dir * 3.5 + Vector3(0, 3.0, 0), hb.global_position + Vector3(0, 1.0, 0))
	for s in 18:
		await _shot("mb_m11_call_%02d.png" % s, {"gait": String(hb.gait), "dist_m": snappedf(hb.global_position.distance_to(pa.global_position), 0.01), "mode": String(hb.mode)})
		await _seconds(1.0)
	_follow = Callable()
	# Dust: side-on at the gallop on dry ground, then in the rain.
	for wet: bool in [false, true]:
		lv.session.weather_sim.weather_state = "rain" if wet else "clear"
		lv.session.weather_sim.precipitation_bps = 4000 if wet else 0
		hb.mode = &"idle"
		hb.speed = 0.0
		hb.place(road, PI)
		_stand(road + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.2)
		await _frames(4)
		var mr := vm.mount(slot, "bramble")
		print("    mount: %s, can %s" % [mr, vm.can_mount(slot, "bramble")])
		lv.player_ctrl.set_view(&"tp")
		lv.player_ctrl.cam_yaw = hb.heading + PI
		await _frames(10)
		Input.action_press(&"move_forward")
		Input.action_press(&"sprint")
		_follow = func() -> void:
			var side := hb.forward().rotated(Vector3.UP, -PI * 0.5)
			_own_cam(hb.global_position + side * 6.0 + Vector3(0, 1.3, 0) - hb.forward() * 0.8, hb.global_position + Vector3(0, 0.6, 0) - hb.forward() * 0.6)
		await _seconds(4.0)
		var hv := vm.voice(slot)
		if wet:
			await _shot("mb_dust_rain.png", {"gait": String(hb.gait), "dust_cubes": vm.dust_node.live_cubes(), "puffs": hv.dust_puffs})
		else:
			for n in 3:
				await _shot("mb_dust_gallop_%d.png" % n, {"gait": String(hb.gait), "dust_cubes": vm.dust_node.live_cubes(), "puffs": hv.dust_puffs})
				await _seconds(0.12)
		_release()
		_follow = Callable()
		await _seconds(2.5)
		vm.dismount(slot)
		await _frames(4)
	lv.session.weather_sim.weather_state = "clear"
	lv.session.weather_sim.precipitation_bps = 0
	if _part == "redo":
		await _deer_shots(slot)
		return
	# M7: galloping and steering hard, from above and behind.
	hb.mode = &"idle"
	hb.speed = 0.0
	hb.place(road, PI)
	_stand(road + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.2)
	await _frames(4)
	vm.mount(slot, "bramble")
	lv.player_ctrl.cam_yaw = hb.heading + PI
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	await _seconds(3.0)
	var h0 := hb.heading
	var p0 := hb.global_position
	var steer := 0.0
	_follow = func() -> void:
		lv.player_ctrl.cam_yaw -= 1.6 / 60.0
		_own_cam(p0 - Vector3(sin(h0), 0, cos(h0)) * 6.0 + Vector3(0, 8.0, 0), hb.global_position + Vector3(0, 0.5, 0))
	for n in 10:
		await _shot("mb_m7_turn_%02d.png" % n, {"gait": String(hb.gait), "speed": snappedf(hb.speed, 0.01), "turned_deg": snappedf(rad_to_deg(angle_difference(h0, hb.heading)), 0.1)})
		await _seconds(0.2)
	_release()
	_follow = Callable()
	await _seconds(2.5)
	steer = rad_to_deg(angle_difference(h0, hb.heading))
	# M8: first person from the saddle at the trot.
	hb.place(road, PI)
	lv.player_ctrl.cam_yaw = hb.heading + PI
	_player_cam()
	lv.player_ctrl.set_view(&"fp")
	Input.action_press(&"move_forward")
	await _seconds(2.0)
	await _shot("mb_m8_fp_trot.png", {"gait": String(hb.gait), "turned_in_m7_deg": steer})
	_release()
	lv.player_ctrl.set_view(&"tp")
	await _seconds(1.5)
	# M13: trotting at a resident, then galloping at deer.
	var res := vm._residents()
	var ag: ValleyResidents.Agent = null
	if res != null:
		for c: ValleyResidents.Agent in res.agents:
			if c.phase == ValleyResidents.PH_AT and c.seat_id == "" and not res.external_hold.has(c.eid):
				ag = c
				break
	if ag != null:
		hb.place(Vector3(ag.pos.x - 6.0, 0.0, ag.pos.z), PI * 0.5)
		lv.player_ctrl.cam_yaw = hb.heading + PI
		_player_cam()
		await _frames(4)
		Input.action_press(&"move_forward")
		for n in 4:
			await _seconds(0.5)
			await _shot("mb_m13_people_%d.png" % n, {"resident": ag.key, "remark": vm.last_remark, "pushes": vm.make_way_pushes})
		_release()
		await _seconds(1.5)
	await _deer_shots(slot)


func _deer_shots(slot: int) -> void:
	var hb := vm.body(slot)
	if not vm.is_mounted(slot):
		hb.mode = &"idle"
		hb.speed = 0.0
		_stand(hb.global_position + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.2)
		await _frames(4)
		vm.mount(slot, "bramble")
		await _frames(6)
	var wl: WildlifeHerds = lv.ai_director.wildlife
	var deer: WildlifeHerds.Animal = null
	if wl != null:
		for an: WildlifeHerds.Animal in wl.animals:
			if an.species == "deer" and an.state != WildlifeHerds.FLEE:
				deer = an
				break
	if deer != null:
		var r := wl.flee_radius("deer", "sprint")
		hb.place(Vector3(deer.pos.x - r * 1.3, 0.0, deer.pos.y), PI * 0.5)
		lv.player_ctrl.cam_yaw = hb.heading + PI
		var dpos := Vector3(deer.pos.x, hb.global_position.y, deer.pos.y)
		_follow = func() -> void:
			var mid := (hb.global_position + dpos) * 0.5
			_own_cam(mid + Vector3(0.0, 9.0, -r * 0.9), mid + Vector3(0.0, 0.5, 0.0))
		await _frames(6)
		Input.action_press(&"move_forward")
		Input.action_press(&"sprint")
		for n in 4:
			await _seconds(0.6)
			await _shot("mb_m13_deer_%d.png" % n, {"deer_state": deer.state, "gait": String(hb.gait)})
		_release()
