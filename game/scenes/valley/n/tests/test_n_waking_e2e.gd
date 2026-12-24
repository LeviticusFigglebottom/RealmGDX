extends SceneTree
## Lane N waking, lived (docs/cloud/n/reach/waking.md): New Journey through the wizard (LifeJourney), the plot bought at its
## table, nights in a blanket on it by E and the card, waited out by N, the waking card answered by its buttons and by Esc,
## F5 and F9 by their keys. The chance is set to 1 here (the rate is test_n_waking_unit's); who comes is the world's own.
##   WK01 FIRST    the first night on the plot is whole
##   WK02 WOKEN    a later one breaks: a card names a party that the road's model has within hearing at that very minute;
##                 the sky and the Chronicle read the same minute; he is mended for the hours slept, not whole
##   WK03 SAVE     F5 with the card open, then hide, F9: the card stands again, same party, same minute, same health
##   WK04 HIDE     hiding: past unseen, or found and answered; Esc is hiding
##   WK05 ON       sleeping on wakes him at 07:00 to the minute, sky and Chronicle; one more night on the count
##   WK06 ROW      the night after a broken one is whole
##   WK07 TALK     speaking (or sharing food) brings what the road tells; the party remembers him; twenty minutes on both clocks
##   WK08 FIGHT    the blade: armed men stand on the field; F5 and F9 in the fight bring back the fight; won, the night is
##                 his again, and the party is gone from the road (the band has lost men)
##   WK13 ROB      the blade against travellers: they drop their purse and run, and will know him
##   WK14 DAYS     every night slept is a day on the road's own calendar (ValleyClock.day): new people, market days; a load
##                 brings the day back
##   WK09 UP       staying up leaves the clock where it is
##   WK10 WAIT     a night waited out by N beside the west road can break too, and mends nothing
##   WK11 BED      no waking at the Flagon, on the second night
##   WK12 ERRORS   0 script errors
## Planted faults: N_WAKING_PLANT = first (WK01 red), row (WK06), stranger (WK02), sky (WK02), mend (WK02), day (WK14: a load leaves the
## road's day), stands (WK14: a night slept is no day on the road, as it was before this part).
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_waking_e2e.gd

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
const WANTED: Array[String] = ["save", "save_road", "hidden", "esc", "talk", "fight", "rob", "up", "on", "wait"]

var done: Dictionary = {}              # what has been lived: save | save_road | hidden | esc | talk | fight | rob | up | on | wait
var nights := 0
var hp_down := 0.0                     # health as he lay down


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.add_logger(trap)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  %4d s [PASS] %s :: %s%s" % [Time.get_ticks_msec() / 1000, gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func key(kc: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(2)


func close_all() -> void:
	for _i in 6:
		if not v._is_any_modal_open():
			return
		await key(KEY_ESCAPE)


func wk() -> ValleyWaking:
	return ValleyWaking.of(v)


func minute() -> int:
	return ValleyOrientation.visible_minute(v)


func tick() -> int:
	return int(v.session.chronicle.call(&"get_tick"))


func clock() -> String:
	return "%s sky %s tick %d" % [ValleyRest.clock_text(minute()), ValleyRest.clock_text(int(v.atmosphere_rig.get_hour() * 60.0 + 0.0001)), tick()]


## The sky and the Chronicle agree: the Chronicle's last whole step is at most one step behind the sky, never ahead.
func agree() -> bool:
	var d := posmod(int(floor(v.atmosphere_rig.get_hour() * 60.0 + 0.0001)) - posmod(tick(), 1440), 1440)
	return d < maxi(1, v.living_clock.step_minutes)


func hp() -> float:
	return v.player_actor.vitals.hp


func hs() -> ValleyHomestead:
	return ValleyHomestead.of(v)


func at_table() -> void:
	var t: Vector3 = hs().sites[hs().site_of(v.local_slot)]["table"]
	LJ.stand(v, t + Vector3(0.0, 0.0, 1.4), t)
	await _frames(4)


