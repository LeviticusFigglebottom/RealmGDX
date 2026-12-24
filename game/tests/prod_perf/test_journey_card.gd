extends SceneTree
## Setting a player down in another village (country off: `_on_map_travel_requested`, tools and tests) builds it behind the
## launcher's card, and so does a quick load. The map itself sends nobody there while the roads are shut (QA audit 2 #2): its
## button is grey and the page says why. Here the launcher is a
## stand-in that keeps the job, so the time under the card can be looked at: what a player can still do then, and what can reach him.
##   godot --headless --path game --script res://tests/prod_perf/test_journey_card.gd

var _failed := 0
var _passed := 0


class StandIn extends Node:
	var job := Callable()
	var done := Callable()
	var cards: Array = []
	var doors := 0

	func enter_interior(_id: String, _o: Dictionary = {}) -> void:
		doors += 1

	func leave_interior(_o: Dictionary = {}) -> void:
		pass

	func is_veiled() -> bool:
		return job.is_valid()

	func build_veiled(title: String, line: String, place: String, j: Callable, d: Callable) -> void:
		cards.append([title, line, place])
		job = j
		done = d


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "0")
	_run.call_deferred()


func _ok(label: String, cond: bool, detail := "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", label, (" -- " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _sid(sc: LivingValley, to: int) -> int:
	return int(sc.session.valley_map.hamlets[to]["settlement_id"])


## Set out from the open map, past its button.
func _set_out(sc: LivingValley, sid: int) -> void:
	sc.hud_orchestrator.screens_host.open_screen(&"map")
	await _frames(3)
	sc._on_map_travel_requested(sid)
	await _frames(2)


## Picks the place and presses the button itself, if it can be pressed.
func _press(sc: LivingValley, sid: int) -> Button:
	sc.hud_orchestrator.screens_host.open_screen(&"map")
	await _frames(3)
	var map: MapScreen = sc.hud_orchestrator.screens_host.map_screen
	map.select_site(sid)
	await _frames(2)
	var b := map.find_child("TravelHereButton", true, false) as Button
	if b != null and not b.disabled:
		b.pressed.emit()
	return b


func _says(n: Node, words: String) -> bool:
	for c: Node in n.find_children("*", "Label", true, false):
		if (c as Label).is_visible_in_tree() and (c as Label).text.contains(words):
			return true
	return false


func _zone(sc: LivingValley, kind: String) -> int:
	for s: Dictionary in sc._build_orchestrator_sites():
		if String(s["kind"]) == kind:
			return int(s["id"])
	return 0


func _ride(sc: LivingValley, st: StandIn) -> void:
	if not st.job.is_valid():
		return
	st.job.call()
	await _frames(5)
	_ok("he stays held until the card lifts", not sc.player_ctrl.input_enabled)
	st.job = Callable()
	st.done.call()


func _run() -> void:
	var base := OS.get_user_data_dir().path_join("test_journey_card_%d" % OS.get_process_id())
	var st := StandIn.new()
	root.add_child(st)
	var sc := (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	sc.autosave_root = base.path_join("saves")
	sc.prefs_dir = base.path_join("prefs")
	st.add_child(sc)
	await _frames(5)
	var orient := ValleyOrientation.of(sc)
	if orient != null:
		orient.choose("skip")
		orient.choose("hide")
	await _frames(5)
	sc.sync_modal_input_state()
	var home := sc._hamlet_idx
	var to := (home + 1) % sc.session.valley_map.hamlets.size()
	_ok("he can move before", sc.player_ctrl.input_enabled)

	var b := await _press(sc, _sid(sc, home))
	_ok("where he stands the button says so and does nothing", b != null and b.disabled and b.text == "You are here" and st.cards.is_empty(), b.text if b != null else "no button")
	b = await _press(sc, _zone(sc, "landmark"))
	_ok("a place without a road: the button says so and does nothing", b != null and b.disabled and b.text == "No road leads there" and st.cards.is_empty() and not sc._in_dungeon, b.text if b != null else "no button")
	b = await _press(sc, _zone(sc, "dungeon"))
	await _frames(3)
	_ok("the barrow is near: the map's button does not carry him there", b != null and b.disabled and not sc._in_dungeon)
	b = await _press(sc, _sid(sc, to))
	await _frames(3)
	_ok("the roads are shut: the next village's button is grey", b != null and b.disabled and st.cards.is_empty() and sc._hamlet_idx == home)
	_ok("and the page says why", _says(sc.hud_orchestrator.screens_host.map_screen, ValleyRoadTravel.word("roads_shut")))
	await _set_out(sc, _zone(sc, "dungeon"))
	await _frames(3)
	_ok("set down at the barrow, he is in it", sc._in_dungeon and not sc.hud_orchestrator.is_screens_open())
	await _set_out(sc, _sid(sc, home))
	await _frames(3)
	_ok("and up again to the village", not sc._in_dungeon and sc._hamlet_idx == home and st.cards.is_empty())

	await _set_out(sc, _sid(sc, to))
	_ok("the journey is asked for", st.cards.size() == 1 and not sc.hud_orchestrator.is_screens_open(), "cards %s" % [st.cards])
	_ok("nothing is built before the card is drawn", sc._hamlet_idx == home)
	_ok("he is held under the card", not sc.player_ctrl.input_enabled and sc._is_any_modal_open())
	sc._on_map_travel_requested(int(sc.session.valley_map.hamlets[(to + 1) % 4]["settlement_id"]))
	_ok("asked twice, he sets out once", st.cards.size() == 1)
	sc._revive_grace_t = 0.0
	await create_timer(1.5).timeout
	_ok("no blow lands on him under the card", sc._revive_grace_t > 0.0, "grace %.2f" % sc._revive_grace_t)
	var veil := LoadingVeil.new()
	st.add_child(veil)
	veil.raise("Draidor")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc)
	await _frames(2)
	_ok("Esc under the card opens nothing", veil.swallowed == 1 and not sc.pause_menu.visible)
	veil.queue_free()
	var door := FlagonDoor.of(sc)
	door._physics_process(0.016)
	_ok("the inn's door does not take him", st.doors == 0 and not door._entering)
	var saved := sc.action_quick_save()
	_ok("a save asked for under the card is made", bool(saved.get("ok", false)), str(saved.get("error", "")))
	sc.atmosphere_rig.set_hour(23.5)
	await _ride(sc, st)
	_ok("he is there, at night, and free again", sc._hamlet_idx == to and sc.player_ctrl.input_enabled and not sc.on_the_road)
	_ok("he stands on that village's ground", absf(sc.player_actor.global_position.y - sc.world.ground_y_at(sc.player_actor.global_position.x, sc.player_actor.global_position.z)) < 1.0)

	await _set_out(sc, _sid(sc, home))
	_ok("the way back home is asked for", st.cards.size() == 2)
	await _ride(sc, st)
	_ok("he is home, and free", sc._hamlet_idx == home and sc.player_ctrl.input_enabled)

	var mark := Vector3(sc.player_actor.global_position)
	_ok("the journey is saved at home", bool(sc.action_quick_save().get("ok", false)))
	var key := InputEventAction.new()
	key.action = &"quick_load"
	key.pressed = true
	root.push_input(key)
	await _frames(2)
	_ok("the quick load key goes behind the card too", st.cards.size() == 3 and not sc.player_ctrl.input_enabled, str(st.cards))
	root.push_input(key)
	await _frames(2)
	_ok("pressed twice, it loads once", st.cards.size() == 3)
	await _ride(sc, st)
	_ok("he is back where he saved, and free", sc._hamlet_idx == home and sc.player_ctrl.input_enabled and sc.player_actor.global_position.distance_to(mark) < 2.0, "%.2f m off" % sc.player_actor.global_position.distance_to(mark))
	sc.prepare_for_teardown()
	st.queue_free()
	await _frames(4)
	_rm(base)
	print("RESULT: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


static func _rm(path: String) -> void:
	for d: String in DirAccess.get_directories_at(path):
		_rm(path.path_join(d))
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)
