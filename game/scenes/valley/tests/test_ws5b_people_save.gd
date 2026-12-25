extends SceneTree
## WS5b (b): Belorgard's people, the notice board, the M5 director and the Council and Crime pages in the valley save
## (docs/slice/ws5b/README.md). Through the session API the live game uses (ValleySession.save_valley, then a fresh
## ValleySession booted and load_valley: what Continue does):
##   - SAVE: the save carries CRIM (people + Crime page), NOTB (board + M5 director) and ECON (Council) sections;
##     no var_to_bytes in the payload (canonical JSON).
##   - BYTE-EXACT: after the load the PersonStore (persons, memories, rumours, warrants and goals, inbox, journal),
##     the dialogue memories and bark cooldowns, the deed log, the proclamations, the M5 director and beat engine, the
##     Council's counting houses and the Crime page read back identical (canonical text and state hashes).
##   - NEXT DAY: the granary burnt before the save still brings its next-day consequence after the load (a
##     second-hand line naming its source, the watch's warrant), exactly as in the run that never saved; a control
##     whose people restart from that day (the old behaviour) has neither.
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/tests/test_ws5b_people_save.gd

const SEED := 1

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(label: String, cond: bool, detail: Variant = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + str(detail)) if str(detail) != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s%s" % [label, (" — " + str(detail)) if str(detail) != "" else ""])


func _boot() -> ValleySession:
	var s := ValleySession.new()
	var b := s.boot({"seed": SEED, "player_slots": [0]})
	if not bool(b.get("ok", false)):
		printerr("boot failed: %s" % String(b.get("error", "")))
	return s


func _state(s: ValleySession) -> Dictionary:
	var dl := s.deeds
	return {
		"people": ValleyPeopleSave.canonical(ValleyPeopleSave.capture_people(dl)),
		"people_hash": int(dl.store.state_hash()) if dl.store != null else 0,
		"board": ValleyPeopleSave.canonical(ValleyPeopleSave.capture_board(s.quest_board)),
		"density": String(s.quest_board.density.state_hash()) if s.quest_board.density != null else "",
		"warrant": JSON.stringify(dl.arrest_goal(0)),
		"council": s.hub_m8.persistent_state_hash() if s.hub_m8 != null else "",
		"crime": s.hub_cc.state_hash() if s.hub_cc != null else "",
	}


## The next evening: who in town brings the deed up second-hand, and the watch's warrant.
func _next_day(s: ValleySession) -> Dictionary:
	var dl := s.deeds
	var target := (dl.chronicle_tick() / 1440 + 1) * 1440 + 19 * 60
	dl.advance_minutes(target - dl.chronicle_tick())
	var line := {}
	for h: Dictionary in dl.second_hand_holders(0):
		if bool(h.guard) or String(h.key) == "wendel_marsh":
			continue
		var o := dl.opener(0, String(h.key))
		if String(o.get("deed_line", "")) != "":
			line = {"speaker": String(h.key), "line": String(o.deed_line), "source": String(o.get("source_name", ""))}
			break
	return {"line": line, "warrant": dl.arrest_goal(0), "people_hash": int(dl.store.state_hash()), "tick": dl.chronicle_tick()}


