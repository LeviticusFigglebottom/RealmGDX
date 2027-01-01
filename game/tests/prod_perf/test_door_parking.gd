extends SceneTree
## P1 perf: the Flagon's door keeps both places whole (WorldParking), through the real launcher (headless):
##   DP01  through the door the valley is parked, not freed: inert (process disabled, hidden, out of its groups,
##         no WorldEnvironment in the tree, its actors out of "rig_actors"), and no travel snapshot is written
##   DP02  the inn's group lookups never see the parked valley (rig_actors holds only the inn's people)
##   DP03  back out: the same valley node comes back (no rebuild), live again (process, visible, groups, environment)
##         with the Chronicle unchanged and the clock moved on by the minutes inside
##   DP04  the inn is parked on the way out; the next door-in walks into the same inn (no rebuild), its clock run on
##         to the valley's minute, the player on the threshold, elapsed minutes counted from this entry
##   DP05  a second round trip works the same (the door is not stuck), and the valley's minute moves on again
##   DP06  return to the title frees everything: no parked world left, 0 orphan nodes
##   DP07  with parking off (park_valley_at_door = false) the old rebuild path still runs (a new valley node)
##   DP08  prewarm_inn (behind a New Journey's loading card) builds the inn parked; the first door-in walks into it,
##         at the valley's minute, and the valley stays the live scene until then (its camera current)
##   DP09  the staged inn (built behind play, a step a frame): parked and out of the groups while it builds, the
##         valley's camera current throughout, no frame's share of steps over 250 ms here (headless, shared PC), and
##         the first door-in walks into it
##   DP10  a staged inn still building when the player reaches the door: the door finishes it and walks in; one
##         still building at a return to the title is finished and freed (0 orphan nodes)
##
##   godot --headless --path game --script res://tests/prod_perf/test_door_parking.gd

const DoorTestT := preload("res://tests/slice_ws2/test_flagon_door.gd")
const WorldParkingT := preload("res://scenes/world_parking.gd")

var _passed := 0
var _failed := 0
var _tmp_root := ""


func _initialize() -> void:
	preload("res://tests/slice_ws2/test_flagon_door.gd").as_before()      # this suite plays the room behind the Flagon's door, as journeys begun before the hall have it
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: String = "") -> void:
	var line := "[%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)]
	if cond:
		_passed += 1
		print("  [PASS] " + line)
	else:
		_failed += 1
		printerr("  [FAIL] " + line)


func _frames(n: int = 3) -> void:
	for _i in n:
		await process_frame


func _wait_scene(launcher: RealmLauncher, sid: String, max_frames: int = 600) -> int:
	var waited := 0
	while launcher.active_scene_id != sid and waited < max_frames:
		await process_frame
		waited += 1
	return waited


static func _envs_in_tree(n: Node) -> int:
	var k := 1 if n is WorldEnvironment and n.is_inside_tree() else 0
	for c in n.get_children():
		k += _envs_in_tree(c)
	return k


func _rig_actors_under(n: Node) -> int:
	var k := 0
	for a: Node in get_nodes_in_group(&"rig_actors"):
		if n.is_ancestor_of(a):
			k += 1
	return k


func _door_in(launcher: RealmLauncher, v: LivingValley) -> int:
	var door := FlagonDoor.of(v)
	var e := door.entry()
	(v.world as ValleyWorld).teleport_player(v.player_actor, (e["outside"] as Vector3) + Vector3(0, 0.05, 0))
	door.enter()
	return await _wait_scene(launcher, "inn")


func _door_out(launcher: RealmLauncher, inn: Node) -> int:
	inn.call(&"action_leave_interior")
	return await _wait_scene(launcher, "valley")


