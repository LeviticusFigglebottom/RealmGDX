extends "res://tests/war/test_war_campaign_journey.gd"
## Cloud U (INBOX_U 2026-12-22 17:00 ET, 3): a siege somebody can stand in, from New Journey, by buttons, walking, the
## interact key and card clicks (the driver and its means are the war campaign's own).
##   NEAR  the open country on: a war next door, the ride to the besieged town, the camp round it (test_siege_near.gd)
##   HOST  "Rule a Realm", the great crown: declare war on the weakest neighbour, the battle at home by news, "Fight on";
##         the host pitches its camp before their town and a card asks; ride there by the road; the siege lines' card; each
##         day one order (storm, the climb by the interact key, engines, the gates asked for) until the town is taken; it
##         shows it: burnt houses, thin stalls, dear food, the works in ruins; ride home.
##   TOWN  the beset crown: the battle lost, "Fight on" until their host rings the player's own town; man the walls, lead a
##         sally, mend; nobody but the besieger's envoy comes in through the ring; the Chronicle's siege answers each; F5/F9 in the siege; the siege raised, or its terms on the card.
## Run: godot --headless --path game --script res://tests/war/test_siege_journey.gd   (U_WAR_ONLY=host | town for one)
## Planted faults: docs/cloud/u/SIEGE.md.

var _swings := 0


