extends "res://tests/life/test_fix_forge.gd"
## AUDIT_2 #6, INBOX_X 14:50 item 5 (QA PLAY_1 B3: the drill-master sold two lessons in one game minute, blade 25 -> 27,
## clock +0): a lesson takes its hour and is one a day, bound as the forge's shift is (ValleySkillLessons "lesson").
## Driven as test_fix_forge is, whose hands and eyes it takes over: New Journey, the walk with W held, E, F5 and F9 as
## real key events, the card's button pressed as a click sends it.
##   LS1  the first lesson pays its price once, raises the family one level and moves the clock about an hour
##   LS2  a second press on the open card, and another after leaving and pressing E again: no pay, no skill, no clock;
##        the card says why and when ("after dawn (06:00)")
##   LS3  the prompt at the ring and every lesson's row say it is taken today and when he teaches again
##   LS4  F5, a night at the Flagon, and the next morning a lesson is sold again: paid, learnt, an hour
##   LS5  F9: purse, skill, lessons taken and the day's bound are back as saved, and he refuses again that evening
##   LS6  a save from before the bound (a lesson taken that day, no "lesson" bound in it) holds till the dawn after
##   LS7  planted faults, each caught by the check it is for: the hour not owed (LS1), the bound let through (LS2), the
##        bound lost from the save (LS5)
##   LS8  0 SCRIPT ERRORs
##
## Run: godot --headless --path game --script res://tests/life/test_fix_lessons.gd

const SAID := "after dawn (06:00)"


func _lessons() -> ValleySkillLessons:
	return ValleySkillLessons.of(v.session)


func _skill(family: String) -> Dictionary:
	return v.session.progression.weapon_skills.get_skill(v.local_slot, family)


func _notice() -> String:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	if card == null or not bool(card.call(&"is_open")):
		return ""
	return String(((card.get(&"_spec") as Dictionary).get("notice", {}) as Dictionary).get("text", ""))


func _hints() -> Array:
	var card: Control = v.hud_orchestrator.interaction_card if v.hud_orchestrator != null else null
	var out: Array = []
	if card != null and bool(card.call(&"is_open")):
		for c: Dictionary in (card.get(&"_spec") as Dictionary).get("choices", []):
			if String(c.get("id", "")).begins_with("lesson_") and bool(c.get("enabled", false)):
				out.append(String(c.get("hint", "")))
	return out


func _ask() -> bool:
	var sl := ValleyLife.of(v).provider("skills") as ValleySkillsLife
	var via := await _go(sl.trainer_pos(v), 1.2)
	if not _prompt().contains("drill-master"):
		via += ", stepped round to '%s'" % await _find_prompt(sl.trainer_pos(v), 1.2, "drill-master")
	print("  at the drill ring by %s, %s, prompt '%s'" % [via, _clock(_tick()), _prompt()])
	await _key(KEY_E)
	await _frames(8)
	return LJ.card_ids(v).has("lesson_blade")


## One press of a lesson's button and what it did: {pressed, price, dp, dl, dxp, dt, taken, notice}. `rob`: the planted
## fault of an hour not owed (what the clock is owed is taken away before the next frame pays it).
func _lesson(family: String, rob := false) -> Dictionary:
	var a := _skill(family)
	var p0 := _purse()
	var c0 := _tick()
	var n0 := _lessons().taken(v.local_slot)
	var price := ValleySkillLessons.price_cp(int(a.get("level", 0)))
	var pressed := LJ.press_card(v, "lesson_" + family)
	if rob:
		_lessons().take_owed_minutes(v.local_slot)
	await _frames(20)
	var b := _skill(family)
	var out := {"pressed": pressed, "price": price, "dp": _purse() - p0, "dl": int(b.get("level", 0)) - int(a.get("level", 0)),
		"dxp": int(b.get("xp", 0)) - int(a.get("xp", 0)), "dt": _tick() - c0, "taken": _lessons().taken(v.local_slot) - n0, "notice": _notice()}
	print("  lesson_%s: %s" % [family, str(out)])
	return out


## LS1's check on a lesson sold: paid once, one level up, about an hour.
static func sold_ok(r: Dictionary) -> bool:
	return bool(r["pressed"]) and int(r["dp"]) == -int(r["price"]) and int(r["dl"]) == 1 and int(r["taken"]) == 1 \
		and absi(int(r["dt"]) - ValleySkillLessons.LESSON_MINUTES) <= 10


## LS2's check on a lesson refused: pressed, nothing paid, nothing learnt, no clock, and words that say when.
static func refused_ok(r: Dictionary) -> bool:
	return bool(r["pressed"]) and int(r["dp"]) == 0 and int(r["dl"]) == 0 and int(r["dxp"]) == 0 and int(r["taken"]) == 0 \
		and int(r["dt"]) <= 5 and String(r["notice"]).contains(SAID)


## What a save must keep of the lessons.
func _kept() -> Dictionary:
	var slot := v.local_slot
	return {"purse": _purse(), "blade_xp": int(_skill("blade").get("xp", 0)), "short_xp": int(_skill("short").get("xp", 0)),
		"taken": _lessons().taken(slot), "spent": _lessons().spent_cp(slot), "open": bool(_lessons().bound_check(slot, "lesson")["ok"]),
		"next": int(_lessons().bound_check(slot, "lesson")["next_tick"])}