func _run() -> void:
	print("REALMGDX -- P1 PERF: DOOR PARKING (valley <-> Sunken Flagon without rebuilds)")
	_tmp_root = OS.get_user_data_dir().path_join("prod_perf_parking_tmp")
	DoorTestT._rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	var launcher := DoorTestT.make_launcher(self, _tmp_root, "park")
	await _frames(3)
	var orphans0 := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = DoorTestT.wizard_journey(launcher, "old_empire", 11, 0, "market_craft")
	await _frames(4)
	var v := launcher.active_world as LivingValley
	if not bool(j.get("ok", false)) or v == null:
		_gate("DP01", false, "New Journey boots the valley", String(j.get("error", "")))
		_finish(launcher)
		return
	await _frames(10)
	var hash0 := String(v.session.chronicle.call(&"state_hash"))
	var v_actors := _rig_actors_under(v)
	var snap_path := launcher.travel_snapshot_path(0)

	# ---- DP01/DP02: in through the door.
	var w1 := await _door_in(launcher, v)
	var inn := launcher.active_world
	await _frames(6)
	var parked := WorldParkingT.is_parked(v) and v.is_inside_tree()
	var inert := v.process_mode == Node.PROCESS_MODE_DISABLED and not v.visible and not v.can_process()
	var envs := _envs_in_tree(v)
	var v_actors_parked := _rig_actors_under(v)
	_gate("DP01", launcher.active_scene_id == "inn" and parked and inert and envs == 0 and v_actors_parked == 0 and v_actors > 0
		and not FileAccess.file_exists(snap_path),
		"through the door the valley is parked whole and inert (no snapshot written)",
		"frames=%d parked=%s inert=%s envs_in_tree=%d rig_actors %d->%d snapshot=%s" % [w1, str(parked), str(inert), envs, v_actors,
			v_actors_parked, str(FileAccess.file_exists(snap_path))])
	var inn_actors := _rig_actors_under(inn)
	var all_actors := get_nodes_in_group(&"rig_actors").size()
	_gate("DP02", inn_actors > 0 and all_actors == inn_actors,
		"the inn's group lookups see only the inn's people", "rig_actors=%d (inn %d)" % [all_actors, inn_actors])
	var minute_in := int(FlagonDoor.of(v).last_enter.get("minute_of_day", -1))
	for _i in 120:
		await physics_frame
	var elapsed := int(inn.call(&"interior_elapsed_minutes"))

	# ---- DP03: back out into the same valley.
	var w2 := await _door_out(launcher, inn)
	await _frames(4)
	var v2 := launcher.active_world as LivingValley
	var live := v2 == v and not WorldParkingT.is_parked(v) and v.can_process() and v.visible and _envs_in_tree(v) > 0 \
		and _rig_actors_under(v) == v_actors
	var arr: Dictionary = FlagonDoor.of(v).last_arrival
	var minute_out := FlagonDoor.valley_minute_of_day(v)
	_gate("DP03", live and String(arr.get("restored_hash", "")) == hash0 and minute_out == posmod(minute_in + elapsed, 1440)
		and bool(launcher.active_session_config.get("unparked", false)),
		"back out: the same valley comes back live, Chronicle unchanged, the clock moved on by the time inside",
		"frames=%d same=%s live=%s hash %s->%s minute %d + %d -> %d" % [w2, str(v2 == v), str(live), hash0.substr(0, 12),
			String(arr.get("restored_hash", "")).substr(0, 12), minute_in, elapsed, minute_out])

	# ---- DP04: the inn was parked; the next door-in walks into the same inn.
	var inn_parked := WorldParkingT.is_parked(inn) and inn.is_inside_tree() and not inn.can_process()
	for _i in 90:
		await physics_frame
	var minute_in2 := FlagonDoor.valley_minute_of_day(v)
	var w3 := await _door_in(launcher, v)
	await _frames(4)
	var inn2 := launcher.active_world
	var store_min := posmod(int(inn2.get("bubble").get("store").get("tick")), 1440) if inn2 != null else -1
	var pc: Variant = inn2.get("pc") if inn2 != null else null
	var feet: Vector3 = (pc.get("actor") as Node3D).global_position if pc != null else Vector3.INF
	var spawn: Vector3 = inn2.get("bubble").get("spawn_at") if inn2 != null else Vector3.ZERO
	_gate("DP04", inn_parked and inn2 == inn and not WorldParkingT.is_parked(inn) and posmod(store_min - int(inn.call(&"interior_elapsed_minutes")), 1440) == minute_in2
		and feet.distance_to(spawn) < 0.3 and int(inn.call(&"interior_elapsed_minutes")) <= 1 and WorldParkingT.is_parked(v),
		"the inn is kept warm: the next door-in is the same inn, at the valley's minute, the player on the threshold",
		"frames=%d same=%s inn minute %d valley %d feet-spawn %.2f m elapsed=%d" % [w3, str(inn2 == inn), store_min, minute_in2,
			feet.distance_to(spawn), int(inn.call(&"interior_elapsed_minutes"))])

	# ---- DP05: a second round trip.
	for _i in 120:
		await physics_frame
	var el2 := int(inn.call(&"interior_elapsed_minutes"))
	var w4 := await _door_out(launcher, inn)
	await _frames(4)
	var minute_out2 := FlagonDoor.valley_minute_of_day(v)
	_gate("DP05", launcher.active_world == v and minute_out2 == posmod(minute_in2 + el2, 1440) and WorldParkingT.is_parked(inn),
		"a second round trip: the same valley again, its minute moved on by the second visit",
		"frames=%d minute %d + %d -> %d" % [w4, minute_in2, el2, minute_out2])

	# ---- DP06: back to the title frees everything.
	launcher.return_to_menu()
	await _frames(6)
	var gone := not is_instance_valid(v) and not is_instance_valid(inn)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - orphans0
	_gate("DP06", gone and launcher.get("_parked_valley") == null and launcher.get("_parked_inn") == null and orphans <= 0,
		"return to the title frees the valley and the parked inn (0 orphan nodes)", "freed=%s orphans=%+d" % [str(gone), orphans])

	# ---- DP07: parking off = the old rebuild.
	launcher.park_valley_at_door = false
	var j2: Dictionary = DoorTestT.wizard_journey(launcher, "old_empire", 11, 0, "market_craft")
	await _frames(6)
	var va := launcher.active_world as LivingValley
	var ok7 := bool(j2.get("ok", false)) and va != null
	if ok7:
		await _door_in(launcher, va)
		await _frames(4)
		ok7 = launcher.active_scene_id == "inn" and not is_instance_valid(va)
		var inn3 := launcher.active_world
		await _door_out(launcher, inn3)
		await _frames(4)
		ok7 = ok7 and launcher.active_world is LivingValley and launcher.active_world != va and launcher.get("_parked_inn") == null
	_gate("DP07", ok7, "with parking off the door rebuilds both places as before", "")

	# ---- DP08: the inn built ahead (prewarm) is the one the first door-in walks into.
	launcher.park_valley_at_door = true
	launcher.return_to_menu()
	await _frames(4)
	var j3: Dictionary = DoorTestT.wizard_journey(launcher, "old_empire", 11, 0, "market_craft")
	await _frames(6)
	var vb := launcher.active_world as LivingValley
	var ok8 := bool(j3.get("ok", false)) and vb != null
	var pre_ms := launcher.prewarm_inn() if ok8 else 0
	var pre_inn: Variant = launcher.get("_parked_inn")
	await _frames(4)
	var cam_ok := vb != null and get_root().get_viewport().get_camera_3d() != null and vb.is_ancestor_of(get_root().get_viewport().get_camera_3d())
	var still_valley := launcher.active_world == vb and vb != null and vb.can_process()
	for _i in 60:
		await physics_frame
	var m8 := FlagonDoor.valley_minute_of_day(vb) if vb != null else -1
	if ok8:
		await _door_in(launcher, vb)
		await _frames(4)
	var inn8 := launcher.active_world
	var st8 := posmod(int(inn8.get("bubble").get("store").get("tick")), 1440) if inn8 != null and inn8.get("bubble") != null else -2
	_gate("DP08", ok8 and pre_inn != null and still_valley and cam_ok and inn8 == pre_inn and pre_ms > 0 and posmod(st8 - int(inn8.call(&"interior_elapsed_minutes")), 1440) == m8,
		"the inn built ahead behind the loading card is the one the first door-in walks into",
		"prewarm %d ms, valley live=%s camera=%s same inn=%s inn minute %d valley %d" % [pre_ms, str(still_valley), str(cam_ok),
			str(inn8 == pre_inn), st8, m8])
	await _staged_gates(launcher)
	_finish(launcher)