func _run() -> void:
	print("== a siege somebody can stand in ==")
	var only := _only()
	if only == "" or only == "host":
		await _journey_host()
	if only == "near":
		await _journey_near()
	if only == "" or only == "town":
		await _journey_town()
	print("siege_journey: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)


func _vs() -> ValleySiege:
	return ValleySiege.of(v)


func _done() -> float:
	return _vs().command.progress()


func _row(sid: int) -> Dictionary:
	return ValleySiege.town_row(v.session, sid)


## Walks to the siege lines and opens their card with the interact key.
func _lines() -> bool:
	await _close_cards()
	await _walk(_vs().lines_pos() + _vs().dir() * 0.8, 0.0)
	for _i in 90:
		await _frames(1)
		if _vs().last_prompt != "":
			break
	await _press(&"interact")
	await _frames(4)
	if not _vs()._card_open():
		print("  the lines' card did not open: prompt '%s', player %s, lines %s" % [_vs().last_prompt, str(v.player_actor.global_position), str(_vs().lines_pos())])
	return _vs()._card_open()


func _enabled(id: String) -> bool:
	return _vs().choices(v.local_slot).any(func(c: Dictionary) -> bool: return String(c.id) == id and bool(c.enabled))


## Waits until the fight on the field is over; where a ladder stands free afterwards, walks to it and goes up.
func _fight_out(max_ms := 300000) -> Dictionary:
	var vb := ValleyBattle.of(v)
	var t_end := Time.get_ticks_msec() + max_ms
	await _press(&"warband_charge")
	await _swing_until_over(vb, t_end)
	var climbed := false
	if not _vs().command.climb.is_empty():
		await _walk(_vs().command.climb_pos() + _vs().dir() * 0.6, 0.0)
		for _i in 60:
			await _frames(1)
			if _vs().last_prompt.contains("ladder") or _vs().last_prompt.contains("breach"):
				break
		var said := _vs().last_prompt
		await _press(&"interact")
		await _frames(4)
		climbed = vb.is_active()
		if not climbed:
			print("  no climb: prompt '%s', player %s, ladder %s" % [said, str(v.player_actor.global_position), str(_vs().command.climb_pos())])
		await _swing_until_over(vb, t_end)
	return {"over": not vb.is_active(), "climbed": climbed, "last": vb.history.back() if not vb.history.is_empty() else {}}


## The player fights in the line by keys: W toward the nearest foe, the left mouse button in reach.
func _swing_until_over(vb: ValleyBattle, t_end: int) -> void:
	while vb.is_active() and Time.get_ticks_msec() < t_end:
		var me := v.player_actor.global_position
		var to := Vector3.INF
		for sid: String in vb.soldiers:
			var rec: Dictionary = vb.soldiers[sid]
			var f: Dictionary = v.combat_encounters._targets_by_id.get(sid, {})
			if int(rec.side) == 1 and not f.is_empty() and bool(f.get("alive", false)) and String(f.get("state", "")) != "flee" and me.distance_to(f["pos"]) < me.distance_to(to):
				to = f["pos"]
		if to == Vector3.INF or v._is_any_modal_open() or v.player_actor.dead or v.player_actor.downed_t >= 0.0:
			await _frames(6)
			continue
		if v.player_ctrl != null:
			v.player_ctrl.cam_yaw = atan2(me.x - to.x, me.z - to.z)
		LJ.face(v, to)
		if me.distance_to(to) > 2.0:
			Input.action_press(&"move_forward")
			await _frames(4)
			Input.action_release(&"move_forward")
		else:
			for down: bool in [true, false]:
				var ev := InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = down
				Input.parse_input_event(ev)
				await _frames(3)
			_swings += 1
			await _frames(8)


## The open country on: a war on a neighbour who holds one of its towns, his own host before it, the ride there, the camp round that town.
func _journey_near() -> void:
	print("-- NEAR")
	OS.set_environment("REALM_REGION", "1")
	if not await _boot("siege_near", "great", WW.crown_where("", "great", WW.prey_next_door, 8, true)):
		_ok("NEAR", "New Journey boots the valley", false)
		return
	if (await _declare("NEAR", false, true)).is_empty():
		_ok("NEAR", "a neighbour holds a town of this country", false, "none in reach")
		await _quit_journey()
		return
	await _flagon("sleep")
	await _until_card("siege", 40)
	_ok("NEAR", "the host stands before their town, and a card asks the ruler to come", _wc().card_kind() == "siege" and not _told("siege").is_empty(), _card_text().left(300))
	var ride := await _click("ride:")
	var town := int(ride.get_slice(":", 1))
	for _i in 1800:
		await _frames(1)
		if int(v.session.active_settlement_id) == town and _vs().props != null and not v.world.is_held(v.player_actor):
			break
	_ok("NEAR", "the ride takes the player to the besieged town", town != 0 and int(v.session.active_settlement_id) == town and _vs().is_besieged(), "%s; at %d" % [ride, int(v.session.active_settlement_id)])
	if town == 0 or _vs().props == null:
		await _quit_journey()
		return
	var mid := _vs().middle()
	_ok("NEAR", "the camp and the works stand round that town, and he is the besieger", mid.distance_to(ValleySiege.TOWN_ANCHOR) > 200.0 and _vs().camp_pos().distance_to(mid) < 200.0
		and _vs().props.get_node_or_null(^"Works") != null and _vs().command.side(v.local_slot) == "host", "town at %s, camp at %s, he at %s" % [str(mid), str(_vs().camp_pos()), str(v.player_actor.global_position)])
	await _close_cards()
	await _walk(_vs().lines_pos() + _vs().dir() * 0.8, 0.0)
	var t := ""
	for _i in 240:
		await _frames(1)
		if _vs().near_lines():
			await _press(&"interact")
			await _frames(4)
			t = _card_text()
			break
	_ok("NEAR", "at the lines he has the commander's card", t.contains("Our host") and t.contains("Behind the walls"), t.left(300))
	await _quit_journey()


func _journey_host() -> void:
	print("-- HOST")
	# The long war of a wide realm, as it was written: the battle at home, the runner, the envoy, days before the walls. The nearest neighbours of
	# the open country give no battle and fall in a day (none of twenty worlds has it all), so this one is played without it; a siege one rides
	# to in the open country is NEAR's.
	OS.set_environment("REALM_REGION", "0")
	var up := await _boot("siege_host")
	OS.set_environment("REALM_REGION", "")
	if not up:
		_ok("HOST", "New Journey boots the valley", false)
		return
	var home := int(v.session.active_settlement_id)
	if (await _declare("HOST")).is_empty():
		await _quit_journey()
		return
	await _flagon("sleep")
	await _hours_until(func() -> bool: return not _told("battle").is_empty(), 30)
	_ok("HOST", "the battle is fought and won without the player", not _told("battle").is_empty() and String(_told("battle")[0].text).contains("beat "), str(_told("battle")))
	await _hear("HOST")
	await _envoy("HOST")
	await _click("fight_on")
	await _until_card("siege", 40)
	_ok("HOST", "the host stands before their town, and a card asks the ruler to come", _wc().card_kind() == "siege" and not _told("siege").is_empty(), _card_text().left(300))
	var ride := await _click("ride:")
	var town := int(ride.get_slice(":", 1))
	for _i in 600:
		await _frames(1)
		if int(v.session.active_settlement_id) == town and _vs().props != null and not v.world.is_held(v.player_actor):
			break
	_ok("HOST", "the ride takes the player to the besieged town", town != 0 and int(v.session.active_settlement_id) == town, "%s; at %d" % [ride, int(v.session.active_settlement_id)])
	if town == 0:
		await _quit_journey()
		return
	for _i in 60:
		await _frames(1)
		if _vs().is_besieged() and _vs().props != null:
			break
	_ok("HOST", "the camp, the works and the engines stand", _vs().props != null and _vs().props.get_node_or_null(^"Works") != null and _vs().props.get_node(^"Works").get_child_count() >= 2)
	_ok("HOST", "he is the besieger here", _vs().command.side(v.local_slot) == "host")
	var acts := {}
	var days := 0
	var climbs := 0
	var moved := false
	while days < 14 and _vs().is_besieged():
		if not await _lines():
			break
		if days == 0:
			var t := _card_text()
			_ok("HOST", "the lines' card is a commander's: storm, engines, the gates, each with its price in numbers",
				_enabled("storm") and _enabled("press") and not _enabled("parley") and t.contains("of ours against") and t.contains("a breach after"), t.left(500))
		var before := _done()
		var act := "parley" if _enabled("parley") else ("meet" if _enabled("meet") else ("storm" if _enabled("storm") and climbs == 0 else ("press" if _enabled("press") else "rest")))
		await _click(act)
		acts[act] = int(acts.get(act, 0)) + 1
		if act in ["storm", "meet"]:
			var f := await _fight_out()
			climbs += 1 if bool(f.climbed) else 0
			print("  day %d %s: %s" % [days, act, str((f.last as Dictionary).get("text", ""))])
		await _frames(20)
		if _vs().is_besieged():
			moved = moved or absf(_done() - before) > 0.05
			print("  day %d %s: %.2f -> %.2f, breaches %d, %s" % [days, act, before, _done(), int(_vs().state().siege.get("breaches", 0)), str(_vs().caption_log.back())])
			if act == "parley":
				await _hours_on(2)
			elif act != "meet":
				await _lines()
				await _click("rest")
				await _frames(10)
		days += 1
	_ok("HOST", "what the player does at the walls moves the Chronicle's own siege", moved, str(acts))
	_ok("HOST", "the climb: up the ladder or through the breach by the interact key, and the fight goes on inside", climbs > 0, "%d climbs in %d storms" % [climbs, int(acts.get("storm", 0))])
	_ok("HOST", "the town is taken", int(_row(town).get("owner", 0)) != 0 and not _vs().is_besieged() and String(ValleySiege.aftermath(v.session, town).get("outcome", "")) == "taken",
		"after %d days: %s" % [days, str(ValleySiege.aftermath(v.session, town))])
	await _after("HOST", town, true)
	await _close_cards()
	await _quit_journey()


## Time at the inn as it offers it (an hour, until dusk, the night) until the campaign's card `kind` is open.
func _until_card(kind: String, cap: int) -> void:
	for i in cap:
		if _wc().card_kind() == kind:
			return
		await _close_cards()
		var t0 := int(v.session.chronicle.call(&"get_tick"))
		for how: String in ["wait_hour", "wait_dusk", "sleep"]:
			await _flagon(how)
			for _j in 12:
				await _frames(1)
				if _wc().card_kind() == kind:
					return
			if int(v.session.chronicle.call(&"get_tick")) > t0:
				break
		var ch: Object = v.session.chronicle
		for r: Dictionary in ch.call(&"get_realms"):
			if int(r.id) == int(_pol().get("faction", 0)):
				for pt: Dictionary in ch.call(&"get_parties"):
					if int(pt.id) == int(r.get("army", 0)):
						print("  wait %d: tick %d (+%d), host %d men at %d,%d goal %d, wars %s, told %s" % [i, int(ch.call(&"get_tick")), int(ch.call(&"get_tick")) - t0, int(pt.troops), int(pt.x), int(pt.z), int(pt.goal), str(_pol().get("wars")), str(_wc().log_lines.back()).left(160)])


func _hours_on(n: int) -> void:
	for _i in n:
		(v.living_clock as LivingClock).advance_minutes(60)
		(v.living_clock as LivingClock).flush_jobs()
		await _frames(4)


## The town shows it: prices, stalls, the works in ruins, the houses, the people's talk.
func _after(gate: String, town: int, taken: bool) -> void:
	v.session.sync_all()
	await _frames(30)
	var board: Dictionary = v.session.price_board(town)
	var chron := 0
	for r: Dictionary in board.get("goods", []):
		if String(r.get("theme_id", "")) == "grain":
			chron = int(r.get("shop_buy_cp", 0))
	var now := int(v.session.surfaces.buy_price(&"grain"))
	# A famine town's bread can already stand at the most a stall may ask: a siege cannot make it dearer than that.
	var most := int(ValleySurfaces.BASE_PRICES[&"grain"]) * ValleySurfaces.MAX_PRICE_MULT_BP / ValleySurfaces.BP
	_ok(gate, "AFTER: bread is dearer than the Chronicle's own price for days (or at the most a stall may ask)", (now > chron or now == most) and ValleySiege.after_severity(v.session, town) > 0.1, "grain %d, Chronicle %d, shortage %.2f" % [now, chron, ValleySiege.after_severity(v.session, town)])
	_ok(gate, "AFTER: the works lie in ruins, the camp is gone", _vs().props == null and _vs()._ruins != null)
	var burnt := ValleySiege.burnt_sites(v.session, town)
	_ok(gate, "AFTER: houses stand burnt when the town is next built", burnt.size() >= (3 if taken else 0), str(burnt))


## Who gets in through the ring. SETUP by hand (labelled): a word from the captains and an offer of terms, because no seed
## promises that both come on the first day of the siege.
func _ringed() -> void:
	await _close_cards()
	var m := _wc().messenger
	var left := _told("word_left").size()
	_wc().send_word(v.local_slot, "The host is gathering again.")
	var runner := false
	for _i in 120:
		await _frames(1)
		runner = runner or m.people.any(func(q: WarMessenger.Person) -> bool: return q.kind == "word" and q.state != "leaving")
	_ok("RING", "no runner gets in through their lines: the word comes over the wall", not runner and _told("word_left").size() == left + 1
		and String(_told("word_left").back().text).contains("over the wall"), str(_told("word_left")))
	if not _wc().pending().has("terms"):
		var w := _wc().read_world()
		_wc()._offer_terms(v.local_slot, w, w.wars[0], "setup")
	var r := await _hear_person("terms", "Hear the envoy")
	_ok("RING", "the besieger's own envoy is let in, and is heard", bool(r.ok), "%s; from %s, their camp %s" % [String(r.detail), str(r.from), str(_vs().camp_pos())])
	await _close_cards()


func _journey_town() -> void:
	print("-- TOWN")
	if not await _boot("siege_town", "beset", WW.crown_where("", "beset", WW.march_lose_and_siege, 4, true)):
		_ok("TOWN", "New Journey boots the valley", false)
		return
	if not await _lose_a_battle("TOWN"):
		await _quit_journey()
		return
	var home := int(v.session.active_settlement_id)
	var nights := 0
	while nights < 12 and not _vs().is_besieged() and int(_pol().get("wars", 0)) > 0:
		await _close_cards()
		await _day_and_night()
		nights += 1
		await _frames(10)
	_ok("TOWN", "their host rings the player's own town", _vs().is_besieged() and _vs().command.side(v.local_slot) == "town", "after %d nights: %s; wars %d, day %d; what he was told: %s" % [nights, str(_vs().state().siege), int(_pol().get("wars", 0)), int(v.session.chronicle.call(&"get_tick")) / 1440,
		str(_wc().log_lines.map(func(l: Dictionary) -> String: return "%s: %s" % [l.kind, String(l.text).left(160)])).right(900)])
	if not _vs().is_besieged():
		await _quit_journey()
		return
	await _ringed()
	var days := 0
	var moved := false
	var acts := {}
	var saved := false
	# Three days he fights; every won day undoes a day of their work, so a stout defence can hold them off for longer than eight
	# (2026-12-23: 81 in a hundred after the eighth). Then he leaves the walls to themselves, and it has to end. It was eight days:
	# with the envoy's walk and the first morning's rest (below) that ran past the suite's 900 s. What is checked is the same.
	var fights := 4 if OS.get_environment("U_SIEGE_FIGHTS") == "" else int(OS.get_environment("U_SIEGE_FIGHTS"))      # fewer, for a quick look at the end
	while days < 16 and _vs().is_besieged() and int(_pol().get("wars", 0)) > 0:
		if not await _lines():
			break
		if days == 0:
			var t := _card_text()
			_ok("TOWN", "the lines' card is a defender's: the walls, a sally, mending, and what they will take to go",
				_enabled("wall") and _enabled("sally") and Array(_card_ids()).any(func(id: String) -> bool: return id.begins_with("terms_")), t.left(500))
		var before := _done()
		var act := "sally" if _enabled("sally") and days % 2 == 0 else ("wall" if _enabled("wall") else "rest")
		if days >= fights:
			act = "rest"
		# Since the envoy comes on foot (2026-12-23) the player can stand at the walls on the ring's first morning, with a tenth of
		# it done: one won sally raises it, and F5/F9 in the siege was never played. So he lets a young siege grow a day.
		if days == 0 and before < 0.15:
			act = "rest"
		await _click(act)
		acts[act] = int(acts.get(act, 0)) + 1
		if act != "rest":
			await _fight_out()
		await _frames(20)
		if _vs().is_besieged():
			moved = moved or absf(_done() - before) > 0.05
			print("  day %d %s: %.2f -> %.2f, %s" % [days, act, before, _done(), str(_vs().caption_log.back())])
			if not saved and act != "rest":        # with a day's order given: it is part of what is saved
				saved = true
				await _close_cards()
				var was := JSON.stringify(_vs().state().siege)
				await _press(&"quick_save")
				await _frames(4)
				await _press(&"quick_load")
				await _frames(20)
				_ok("SAVE", "F5/F9 in the siege: the day's order, the breaches and the Chronicle's siege are there", JSON.stringify(_vs().state().siege) == was and _vs().is_besieged(), "%s vs %s" % [JSON.stringify(_vs().state().siege), was])
			await _lines()
			await _click("rest")
			await _frames(10)
		else:
			moved = true
			print("  day %d %s: the siege is over: %s" % [days, act, str(_vs().caption_log.slice(-2))])
		days += 1
	print("  %d swings; %s" % [_swings, str(ValleyBattle.of(v).history.map(func(h: Dictionary) -> String: return "%s %s, %d by his hand" % [h.outcome, str(h.lost), int(h.get("player_kills", 0))]))])
	_ok("SAVE", "the siege was saved and loaded in its course", saved)
	_ok("TOWN", "what the player does on the walls moves the Chronicle's own siege", moved, str(acts))
	var a := ValleySiege.aftermath(v.session, home)
	_ok("TOWN", "the siege comes to its end: raised by the defenders, or, the walls left alone after days of it, a peace under them", not a.is_empty(), "after %d days: %s; told %s" % [days, str(a), str(_told("dictated"))])
	if not a.is_empty():
		await _after("TOWN", home, false)
	await _quit_journey()
