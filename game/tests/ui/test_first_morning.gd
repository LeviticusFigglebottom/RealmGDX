extends SceneTree
## The guided first day tells the truth about the hour and the thing in hand (QA AUDIT_6, items 1 to 4).
##   FM1  "Rest the night" before dusk: goal line, card and journal say that rooms are let from dusk, and the key they name
##        does pass the time till then; from dusk on the plain words are back
##   FM2  the errand while the market is shut: the mark is on the notice board and the words say when it opens; the board
##        read, they still do; once stalls are kept the mark is on a kept one and the words are the plain ones
##   FM3  the mark does not hop from stall to stall as he walks past them
##   FM4  no lesson and no card names a mouse's side button: the heavy blow is the attack held, on the pad too; his own
##        key for it is named when he has bound one
##   FM5  guard and parry lead to Ser Aldric, the other lessons to the straw men, by mark, card and goal line
## Planted (`-- --planted`): the nearest stall, the old words and the old mark in the yard again: every row must fail.
##   godot --headless --path game --script res://tests/ui/test_first_morning.gd [-- --planted]   (exit = failures)

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")
const GoalT := preload("res://quests/quest_goal.gd")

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
	(l.get(&"_slots") as Dictionary)[0]["step"] = LineT.step_index(sid)
	l.call(&"_start_step", 0, LineT.step_index(sid))


## The three places his next step is written: [goal line, the card's hint, the journal].
func _words() -> Array:
	await _frames(40)
	var e := (v.session.get(&"quest_log") as PlayerQuestLog).get_entry(0, LineT.QUEST_PREFIX + l.current_step_id(0))
	return [ori.goal_line(), String(ori.card_beat().get("hint_resolved", "")), String(e.get("objective", ""))]


func _all_have(w: Array, word: String) -> bool:
	return w.all(func(t: String) -> bool: return t.containsn(word))


func _none_has(w: Array, word: String) -> bool:
	return not w.any(func(t: String) -> bool: return t.containsn(word))


func _hour() -> float:
	return posmod(ValleyOrientation.visible_minute(v), 1440) / 60.0


func _put(at: Vector3) -> void:
	v.world.teleport_player(v.player_actor, Vector3(at.x, v.world.ground_y_at(at.x, at.z) + 0.1, at.z))


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _goal_at() -> Vector3:
	return GoalT.goal(v, 0).get("pos", Vector3.INF)


func _fronts() -> Array:
	var out: Array = []
	var pl: Object = (v.ai_director.residents as ValleyResidents).places
	for i in int(pl.call(&"anchor_count", "market", "stall_front")):
		var f: Vector2 = pl.call(&"anchor", "market", "stall_front", i)
		out.append(Vector3(f.x, 0.0, f.y))
	return out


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
	GoalT.planted_nearest = planted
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
	for c: String in ["at_flagon", "welcomed", "met_marta", "inside"]:
		ori._event(c)
	await _rest()
	await _errand()
	_side_buttons()
	await _yard()
	la.queue_free()
	await _frames(4)
	print("TEST first_morning %s (%d checks, %d failed)" % ["PASS" if fails == 0 else "FAIL", checks, fails])
	quit(fails)


func _rest() -> void:
	var w := await _words()
	_ok("FM1", l.current_step_id(0) == "rest" and _hour() < 18.0 and _all_have(w, "from dusk"), "before dusk all three say from when", [_hour(), w])
	var key := InputBinder.human_label((v.get(&"input_binder") as InputBinder).get_effective_binding(0, "rest_wait")["keys"][0])
	_ok("FM1", String(w[1]).contains("(%s)" % key), "and the card names the key that passes the time", key)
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
	_ok("FM1", ValleyOrientation.may_sleep(v) and _none_has(w, "from dusk") and String(w[1]).contains("Ask Marta"), "from dusk on the plain words", [_hour(), w])


func _errand() -> void:
	for _k in 3:
		ValleyOrientation.sleep_until_morning(v)
		await _frames(30)
		if _hour() > 5.5 and _hour() < 7.4:
			break
	ori._event("rested")
	await _frames(90)
	var w := await _words()
	_ok("FM2", l.current_step_id(0) == "errand" and _hour() < 7.5 and _all_have(w, "half past seven"), "the market shut: all three say when it opens", [_hour(), w])
	_ok("FM2", _flat(_goal_at(), ValleyDeeds.NOTICE_BOARD_POS) < 1.0, "and the mark is on the board", _goal_at())
	l.get(&"_slots")[0]["progress"]["board_read"] = 1
	w = await _words()
	_ok("FM2", _all_have(w, "half past seven") and _none_has(w, "read the notice board"), "the board read: nobody sends him to read it again", w)
	l.get(&"_slots")[0]["progress"].erase("board_read")
	while _hour() < 10.0:
		ValleyOrientation.pass_minutes(v, 30)
		await _frames(400)
	var fronts := _fronts()
	var kept: Array = fronts.filter(func(f: Vector3) -> bool: return int(v.deeds_presenter._stall_keeper_near(f)) != 0)
	var at := _goal_at()
	w = await _words()
	_ok("FM2", kept.any(func(f: Vector3) -> bool: return _flat(f, at) < 1.0) and _none_has(w, "half past seven") and String(w[0]).begins_with("Buy at the market"), "open: a kept stall and the plain words", [_hour(), kept.size(), fronts.size(), w[0]])
	var marks := {}
	for f: Vector3 in fronts:
		_put(f)
		await _frames(3)
		var g := _goal_at()
		marks[Vector2(g.x, g.z).round()] = true
	_ok("FM3", kept.size() > 1 and marks.size() == 1, "one mark all along the row", [kept.size(), marks.keys()])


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
	_to_step("yard")
	var fl := l.flavour(0)
	var aldric: Vector3 = v.combat_encounters.get_target_status("duelist_ser_aldric")["pos"]
	var straw: Array = ["dummy_timber", "dummy_mail", "dummy_plate"].map(func(d: String) -> Vector3: return v.combat_encounters.get_target_status(d)["pos"])
	var prog: Dictionary = (l.get(&"_slots") as Dictionary)[0]["progress"]
	for k: String in LineT.lesson_order(fl):
		var w := await _words()
		var g := GoalT.goal(v, 0)
		var on_straw: bool = straw.any(func(p: Vector3) -> bool: return _flat(p, g["pos"]) < 0.6)
		if k in ["guard", "parry"]:
			aldric = v.combat_encounters.get_target_status("duelist_ser_aldric")["pos"]
			_ok("FM5", bool(g["person"]) and _flat(aldric, g["pos"]) < 1.0 and String(w[1]).contains("spar with him"), "%s: Ser Aldric" % k, [g["pos"], w])
		else:
			_ok("FM5", on_straw and not bool(g["person"]) and _all_have(w, "straw men") and _none_has(w, "spar"), "%s: the straw men" % k, [g["pos"], w])
		prog[k] = int(LineT.requirements("yard", fl)[k])