func _run() -> void:
	var j := await LJ.begin(self, "fix_lessons")
	_gate("LS0", bool(j.get("ok", false)), "New Journey boots into the walked valley", String(j.get("error", "")))
	if not bool(j.get("ok", false)):
		_end(j)
		return
	v = j["v"]
	await _frames(90)
	var slot := v.local_slot

	# ---- LS1/LS2: two lessons as QA took them
	var opened := await _ask()
	var first := await _lesson("blade")
	_gate("LS1", opened and sold_ok(first), "the first lesson is paid once, learnt, and takes its hour", str(first))
	var can_pay := _purse() >= ValleySkillLessons.price_cp(int(_skill("blade").get("level", 0)))
	var again := await _lesson("blade")
	var hints := _hints()
	await _close_all()
	await _frames(4)
	var pr := _prompt()
	var reopened := await _ask()
	var other := await _lesson("short")
	_gate("LS2", can_pay and refused_ok(again) and reopened and refused_ok(other),
		"a second lesson (same family, then another after coming back) is refused with nothing paid or learnt, and says when", "%s | %s" % [str(again), str(other)])
	_gate("LS3", pr.contains("drill-master") and pr.contains(SAID) and hints.size() == 6 and hints.all(func(h: String) -> bool: return h.contains(SAID)),
		"the prompt and each lesson's row say when he teaches again", "'%s' %s" % [pr, str(hints)])
	await _close_all()

	# ---- LS4: F5, a night, the next morning
	var saved := _kept()
	await _key(KEY_F5)
	await _frames(10)
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	await _go(door + od * 2.0, 0.6)
	_look_at(door + od * 10.0)
	await _frames(3)
	if FlagonDoor.of(v).own_hall():      # a journey of the town's own hall: the bed is asked for at the bar
		await LJ.stand_for_rest(self, v)
	elif not _prompt().contains("Rest at the tavern"):
		await _find_prompt(door, 2.0, "Rest at the tavern")
	var t0 := _tick()
	await _key(KEY_E)
	await LJ.answer_inn(self, v)
	await _frames(10)
	await _close_all()
	print("  a night at the Flagon: %s -> %s, purse %d" % [_clock(t0), _clock(_tick()), _purse()])
	var opened2 := await _ask()
	var morning := await _lesson("short")
	await _close_all()
	_gate("LS4", _tick() / 1440 > t0 / 1440 and opened2 and sold_ok(morning), "after the dawn he teaches again: paid, learnt, an hour", str(morning))

	# ---- LS5: F9
	await _key(KEY_F9)
	await _frames(60)
	var back := _kept()
	var opened3 := await _ask()
	var evening := await _lesson("short")
	_gate("LS5", str(back) == str(saved) and not bool(back["open"]) and opened3 and refused_ok(evening),
		"F9 puts back purse, skill, lessons and the day's bound, and he refuses again", "saved %s back %s then %s" % [str(saved), str(back), str(evening)])

	# ---- LS6: an older save
	var les := _lessons()
	var good := les.to_dict(slot)
	var day := les.today()
	var old := {"schema_version": 1, "day": day, "today": 1, "taken": 1, "spent_cp": 60}
	les.from_dict(slot, old)
	var held := les.bound_check(slot, "lesson")
	les.from_dict(slot, {"schema_version": 1, "day": day - 3, "today": 2, "taken": 2, "spent_cp": 122})
	var stale := les.bound_check(slot, "lesson")
	les.from_dict(slot, good)
	_gate("LS6", not bool(held["ok"]) and int(held["next_tick"]) == (day + 1) * 1440 + 360 and bool(stale["ok"]),
		"a save from before the bound: that day's lesson holds to the next dawn, an old one does not", "%s %s" % [str(held), str(stale)])

	# ---- LS7: planted faults
	ValleySkillLessons.planted_off = true
	var through := await _lesson("short")
	var no_hour := await _lesson("short", true)
	ValleySkillLessons.planted_off = false
	var lost := good.duplicate(true)
	lost.erase("bounds")
	lost["today"] = 0
	les.from_dict(slot, lost)
	var lost_back := _kept()
	les.from_dict(slot, good)
	_gate("LS7", not refused_ok(through) and int(through["dp"]) < 0 and sold_ok(through) and not sold_ok(no_hour) and int(no_hour["dl"]) == 1
		and bool(lost_back["open"]), "planted faults: the bound let through fails LS2's check, an hour not owed fails LS1's, a bound lost from the save fails LS5's",
		"%s | %s | open %s" % [str(through), str(no_hour), str(lost_back["open"])])
	await _close_all()

	_gate("LS8", trap.count == 0, "0 SCRIPT ERRORs", "\n".join(trap.lines))
	_end(j)


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("test_fix_lessons: %d checks, %d failed" % [checks, fails])
	print("RESULT: %s" % ("PASS" if fails == 0 else "FAIL"))
	quit(1 if fails > 0 else 0)
