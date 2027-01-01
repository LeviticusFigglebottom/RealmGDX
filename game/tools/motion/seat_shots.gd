extends SceneTree
## Lane prod-motion: the player on the benches of the Flagon's hall as he sees it: beside a free place with the key's words, then sitting,
## from behind and with his own eyes, before him and down on the table; from the side and from over the table; on the way down and up. Real
## input, the real HUD, quality High.
##   godot --path game --script res://tools/motion/seat_shots.gd -- out=<dir> [seats=table_4,table_9,table_12] [hours=19.5,12.5]

var _out := "user://seat_shots"
var _seats := PackedStringArray(["table_4", "table_9", "table_12"])
var _hours := PackedStringArray(["19.5"])
var _cam: Camera3D
var _lv: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			_out = s.substr(4)
		elif s.begins_with("seats="):
			_seats = s.substr(6).split(",")
		elif s.begins_with("hours="):
			_hours = s.substr(6).split(",")
		elif s == "without=flat":
			FigureModel.without = [&"flat"]
	_run.call_deferred()


func _wait(n: int) -> void:
	for _i in n:
		await process_frame


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [_out, name], 0.88)


func _key(act: StringName) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = act
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(6)


## A picture from outside: `from` and `to` in the seat's own axes (left, up, ahead) over the floor at `at`. Of `from` and its mirror the one nothing stands before.
func _from(name: String, at: Vector3, yaw: float, from: Vector3, to: Vector3) -> void:
	var b := Basis(Vector3.UP, yaw)
	var best := Vector3.INF
	var far := -1.0
	for m: float in [1.0, -1.0]:
		var eye := at + b * (from * Vector3(m, 1, 1))
		var ray := PhysicsRayQueryParameters3D.create(at + b * to, eye, 1 | RigActor.ACTOR_LAYER)
		ray.exclude = [_lv.player_actor.get_rid()]
		var hit := _lv.get_world_3d().direct_space_state.intersect_ray(ray) if _lv.is_inside_tree() else {}
		var d := (at + b * to).distance_to(hit["position"]) if not hit.is_empty() else INF
		if d > far:
			far = d
			best = eye if hit.is_empty() else (hit["position"] as Vector3).lerp(at + b * to, 0.12)
	_cam.look_at_from_position(best, at + b * to)
	var was := root.get_camera_3d()
	_cam.make_current()
	await _wait(3)
	await _shot(name)
	if was != null:
		was.make_current()
	await _wait(1)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(1600, 900)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	_lv.enable_autosave = false
	_lv.autosave_root = "user://ss_saves"
	_lv.prefs_dir = "user://ss_prefs"
	_lv.apply_session_config({"seed": 11})
	root.add_child(_lv)
	await _wait(150)
	print("SEAT the valley stands")
	var orient := ValleyOrientation.of(_lv)
	if orient != null:
		orient.choose("skip")
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", _lv, root)
	_cam = Camera3D.new()
	_cam.fov = 55.0
	_cam.near = 0.05
	root.add_child(_cam)
	for h: String in _hours:
		_lv.ai_director.set_hour(float(h))
		_lv.get("atmosphere_rig").call("set_hour", float(h), true)
		await _wait(240)
		await _hour(("eve_" if float(h) > 17.0 else "day_"))
	print("SEAT SHOTS DONE")
	quit()


## What the figures here cost: how many are drawn near, their corners, and the frame's time on the card and off it (`without=flat`: the same
## without that shape of hand).
func _cost(sid: String) -> void:
	var near := 0
	var corners := 0
	var hands := 0
	var todo: Array[Node] = [root]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children())
		if n is VoxelRig and (n as VoxelRig)._full and (n as VoxelRig).is_visible_in_tree():
			near += 1
			for sk in (n as VoxelRig).skins:
				if sk.mesh != null and sk.mesh.get_surface_count() > 0:
					corners += (sk.mesh as ArrayMesh).surface_get_array_len(0)
	for side: bool in [true, false]:
		hands += HandMesh.build(&"flat", side, 1.0, &"skin").verts.size()
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	await _wait(30)
	var gpu: Array[float] = []
	var cpu: Array[float] = []
	for i in 240:
		await process_frame
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp))
	gpu.sort()
	cpu.sort()
	RenderingServer.viewport_set_measure_render_time(vp, false)
	print("SEAT COST %s, without %s: %d near figures, %d corners; two flat hands are %d; frame gpu %.2f ms, cpu %.2f ms (medians of 240)" % [sid, FigureModel.without, near, corners, hands, gpu[120], cpu[120]])


