extends SceneTree
## Lane N, QA audit 2 (docs/cloud/n/reach/review_audit2.md). New Journey through the wizard with the default world
## rules (needs NOT full, as QA's fighter played), then keys (Input.parse_input_event) and card buttons only.
##   HEAL   hurt (hp 30 of 100, a code call standing in for the barrow's blows), walked by keys up to Matron Edyth
##          where she stands (QA PLAY_1 B8 stopped 1.6 m short): the HUD names the healer, not "Talk to Edyth", E
##          opens her card with the dressing; the click pays, half an hour passes, the body is whole
##   SET    the performer's barrel: "Play a set of tunes (an hour)" plays out over real seconds: after the click the
##          card shows the set's lines and less than the hour has passed; at its end the hour has passed, 4 lines
##          were said and the hat went round (tips)
##   ERRORS 0 SCRIPT ERROR
## Planted faults: HEAL_PLANT (ValleyNeeds.HEALER_BIAS_DEG ignored: planted_no_bias) is listed in the note.
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_audit2_e2e.gd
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


var v: LivingValley = null
var vf: ValleyFamily = null
var trap := ErrorTrap.new()
var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.add_logger(trap)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s -- %s" % [gate, label, detail])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s -- %s" % [gate, label, detail])


func frames(n: int) -> void:
	for _i in n:
		await process_frame


func tick() -> int:
	var c := int(v.session._current_chronicle_tick())
	var rig: Variant = v.get(&"atmosphere_rig")
	if rig == null:
		return c
	var d := posmod(int(float(rig.call(&"get_hour")) * 60.0) - posmod(c, 1440), 1440)
	if d > 720:
		d -= 1440
	return c + d


func look_at(to: Vector3) -> void:
	var p := v.player_actor.global_position
	var d := Vector2(to.x - p.x, to.z - p.z)
	if d.length() < 0.01:
		return
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
	LJ.face(v, to)


func walk_keys(to: Vector3, stop := 1.0, max_s := 40.0) -> float:
	var start := Time.get_ticks_msec()
	Input.action_press(&"move_forward")
	var left := 999.0
	var best := INF
	var best_t := start
	while true:
		var p := v.player_actor.global_position
		left = Vector2(to.x - p.x, to.z - p.z).length()
		if left <= stop or Time.get_ticks_msec() - start > int(max_s * 1000.0) or v._is_any_modal_open():
			break
		if left < best - 0.3:
			best = left
			best_t = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - best_t > 4000:
			break
		look_at(to)
		await physics_frame
	Input.action_release(&"move_forward")
	await frames(2)
	look_at(to)
	return left


