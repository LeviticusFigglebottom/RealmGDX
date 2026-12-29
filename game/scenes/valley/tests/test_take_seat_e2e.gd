extends "res://scenes/valley/n/tests/test_n_water_e2e.gd"
## A bench of the Flagon's hall, from New Journey: he sits down, the journey is saved there and continued, and he stands on
## the floor, clear of the furniture, and can walk (RigActor.take_seat, BenchSeat.stand_place).
## Run: godot --headless --path game --script res://scenes/valley/tests/test_take_seat_e2e.gd


func _run() -> void:
	print("== a seat on the inn's bench, saved and continued ==")
	_root_dir = ProjectSettings.globalize_path("user://take_seat_e2e_%d" % OS.get_process_id())
	_rm(_root_dir)
	DirAccess.make_dir_recursive_absolute(_root_dir.path_join("saves"))
	DirAccess.make_dir_recursive_absolute(_root_dir.path_join("prefs"))
	await _frames(2)
	var base_orphans := _orphans()
	_launcher = (ResourceLoader.load(SCENE_LAUNCHER) as PackedScene).instantiate()
	_launcher.set("parse_cli_on_ready", false)
	_launcher.set("auto_quit_on_exit", false)
	_launcher.set("enable_menu_backdrop", false)
	_launcher.set("saves_root", _root_dir.path_join("saves"))
	_launcher.set("prefs_dir", _root_dir.path_join("prefs"))
	_launcher.set("slot", 0)
	root.add_child(_launcher)
	await _frames(6)
	var nj: Dictionary = (_launcher.get("menu_node") as Node).call(&"launch_new_world")
	var lv := await _wait_valley(300.0)
	_ok("START", "a journey begins", bool(nj.get("ok", false)) and lv != null)
	if lv == null:
		await _finish(base_orphans)
		return
	lv.ai_director.set_hour(10.0)
	var places := lv.ai_director.places
	var seat := {}
	for sid: String in places.seat_order.get("inn_tables", []):
		if String(places.seats[sid]["holder"]) == "" and seat.is_empty():
			seat = places.seats[sid]
	var yaw := float(seat["yaw"])
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var a := lv.player_actor
	var by := Vector3(seat["pos"].x, 0.0, seat["pos"].y) - fwd * 1.5
	by.y = lv.world.ground_y_at(by.x, by.z) + 0.1
	lv.world.teleport_player(a, by)
	await _seconds(1.5)
	var at := Vector3(seat["pos"].x, a.global_position.y, seat["pos"].y)
	_ok("SEAT", "he takes the seat", a.take_seat(at, yaw), str(seat["id"]))
	await _seconds(4.0)
	_ok("SEAT", "and sits on it", a.on_seat() and a.global_position.distance_to(at) < 0.01 and a.sitting == &"sit", str(a.global_position - at))
	var stand := a.stand_place()
	_ok("SEAT", "it is nobody else's", String(seat["holder"]) == "player:%d" % lv.local_slot, String(seat["holder"]))
	lv = await _save_and_continue()
	_ok("SAVE", "the journey goes on", lv != null)
	if lv != null:
		a = lv.player_actor
		await _seconds(1.5)
		_ok("SAVE", "he stands beside the seat and not in it", a.sitting == &"" and a.bench == null and a.global_position.distance_to(stand) < 0.5 and a.global_position.distance_to(at) > 0.4 and a.is_on_floor(), "%s, wanted %s" % [a.global_position - at, stand - at])
		var was := a.global_position
		lv.player_ctrl.cam_yaw = yaw + PI * 0.5
		Input.action_press(&"move_forward")
		await _seconds(1.0)
		_release_keys()
		var went := was.distance_to(a.global_position)
		lv.player_ctrl.cam_yaw = yaw - PI * 0.5
		Input.action_press(&"move_forward")
		await _seconds(1.0)
		_release_keys()
		_ok("SAVE", "and can walk", maxf(went, was.distance_to(a.global_position)) > 0.8, "%.2f m" % went)
	await _finish(base_orphans)