func _hour(tag: String) -> void:
	var a := _lv.player_actor
	var pc := _lv.player_ctrl
	var places := _lv.ai_director.places
	for sid: String in _seats:
		var s: Dictionary = places.seats[sid]
		var res := _lv.ai_director.residents
		if String(s["holder"]) != "" and res.agent(String(s["holder"])) != null:      # one guest fewer: his place is the player's
			var gone := res.agent(String(s["holder"]))
			places.release_seat(gone.key)
			places.take_seat(sid, "player:%d" % _lv.local_slot)
			res._reseat(gone)
			await _wait(420)
			print("SEAT %s: %s got up for him, now %.1f m off" % [sid, gone.key, Vector2(gone.pos.x, gone.pos.z).distance_to(s["pos"])])
		var at: Vector2 = s["pos"]
		var y := places.ground_y(at)
		var ok := false
		for m: float in [0.9, 1.1, 1.25]:
			for k in 16:
				if ok:
					break
				var o := Vector2.from_angle(k * TAU / 16.0) * m
				_lv.world.teleport_player(a, Vector3(at.x + o.x, y + 0.05, at.y + o.y))
				a.face_yaw = atan2(-o.x, -o.y)
				pc.cam_yaw = a.face_yaw + PI
				await _wait(8)
				ok = not BenchSeat.jammed(a) and String(ValleySeats.near(_lv).get("id", "")) == sid
		pc.set_view(&"tp")
		pc.cam_pitch = -0.2
		await _wait(60)
		await _shot(tag + sid + "_1_beside")
		print("SEAT %s: '%s'" % [sid, _lv.interact_prompt()])
		await _key(&"sit")
		var feet := Vector3(at.x, y, at.y)
		var yaw := float(s["yaw"])
		var half := false
		for _i in 420:
			await process_frame
			if not half and a.bench != null and a.bench.phase == BenchSeat.DOWN and a.bench.k > 0.35:
				half = true
				await _from(tag + sid + "_2_goes_down", feet, yaw, Vector3(1.7, 1.15, 0.5), Vector3(0, 0.6, 0.1))
			if a.bench != null and a.bench.phase == BenchSeat.SITS:
				break
		if a.bench == null:
			print("SEAT %s: he does not sit" % sid)
			continue
		await _wait(90)
		await _shot(tag + sid + "_3_third")
		await _cost(sid)
		pc.set_view(&"fp")
		pc.cam_yaw = a.rotation.y + PI
		pc.cam_pitch = -0.1
		await _wait(60)
		await _shot(tag + sid + "_4_first")
		pc.cam_pitch = -0.75
		await _wait(30)
		await _shot(tag + sid + "_5_own_down")
		pc.cam_pitch = -1.15
		await _wait(30)
		await _shot(tag + sid + "_5b_own_lap")
		var knee := (a.rig.bones[&"lower_leg_r"] as Node3D).global_position - feet
		print("SEAT %s: his knee %.2f m before the seat's middle and %.2f high, the table's edge %.2f before it and %.2f high, his eye %.2f and %.2f" % [sid, knee.rotated(Vector3.UP, -yaw).z, knee.y,
			a.bench._edge.y / 16.0, a.bench._edge.x / 16.0 + a.bench.at.y - y, (pc.cam.global_position - feet).rotated(Vector3.UP, -yaw).z, pc.cam.global_position.y - y])
		print("SEAT %s: sits at %s, yaw %.3f, his eyes at %s; '%s'" % [sid, a.global_position.snappedf(0.001), a.rotation.y, pc.cam.global_position.snappedf(0.001) if pc.cam != null else Vector3.INF, _lv.interact_prompt()])
		pc.set_view(&"tp")
		pc.cam_pitch = -0.2
		await _wait(20)
		await _from(tag + sid + "_6_side", feet, yaw, Vector3(1.5, 0.75, 0.35), Vector3(0, 0.55, 0.2))
		await _from(tag + sid + "_7_front", feet, yaw, Vector3(0.7, 1.55, 2.0), Vector3(0, 0.8, 0.0))
		await _key(&"sit")
		for _i in 120:
			await process_frame
			if a.bench == null or a.bench.phase == BenchSeat.UP and a.bench.k < 0.6:
				break
		await _from(tag + sid + "_8_gets_up", feet, yaw, Vector3(1.7, 1.15, 0.5), Vector3(0, 0.7, 0.1))
		await _wait(110)
		await _shot(tag + sid + "_9_stands")
		print("SEAT %s: up at %s, clear %s" % [sid, a.global_position.snappedf(0.01), not BenchSeat.jammed(a)])
