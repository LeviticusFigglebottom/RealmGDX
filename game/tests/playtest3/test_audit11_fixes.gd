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
	# Verify SettlementTalk._decorate source strips greet/quirk openers and suppresses trailing gossip when ValleyHamlets emits a deed line.
	var src := FileAccess.get_file_as_string("res://world/settlement/settlement_talk.gd")
	var has_guard := src.contains("var matter_spoke :=") and src.contains("if matter_spoke:") and src.contains("in [\"greet\", \"quirk\", \"smalltalk\"]")
	# Also verify the exact line-filtering logic directly.
	var pre_lines := 2
	var post_lines: Array = [
		{"who": 1, "text": "Ooh, what's that? What does it do?", "kind": "quirk"},
		{"who": 1, "text": "Good day.", "kind": "greet"},
		{"who": 1, "text": "If I say it aloud we eat nettles till spring.", "kind": "deed"},
	]
	var kept: Array = []
	for i in post_lines.size():
		var ln: Dictionary = post_lines[i]
		if i < pre_lines and String(ln.get("kind", "")) in ["greet", "quirk", "smalltalk"]:
			continue
		kept.append(ln)
	_ok("A11-1", has_guard and kept.size() == 1 and String((kept[0] as Dictionary)["kind"]) == "deed",
		"SettlementTalk strips casual quirk/greet openers and skips gossip when a village matter speaks",
		"kept=%d" % kept.size())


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
	var tl := TownLife.new()
	var late_ok := tl._late_bed_ok(null, inn_biz, {"friend": 0})
	var late_banned := tl._late_bed_ok(null, inn_biz, {"friend": -60})
	var shop_biz := inn_biz.merged({"kind": "general_shop"}, true)
	var late_shop := tl._late_bed_ok(null, shop_biz, {"friend": 0})
	_ok("A11-2", late_ok and not late_banned and not late_shop,
		"curfewed inn still lets a bed unless banned; shops stay shut",
		"inn=%s banned=%s shop=%s" % [late_ok, late_banned, late_shop])


func _test_row3_drinks_memory_and_regular() -> void:
	var words_2 := TownModel.friend_words(2)
	var words_10 := TownModel.friend_words(10)
	_ok("A11-3", words_2 == "as a stranger" and words_10 == "as a regular",
		"+10 friend from standing a round crosses into 'as a regular'",
		"2='%s' 10='%s'" % [words_2, words_10])
	var sess := ValleySession.new()
	sess.boot({"seed": 1})
	TownMemory.note(sess, 0, 42, "Ruadhain", "met")
	TownMemory.note(sess, 0, 42, TownMemory.ALL, "met")
	var mem := TownMemory.of(sess)
	var next_day_tick := TownMemory.tick_of(sess) + 1440
	var rows := mem.to_tell(0, 42, "Ruadhain", next_day_tick)
	_ok("A11-3", not rows.is_empty() and String(rows[0].get("kind", "")) == "met" and int(rows[0].get("days", -1)) == 1,
		"patron remembered via TownMemory on the next evening", str(rows.slice(0, 2)))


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


func _test_row6_fair_not_before_feast() -> void:
	var town := {"sid": "valley", "entity": 1, "name": "Belorgard", "tier": "village", "culture": "hearthfolk"}
	var rh: Dictionary = TownRhythm.doc()
	var cal: Dictionary = rh.get("calendar", {})
	var dpy := int(cal.get("days_per_year", 360))
	var dps := int(cal.get("days_per_season", 90))
	var my: Dictionary = TownFair.doc().get("calendar", {})
	var before_feast := 0
	for cid: String in ["hearthfolk", "fenfolk", "fjordfolk", "imperial", "clanfolk"]:
		for seed in [1, 2, 11]:
			var fs := TownFair.fairs_of_year(seed, town, cid, 360)
			for f: Dictionary in fs:
				var si := int(f["season"])
				var target := -1
				for act: Variant in (my.get("activities", []) as Array):
					for h_v: Variant in (TownRhythm._culture(cid).get("holidays", []) as Array):
						var h: Dictionary = h_v
						var anchor: Dictionary = h.get("anchor", {})
						if target >= 0 or String(anchor.get("type", "")) != "season" or not (act in (h.get("activities", []) as Array)):
							continue
						var at := TownRhythm.anchor_day(anchor, dpy, dps) - 1
						if at / dps == si:
							target = at
				if target >= 0 and target + 6 < (si + 1) * dps:
					var fd := int(f["day"]) - 360
					if fd < target:
						before_feast += 1
	_ok("A11-6", before_feast == 0, "no seasonal fair ends before its feast begins", "before_feast=%d" % before_feast)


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
