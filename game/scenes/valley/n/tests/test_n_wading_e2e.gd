extends SceneTree
## Lane N (STATUS_Y: "needs:wading wins E over every other prompt when one stands in water, so anything set down in
## water cannot be used"). New Journey through the wizard with Needs: full, 10:00, the hero in the millpond.
##   WD01 DRINK   nothing else about: the HUD offers the drink from the river, and the key's one rule agrees
##   WD02 HEAP    the sword laid down in the water at his feet (the bag's own drop): the HUD says "Take up", E takes it
##   WD03 BOAT    beside his hired skiff in the water: the boat's words, E boards (the shared key gate, ValleyKeyGate)
##   WD04 PLANT   the old rule again (planted_wading_wins): WD02's and WD03's targets are both lost to the drink
##   WD05 ERRORS  0 script errors
## Walking into the pond is a placement here (code), the keys go through Input.parse_input_event.
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_wading_e2e.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const LJ := preload("res://tests/life/life_journey.gd")


class ErrorTrap extends Logger:
	var lines: Array[String] = []
	var count := 0

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		count += 1
		if lines.size() < 20:
			lines.append("%s:%d %s %s %s" % [file.get_file(), line, function, code.left(160), rationale.left(160)])

	func _log_message(_message: String, _error: bool) -> void:
		pass


var _passed := 0
var _failed := 0
var v: LivingValley = null
var trap := ErrorTrap.new()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.add_logger(trap)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _press() -> void:
	for down: bool in [true, false]:
		Input.parse_input_event(LJ.action_event(&"interact", down))
		Input.flush_buffered_events()
		await _frames(2)


func _in_water() -> bool:
	return bool(v.session.swim.state_of(v.local_slot).get("in_water", false))


func _hud() -> String:
	return v.hud.prompt_text() if v.hud != null and v.hud.is_prompt_visible() else ""


## Sets the hero in the water at `at`, looking at `to`; waits until the swim rules have him wet.
func _wade(at: Vector2, to: Vector2) -> void:
	var y := float(v.world.query_water_y(Vector3(at.x, v.world.water_level, at.y)))
	v.world.teleport_player(v.player_actor, Vector3(at.x, y - 1.0, at.y))
	v.player_ctrl.cam_yaw = atan2(-(to.x - at.x), -(to.y - at.y))
	LJ.face(v, Vector3(to.x, y, to.y))
	for _i in 60:
		await _frames(1)
		if _in_water():
			break
	await _frames(20)


func _run() -> void:
	print("test_n_wading_e2e: what lies in the water can be used")
	var tmp := OS.get_user_data_dir().path_join("n_wading_e2e")
	DirAccess.make_dir_recursive_absolute(tmp.path_join("saves"))
	DirAccess.make_dir_recursive_absolute(tmp.path_join("prefs"))
	var launcher: RealmLauncher = (ResourceLoader.load(LAUNCHER_SCENE) as PackedScene).instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = tmp.path_join("saves")
	launcher.prefs_dir = tmp.path_join("prefs")
	launcher.slot = 0
	root.add_child(launcher)
	await _frames(3)
	var menu := launcher.menu_node
	menu.schema_config.set_knob("player.needs", "full")
	var cfg: Dictionary = menu.launch_new_world()
	await _frames(6)
	v = launcher.active_world as LivingValley
	if v == null or v.session == null or not bool(cfg.get("ok", false)):
		_ok("BOOT", "New Journey (Needs: full) reaches the valley", false, str(cfg.get("error", "")))
		quit(1)
		return
	v.ai_director.set_hour(10.0)
	await _frames(90)
	for _i in 6:
		if v._is_any_modal_open():
			await LJ.press(self, v, &"ui_cancel")
	var n := ValleyNeeds.of(v)
	var vw := ValleyWater.of(v)
	var slot := v.local_slot
	var open_water := ValleyWater.MOOR_AT + Vector2(-5.0, 6.0)

	# WD01
	await _wade(open_water, open_water + Vector2(0.0, 5.0))
	var w1 := _hud()
	var ticks := int(v.session._current_chronicle_tick())
	await _press()
	_ok("WD01", "alone in the pond the drink is offered and E drinks", _in_water() and w1.contains(UiPanelModel.shared_strings().tr_key(ValleyNeeds.L["prompt_river"]))
		and String(v.key_use().get("words", "")).contains(UiPanelModel.shared_strings().tr_key(ValleyNeeds.L["prompt_river"])), "in water %s, HUD '%s', tick %d" % [_in_water(), w1, ticks])

	# WD02
	var held: ItemModel = v.valley_gear.gear.in_hand()
	if held == null:
		_ok("WD02", "a new hero holds something to lay down", false)
	else:
		var iid := held.item_id
		ValleyNeeds.planted_wading_wins = true          # from before the drop: the drink is what E held
		await _frames(8)
		var dr: Dictionary = v.valley_gear.drop(iid)
		await _frames(8)
		var planted := _hud()
		ValleyNeeds.planted_wading_wins = false
		await _frames(8)
		var w2 := _hud()
		await _press()
		await _frames(4)
		var back: ItemModel = v.valley_gear.gear.in_hand()
		_ok("WD02", "the sword laid down in the water: 'Take up', and E takes it", _in_water() and w2.contains("Take up")
			and back != null and back.item_id == iid, "drop %s, HUD '%s', hand %s" % [str(dr.get("ok", dr)), w2, str(back)])
		_ok("WD04", "planted: with the old rule the drink takes the sword's words", planted.contains(UiPanelModel.shared_strings().tr_key(ValleyNeeds.L["prompt_river"])), planted)

	# WD03
	v.session.surfaces.credit_coin(slot, 60)          # setup: enough for a hire
	v.session.purse.reconcile(slot)
	LJ.stand(v, Vector3(vw.post_pos.x + 1.4, 0.0, vw.post_pos.z), vw.post_pos)
	await _frames(20)
	await _press()
	LJ.press_card(v, "hire")
	await _frames(6)
	var boats := vw.boats_of(slot)
	if boats.is_empty():
		_ok("WD03", "a skiff is hired at the post", false, vw.prompt_for(slot))
	else:
		var bp: Vector3 = vw.rowboats().state_of_boat(boats[0])["pos"]
		await _wade(Vector2(bp.x - 1.6, bp.z + 1.4), Vector2(bp.x, bp.z))
		ValleyNeeds.planted_wading_wins = true
		await _frames(8)
		var planted_b := vw.prompt_for(slot)
		ValleyNeeds.planted_wading_wins = false
		await _frames(20)
		var wet := _in_water()
		var w3 := _hud()
		await _press()
		await _frames(4)
		_ok("WD03", "in the water by his skiff: her words, and E boards her", wet and w3.contains(ValleyWater.prompt("board")) and vw.is_aboard(slot),
			"wet %s, HUD '%s', aboard %s" % [wet, w3, vw.is_aboard(slot)])
		_ok("WD04", "planted: with the old rule the boat has no words", planted_b == "", planted_b)

	_ok("WD05", "0 script errors", trap.count == 0, "\n".join(trap.lines))
	print("test_n_wading_e2e: %d passed, %d failed" % [_passed, _failed])
	quit(_failed)
