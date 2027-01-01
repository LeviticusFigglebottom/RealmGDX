extends SceneTree
## The first line goes on whatever he does, in the walked valley (QA AUDIT_PLAYTEST_2, row 4; New Journey by the wizard's buttons):
##   OM1  a night taken with E before the Flagon was ever entered: in the morning the aim is Marta, not a bed
##   OM2  a lesson struck in the yard unasked counts
##   OM3  the save QA made on b0ed02156 ("The Road In", the card on "A Cup at the Sunken Flagon") goes on with Wilkin by itself after
##        loading, with one entry open
##   OM5  by his own keys, past the Flagon and never to bed: in the forenoon nobody looks for a bed, and goal line, journal and
##        compass say the same
##   OM6  each thing he learns is told once, by a card that waits for the one before it and goes by itself
##   godot --headless --path game --script res://tests/prod_quest/test_orientation_card_moves_on.gd

const DoorTest := preload("res://tests/slice_ws2/test_flagon_door.gd")
const Sticks := preload("res://quests/tests/test_orientation_never_sticks.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")

var _checks := 0
var _failed := 0


func _initialize() -> void:
	_run()


func _gate(gid: String, cond: bool, title: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("  %s %s %s  %s" % ["PASS" if cond else "FAIL", gid, title, "" if cond else str(detail)])


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _until_hour(v: LivingValley, hour: int) -> void:
	var left := posmod(hour * 60 - ValleyOrientation.visible_minute(v), 1440)
	while left > 0:                              # the sky and the Chronicle together, at most twelve hours at once
		var m := mini(left, ValleyRest.MAX_WAIT_MIN)
		ValleyRest.of(v).wait(m)
		left -= m
		await _settled(v)


## The hours of a wait or a sleep pass in jobs over frames: until both clocks stand still.
func _settled(v: LivingValley) -> void:
	var was := [-1, -1]
	for _i in 60:
		await _frames(20)
		var now := [int(v.session.chronicle.call(&"get_tick")), ValleyOrientation.visible_minute(v)]
		if now[0] == was[0] and absi(now[1] - was[1]) <= 1 and absi(now[0] - now[1]) <= 30:
			return
		was = now


func _run() -> void:
	await _frames(2)
	var tmp := OS.get_user_data_dir().path_join("orientation_moves_on")
	DirAccess.make_dir_recursive_absolute(tmp)
	DoorTest.rooms = RoomsSwitch.NEW_JOURNEYS		# (as a player gets it: the Flagon as the town's own hall, one word at its door)
	var launcher := DoorTest.make_launcher(self, tmp, "om")
	FlagonDoor.one_verb = true
	await _frames(3)
	var j: Dictionary = DoorTest.wizard_journey(launcher, "old_empire", 11, 0, "market_craft")
	await _frames(4)
	var v := launcher.active_world as LivingValley
	if not bool(j.get("ok", false)) or v == null or v.session == null:
		_gate("OM0", false, "New Journey boots the valley", j.get("error", ""))
		quit(1)
		return
	var slot := v.local_slot
	var l := LineT.of(v.session)
	if l.offer_pending(slot):
		l.begin(slot)
	await _frames(60)
	var fresh := l.to_dict(slot)
	var first := l.current_step_id(slot)

	# OM5: by his own keys, past the Flagon and never to bed: the wait key till dawn and into the forenoon. The card
	# and the compass's banner go on together.
	var ch: Object = v.session.chronicle
	v.world.teleport_player(v.player_actor, Vector3(20.0, v.world.ground_y_at(20.0, 40.0), 40.0))
	var seen: Array = []
	var forenoon := int(ch.call(&"get_tick")) - posmod(int(ch.call(&"get_tick")), 1440) + 1440 + 10 * 60
	while seen.size() < 24 and int(ch.call(&"get_tick")) < forenoon:
		var ev := InputEventAction.new()
		ev.action = &"rest_wait"
		ev.pressed = true
		Input.parse_input_event(ev)
		await _frames(6)
		var card_up := ValleyRest.of(v).card_open()
		var want := "NO CARD"
		if card_up:                             # the longest wait the card offers, and by the hour from first light
			var rows := ValleyRest.of(v).choice_ids()
			var dawn := posmod(int(ch.call(&"get_tick")), 1440) >= 6 * 60 and posmod(int(ch.call(&"get_tick")), 1440) < 12 * 60
			want = "wait_dusk" if rows.has("wait_dusk") and not dawn else ("wait_dawn" if rows.has("wait_dawn") and not dawn else "wait_hour")
			ValleyRest.of(v)._card.choice_selected.emit(want)
		await _settled(v)
		await _frames(60)
		seen.append([want, posmod(int(ch.call(&"get_tick")), 1440) / 60, l.current_step_id(slot), v.hud.goal_text(),
			String((v.hud.get(&"goal") as Dictionary).get("key", "")) if &"goal" in v.hud else "", String(v.session.quest_log.get_entry(slot, l.entry_id(slot))["objective"])])
	print("      by keys: ", seen)
	var end: Array = seen[-1]
	_gate("OM5", seen[0][2] == "flagon" and end[2] == "flagon" and end[3] == WilkinLine.words("aim.flagon_day") and end[5] == end[3] and end[4] == "orient_bed",
		"walked past the Flagon and waited the night out: in the forenoon he is not sent to bed", [seen[0], end])

	# back to an evening (a journey begins at 15:00, and beds are let from 18:00: ValleyOrientation.may_sleep_at), with the line as it began
	await _until_hour(v, 20)
	var evening := fresh.duplicate(true)
	evening["offered_tick"] = int(ch.call(&"get_tick"))
	evening["started_tick"] = evening["offered_tick"]
	fresh = evening
	l.from_dict(slot, evening)
	await _frames(30)
	v.action_rest_tavern()
	await _settled(v)
	await _frames(60)
	_gate("OM1", first == "flagon" and l.current_step_id(slot) == "ask" and v.hud.goal_text() == WilkinLine.words("aim.ask"),
		"a night taken before the Flagon was entered: in the morning the aim is Marta", [first, l.current_step_id(slot), v.hud.goal_text()])

	var o := ValleyOrientation.of(v)
	o._on_combat_hit({"target_kind": "dummy", "hit": true, "source": "melee"})
	var early := 0
	for c: String in LineT.requirements("yard", l.flavour(slot)):
		early += l.count(slot, "yard", c)
	_gate("OM2", early > 0 and l.current_step_id(slot) == "ask", "a lesson struck unasked counts, and moves nothing else", [early, l.to_dict(slot)])

	# the state QA's save holds: the road's card on the second step, slept, the next day
	var ql: PlayerQuestLog = v.session.quest_log
	var had: Dictionary = ql.ensure_slot(slot)["accepted"]           # (that save knows no entry of this line's, open or closed)
	for id: String in had.keys():
		if id.begins_with(LineT.QUEST_PREFIX):
			had.erase(id)
	while ValleyOrientation.is_asking(v) or o.told_text() != "" or not (o.get(&"_pops") as Array).is_empty():      # and what this evening told is told
		await process_frame
	ql.accept_quest(slot, {"quest_id": "orient_welcome", "quest_kind": "orientation", "state": "active", "surfaces": {"title": "A Cup at the Sunken Flagon", "objective": "x", "journal_full": "x"}}, 0)
	var old: Dictionary = Sticks.road(1)
	old["offered_tick"] = evening["offered_tick"]
	for nf: String in ["ahead", "rest_base", "bought_base", "night_over"]:
		old.erase(nf)
	l.from_dict(slot, old)
	await _frames(60)
	var open := ql.get_entries(slot, "active").filter(func(e: Dictionary) -> bool: return String(e["quest_id"]).begins_with(LineT.QUEST_PREFIX))
	_gate("OM3", l.current_step_id(slot) == "flagon" and open.size() == 1 and String(open[0]["quest_id"]) == l.entry_id(slot), "an old save goes on by itself, with one entry open",
		[l.current_step_id(slot), open.map(func(e: Dictionary) -> String: return e["quest_id"])])

	# OM6: three things at once
	var seen_cards: Array = []
	for f: String in ["heard", "yes", "gorm", "tally"]:
		l.set_fact(slot, f)
	var stood := 0
	for _i in 6000:
		await process_frame
		var said := o.told_text()                 # the road's card, or the journal's where there is one
		if said != "":
			stood += 1
			if seen_cards.is_empty() or seen_cards[-1] != said:
				seen_cards.append(said)
		if seen_cards.size() >= 2 and not ValleyOrientation.is_asking(v):
			break
	_gate("OM6", seen_cards == ["gorm", "tally"].map(func(k: String) -> String: return l.say("para." + k)) and not ValleyOrientation.is_asking(v),
		"what nobody has said to him is told once, one after the other, and goes by itself; his own word is not told back", [seen_cards.size(), stood, seen_cards])

	launcher.queue_free()
	await _frames(4)
	print("ORIENTATION MOVES ON: %s (%d checks, %d failed)" % ["PASS" if _failed == 0 else "FAIL", _checks, _failed])
	quit(1 if _failed > 0 else 0)
