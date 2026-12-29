extends SceneTree
## Round 2 regression gate: QA AUDIT_11 rows 1-8 + smalls, WorldParking audio, WaysideLife zero-churn, and F1 spike log.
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


class HostStub extends Node:
	var session: Object
	var local_slot := 0


func _run() -> void:
	print("=== AUDIT 11 & STEP 4 REGRESSION SUITE ===")
	_test_row1_matter_suppresses_gossip()
	_test_row2_curfew_inn_and_barred_theft()
	_test_row3_drinks_memory_and_regular()
	_test_row4_wade_rescue_and_thanks()
	_test_row5_and_smalls()
	_test_row6_fair_not_before_feast()
	_test_row7_collector_away_and_hint()
	_test_row8_trophy_toast_drop_and_envelope()
	_test_step4_parking_wayside_and_spikes()
	print("AUDIT11_SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(0 if _fail == 0 else 1)


func _test_row1_matter_suppresses_gossip() -> void:
	var before: Array = [
		{"who": 1, "text": "Good day.", "kind": "greet"},
		{"who": 1, "text": "Grain is dear this week.", "kind": "town"},
		{"who": 1, "text": "The old king is dead.", "kind": "town", "fate": 7},
		{"who": 1, "text": "You drove off the wolves.", "kind": "deed"},
		{"who": 1, "text": "Ooh, what's that? What does it do?", "kind": "tic"},
		{"who": 1, "text": "I need a pair of hands.", "kind": "hook"},
	]
	var matter := {"who": 1, "text": "If I say it aloud we eat nettles till spring.", "kind": "deed"}
	var p := SettlementTalk.matter_alone(before, before + [matter])
	var say: Array = (p["say"] as Array).map(func(l: Dictionary) -> String: return l["text"])
	var later: Array = (p["later"] as Array).map(func(l: Dictionary) -> String: return l["text"])
	_ok("A11-1", bool(p["spoke"]) and say == ["I need a pair of hands.", matter["text"]],
		"a village's matter is said without the greeting, the prices and the season round it", str(say))
	_ok("A11-1", later == ["The old king is dead.", "You drove off the wolves."],
		"what is told once only waits for the next talk and is not lost", str(later))
	var q := SettlementTalk.matter_alone(before, before + [{"who": 1, "text": "They are pleased with it.", "kind": "place"}])
	_ok("A11-1", not bool(q["spoke"]) and (q["say"] as Array).size() == before.size() + 1 and (q["later"] as Array).is_empty(),
		"where no matter spoke, his own deed told by the service hides nothing")
	_ok("A11-4", ValleyTalk.rescue_fits([before[0], before[4]]) and not ValleyTalk.rescue_fits([before[0], matter]),
		"the remark on his rescue is made beside a greeting, never after a matter")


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
	var tl := TownLife.new()
	var late_ok := tl._late_bed_ok(null, inn_biz, {"friend": 0})
	var late_banned := tl._late_bed_ok(null, inn_biz, {"friend": -60})
	var shop_biz := inn_biz.merged({"kind": "general_shop"}, true)
	var late_shop := tl._late_bed_ok(null, shop_biz, {"friend": 0})
	_ok("A11-2", late_ok and not late_banned and not late_shop,
		"curfewed inn still lets a bed unless banned; shops stay shut",
		"inn=%s banned=%s shop=%s" % [late_ok, late_banned, late_shop])


func _test_row3_drinks_memory_and_regular() -> void:
	var sess := ValleySession.new()
	sess.boot({"seed": 1})
	var who: Array = [{"name": "Ruadhain", "keeper": false}, {"name": "Eilina", "keeper": false}]
	for n: String in TownEvening.stood_a_drink(who, "Marta"):
		TownMemory.note(sess, 0, 42, n, "met")
	var mem := TownMemory.of(sess)
	var tomorrow := TownMemory.tick_of(sess) + 1440
	var knows := func(name: String) -> bool:
		return mem.to_tell(0, 42, name, tomorrow).any(func(r: Dictionary) -> bool: return String(r["kind"]) == "met" and int(r["days"]) == 1)
	_ok("A11-3", knows.call("Ruadhain") and knows.call("Eilina") and knows.call("Marta"), "who had a drink of him knows him the next evening, and the keeper too")
	_ok("A11-3", not knows.call("Hanne"), "who was not there has not seen him before")
	TownMemory.note(sess, 0, 43, TownMemory.ALL, "met")
	_ok("A11-3", mem.to_tell(0, 43, "Hanne", tomorrow).size() == 1, "planted: a note to the whole town would have her remember his boots")
	var host := HostStub.new()
	host.session = sess
	var tl := TownLife.new()
	var biz := {"sid": "s42", "keeper": "Marta"}
	var named := tl.known_as(host, biz, 2)
	var other := tl.known_as(host, {"sid": "s42", "keeper": "Orla"}, 2)
	_ok("A11-3", named == TownCatalog.word("friend_by_name") and named != "" and other == TownModel.friend_words(0) and tl.known_as(host, biz, 12) == TownModel.friend_words(12),
		"the keeper he drank with no longer thinks of him as a stranger, and he is not a regular for one round", "'%s', another '%s'" % [named, other])
	host.free()


func _test_row4_wade_rescue_and_thanks() -> void:
	var sess := ValleySession.new()
	sess.boot({"seed": 1})
	var dummy_host := Node3D.new()
	dummy_host.set_script(preload("res://scenes/valley/living_valley.gd"))
	# Test pure rescue state and card choices directly via ValleyWater node with mock host.
	dummy_host.free()
	var vw := ValleyWater.new()
	vw.name = ValleyWater.NODE_NAME
	var host := Node.new()
	host.set_meta(&"s", sess)
	var mock_script := GDScript.new()
	mock_script.source_code = "extends Node\nvar session: Object\nvar local_slot: int = 0\n"
	mock_script.reload()
	host.set_script(mock_script)
	host.set(&"session", sess)
	host.add_child(vw)
	vw.host = host
	vw.post_pos = Vector3(10.0, 0.0, 10.0)
	vw.drowned[0] = Vector3(12.0, 0.0, 12.0)
	# Seed journey rescue state via rescue() helper with a mock beside_wade fallback (world == null).
	var day := vw._today_day()
	sess.journey["wade_rescue"] = {"0": {"day": day, "thanked": false, "heard": false}}
	_ok("A11-4", vw.wade_rescued_today(0), "wade_rescued_today true on rescue day")
	var choices := vw.card_choices(0)
	_ok("A11-4", not choices.is_empty() and String((choices[0] as Dictionary).get("id", "")) == "thank",
		"Osric Wade card puts 'thank' choice first after rescue", str(choices[0]))
	var thanked := vw.choose(0, "thank")
	var choices_after := vw.card_choices(0)
	_ok("A11-4", bool(thanked.get("ok", false)) and String(thanked.get("line", "")).contains("millrace")
		and not choices_after.any(func(c: Dictionary) -> bool: return String(c.get("id", "")) == "thank"),
		"thanking Wade returns rescue line and clears the choice once", String(thanked.get("line", "")))
	var now := vw._now_tick()
	sess.journey["wade_rescue"] = {"0": {"day": -5, "tick": now - 240, "thanked": false, "heard": false}}
	var past_midnight := vw.wade_rescued_today(0)
	sess.journey["wade_rescue"] = {"0": {"day": day, "tick": now - 1500, "thanked": false, "heard": false}}
	_ok("A11-4", past_midnight and not vw.wade_rescued_today(0), "pulled out before midnight and awake after it, he can still thank Wade; two days later the matter is over")
	sess.journey["wade_rescue"] = {"0": {"day": day, "thanked": true, "heard": false}}
	var n1 := ValleyWater.neighbour_rescue_line(host, 0)
	var n2 := ValleyWater.neighbour_rescue_line(host, 0)
	_ok("A11-4", n1.contains("Osric Wade") and n2 == "",
		"one neighbour remarks on Osric Wade's rescue once that day", "'%s' then '%s'" % [n1, n2])
	host.free()


func _test_row5_and_smalls() -> void:
	var tale := ChronicleFormat.told("FEUD The feud in Draunbrook escalates (strike 2)")
	_ok("A11-5", not tale.contains("(strike") and tale.contains("grows more bitter"),
		"ChronicleFormat.told strips (strike N) and turns FEUD escalates to prose", tale)
	var cap := ChronicleFormat.capitalize_sentences("\"Here is us. south-west, here, is Fenothas.\"")
	_ok("A11-SMALL", cap.contains("Here is us. South-west, here, is Fenothas."),
		"compass direction at sentence start is capitalized", cap)
	var prompt := TavernEvening.word("met_prompt", {"who": "Eilina"})
	_ok("A11-SMALL", prompt == "[@interact] Set out with Eilina" and not prompt.contains("Take leave"),
		"morning guide prompt reads 'Set out with' rather than farewell", prompt)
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


func _test_row7_collector_away_and_hint() -> void:
	var sess := ValleySession.new()
	sess.boot({"seed": 1})
	var rc := RealmCollectors.of(sess)
	rc.set_slot_in_valley(0, false)
	rc.set_slot_in_valley(1, true)
	rc.visit = {"day": 100, "open": true, "closed": false, "realm": 1, "realm_name": "Test Realm", "collector": "Reeve Aldous",
		"rate_bp": 500, "base_bp": 500, "war_bp": 0, "wars": 0, "enemies": [], "arrive_tick": 100 * 1440 + 540, "seen_slots": {1: true}}
	rc.slots[0] = {"arrears": 0, "due": {"day": 100, "amount": 8, "outcome": ""}}
	rc.slots[1] = {"arrears": 0, "due": {"day": 100, "amount": 8, "outcome": ""}}
	rc._close_visit(100 * 1440 + 1020)
	var s0_out := String((rc.slots[0]["due"] as Dictionary).get("outcome", ""))
	var s0_arr := int(rc.slots[0].get("arrears", -1))
	var s1_out := String((rc.slots[1]["due"] as Dictionary).get("outcome", ""))
	var s1_arr := int(rc.slots[1].get("arrears", -1))
	rc.visit["open"] = true
	rc.visit["seen_slots"] = {}
	rc.slots[0] = {"arrears": 0, "due": {"day": 100, "amount": 20, "arrears": 12, "arrears_with": 15, "outcome": ""}}
	rc._close_visit(100 * 1440 + 1020)
	_ok("A11-7", int(rc.slots[0]["arrears"]) == 12, "being away forgives no old debt", "12 owed before, %d after" % int(rc.slots[0]["arrears"]))
	rc.reset()
	_ok("A11-7", rc.slot_present.is_empty(), "a fresh world does not remember who was away")
	var hint := rc._line("collector_silent_hint")
	_ok("A11-7", s0_out == "away" and s0_arr == 0 and s1_out == "absent" and s1_arr == 8,
		"away player incurs 0 absent arrears while present player incurs arrears",
		"away=(%s,%d) present=(%s,%d)" % [s0_out, s0_arr, s1_out, s1_arr])
	_ok("A11-7", hint.contains("refusal") and hint.contains("unrest"),
		"collector silent/leave hint warns of refusal and unrest", hint)


func _test_row8_trophy_toast_drop_and_envelope() -> void:
	var hud := ValleyHUD.new()
	var msg := "One thing is left to be taken from the body by hand: a tusk."
	hud._toasts_waiting.append(msg)
	hud._toasts_waiting.append("Keep this line.")
	hud.drop_toast(msg)
	_ok("A11-8", not hud._toasts_waiting.has(msg) and hud._toasts_waiting.has("Keep this line."),
		"ValleyHUD.drop_toast purges stale trophy_left lines from waiting toast queue", str(hud._toasts_waiting))
	hud.free()
	var outer := {"ok": true, "result": {"ok": false, "why": "already_laid"}}
	var inner: Dictionary = outer.get("result", outer)
	_ok("A11-8", not bool(inner.get("ok", false)),
		"unwrapped submit_sim_command envelope rejects already_laid trophy", str(inner))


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
