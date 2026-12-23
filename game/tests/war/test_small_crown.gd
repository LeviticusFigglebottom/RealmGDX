extends "res://tests/war/test_war_campaign_journey.gd"
## Cloud U (the lead's slice plan, 2026-12-22: small realms with weight): a small crown's road beside its own forty men, from
## New Journey by buttons, walking, the interact key and clicks. "Rule a Realm", the beset crown: at the map table call a
## league against the great neighbour (who would answer, their men and the price before the click); it stands by treaty and
## costs coin and good will; the war's own row counts it; the war declared, the partners' banners stand beside ours at the
## march; the battle is told. F5/F9 between the call and the war.
## Run: godot --headless --path game --script res://tests/war/test_small_crown.gd
## Planted faults: docs/cloud/u/WAR.md ("Small realms with weight").


var _called := false


func _run() -> void:
	print("== a small crown calls a league ==")
	var only := OS.get_environment("U_SMALL_ONLY")                               # "formed" | "called": one of the two, for a quick look
	if only != "called":
		await _journey_league("small_crown", SEED, "")                              # a league the realms formed before him
	if only == "formed":
		_done()
		return
	var sd := _seed_to_call("shattered_provinces")                               # one he must call himself
	await _journey_league("small_crown_call", sd, "shattered_provinces")
	_ok("CALL", "in the second world the league was not there: it was called by the click", _called)
	_done()


## The first seed whose beset crown is at peace and would have two realms or more answer his call against a neighbour. 0: none in twenty.
func _seed_to_call(preset: String, first := 1) -> int:
	return _seed_where(preset, "beset", func(ch: Object, r: Dictionary) -> bool:
		if not (ch.call(&"get_realms") as Array).any(func(q: Dictionary) -> bool: return int(q.leader) == int(r.ruler) and int(q.wars) == 0):
			return false
		var rows: Array = ch.call(&"war_targets", int(r.ruler))
		rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.enemy_levy) > int(b.enemy_levy))
		return not rows.is_empty() and String(rows[0].league_reason) == "ok" and (rows[0].league_would as Array).size() >= 2, first)


## The first seed (`first`, then 1 to 20) whose crown `crown` fits `fits` (Chronicle, CrownPicker's row). The world is grown as
## New Journey grows it, so a change in the history moves the seed and not the test. 0: none.
func _seed_where(preset: String, crown: String, fits: Callable, first := 1) -> int:
	var knobs: GDScript = load("res://core/journey_knobs.gd")
	for sd: int in [first] + range(1, 21):
		var m := M6SchemaConfig.new()
		m.load_all()
		m.apply_preset(preset)
		m.active_seed = sd
		m.set_knob("politics.war_levy_floor_share", 0.1)
		var ch := _grow(m, preset, sd, knobs.prologue_years(m))
		var war: Dictionary = knobs.wait_for_war(ch, m)
		if int(war.tick) > 0 and int(war.tick) < int(ch.call(&"get_tick")):
			ch = _grow(m, preset, sd, knobs.prologue_years(m))
			ch.call(&"run_to_tick", int(war.tick))
		for r: Dictionary in CrownPicker.pick(ch).rows:
			if String(r.id) == crown and bool(fits.call(ch, r)):
				print("  the world: %s, seed %d" % [preset, sd])
				return sd
	return 0


func _grow(m: M6SchemaConfig, preset: String, sd: int, years: int) -> Object:
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.call(&"set_threads", 2)
	ch.call(&"create_with", DataRoot.preset_path(preset), sd, DataRoot.schema_path(), m.build_chronicle_sets())
	ch.call(&"run_years", years)
	return ch


