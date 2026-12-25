extends SceneTree
## Another village on the map, the title, and Continue, as a player meets them: the real launcher and menu, the map's button, the pause
## menu by its key and its buttons, the Continue plaque. The country is off, and every world has an empty save folder of its own.
##   CT1  the map does not take him to another town: the button cannot be pressed, and the page says why in the world's words
##   CT2  a journey nobody saved, left by "Leave": no Continue at the title (it would have nothing to continue)
##   CT3  the same journey, a minute old, left by "Save and leave": Continue is offered, and he wakes where he stood
##   CT4  with the developer's switch (ValleyRoadTravel.rebuild_trips) the map's button takes him there, and Continue wakes him there
##   CT5  planted: the save of the trip put away, that of the village he came from in its place, and CT4's question says no
##   godot --headless --path game --script res://tests/prod_perf/test_continue_there.gd

var _failed := 0
var _launcher: Node = null
var _base := ""


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "0")
	_run.call_deferred()


func _ok(label: String, cond: bool, detail := "") -> void:
	if not cond:
		_failed += 1
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", label, (" -- " + detail) if detail != "" else ""])


func _seconds(s: float) -> void:
	await create_timer(s).timeout


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _valley() -> LivingValley:
	return _launcher.get("active_world") as LivingValley


func _until(what: Callable, s: float) -> bool:
	var until := Time.get_ticks_msec() + int(s * 1000.0)
	while not what.call() and Time.get_ticks_msec() < until:
		await process_frame
	return what.call()


func _until_valley() -> void:
	await _until(func() -> bool: return _valley() != null, 90.0)
	await _seconds(2.0)


## A launcher at its title with an empty folder of its own.
func _title(tag: String) -> void:
	if _launcher != null:
		if _valley() != null:
			_launcher.call("return_to_menu")
		await _seconds(1.0)
		_launcher.queue_free()
		await _frames(4)
	var l := (load("res://scenes/launcher.tscn") as PackedScene).instantiate() as RealmLauncher
	l.parse_cli_on_ready = false
	l.auto_quit_on_exit = false
	l.saves_root = _base.path_join(tag + "_saves")
	l.prefs_dir = _base.path_join(tag + "_prefs")
	DirAccess.make_dir_recursive_absolute(l.saves_root)
	DirAccess.make_dir_recursive_absolute(l.prefs_dir)
	root.add_child(l)
	_launcher = l
	await _seconds(1.0)


func _new_journey() -> LivingValley:
	_launcher.get("menu_node").call("start_new_game_flow", 1)
	await _seconds(1.0)
	_launcher.get("menu_node").call("launch_new_world")
	await _until_valley()
	var lv := _valley()
	var orient := ValleyOrientation.of(lv)
	if orient != null:
		orient.choose("skip")
		orient.choose("hide")
	await _frames(5)
	return lv


