extends "res://tests/roadlife/test_region_ride.gd"
## Cloud U and MQ (QA AUDIT_9 no. 2): seed 1, the seed New Journey offers. The first notice on the first board said "missing: Bertha of
## Evimar", and at the same hour she stood outside the Flagon and asked for him. His first ten days, looked at every three hours:
##   MW1  somebody is missing in this world in those days (else the rows below say nothing); whether his board says so is printed
##   MW2  nobody missing waits for him in a great line, calls him from his past, or stands about for another notice
##   MW3  nobody missing is to be met in a town of this country
## Run: godot --headless --path game --script res://tests/people/test_missing_woman.gd


func _run() -> void:
	var j := await LJ.begin(self, "missing_woman", "hybrid", 1)
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("MW0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	v.enable_autosave = false
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	var ch: Object = v.session.chronicle
	var life := ValleyLife.of(v)
	var names := {}
	var on_board := {}
	var wrong: Array = []
	var met: Array = []
	var since := -1
	for h in 80:                            # his first ten days, to the second day after somebody went missing
		if since >= 0 and h - since > 16:
			break
		ValleyOrientation.pass_minutes(v, 180)
		(v.living_clock as LivingClock).flush_jobs()
		for _i in 40:
			await physics_frame
		var gone := {}
		for n: Dictionary in ch.call(&"get_notables", 0):
			if LostPeople.is_lost(ch, int(n["id"])):
				gone[String(n["name"])] = int(n["id"])
		names.merge(gone)
		since = h if since < 0 and not gone.is_empty() else since
		for n: Dictionary in v.session.quest_board.notices(v.local_slot, AwayTown.home_of(v.session)):
			for nm: String in gone:
				if str(n).contains(nm.get_slice(" of ", 0)):
					on_board[nm] = true
		var here: Array = []
		for s: Dictionary in life.provider("stories").call(&"spots", v):
			here.append(["great line", str(s.get("who", {}))])
		for s: Dictionary in life.provider("pleas").call(&"spots", v):
			here.append(["notice " + String(PleaBook.of(v.session).run_of(v.local_slot, String(s["qid"])).get("scene", "")), String(s["who"])])
		var kin := TownKin.record(v)
		if not kin.is_empty() and TownKin.wanted(v, kin) != "":
			here.append(["his past", String(kin["caller"])])
		for row: Array in here:
			for nm: String in gone:
				if String(row[1]).contains(nm) and not String(row[0]).contains("missing"):
					wrong.append([nm, row[0], roundi(rl_hour())])
		var crowd := SettlementTalk.crowd_of(v)
		for tw: SettlementCrowd.Town in crowd.towns if crowd != null else []:
			for nm: String in gone:
				var w := crowd.whereabouts(int(tw.rec.get("settlement_id", 0)), int(gone[nm]))
				if not w.is_empty() and String(w["kind"]) != "lost" and tw.live:
					met.append([nm, tw.rec["name"], w["kind"]])
	print("  missing in these days: %s; on his board: %s" % [str(names.keys()), str(on_board.keys())])
	_gate("MW1", not names.is_empty(), "somebody is missing in these days", str(names.keys()))
	_gate("MW2", wrong.is_empty(), "nobody missing waits for him or asks for him", str(wrong.slice(0, 4)))
	_gate("MW3", met.is_empty(), "nobody missing is to be met in a town", str(met.slice(0, 4)))
	await _end(j)


func rl_hour() -> float:
	return TownLife.hour_of(v)