func key(kc: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await frames(2)


func card_title() -> String:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null or not bool(card.call(&"is_open")):
		return ""
	return String((card.get(&"_spec") as Dictionary).get("title", ""))


func close_all() -> void:
	for _i in 6:
		if not v._is_any_modal_open():
			return
		await key(KEY_ESCAPE)


func _run() -> void:
	print("== lane N, QA audit 2: the healer by day, the barrel's hour ==")
	var j := await LJ.begin(self, "n_audit2")
	v = j.get("v")
	_ok("BOOT", "New Journey reaches the valley", bool(j.get("ok", false)) and v != null, String(j.get("error", "")))
	if v == null:
		quit(1)
		return
	vf = ValleyFamily.of(v)
	await frames(90)
	await close_all()
	print("  needs mode %s, clock %d" % [v.session.player_needs_mode, posmod(tick(), 1440)])
	await _gate_heal()
	await _gate_set()
	_ok("ERRORS", "0 SCRIPT ERROR", trap.count == 0, str(trap.lines))
	await LJ.finish(self, j)
	print("== %d passed, %d failed ==" % [_passed, _failed])
	quit(_failed)


func _gate_heal() -> void:
	var n := ValleyNeeds.of(v)
	var ed: Variant = v.ai_director.residents.by_key.get(ValleyNeeds.HEALER_KEY)
	var vit := v.player_actor.vitals
	vit.hp = 30.0                    # code: the barrow's blows (QA's fighter met her at hp 30)
	var at: Vector3 = ed.pos if ed != null else n.point("healer_door")
	var left := await walk_keys(at, 1.6)
	if left > 2.0:     # the keys stuck on the way (a fence): LifeJourney's stepping carries the body the rest at walking pace
		print("    STEP: keys stuck %.1f m short of Edyth; stepping the rest" % left)
		await LJ.walk_to(self, v, at, 1.6)
		look_at(at)
		var p := v.player_actor.global_position
		left = Vector2(at.x - p.x, at.z - p.z).length()
	await physics_frame
	await frames(3)
	var said := v.hud.prompt_text()
	await key(KEY_E)
	await frames(6)
	var ids := LJ.card_ids(v)
	_ok("HEAL", "hurt, by Edyth (%.1f m short, phase %s) the HUD names the healer and E opens her card with the dressing" % [left, str(ed.phase if ed != null else "")],
		said.contains("healer") and n.card_open_kind() == "healer" and ids.has("dress"), "HUD '%s' card %s" % [said, str(ids)])
	var t0 := tick()
	var c0 := int(v.session.surfaces.coin_of(v.local_slot))
	var price := n.dressing_price(v.local_slot)
	var clicked := LJ.press_card(v, "dress")
	await frames(6)
	_ok("HEAL", "the click: paid %d, half an hour passes, the body is whole" % price,
		clicked and c0 - int(v.session.surfaces.coin_of(v.local_slot)) == price and absi(tick() - t0 - 30) <= 2 and is_equal_approx(vit.hp, vit.max_hp),
		"purse %+d clock +%d hp %.0f" % [int(v.session.surfaces.coin_of(v.local_slot)) - c0, tick() - t0, vit.hp])
	await close_all()


func _gate_set() -> void:
	var sp := vf.stage_pos
	var left := await walk_keys(sp, 1.0)
	if left > 1.4:
		print("    STEP: keys stuck %.1f m short of the barrel; stepping the rest" % left)
		await LJ.walk_to(self, v, sp, 1.0)
		look_at(sp)
	await physics_frame
	await frames(3)
	await key(KEY_E)
	await frames(6)
	_ok("SET", "E at the barrel opens its card", card_title() == ValleyFamily.word("stage_title"), "HUD '%s' card '%s'" % [v.hud.prompt_text(), card_title()])
	var t0 := tick()
	var c0 := int(v.session.surfaces.coin_of(v.local_slot))
	var ok := LJ.press_card(v, "act:lute")
	await frames(6)
	var mid := tick() - t0
	var mid_lines := vf.set_lines().size()
	_ok("SET", "after the click the set plays: its first line on the card, less than the hour gone", ok and vf.set_playing() and mid < 60 and mid_lines >= 1
		and card_title() == ValleyFamily.word("set_title"), "clock +%d lines %d card '%s'" % [mid, mid_lines, card_title()])
	var w0 := Time.get_ticks_msec()
	for _f in 1200:
		if not vf.set_playing():
			break
		await physics_frame
	var real_s := float(Time.get_ticks_msec() - w0) / 1000.0
	await frames(4)
	var r: Dictionary = vf.last_set.get("result", {})
	_ok("SET", "at its end: the hour passed, 4 lines said, tips paid", not vf.set_playing() and tick() - t0 >= 55 and (vf.last_set.get("lines", []) as Array).size() == 4
		and bool(r.get("ok", false)) and int(v.session.surfaces.coin_of(v.local_slot)) > c0,
		"clock +%d over %.1f s, lines %s, purse %+d" % [tick() - t0, real_s, str(vf.last_set.get("lines", [])), int(v.session.surfaces.coin_of(v.local_slot)) - c0])
	await close_all()
