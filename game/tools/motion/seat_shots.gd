extends SceneTree
## Lane prod-motion: the player on the benches of the Flagon's hall as he sees it: beside a free place with the key's words, then sitting,
## from behind and with his own eyes, before him and down on the table. Real input, the real HUD.
##   godot --path game --script res://tools/motion/seat_shots.gd -- out=<dir> [seats=table_4,table_9,table_12] [hour=19.5]

var _out := "user://seat_shots"
var _seats := PackedStringArray(["table_4", "table_9", "table_12"])
var _hour := 19.5
var _lv: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			_out = s.substr(4)
		elif s.begins_with("seats="):
			_seats = s.substr(6).split(",")
		elif s.begins_with("hour="):
			_hour = float(s.substr(5))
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


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	_lv.enable_autosave = false
	_lv.autosave_root = "user://ss_saves"
	_lv.prefs_dir = "user://ss_prefs"
	_lv.apply_session_config({"seed": 11})
	root.add_child(_lv)
	await _wait(150)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	var orient := ValleyOrientation.of(_lv)
	if orient != null:
		orient.choose("skip")
	_lv.ai_director.set_hour(_hour)
	_lv.get("atmosphere_rig").call("set_hour", _hour, true)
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
			await _wait(600)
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
		await _shot(sid + "_1_beside")
		print("SEAT %s: '%s'" % [sid, _lv.interact_prompt()])
		await _key(&"sit")
		for _i in 420:
			await process_frame
			if a.bench != null and a.bench.phase == BenchSeat.SITS:
				break
		if a.bench == null:
			print("SEAT %s: he does not sit" % sid)
			continue
		await _wait(90)
		await _shot(sid + "_2_third")
		pc.set_view(&"fp")
		pc.cam_yaw = a.rotation.y + PI
		pc.cam_pitch = -0.1
		await _wait(60)
		await _shot(sid + "_3_first")
		pc.cam_pitch = -0.75
		await _wait(30)
		await _shot(sid + "_4_down")
		print("SEAT %s: sits at %s, yaw %.3f, his eyes at %s; '%s'" % [sid, a.global_position.snappedf(0.001), a.rotation.y, pc.cam.global_position.snappedf(0.001) if pc.cam != null else Vector3.INF, _lv.interact_prompt()])
		await _key(&"sit")
		await _wait(150)
	print("SEAT SHOTS DONE")
	quit()
