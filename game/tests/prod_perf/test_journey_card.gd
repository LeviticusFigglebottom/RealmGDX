extends SceneTree
## A journey asked for on the map with the country off builds the next village behind the launcher's card. Here the launcher is a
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


## The journey asked for as a player does it: a place picked on the map, then its button.
func _ask(sc: LivingValley, to: int) -> Dictionary:
	var sid := int(sc.session.valley_map.hamlets[to]["settlement_id"])
	sc.hud_orchestrator.screens_host.open_screen(&"map")
	await _frames(3)
	var map: MapScreen = sc.hud_orchestrator.screens_host.map_screen
	map.select_site(sid)
	return map.request_travel_to_selected()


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

	var res := await _ask(sc, to)
	_ok("the map's button asks for the journey", bool(res.get("ok", false)) and st.cards.size() == 1, "%s, cards %s" % [res.get("error", ""), st.cards])
	_ok("nothing is built before the card is drawn", sc._hamlet_idx == home)
	_ok("he is held under the card", not sc.player_ctrl.input_enabled and sc._is_any_modal_open())
	sc._on_map_travel_requested(int(sc.session.valley_map.hamlets[(to + 1) % 4]["settlement_id"]))
	_ok("asked twice, he sets out once", st.cards.size() == 1)
	sc._revive_grace_t = 0.0
	await create_timer(1.5).timeout
	_ok("no blow lands on him under the card", sc._revive_grace_t > 0.0, "grace %.2f" % sc._revive_grace_t)
	var door := FlagonDoor.of(sc)
	door._physics_process(0.016)
	_ok("the inn's door does not take him", st.doors == 0 and not door._entering)
	var saved := sc.action_quick_save()
	_ok("a save asked for under the card is made", bool(saved.get("ok", false)), str(saved.get("error", "")))
	sc.atmosphere_rig.set_hour(23.5)
	await _ride(sc, st)
	_ok("he is there, at night, and free again", sc._hamlet_idx == to and sc.player_ctrl.input_enabled and not sc.on_the_road)
	_ok("he stands on that village's ground", absf(sc.player_actor.global_position.y - sc.world.ground_y_at(sc.player_actor.global_position.x, sc.player_actor.global_position.z)) < 1.0)

	res = await _ask(sc, home)
	_ok("the way back home is asked for", st.cards.size() == 2, str(res.get("error", "")))
	await _ride(sc, st)
	_ok("he is home, and free", sc._hamlet_idx == home and sc.player_ctrl.input_enabled)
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
