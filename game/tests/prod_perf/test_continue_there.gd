extends SceneTree
## A journey to another village, the title, and Continue: he wakes in the village he went to. Through the real launcher, menu,
## map button and Continue plaque. Country off, where the roads are shut to players: the developer's switch (rebuild_trips)
## opens them for this test.
##   godot --headless --path game --script res://tests/prod_perf/test_continue_there.gd -- --saves-root=<empty dir> --prefs-dir=<empty dir>

var _failed := 0
var _launcher: Node = null


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "0")
	_run.call_deferred()


func _ok(label: String, cond: bool, detail := "") -> void:
	if not cond:
		_failed += 1
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", label, (" -- " + detail) if detail != "" else ""])


func _seconds(s: float) -> void:
	await create_timer(s).timeout


func _valley() -> LivingValley:
	return _launcher.get("active_world") as LivingValley


func _until_valley() -> void:
	var until := Time.get_ticks_msec() + 90000
	while _valley() == null and Time.get_ticks_msec() < until:
		await process_frame
	await _seconds(2.0)


func _run() -> void:
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(_launcher)
	await _seconds(1.0)
	_launcher.get("menu_node").call("start_new_game_flow", 1)
	await _seconds(1.0)
	_launcher.get("menu_node").call("launch_new_world")
	await _until_valley()
	var lv := _valley()
	var orient := ValleyOrientation.of(lv)
	if orient != null:
		orient.choose("skip")
		orient.choose("hide")
	var home := lv._hamlet_idx
	var to := (home + 1) % lv.session.valley_map.hamlets.size()
	var sid := int(lv.session.valley_map.hamlets[to]["settlement_id"])
	ValleyRoadTravel.of(lv).rebuild_trips = true
	lv.hud_orchestrator.screens_host.open_screen(&"map")
	await _seconds(0.5)
	var map: MapScreen = lv.hud_orchestrator.screens_host.map_screen
	map.set_sites(lv._build_orchestrator_sites())          # the roads are open now
	map.select_site(sid)
	await _seconds(0.2)
	(map.find_child("TravelHereButton", true, false) as Button).pressed.emit()
	await _seconds(2.0)
	_ok("the map's button takes him to the next village", lv._hamlet_idx == to, "%s: %s" % [lv.session.valley_map.hamlets[to]["name"], ValleyRoadTravel.of(lv).last_outcome.get("error", "")])
	var stood := lv.player_actor.global_position
	_launcher.call("return_to_menu")
	await _seconds(1.5)
	_ok("he is at the title", _valley() == null)
	var plaque := (_launcher.get("menu_node") as Node).find_child("ContinueButton", true, false) as Button
	_ok("Continue is offered", plaque != null and plaque.visible and not plaque.disabled)
	if plaque != null and not plaque.disabled:
		plaque.pressed.emit()
		await _until_valley()
		lv = _valley()
		_ok("Continue: he wakes in that village", lv != null and lv._hamlet_idx == to and lv.session.active_settlement_id == sid, "hamlet %d, wanted %d" % [lv._hamlet_idx if lv != null else -1, to])
		_ok("where he stood, and free to walk", lv != null and lv.player_ctrl.input_enabled and lv.player_actor.global_position.distance_to(stood) < 3.0,
			"%.1f m off" % (lv.player_actor.global_position.distance_to(stood) if lv != null else -1.0))
		_launcher.call("return_to_menu")
		await _seconds(1.0)
	print("CONTINUE THERE: %s" % ("PASS" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed > 0 else 0)
