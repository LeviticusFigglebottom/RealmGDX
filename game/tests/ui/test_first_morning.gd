extends SceneTree
## The first day tells the truth about the hour and the keys (QA AUDIT_6).
##   FM1  a bed asked for before dusk: the key passes the time till rooms are let; from 17:00 on the aim sends nobody to the crag
##        or to Ser Aldric but to bed, and in the morning to him; goal line, aim and journal say the same at every hour
##   FM4  no lesson names a mouse's side button: the heavy blow is the attack held, on the pad too; his own key for it is named
##   FM5  a pupil's lessons are told in the yard: guard and parry with Ser Aldric, the others at the straw men; elsewhere the aim is
##        the line's
## (FM2 and FM3, the mark on the stalls, are held by an errand of the board now: test_q6_morning_errand.)
## Planted (`-- --planted`): the old words for the side buttons: FM4 must fail.
##   godot --headless --path game --script res://tests/ui/test_first_morning.gd [-- --planted]   (exit = failures)

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")
const LineAt := preload("res://quests/tests/line_at.gd")

var fails := 0
var checks := 0
var v: LivingValley
var ori: ValleyOrientation
var l: LineT


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, d: Variant = "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s -- %s" % ["PASS" if ok else "FAIL", id, what, str(d).left(600)])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _to_step(sid: String) -> void:
	LineAt.put(l, 0, sid, ori)


## The places his next step is written: [goal line, the journal].
func _words() -> Array:
	await _frames(40)
	var e := (v.session.get(&"quest_log") as PlayerQuestLog).get_entry(0, l.entry_id(0))
	return [ori.goal_line(), String(e.get("objective", ""))]


func _all_have(w: Array, word: String) -> bool:
	return w.all(func(t: String) -> bool: return t.containsn(word))


func _none_has(w: Array, word: String) -> bool:
	return not w.any(func(t: String) -> bool: return t.containsn(word))


func _hour() -> float:
	return posmod(ValleyOrientation.visible_minute(v), 1440) / 60.0


func _put(at: Vector3) -> void:
	v.world.teleport_player(v.player_actor, Vector3(at.x, v.world.ground_y_at(at.x, at.z) + 0.1, at.z))


func _strings(x: Variant, out: PackedStringArray) -> void:
	if x is String:
		out.append(x)
	elif x is Array:
		for y: Variant in x:
			_strings(y, out)
	elif x is Dictionary:
		for y: Variant in (x as Dictionary).values():
			_strings(y, out)


func _run() -> void:
	var planted := OS.get_cmdline_user_args().has("--planted")
	ValleyOrientation.planted_old_words = planted
	var tmp := OS.get_user_data_dir().path_join("first_morning")
	DirAccess.make_dir_recursive_absolute(tmp)
	var la := FD.make_launcher(self, tmp, "fm")
	await _frames(3)
	FD.wizard_journey(la, "old_empire", 1, 0, "market_craft")
	await _frames(4)
	v = la.active_world as LivingValley
	ori = ValleyOrientation.of(v)
	if ori.line().offer_pending(0):
		ori.choose("begin")
	_put(FlagonDoor.of(v).entry()["outside"])
	await _frames(40)
	l = LineT.of(v.session)
	await _rest()
	_side_buttons()
	await _yard()
	la.queue_free()
	await _frames(4)
	print("TEST first_morning %s (%d checks, %d failed)" % ["PASS" if fails == 0 else "FAIL", checks, fails])
	quit(fails)


func _rest() -> void:
	_to_step("aldric")
	var w := await _words()
	_ok("FM1", _hour() < 17.0 and _all_have(w, WilkinLine.words("aim.aldric")), "by day: ask Ser Aldric", [_hour(), w])
	var ev := InputEventAction.new()
	ev.action = &"rest_wait"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(6)
	var r := ValleyRest.of(v)
	_ok("FM1", r.card_open() and r.choice_ids().has("wait_dusk"), "the key opens the card with a wait until dusk", [r.card_open(), r.choice_ids(), r.last_line])
	r.call(&"_on_choice", "wait_dusk")
	for _i in 600:
		await process_frame
		if ValleyOrientation.may_sleep(v):
			break
	w = await _words()
	_ok("FM1", ValleyOrientation.may_sleep(v) and _all_have(w, WilkinLine.words("aim.aldric_night")), "in the evening: sleep first", [_hour(), w])
	ValleyOrientation.sleep_until_morning(v)
	await _frames(200)
	w = await _words()
	_ok("FM1", _hour() > 6.0 and _hour() < 12.0 and _all_have(w, WilkinLine.words("aim.aldric")), "in the morning: Ser Aldric", [_hour(), w])


func _side_buttons() -> void:
	var ib := v.get(&"input_binder") as InputBinder
	var all := PackedStringArray()
	_strings(LineT.data(), all)
	var bad: Array = []
	for t: String in all:
		var said := ori._resolve_tokens(t)
		if said.contains("Mouse 4") or said.contains("Mouse 5"):
			bad.append(said.left(90))
	_ok("FM4", bad.is_empty() and all.size() > 100, "no words of the first day name a side button", [all.size(), bad])
	var heavy := ori._resolve_tokens("{heavy_attack}")
	_ok("FM4", heavy == "hold " + ori._resolve_tokens("{attack}"), "the heavy blow is the attack held", heavy)
	InputDeviceMode.set_mode(0, InputDeviceMode.PAD)
	var pad := ori._resolve_tokens("{heavy_attack}")
	_ok("FM4", pad == "hold RT", "on the pad too", pad)
	InputDeviceMode.set_mode(0, InputDeviceMode.KEYS)
	ib.set_keys_exact(0, "heavy_attack", ["KEY_F6"], false)
	var own := ori._resolve_tokens("{heavy_attack}")
	ib.reset_action(0, "heavy_attack")
	_ok("FM4", own == "F6", "his own key for it is named", own)


func _yard() -> void:
	var fl := l.flavour(0)
	ori.take_course(true)
	_put(Vector3.ZERO)
	var away := await _words()
	_ok("FM5", away[0] == WilkinLine.words("aim.aldric"), "out of the yard the aim is the line's", away)
	_put(l.place_pos("yard") + Vector3(5.0, 0.0, 0.0))
	for k: String in LineT.lesson_order(fl):
		var w := await _words()
		_ok("FM5", l.next_lesson(0) == k and w[0] == LineT.lesson_text(k, "label", fl) and ori.at_the_straw() == not (k in ["guard", "parry"]), "%s is told" % k, w)
		l.record(0, k, 99)
	_ok("FM5", not l.yard_open(0), "and then he has learnt it all", l.next_lesson(0))