func _key(kc: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(2)
	await _frames(6)


func _press(menu: Node, node_name: String) -> void:
	(menu.find_child(node_name, true, false) as Button).pressed.emit()
	await _frames(3)


## Out by the pause menu; `answer` is the button pressed when it asks.
func _leave(lv: LivingValley, answer: String) -> bool:
	await _key(KEY_ESCAPE)
	var open := lv.pause_menu.visible
	await _press(lv.pause_menu, "MainMenuButton")
	var asked: bool = lv.pause_menu._leave_q.visible
	if asked:
		await _press(lv.pause_menu, answer)
	return open and asked and await _until(func() -> bool: return _valley() == null, 30.0)


func _plaque() -> Button:
	var b := (_launcher.get("menu_node") as Node).find_child("ContinueButton", true, false) as Button
	return b if b != null and b.visible and not b.disabled else null


## The map opened, place `sid` picked: its page's button.
func _pick(lv: LivingValley, sid: int) -> Button:
	lv.hud_orchestrator.screens_host.open_screen(&"map")
	await _seconds(0.5)
	var map: MapScreen = lv.hud_orchestrator.screens_host.map_screen
	map.select_site(sid)
	await _seconds(0.2)
	return map.find_child("TravelHereButton", true, false) as Button


## Continue pressed: whether he wakes in village `idx` where he stood, free to walk.
func _wakes(idx: int, stood: Vector3) -> Array:
	var b := _plaque()
	if b == null:
		return [false, "no Continue"]
	b.pressed.emit()
	await _until_valley()
	var lv := _valley()
	if lv == null:
		return [false, "no world"]
	var off := lv.player_actor.global_position.distance_to(stood)
	return [lv._hamlet_idx == idx and lv.session.active_settlement_id == int(lv.session.valley_map.hamlets[idx]["settlement_id"]) and off < 3.0 and lv.player_ctrl.input_enabled,
		"village %d, wanted %d, %.1f m from where he stood, keys %s" % [lv._hamlet_idx, idx, off, lv.player_ctrl.input_enabled]]


func _run() -> void:
	_base = OS.get_user_data_dir().path_join("test_continue_there_%d" % OS.get_process_id())
	await _title("a")
	_ok("an empty folder: no Continue at the title", _plaque() == null)
	var lv := await _new_journey()
	var home := lv._hamlet_idx
	var to := (home + 1) % lv.session.valley_map.hamlets.size()
	var sid := int(lv.session.valley_map.hamlets[to]["settlement_id"])

	# ---- CT1
	var stood := lv.player_actor.global_position
	var b := await _pick(lv, sid)
	var map: MapScreen = lv.hud_orchestrator.screens_host.map_screen
	var why := map.find_child("NoRoadWords", true, false) as Label
	var refused: bool = b != null and b.disabled
	var asked := map.request_travel_to_selected()      # (what a key or a pad's button would do)
	await _seconds(2.0)
	_ok("CT1 no trip to another town: the button cannot be pressed, and the page says why", refused and why != null and why.is_visible_in_tree() and why.text == ValleyRoadTravel.word("roads_shut") and why.text.length() > 20,
		why.text if why != null else "nothing said")
	_ok("CT1 and nothing travels", not bool(asked.get("ok", true)) and lv._hamlet_idx == home and lv.player_actor.global_position.distance_to(stood) < 1.0, str(asked.get("error", "")))
	lv.hud_orchestrator.close_screens()
	await _frames(4)

	# ---- CT2
	_ok("CT2 the pause menu asks, he leaves, and is at the title", await _leave(lv, "LeaveButton"))
	_ok("CT2 nothing was saved, and no Continue is offered", _plaque() == null)

	# ---- CT3
	lv = await _new_journey()
	home = lv._hamlet_idx
	await _seconds(60.0)
	stood = lv.player_actor.global_position
	_ok("CT3 a minute later: Save and leave, and he is at the title", await _leave(lv, "SaveAndLeaveButton"))
	var w := await _wakes(home, stood)
	_ok("CT3 Continue is offered, and he wakes where he stood", w[0], w[1])

	# ---- CT4
	await _title("b")
	lv = await _new_journey()
	home = lv._hamlet_idx
	to = (home + 1) % lv.session.valley_map.hamlets.size()
	sid = int(lv.session.valley_map.hamlets[to]["settlement_id"])
	lv.action_quick_save(true)
	var old := _saves()
	(lv.session.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 0.0
	var rt := ValleyRoadTravel.of(lv)
	rt.rebuild_trips = true
	lv._refresh_orchestrator_context()                 # the map keeps why a road is shut until it is told anew
	b = await _pick(lv, sid)
	_ok("CT4 with the switch the button can be pressed", b != null and not b.disabled, b.text if b != null else "no button")
	if b != null and not b.disabled:
		b.pressed.emit()
	var there := await _until(func() -> bool: return lv._hamlet_idx == to and lv.player_ctrl != null, 90.0)
	await _seconds(1.0)
	rt.close_card()
	lv.sync_modal_input_state(true)
	await _seconds(2.0)
	_ok("CT4 the map's button takes him to the next village", there and lv.session.active_settlement_id == sid, "%s; %s" % [lv.session.valley_map.hamlets[to]["name"], str(rt.last_outcome.get("error", ""))])
	stood = lv.player_actor.global_position
	_ok("CT4 Save and leave", await _leave(lv, "SaveAndLeaveButton"))
	w = await _wakes(to, stood)
	_ok("CT4 Continue: he wakes in that village, where he stood, and free to walk", w[0], w[1])

	# ---- CT5
	_launcher.call("return_to_menu")
	await _seconds(1.0)
	_rm(_launcher.get("saves_root"))
	for path: String in old:
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_buffer(old[path])
		f.close()
	(_launcher.get("menu_node") as Node).call("refresh_save_discovery")
	await _frames(4)
	w = await _wakes(to, stood)
	_ok("CT5 planted, the save of before the trip: CT4's question says no", not old.is_empty() and not w[0] and _valley() != null, w[1])
	if _valley() != null:
		_launcher.call("return_to_menu")
		await _seconds(1.0)
	_launcher.queue_free()
	await _frames(4)
	_rm(_base)
	print("CONTINUE THERE: %s" % ("PASS" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed > 0 else 0)


## Every file of the launcher's save folder: {path: bytes}.
func _saves() -> Dictionary:
	var out := {}
	var dirs: Array[String] = [String(_launcher.get("saves_root"))]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub: String in DirAccess.get_directories_at(d):
			dirs.append(d.path_join(sub))
		for f: String in DirAccess.get_files_at(d):
			out[d.path_join(f)] = FileAccess.get_file_as_bytes(d.path_join(f))
	return out


static func _rm(path: String) -> void:
	for d: String in DirAccess.get_directories_at(path):
		_rm(path.path_join(d))
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)