func _run() -> void:
	print("== WS5b people, board, director, Council and Crime in the valley save ==")
	var dir := OS.get_user_data_dir().path_join("test_ws5b_people_save")
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("ws5b.rlmsav")

	# A journey: notices taken, days passing until the board has proclamations, then the granary burnt in daylight.
	var s := _boot()
	var dl := s.deeds
	dl.join_slot(0, "Aaron Wayfarer", "a red hood and muddy boots")
	var bd := s.quest_board
	bd.on_sync({})
	for n: Dictionary in bd.notices(0):
		if not bool(n.accepted):
			bd.accept(0, String(n.quest_id))
	var days := 0
	while bd.proclamations.is_empty() and days < 8:
		dl.advance_days(1)
		days += 1
	_ok("the board has proclamations before the save", not bd.proclamations.is_empty(), "%d after %d days" % [bd.proclamations.size(), days])
	dl.advance_to_hour(11)
	var table := ResidentScheduleTable.new(SEED, true)
	var places := BelorgardPlaces.new()
	places.setup(null)
	var obs := ValleyPeople.observers_from_schedule(dl.store, table, places, dl.chronicle_tick() % 1440, false)
	var burn := dl.burn_granary(0, ValleyDeeds.GRANARY_POS + Vector3(-4.0, 0.0, 1.0), obs)
	_ok("the granary is burnt with witnesses", bool(burn.get("ok", false)) and not (burn.get("witnesses", []) as Array).is_empty(), burn.get("error", ""))
	dl.advance_minutes(30)
	# The Council and Crime pages, with something done in each.
	s.ensure_hub_models(0, "Aaron Wayfarer")
	var deposited := false
	var sids: Array = s.hub_m8.world.settlements.keys()
	sids.sort()
	for sid: int in sids:
		var r: Dictionary = s.hub_m8.civic.bank_deposit(0, sid, 25, s.hub_m8.travel)
		if bool(r.get("ok", false)):
			deposited = true
			break
	s.reconcile_purses()      # as after any command: the deposit leaves the one purse, so every page's coin agrees
	s.hub_cc.advance_ticks(90)
	_ok("a deposit at a counting house (Council page)", deposited)

	# The save reconciles every purse mirror first (player_save.pre_save): the deposit above changed the Council's
	# copy, and the Crime page's copy follows at that reconcile. Take "before" from the same reconciled state.
	s.reconcile_purses()
	var before := _state(s)
	var t0 := Time.get_ticks_usec()
	var cap := ValleyPeopleSave.capture_people(dl)
	var cap_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	var sv := s.save_valley(path)
	var tags: Array = sv.get("chunks", [])
	_ok("SAVE: the save writes and carries CRIM, NOTB and ECON", bool(sv.get("ok", false)) and tags.has("CRIM") and tags.has("NOTB") and tags.has("ECON"),
		"%s; people capture %.1f ms, %d chars" % [str(tags), cap_ms, ValleyPeopleSave.canonical(cap).length()])
	var env := SaveGame.validate_file(path)
	_ok("SAVE: the envelope validates", bool(env.get("ok", false)), env.get("error", ""))

	# The run that never saved goes on to the next evening.
	var cont := _next_day(s)

	# Continue: a fresh session, booted, then the save read into it.
	var s2 := _boot()
	var ld := s2.load_valley(path)
	_ok("LOAD: the save reads back into a fresh session", bool(ld.get("ok", false)), ld.get("error", ""))
	s2.ensure_hub_models(0, "Aaron Wayfarer")
	var after := _state(s2)
	_ok("BYTE-EXACT: Belorgard's people (PersonStore, dialogue memories, barks, slots, deed log)", after.people == before.people and after.people != "",
		"%d chars" % String(before.people).length())
	_ok("BYTE-EXACT: the people's state hash", int(after.people_hash) == int(before.people_hash) and int(before.people_hash) != 0)
	_ok("BYTE-EXACT: the watch's warrant (arrest goal)", after.warrant == before.warrant, before.warrant)
	_ok("BYTE-EXACT: the notice board's proclamations and what it has seen", after.board == before.board and after.board != "")
	_ok("BYTE-EXACT: the M5 director and beat engine", after.density == before.density and after.density != "")
	_ok("BYTE-EXACT: the Council's counting houses", after.council == before.council and after.council != "")
	_ok("BYTE-EXACT: the Crime page", after.crime == before.crime and after.crime != "")

	# The deed's next-day consequence, after the load.
	var loaded := _next_day(s2)
	_ok("NEXT DAY: after the load, a townsperson brings the fire up second-hand and names who told them",
		not (loaded.line as Dictionary).is_empty() and String(loaded.line.get("source", "")) != "", loaded.line)
	_ok("NEXT DAY: after the load, the same line and warrant as the run that never saved",
		JSON.stringify(loaded.line) == JSON.stringify(cont.line) and JSON.stringify(loaded.warrant) == JSON.stringify(cont.warrant)
		and int(loaded.people_hash) == int(cont.people_hash), "%s / %s" % [str(cont.line), str(cont.warrant)])

	# A second save with the warrant out: it comes back too.
	var w_before := _state(s2)
	var sv2 := s2.save_valley(path)
	var s4 := _boot()
	var ld2 := s4.load_valley(path)
	s4.ensure_hub_models(0, "Aaron Wayfarer")
	var w_after := _state(s4)
	_ok("BYTE-EXACT: a save made with a warrant out restores the warrant and the people",
		bool(sv2.get("ok", false)) and bool(ld2.get("ok", false)) and w_before.warrant != "{}" and w_after.warrant == w_before.warrant
		and w_after.people == w_before.people, w_before.warrant)

	# Control: the people restart from the save's day (what a load did before WS5b).
	var s3 := _boot()
	s3.load_valley(path)
	s3.deeds.store = null
	s3.deeds.slots.clear()
	s3.deeds.ensure()
	s3.deeds.join_slot(0, "Aaron Wayfarer", "a red hood and muddy boots")
	var ctl := _next_day(s3)
	_ok("CONTROL: people restarted from that day have no second-hand line and no warrant",
		(ctl.line as Dictionary).is_empty() and (ctl.warrant as Dictionary).is_empty(), ctl.line)

	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)
