extends "res://tests/w_travel/test_court_day.gd"
## The court day under the save and load keys as a player presses them (F5, F9; people lane), at each step and on the way home.
## The load builds the town anew, so everything is looked up again behind the card.
##   K1  F5, half a minute more, F9: the sitting is back at the step it was saved in, with the same people, each held once
##   K2  saved on the way home, it is not judged again: the roll has one entry, the docket no case, and all are let go
##   K3  planted: F9 to a save from before the call: no sitting comes back, and the check tells it apart
##   godot --headless --path game --script res://tests/w_travel/test_court_day_keys.gd


func _run() -> void:
	print("== a court day under F5 and F9 ==")
	_tmp_root = OS.get_user_data_dir().path_join("court_keys_tmp")
	_rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	var b := await _boot("keys", {}, true)
	var v: LivingValley = b["valley"]
	if v != null:
		await _keys(v)
		await _free(b)
	_rm_tree(_tmp_root)
	print("COURT_KEYS_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _key(kc: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(2)


func _written(v: LivingValley) -> int:
	return FileAccess.get_modified_time(v.quick_save_path()) if FileAccess.file_exists(v.quick_save_path()) else 0


## F9, and until the town stands again.
func _load_key(v: LivingValley) -> bool:
	var before := v.get(&"valley_residents")
	var old := ValleyCourt.find(v).day.residents()
	await _key(KEY_F9)
	for i in 3000:
		await process_frame
		if not v.on_the_road and bool(v.get(&"_ready_done")) and ValleyCourt.find(v) != null and ValleyCourt.find(v).day.residents() != null and not is_same(ValleyCourt.find(v).day.residents(), old):
			await _frames(5)
			return true
	print("    (the load never came: ", before, ")")
	return false


func _cast_keys(day: ValleyCourtDay) -> Array:
	var out: Array = []
	for id: int in day._everyone() if not day._st.is_empty() else []:
		out.append(String(day._agent(id).key) if day._agent(id) != null else "?")
	out.sort()
	return out


func _keys(v: LivingValley) -> void:
	ValleyLordWorks.find(v).refresh()
	var ct := ValleyCourt.find(v)
	await _until_court_hours(v, ct)
	ct = ValleyCourt.find(v)
	var day := ct.day
	ct.docket()
	ct.town(ct._sid())["docket"].clear()
	_up(day, ["wendel_marsh", "dain_copper", "harl_tenpenny", "torwald_reed", "garren_pike"])
	var c1 := _new_case(ct, "wendel_marsh", "dain_copper")
	_gate("K1", bool(day.call_case(c1, v.local_slot)["ok"]), "the case is called", day.step())
	var rolled: int = ct.town(ct._sid())["roll"].size()
	for step: String in ["called", "gathering", "sitting", "verdict", "home"]:
		day = ValleyCourt.find(v).day
		if step == "verdict":
			ValleyCourt.find(v).judge(v.local_slot, c1, "acquit")
		var there := day.step() == step or await _pump(day, 480.0, func() -> bool: return day.step() == step)
		await _pump(day, 1.0)
		var cast := _cast_keys(day)
		var at := day.step()
		if ValleyCourt.find(v).is_card_open():
			await _key(KEY_ESCAPE)
		await _key(KEY_F5)
		var kept := _written(v) > 0
		await _pump(day, 8.0)
		if ValleyCourt.find(v).is_card_open():
			await _key(KEY_ESCAPE)
		var came := await _load_key(v)
		day = ValleyCourt.find(v).day
		await _pump(day, 0.3)
		# (called and gathering may each step over into the next in the third of a second since)
		var fine := day.step() == at or (at == "called" and day.step() == "gathering")
		_gate("K1", there and kept and came and fine and _cast_keys(day) == cast and _held_right(day), "saved at '%s', back at it with the same people" % step,
			"reached %s, written %s, came %s, now '%s', %s was %s, %d held" % [there, kept, came, day.step(), _cast_keys(day), cast, day._held.size()])
	ct = ValleyCourt.find(v)
	day = ct.day
	var over := await _pump(day, 220.0, func() -> bool: return day.step() == "")
	_gate("K2", over and day._held.is_empty() and ct.case_by_id(c1).is_empty() and ct.town(ct._sid())["roll"].size() == rolled + 1, "loaded on the way home they get home, and it was judged once",
		"%d on the roll, was %d" % [ct.town(ct._sid())["roll"].size(), rolled])
	# K3
	_up(day, ["orin_forge", "dain_copper", "torwald_reed", "garren_pike"])
	await _key(KEY_F5)                  # a save from before the call
	var c2 := _new_case(ct, "orin_forge", "dain_copper")
	day.call_case(c2, v.local_slot)
	await _pump(day, 3.0)
	var called := day.step()
	await _load_key(v)
	day = ValleyCourt.find(v).day
	await _pump(day, 0.3)
	_gate("K3", called == "called" and day.step() == "" and day._held.is_empty(), "planted, a save without the sitting is told apart", "%s, then '%s'" % [called, day.step()])