func _staged_gates(launcher: RealmLauncher) -> void:
	# ---- DP09: built behind play, a step a frame.
	launcher.return_to_menu()
	await _frames(4)
	var orphans0 := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = DoorTestT.wizard_journey(launcher, "old_empire", 11, 0, "market_craft")
	await _frames(6)
	var v := launcher.active_world as LivingValley
	var ok := bool(j.get("ok", false)) and v != null and launcher.get("_parked_inn") == null
	if ok:
		launcher.call(&"_start_staged_inn")
	var inn: Node = launcher.get("_inn_build")
	ok = ok and inn != null and WorldParkingT.is_parked(inn)
	var frames := 0
	var cam_ok := true
	var groups_ok := true
	while ok and launcher.get("_inn_build") != null and not bool(inn.call(&"staged_ready")) and frames < 4000:
		await process_frame
		frames += 1
		var cam := get_root().get_viewport().get_camera_3d()
		cam_ok = cam_ok and cam != null and v.is_ancestor_of(cam)
		if frames % 25 == 0:
			for a: Node in get_nodes_in_group(&"rig_actors"):
				groups_ok = groups_ok and not inn.is_ancestor_of(a)
	var st: Dictionary = launcher.get("last_staged_inn")
	var done: bool = ok and bool(inn.call(&"staged_ready"))
	var worst := float(st.get("worst_frame_ms", 0.0))
	if done:
		await _door_in(launcher, v)
		await _frames(4)
	_gate("DP09", done and cam_ok and groups_ok and worst < 250.0 and launcher.active_world == inn and bool(inn.get("build_done")),
		"the staged inn builds parked behind play and the first door-in walks into it",
		"frames %d, worst frame share %.1f ms, main %.0f ms, camera kept=%s groups clean=%s, same inn=%s, steps %s" % [frames,
			worst, float(st.get("main_ms", 0.0)), str(cam_ok), str(groups_ok), str(launcher.active_world == inn),
			JSON.stringify(st.get("steps", {}))])
	# ---- DP10: the door reached while it builds; a return to the title while it builds.
	if launcher.active_world == inn:
		await _door_out(launcher, inn)
		await _frames(4)
	launcher.return_to_menu()
	await _frames(4)
	var j2: Dictionary = DoorTestT.wizard_journey(launcher, "old_empire", 11, 0, "market_craft")
	await _frames(6)
	var v2 := launcher.active_world as LivingValley
	var ok10 := bool(j2.get("ok", false)) and v2 != null
	if ok10:
		launcher.call(&"_start_staged_inn")
	var inn2: Node = launcher.get("_inn_build")
	await _frames(3)
	ok10 = ok10 and inn2 != null and launcher.get("_inn_build") != null
	if ok10:
		await _door_in(launcher, v2)
		await _frames(4)
	var walked: bool = ok10 and launcher.active_world == inn2 and bool(inn2.get("build_done"))
	var how := String((launcher.get("last_staged_inn") as Dictionary).get("finished", ""))
	if walked:
		await _door_out(launcher, inn2)
		await _frames(4)
	launcher.call(&"_drop_parked_inn")     # the inn parked on the way out: a new one is built behind play
	launcher.call(&"_start_staged_inn")
	var building := launcher.get("_inn_build") != null
	await _frames(2)
	launcher.return_to_menu()
	await _frames(6)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - orphans0
	_gate("DP10", walked and how == "door" and building and launcher.get("_inn_build") == null and launcher.get("_parked_inn") == null
		and orphans <= 0, "a half-built inn is finished by the door's card, and finished and freed at a return to the title",
		"walked in=%s finished by %s, built at title=%s, orphans %+d" % [str(walked), how, str(building), orphans])


func _finish(launcher: RealmLauncher) -> void:
	if launcher != null and is_instance_valid(launcher):
		launcher.return_to_menu()
		await _frames(3)
		root.remove_child(launcher)
		launcher.free()
		await _frames(2)
	DoorTestT._rm_tree(_tmp_root)
	print("PROD_PERF_DOOR_PARKING_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