func _done() -> void:
	print("war_campaign_journey: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)


## The league against the neighbour with the most men (the one _declare names), where there is a row for it.
func _league_row() -> Dictionary:
	var men := {}
	for t: Dictionary in DirectiveDesk.targets_of(v.session.chronicle, v.session.directive_desk().person_of(v.local_slot)):
		men[int(t.settlement)] = int(t.enemy_levy)
	var best := {}
	for o: Dictionary in v.session.directive_desk().options(v.local_slot):
		if String(o.id).begins_with("call_league:") and (best.is_empty() or int(men.get(int(o.target), 0)) > int(men.get(int(best.target), 0))):
			best = o
	return best


func _call_it(row: Dictionary, hint: String) -> void:
	var would: Array = row.get("would", [])
	_ok("CALL", "the decrees page offers a league against the great neighbour, with those who would march, their men and the price",
		bool(row.get("enabled", false)) and _card_ids().has("decree_" + String(row.get("id", ""))) and not would.is_empty()
		and would.all(func(a: Dictionary) -> bool: return hint.contains(String(a.realm_name))) and hint.contains("%d men beside your" % DirectiveDesk.answer_men(would)), hint)
	_called = true
	var t0 := _treasury()
	await _click("decree_" + String(row.id))
	var res := v.session.directive_desk().last_result(v.local_slot)
	_ok("CALL", "one click: the realms are bound, the envoys' gifts are paid, history has it", bool(res.get("ok", false)) and _treasury() == t0 - int(row.cost) and String(res.get("text", "")).contains("league"),
		"%s; treasury %d -> %d" % [str(res.get("text", res.get("reason_text", ""))), t0, _treasury()])


func _own_host() -> int:
	return int(_pol().get("army_troops", 0))


func _journey_league(tag: String, seed_val: int, preset: String) -> void:
	print("-- LEAGUE %s %d" % [preset if preset != "" else "old_empire", seed_val])
	if not await _boot(tag, "beset", seed_val, preset):
		_ok("LEAGUE", "New Journey boots the valley", false)
		return
	await _decrees_page()
	var row := _league_row()
	if row.is_empty():
		_ok("LEAGUE", "the decrees page has a row for the league against the great neighbour", false)
		await _quit_journey()
		return
	var hint := String(row.get("hint", ""))
	if (row.get("bound", []) as Array).is_empty():
		await _call_it(row, hint)
	else:                                        # the realms of this world had leagued before he took the crown
		_ok("LEAGUE", "the league the small realms formed by themselves is his: the row names who marches with him, their men, and cannot be called twice",
			not bool(row.enabled) and hint.contains("bound to you by treaty") and hint.contains("%d men" % DirectiveDesk.answer_men(row.bound))
			and (row.bound as Array).all(func(a: Dictionary) -> bool: return hint.contains(String(a.realm_name))) and _card_text().contains("The league against"), hint)
	await _close_cards()
	await _press(&"quick_save")
	await _frames(4)
	await _press(&"quick_load")
	await _frames(20)
	var now := _league_row()
	_ok("LEAGUE", "after F5/F9 it stands, and cannot be called twice", not (now.get("bound", []) as Array).is_empty() and not bool(now.get("enabled", true)) and String(now.get("reason_text", "")).contains("stands"),
		String(now.get("reason_text", "")))
	var bound := DirectiveDesk.answer_men(now.get("bound", []))
	var war_hint := ""
	for o: Dictionary in v.session.directive_desk().options(v.local_slot):
		if String(o.id) == "declare_war:%d" % int(row.target):
			war_hint = String(o.hint)
	_ok("LEAGUE", "the war's own row counts the league before the click", war_hint.contains("Your league would march with you") and war_hint.contains("%d men" % bound), war_hint)
	if (await _declare("LEAGUE", true)).is_empty():
		await _quit_journey()
		return
	# "How does the war stand?" at the same table: both hosts, the league, and what is open to him.
	await _table()
	await _click("war_stands")
	for _i in 30:
		await _frames(1)
		if _wc().card_kind() == "stands":
			break
	var told := _card_text()
	_ok("STANDS", "one card says how the war stands and what is open to the ruler: both hosts by number and place, the league, the muster rail", _wc().card_kind() == "stands"
		and told.contains("Our %d men wait at" % _own_host()) and told.contains("Their") and told.contains("%d men would march with you" % bound) and told.contains("muster rail"), told.left(700))
	await _click("go_on")
	await _close_cards()
	var alone := _own_host()
	await _flagon("sleep")
	await _close_cards()
	await _hours_until(func() -> bool: return not _told("league").is_empty() or not _told("battle").is_empty(), 6)
	_ok("LEAGUE", "at the march the partners' banners stand in the small crown's own host", not _told("league").is_empty() and String(_told("league")[0].text).contains("%d men in all" % (alone + bound)),
		"alone %d, bound %d: %s" % [alone, bound, str(_told("league"))])
	# Two hosts that lie an hour apart meet before the ruler's own door: then he stands in it, and no runner is needed.
	var vb := ValleyBattle.of(v)
	await _hours_until(func() -> bool: return not _told("battle").is_empty() or vb.is_active() or not vb.history.is_empty(), 30)
	if _told("battle").is_empty() and (vb.is_active() or not vb.history.is_empty()):
		var t_end := Time.get_ticks_msec() + 180000
		while vb.history.is_empty() and Time.get_ticks_msec() < t_end:
			await _frames(10)
		var h: Dictionary = vb.history.back() if not vb.history.is_empty() else {}
		_ok("LEAGUE", "the battle comes to the ruler's own door: the whole league stands in his host, the end is told there, and no runner comes for it",
			bool(h.get("ok", false)) and not String(h.get("text", "")).is_empty() and (_wc().slot_state(v.local_slot).get("word", {}) as Dictionary).is_empty(), str(h).left(500))
		await _close_cards()
		await _quit_journey()
		return
	_ok("LEAGUE", "and the battle is fought by them all", not _told("battle").is_empty(), str(_told("battle")).left(300))
	if _told("battle").is_empty() or _told("league").is_empty():
		print("  told: %s; hour %d, wars %s" % [str(_wc().log_lines.map(func(l: Dictionary) -> String: return "%d %s" % [int(l.t), l.kind])), _hour(), str(_pol())])
	await _hear("LEAGUE")
	await _quit_journey()
