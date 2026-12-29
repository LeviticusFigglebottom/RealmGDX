extends SceneTree
## QA AUDIT_11: a sentence begins with a capital, the level a clue points to, the fair of every people, an old debt while he was away;
## the parked world's audio and the frame-spike log. The rest of rows 1 to 8 is proved by the lanes that cured them: test_n_evening,
## test_n_water_rules, test_town_fair, test_m_collectors_live, test_db_trophy, test_toast_whole.
## Run: godot --headless --path game --script res://tests/playtest3/test_audit11_fixes.gd

var _pass := 0
var _fail := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(tag: String, cond: bool, msg: String, detail := "") -> void:
	if cond:
		_pass += 1
		print("[PASS] [%s] %s%s" % [tag, msg, (" (" + detail + ")") if detail != "" else ""])
	else:
		_fail += 1
		print("[FAIL] [%s] %s%s" % [tag, msg, (" (" + detail + ")") if detail != "" else ""])


func _run() -> void:
	print("=== AUDIT 11 & STEP 4 REGRESSION SUITE ===")
	_test_row2_curfew_inn_and_barred_theft()
	_test_row5_and_smalls()
	_test_row6_fair_not_before_feast()
	_test_row7_old_debt_while_away()
	_test_step4_parking_wayside_and_spikes()
	print("AUDIT11_SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(0 if _fail == 0 else 1)


func _test_row2_curfew_inn_and_barred_theft() -> void:
	var inn_biz := {"bid": "s2:inn", "kind": "inn", "sid": "s2", "name": "The Sicinia Arms", "keeper": "Marta", "wealth": 1, "culture": "imperial", "family": "", "building_id": "b1", "pos": Vector3.ZERO, "index": 0}
	var closed_out := TownModel.acts_for(inn_biz, {"open": false, "inside": false, "friend": 0, "rank": 0, "day": 1, "done": {}, "money": 100})
	var closed_in := TownModel.acts_for(inn_biz, {"open": false, "inside": true, "friend": 0, "rank": 0, "day": 1, "done": {}, "money": 100})
	var open_acts := TownModel.acts_for(inn_biz, {"open": true, "inside": false, "friend": 0, "rank": 0, "day": 1, "done": {}, "money": 100})
	var has_lift_out := closed_out.any(func(e: Dictionary) -> bool: return String((e["act"] as Dictionary).get("id", "")) == "lift_purse")
	var has_lift_in := closed_in.any(func(e: Dictionary) -> bool: return String((e["act"] as Dictionary).get("id", "")) == "lift_purse")
	var has_lift_open := open_acts.any(func(e: Dictionary) -> bool: return String((e["act"] as Dictionary).get("id", "")) == "lift_purse")
	_ok("A11-2", not has_lift_out and has_lift_in and has_lift_open,
		"barred outer inn door omits lift_purse while inside/open inn retains it",
		"out=%s in=%s open=%s" % [has_lift_out, has_lift_in, has_lift_open])
	var ev := TownEvening.new()
	ev._room_of = "b1"
	ev.room = {"floor": 10.0, "ground": PackedVector2Array([Vector2(0, 0), Vector2(8, 0), Vector2(8, 6), Vector2(0, 6)])}
	_ok("A11-2", ev.holds(Vector3(4, 10, 3), "b1") and ev.holds(Vector3(4, 13.2, 3), "b1") and not ev.holds(Vector3(4, 10, -1), "b1") and not ev.holds(Vector3(4, 10, 3), "b2"),
		"who stands before the barred door is not in the room, near as it is")


func _test_row5_and_smalls() -> void:
	var tale := TownEvening.told_as("FEUD The feud in Draunbrook escalates (strike 2)", 0)
	_ok("A11-5", not tale.contains("(strike") and tale.contains("Draunbrook"),
		"the old story is told without the engine's counter", tale)
	var cap := ChronicleFormat.capitalize_sentences("\"Here is us. south-west, here, is Fenothas.\"")
	_ok("A11-SMALL", cap.contains("Here is us. South-west, here, is Fenothas."),
		"compass direction at sentence start is capitalized", cap)
	var plan := {
		"kind": "mine",
		"levels": [
			{"rooms": {"r0": {"purpose": "mine_gallery", "name": "Entry Gallery"}}},
			{"rooms": {"r1": {"purpose": "mine_junction", "name": "Drift Junction"}}},
		],
	}
	var pz_below := {"model": "basin", "room": "r0"}
	var pz_same := {"model": "basin", "room": "r1"}
	var clue_below := SiteLive.elsewhere(plan, pz_below, "r1")
	var clue_same := SiteLive.elsewhere(plan, pz_same, "r1")
	_ok("A11-SMALL", clue_below.contains("(a level below)") and not clue_same.contains("(a level"),
		"multi-level dungeon clue states when target room is a level below", clue_below)


## The day of season `si`'s feast a fair may stand on, -1 when this people has none.
func _feast(cid: String, si: int, dpy: int, dps: int) -> int:
	for act: Variant in ((TownFair.doc().get("calendar", {}) as Dictionary).get("activities", []) as Array):
		for h: Dictionary in (TownRhythm._culture(cid).get("holidays", []) as Array):
			var anchor: Dictionary = h.get("anchor", {})
			if String(anchor.get("type", "")) != "season" or not (act in (h.get("activities", []) as Array)):
				continue
			var at := TownRhythm.anchor_day(anchor, dpy, dps) - 1
			if at / dps == si:
				return at
	return -1


## Every people of data/cultures with holidays, a town of each of the seven market days, and every feast: the fair is on the feast's
## day or within the six days after it, and a week before it is the next one. `cut`: how many of them the old rule (never past the
## season's end) would have put before their feast.
func _test_row6_fair_not_before_feast() -> void:
	var cal: Dictionary = TownRhythm.doc().get("calendar", {})
	var dpy := int(cal.get("days_per_year", 360))
	var dps := int(cal.get("days_per_season", 90))
	var every := int((TownRhythm.doc().get("market", {}) as Dictionary).get("every_days", 7))
	var peoples := 0
	var feasts := 0
	var cut := 0
	var wrong: Array[String] = []
	for f: String in DirAccess.get_files_at(DataRoot.dir().path_join("cultures")):
		var cid := f.trim_suffix(".json")
		if f.begins_with("_") or not f.ends_with(".json") or (TownRhythm._culture(cid).get("holidays", []) as Array).is_empty():
			continue
		peoples += 1
		var seen := {}
		for e in 80:
			var town := {"sid": "t%d" % e, "entity": e, "name": "T", "tier": "village", "culture": cid}
			var mo := TownRhythm.market_offset(1, town)
			if seen.has(mo):
				continue
			seen[mo] = true
			for fair: Dictionary in TownFair.fairs_of_year(1, town, cid, dpy):
				var at := _feast(cid, int(fair["season"]), dpy, dps)
				if at < 0:
					continue
				feasts += 1
				var d := int(fair["day"]) - dpy
				if d >= (int(fair["season"]) + 1) * dps:
					cut += 1
				if d < at or d > at + every - 1:
					wrong.append("%s: feast %d, fair %d" % [cid, at, d])
				for ask: int in [at, d]:
					if int(TownFair.next_fair(1, town, cid, dpy + ask).get("day", -1)) != dpy + d:
						wrong.append("%s: asked on day %d, the fair of day %d is not the next" % [cid, ask, d])
		if seen.size() != every:
			wrong.append("%s: only %d market days tried" % [cid, seen.size()])
	_ok("A11-6", peoples >= 5 and wrong.is_empty(), "every people's fair is on its feast or in the six days after, on all seven market days",
		"%d peoples, %d fairs; %s" % [peoples, feasts, wrong.slice(0, 6)])
	_ok("A11-6", cut > 0, "control: the old cut at the season's end would have put some before their feast", "%d of %d" % [cut, feasts])


## Who never met the collector owes nothing new, and what he owed before stands to the copper (QA audit 12, 1).
func _test_row7_old_debt_while_away() -> void:
	var sess := ValleySession.new()
	sess.boot({"seed": 1})
	var rc := RealmCollectors.of(sess)
	for planted: bool in [false, true]:
		RealmCollectors.planted_absent_owes = planted
		rc.visit = {"day": 100, "open": true, "closed": false, "realm": 1, "realm_name": "Test Realm", "collector": "Reeve Aldous",
			"rate_bp": 500, "base_bp": 500, "war_bp": 0, "wars": 0, "enemies": [], "arrive_tick": 100 * 1440 + 540}
		rc.slots[0] = {"arrears": 0, "due": {"day": 100, "amount": 20, "arrears": 12, "arrears_with": 15, "outcome": ""}}
		rc._close_visit(100 * 1440 + 1020)
		var left := int(rc.slots[0]["arrears"])
		_ok("A11-7", left == (20 if planted else 12), "planted: the old rule writes the whole due down" if planted else "being away neither adds to an old debt nor forgives it", "12 owed before, %d after" % left)
	RealmCollectors.planted_absent_owes = false


func _test_step4_parking_wayside_and_spikes() -> void:
	var world := Node3D.new()
	var asp := AudioStreamPlayer.new()
	asp.stream = AudioStreamGenerator.new()
	world.add_child(asp)
	root.add_child(world)
	asp.play()
	var playing_before := asp.playing
	WorldParking.park(world)
	var paused_while_parked := asp.stream_paused
	WorldParking.unpark(world)
	var resumed_after_unpark := not asp.stream_paused
	root.remove_child(world)
	world.free()
	_ok("STEP4-PARK", playing_before and paused_while_parked and resumed_after_unpark,
		"WorldParking.park pauses active AudioStreamPlayers and unpark restores them",
		"before=%s parked=%s resumed=%s" % [playing_before, paused_while_parked, resumed_after_unpark])

	ValleyPlayLog.recent_spikes.clear()
	ValleyPlayLog.note_spike(16.0, "inn", "roam", false)
	ValleyPlayLog.note_spike(125.5, "inn", "combat", false)
	var log_off := BalanceTelemetryLog.new(false, 1, "old_empire")
	log_off.record_frame_spike(0, 60, 125.5, "inn", "combat")
	var log_on := BalanceTelemetryLog.new(true, 1, "old_empire")
	log_on.record_frame_spike(0, 60, 125.5, "inn", "combat")
	_ok("STEP4-SPIKE", ValleyPlayLog.recent_spikes.size() == 1 and float(ValleyPlayLog.recent_spikes[0]["ms"]) == 125.5
		and log_off._events.is_empty() and log_on._events.size() == 1,
		"frame-spike recorder captures >=50ms spikes and respects play_log opt-in",
		"recent=%d off=%d on=%d" % [ValleyPlayLog.recent_spikes.size(), log_off._events.size(), log_on._events.size()])