func until_dusk() -> void:
	for _i in 14:
		if ValleyOrientation.may_sleep(v):
			return
		await close_all()
		await key(KEY_N)
		var ids := LJ.card_ids(v)
		LJ.press_card(v, "wait_dusk" if ids.has("wait_dusk") else "wait_hour")
		await _frames(3)


## One night in a blanket on the plot by E and the card. {m0, woken}
func camp() -> Dictionary:
	await close_all()
	await until_dusk()
	await at_table()
	await key(KEY_E)
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp * 0.4       # code: a day's wounds
	hp_down = hp()
	var m0 := minute()
	var pressed := LJ.press_card(v, "camp")
	await _frames(6)
	nights += 1
	return {"m0": m0, "pressed": pressed, "woken": wk().card_open()}


func over() -> Dictionary:
	return wk().over(v.local_slot)


func pick(id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await _frames(4)
	return ok


## The party on the card, as the road's own model has it now.
func really_there() -> bool:
	var o := over()
	return wk().parties_at(v.local_slot, minute(), 75.0).any(func(p: Dictionary) -> bool: return String(p["sid"]) == String(o["sid"]) and String(p["src"]) == String(o["src"]))


func _run() -> void:
	print("test_n_waking_e2e: a broken night")
	ValleyWaking.planted = OS.get_environment("N_WAKING_PLANT")
	ValleyOrientation.planted_day_stands = ValleyWaking.planted == "stands"
	var j: Dictionary = await LJ.begin(self, "n_waking")
	v = j.get("v")
	if not bool(j.get("ok", false)) or v == null:
		_ok("BOOT", "New Journey reaches the valley", false, String(j.get("error", "")))
		quit(1)
		return
	await _frames(90)
	ValleyWaking.doc()["chance"] = 1.0
	await _live()
	_ok("WK12", "0 script errors", trap.count == 0, "\n".join(trap.lines))
	print("test_n_waking_e2e: %d passed, %d failed" % [_passed, _failed])
	await LJ.finish(self, j)
	quit(_failed)


func _live() -> void:
	await close_all()
	await at_table()
	await key(KEY_E)
	await pick("buy_plot")
	_ok("BUY", "the plot is his", hs().phase(v.local_slot) == "plans", str(LJ.card_ids(v)))
	await close_all()

	var n1 := await camp()
	_ok("WK01", "the first night is whole: first light, on the sky and the Chronicle", bool(n1["pressed"]) and not bool(n1["woken"]) and posmod(minute(), 1440) in range(420, 424) and agree() and hp() == v.player_actor.vitals.max_hp,
		"%s, hp %.0f, rec %s" % [clock(), hp(), str(wk().rec_of(v.local_slot))])
	if bool(n1["woken"]):
		return
	await _flagon()

	var whole_after := -1
	var in_row := 0
	var d0 := v.ai_director.clock.day()
	var t_d0 := minute() / 1440
	while nights < 90 and not (ValleyWaking.planted != "" and _failed > 0) and not WANTED.all(func(k: String) -> bool: return done.has(k)):
		var wait_it := done.has("on") and (not done.has("wait") or not done.has("talk") or not done.has("rob"))
		var n := (await wait_out()) if wait_it else (await camp())
		if not bool(n["woken"]):
			continue
		if whole_after == nights - 1:
			in_row += 1
		whole_after = nights
		var o := over().duplicate()
		var share := float(minute() - int(n["m0"])) / float(int(o["total"]))
		var there := really_there()
		if done.size() == 0 or (wait_it and not done.has("wait")) or not there:
			var want_hp := hp_down if wait_it else hp_down + (v.player_actor.vitals.max_hp - hp_down) * share
			_ok("WK10" if wait_it else "WK02", "somebody the road has there wakes him", there and String(LJ.card_ids(v)[0]) == "hide", "night %d: %s '%s' (%s) %d m, %s" % [nights, o["grp"], o["name"], o["kind"], int(o["dist"]), wk().card_spec(v.local_slot)["body"]])
			_ok("WK10" if wait_it else "WK02", "the sky and the Chronicle read the same minute", agree() and absi(minute() - int(o["woke"])) <= 3 and int(o["woke"]) > int(n["m0"]) + 40, clock())
			_ok("WK10" if wait_it else "WK02", "mended by the hours slept" if not wait_it else "waiting mends nothing", absf(hp() - want_hp) < 2.0, "hp %.1f -> %.1f, wanted %.1f (%.2f of the night)" % [hp_down, hp(), want_hp, share])
			if not there:
				return
		if wait_it:
			done["wait"] = true
		await _answer(o)
		await close_all()
	_ok("WK06", "never two broken nights in a row", in_row == 0, "%d nights" % nights)
	_ok("WK14", "the road's calendar has counted every day, through nights, loads and waits", v.ai_director.clock.day() - d0 == minute() / 1440 - t_d0 and minute() / 1440 > t_d0 + 5, "%d days on the road, %d in the Chronicle" % [v.ai_director.clock.day() - d0, minute() / 1440 - t_d0])
	for k: String in WANTED:
		_ok("LIVED", "%s was lived" % k, done.has(k), "%d nights, %s" % [nights, str(done.keys())])


func wait_out() -> Dictionary:
	await close_all()
	await until_dusk()
	var rl := ValleyLife.of(v).provider("roadlife") as RoadLife
	var r: Dictionary = rl.roads(v)["west_bridge_mill"]
	var q: Vector2 = rl.road_point(r, float(r["len"]) * 0.6)["p"]
	LJ.stand(v, Vector3(q.x + 8.0, 0.0, q.y), Vector3(q.x, 0.0, q.y))
	await _frames(4)
	for _i in 6:                                          # until first light is within the thirteen hours the card offers
		await key(KEY_N)
		if LJ.card_ids(v).has("wait_dawn"):
			break
		LJ.press_card(v, "wait_hour")
		await _frames(3)
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp * 0.4
	hp_down = hp()
	var m0 := minute()
	LJ.press_card(v, "wait_dawn")
	await _frames(6)
	nights += 1
	return {"m0": m0, "woken": wk().card_open()}


func _answer(o: Dictionary) -> void:
	var grp := String(o["grp"])
	if not done.has("save" if String(o["src"]) == "band" else "save_road"):
		await _save_and_back(o)
	if grp in ["band", "watch"] and not done.has("fight"):
		await _fight(o)
	elif String(o["src"]) == "road" and not done.has("talk"):
		await _talk(o)
	elif not (grp in ["band", "watch", "host"]) and not done.has("rob"):
		await _rob(o)
	elif not done.has("esc"):
		await key(KEY_ESCAPE)
		await _frames(6)
		_ok("WK04", "Esc is hiding: he is past it, or found", over().is_empty() == false and (String(over()["stage"]) == "after" or int(over()["found"]) == 1), "%s -> %s" % [str(wk().last_result), str(over().get("text", ""))])
		done["esc"] = true
	else:
		await pick("hide")
	await _out(o)


## What is left of the night, answered: found, he says nothing; then on until first light, or up.
func _out(o: Dictionary) -> void:
	await _frames(4)
	var hid: Variant = wk().last_result.get("hid")
	if hid == true and not done.has("hidden"):
		done["hidden"] = true
		_ok("WK04", "hidden, they go by: twenty minutes, on both clocks", String(over().get("stage", "")) == "after" and agree() and minute() - int(o["woke"]) in range(20, 30), "%s, %s" % [clock(), over().get("text", "")])
	if hid == false and LJ.card_ids(v).has("lie"):
		_ok("WK04", "found, he cannot hide again", not LJ.card_ids(v).has("hide"), str(LJ.card_ids(v)))
		await pick("lie")
	if over().is_empty():
		return
	var on := "sleep_on" if String(o["mode"]) == "sleep" else "wait_on"
	if done.has("on") and not done.has("up"):
		var m0 := minute()
		await pick("stay_up")
		done["up"] = true
		_ok("WK09", "up, the clock stands and the night is his", minute() - m0 <= 3 and over().is_empty() and not v._is_any_modal_open() and agree(), clock())
		return
	var h0 := hp()
	var m1 := minute()
	var c0 := int(v.session.surfaces.player_state(v.local_slot)["rest_count"])
	await pick(on)
	var full := v.player_actor.vitals.max_hp
	var want := minf(full, h0 + float(int(o["miss"])) / 100.0 * float(int(o["wake"]) - m1) / float(int(o["total"])))
	if not done.has("on") or on == "wait_on":
		_ok("WK05", "on until first light, to the minute, sky and Chronicle", minute() - int(o["wake"]) in range(0, 4) and posmod(minute(), 1440) in range(420, 424) and agree() and over().is_empty(), clock())
		_ok("WK05", "mended by the hours he slept, not whole" if on == "sleep_on" else "waiting mends nothing", absf(hp() - (want if on == "sleep_on" else h0)) < 2.0 and hp() < full, "%.1f -> %.1f, wanted %.1f" % [h0, hp(), want if on == "sleep_on" else h0])
		_ok("WK05", "the night is counted once" if on == "sleep_on" else "and no night is counted", int(v.session.surfaces.player_state(v.local_slot)["rest_count"]) == c0 + int(on == "sleep_on"))
	done["on"] = true


func _save_and_back(o: Dictionary) -> void:
	done["save" if String(o["src"]) == "band" else "save_road"] = true
	var day := v.ai_director.clock.day()
	var body := String(wk().card_spec(v.local_slot)["body"])
	var h := hp()
	await key(KEY_F5)
	await _frames(10)
	await pick("hide")
	if LJ.card_ids(v).has("lie"):
		await pick("lie")
	await pick("stay_up")
	await close_all()
	if String(o["src"]) == "road":                   # another day and a night go by before he goes back
		await until_dusk()
		await key(KEY_N)
		LJ.press_card(v, "wait_dawn" if LJ.card_ids(v).has("wait_dawn") else "wait_hour")
		await _frames(4)
		await close_all()
	await key(KEY_F9)
	await _frames(60)
	var o2 := over()
	_ok("WK03", "F9 brings the card back, the same party over him", wk().card_open() and String(o2.get("sid", "")) == String(o["sid"]) and String(o2.get("stage", "")) == "woken" and String(wk().card_spec(v.local_slot)["body"]) == body and really_there(),
		str(o2).left(300))
	_ok("WK14", "and the road's day", v.ai_director.clock.day() == day, "%d, %d" % [day, v.ai_director.clock.day()])
	_ok("WK03", "the same minute on the sky and the Chronicle, the same health", minute() - int(o["woke"]) in range(-1, 6) and agree() and absf(hp() - h) < 1.5, "%s, woke %s, hp %.1f -> %.1f" % [clock(), ValleyRest.clock_text(int(o["woke"])), h, hp()])


func _talk(o: Dictionary) -> void:
	done["talk"] = true
	var m0 := minute()
	var purse := v.session.surfaces.coin_of(v.local_slot)
	var share := LJ.card_ids(v).has("share")
	await pick("share" if share else "talk")
	var a := over()
	_ok("WK07", "he is answered, and it takes twenty minutes on both clocks", String(a.get("stage", "")) == "after" and String(a["text"]).length() > 20 and not String(a["text"]).contains("{") and minute() - m0 in range(20 if String(o["src"]) == "road" else 0, 26) and agree(),
		"%s: %s" % [clock(), a.get("text", "")])
	if String(o["src"]) == "road":
		var mem := RoadLifeLog.of(v.session).memory_of(v.local_slot, String(o["sid"]))
		_ok("WK07", "they remember him", int(mem.get("times", 0)) >= 1 and bool(mem.get("helped", false)) == share, str(mem))
	_ok("WK07", "food costs, talk does not", (v.session.surfaces.coin_of(v.local_slot) < purse) == share or String(o["src"]) == "band", "%d -> %d" % [purse, v.session.surfaces.coin_of(v.local_slot)])


func _rob(o: Dictionary) -> void:
	done["rob"] = true
	var purse := v.session.surfaces.coin_of(v.local_slot)
	await pick("fight")
	var mem := RoadLifeLog.of(v.session).memory_of(v.local_slot, String(o["sid"]))
	_ok("WK13", "travellers drop their purse and run, and will know him", v.session.surfaces.coin_of(v.local_slot) > purse and bool(mem.get("harmed", false)) and String(over().get("stage", "")) == "after"
		and RoadLifeLog.of(v.session).slot(v.local_slot)["fled"].has(String(o["sid"])), "%s: %d -> %d, %s" % [o["what"], purse, v.session.surfaces.coin_of(v.local_slot), str(over().get("text", ""))])


func _standing() -> int:
	var n := 0
	for id: Variant in _wild().live_of(v.local_slot).get("fighters", []):
		var f: Dictionary = v.combat_encounters._targets_by_id.get(String(id), {})
		n += int(not f.is_empty() and bool(f["alive"]))
	return n


func _wild() -> WildEncounters:
	return ValleyLife.of(v).provider("wild") as WildEncounters


func _followers() -> float:
	var r := VillainRoll.of(v.session)
	var n := 0.0
	for id: String in r.active_ids():
		if String(r.villains[id]["kind"]) in ["bandit_chief", "outlaw_lord"]:
			n += float(r.villains[id]["followers"])
	return n


func _fight(o: Dictionary) -> void:
	done["fight"] = true
	var men0 := _followers()
	await pick("fight")
	await _frames(10)
	var n := _standing()
	_ok("WK08", "armed men stand on the field, the card is shut", n >= 1 and not v._is_any_modal_open() and String(over()["stage"]) == "fight", "%d %s" % [n, o["grp"]])
	await key(KEY_F5)
	await _frames(10)
	await key(KEY_F9)
	await _frames(60)
	_ok("WK08", "F5 and F9 in the fight bring the fight back", _standing() == n and String(over().get("stage", "")) == "fight" and agree(), "%d of %d, %s" % [_standing(), n, clock()])
	var hz := Engine.physics_ticks_per_second
	for i in 150 * hz:
		if _standing() == 0:
			break
		v.player_actor.vitals.hp = 60.0                # code: how a fight is won is test_n_fights_e2e's business
		v.player_actor.vitals.stamina = 100.0
		var me := v.player_actor.global_position
		var best := Vector3.INF
		for id: Variant in _wild().live_of(v.local_slot).get("fighters", []):
			var f: Dictionary = v.combat_encounters._targets_by_id.get(String(id), {})
			if not f.is_empty() and bool(f["alive"]) and (not best.is_finite() or me.distance_to(f["pos"]) < me.distance_to(best)):
				best = f["pos"]
		if best.is_finite():
			v.player_ctrl.cam_yaw = atan2(-(best.x - me.x), -(best.z - me.z))
			LJ.face(v, best)
			if Vector2(best.x - me.x, best.z - me.z).length() > 1.9:
				Input.action_press(&"move_forward")
			else:
				Input.action_release(&"move_forward")
				if i % 6 == 0:
					for down: bool in [true, false]:
						var ev := InputEventMouseButton.new()
						ev.button_index = MOUSE_BUTTON_LEFT
						ev.pressed = down
						ev.position = Vector2(640, 360)
						Input.parse_input_event(ev)
						await physics_frame
		await physics_frame
	Input.action_release(&"move_forward")
	for _i in 200:
		if wk().card_open():
			break
		await _frames(3)
	_ok("WK08", "won, the rest of the night is his again", _standing() == 0 and wk().card_open() and LJ.card_ids(v).has("sleep_on") and agree(), "%s, %s" % [clock(), str(over())])
	if String(o["grp"]) == "band":
		_ok("WK08", "the chief has lost men", _followers() < men0, "%.1f -> %.1f" % [men0, _followers()])
	else:
		_ok("WK08", "the watch is gone from the road, and the law has it", not wk().parties_at(v.local_slot, minute(), 200.0).any(func(p: Dictionary) -> bool: return String(p["sid"]) == String(o["sid"])))


func _flagon() -> void:
	await close_all()
	await until_dusk()
	v.session.surfaces.credit_coin(v.local_slot, 40)          # code: the night's money
	await LJ.stand_for_rest(self, v)
	await key(KEY_E)
	LJ.press_card(v, "sleep")
	await _frames(6)
	nights += 1
	_ok("WK11", "a paid room is a whole night, though the band is about", not wk().card_open() and posmod(minute(), 1440) in range(420, 424) and agree(), clock())
