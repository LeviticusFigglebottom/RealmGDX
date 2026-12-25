extends "res://tests/w_travel/test_w_day_enough_live.gd"
## The same day in the middle of winter, and the evening of one who did not ride home (DE5 to DE7 of test_w_day_enough_live.gd).
##   godot --headless --path game --script res://tests/w_travel/test_w_day_enough_winter_live.gd -- [seed=1]


func _init() -> void:
	season = "winter"


func _more(pay: int) -> void:
	# ---- the next day, there again by the post; he has stayed too long
	await _to_hour(10.0)
	var trip := rt.travel(0, int(to["idx"]))
	await _frames(60)
	await p.close_all()
	await _to_hour(17.5)
	var line := await _read_post()
	var warns := func(l: String) -> bool: return l.contains(ValleyRoadTravel.word("trip_arrive_dark").get_slice(",", 0))
	_ok(bool(trip.get("ok", false)) and warns.call(line), "DE5 at half past five the post tells him that he would be home after dark", line)
	ValleyRoadTravel.planted_no_dark = true
	var old := await _read_post()
	ValleyRoadTravel.planted_no_dark = false
	_ok(old.contains("You would be there") and not warns.call(old), "DE7 planted: the post as it was names the hour and never the dark", old)
	# ---- the night there
	var tl := ValleyLife.of(v).provider("townlife") as TownLife
	var inn := {}
	for b: Dictionary in tl.businesses(v):
		if String(b["sid"]) == "s%d" % int(rec["settlement_id"]) and TownEvening.is_tap(v, b):
			inn = b
	await _to_hour(20.0)
	var tw := TownEvening._town(v, "s%d" % int(rec["settlement_id"]))
	if inn.is_empty() or tw == null:
		_ok(false, "DE6 the place has an inn", str(rec.get("tier", "")))
		return
	for _i in 1800:
		if String((tw.doors.get(String(inn["building_id"]), {}) as Dictionary).get("source", "")) == "prefab":
			break
		await physics_frame
	var dr: Dictionary = tw.doors[String(inn["building_id"])]
	LJ.stand(v, dr["outside"], dr["door"])
	await _frames(40)
	await D.run_to(dr["outside"], dr["door"])
	await _frames(20)
	await D.press(&"interact")
	await _frames(8)
	var counter: PackedStringArray = D.card_ids()
	var sat: bool = await D.click("evening:sit")
	await _frames(6)
	var rows: Array = (tl.last_card.get("choices", []) as Array).filter(func(c: Dictionary) -> bool: return bool(c["enabled"])).map(func(c: Dictionary) -> String: return String(c["text"]))
	var n := TownEvening.sitters(tw).size()
	var purse: int = p.purse()
	var day0 := ValleyOrientation.visible_minute(v)
	await D.click("evening:bed")
	await _frames(10)
	print("NOTE the bed's card: %s | %s" % [p.card_line(), str((p.card_spec().get("choices", []) as Array).map(func(c: Dictionary) -> String: return "%s %s" % [c["id"], c["text"]]))])
	for id: String in ["service:bed:sleep"]:
		if Array(D.card_ids()).has(id):
			await D.click(id)
	for _i in 1200:
		await process_frame
		if ValleyOrientation.visible_minute(v) - day0 > 300 and not v._is_any_modal_open():
			break
	var paid: int = purse - int(p.purse())
	_ok(sat and n > 1 and paid > 0 and paid <= pay and absf(_hour() - ValleyOrientation.WAKE_HOUR) < 0.5, "DE6 he stays: %d at the inn's table, a bed for %d copper of the letter's %d, and he wakes at %s" % [n, paid, pay, _clock(_hour())],
		"%s at 20:00; the table: %s; the counter: %s" % [inn.get("name", "?"), " / ".join(PackedStringArray(rows)), str(counter)])
