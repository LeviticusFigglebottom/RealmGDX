extends "res://tests/war/test_small_crown.gd"
## Cloud U (docs/cloud/u/PRESETS.md): a declared war in the realms whose wars were never walked, each from New Journey by
## buttons (the realm's own card, "Rule a Realm", a crown's card), walking, the interact key and clicks:
##   DARK      Dark Age, the great crown: declares war on its strongest neighbour, pledges, marches, stands in the battle
##   CITIES    Free Cities, the great crown (of twenty worlds only great crowns have it now, 29 December), whose ruler lives away from the capital: the journey begins where that ruler
##             lives; a neighbour bound by a pact is refused in plain words; war on the other; stays; the news; the terms
##   FRONTIER  Frontier Colonies, the great crown: war on another colony; stays; the news; the terms
##   WIDE      Daggerfall Classic, the beset crown: it calls a league against the great neighbour, and they fight in his host
##   OLD       Daggerfall Classic, a crown already at war: the war is told with its age and its battles, never as news of a battle
##             just fought; the terms it has earned are on a card; one click ends it
##   BOUND     Dark Age: two realms, two rulers away from their capitals, one marriage between them: the card says no war can
##             be declared, and the decrees page refuses it with the reason
## One a CI row (test_war_preset_<journey>.gd), or U_PRESET_ONLY.


func _preset_only() -> String:
	return OS.get_environment("U_PRESET_ONLY")


func _run() -> void:
	var only := _preset_only()
	print("== a declared war in every realm ==")
	if only in ["", "dark"]:
		await _journey_there("DARK", "dark_age", _seed_where("dark_age", "great", _can_war, 3), "great", true)
	if only in ["", "cities"]:
		await _journey_there("CITIES", "free_cities", _seed_where("free_cities", "great", func(ch: Object, r: Dictionary) -> bool:
			return _can_war(ch, r) and _card_words(r).contains("lives in another town") and _targets(ch, r).filter(func(t: Dictionary) -> bool: return bool(t.pacted)).size() >= 1, 1), "great", false)
	if only in ["", "frontier"]:
		await _journey_there("FRONTIER", "frontier_colonies", _seed_where("frontier_colonies", "great", _can_war, 7), "great", false)
	if only in ["", "old"]:
		await _journey_old()
	if only in ["", "wide"]:
		await _journey_league("preset_wide", _seed_to_call("daggerfall_classic", 16, 1), "daggerfall_classic")
		_ok("CALL", "the league was called by the click", _called)
	if only in ["", "bound"]:
		await _journey_bound()
	_done()


func _targets(ch: Object, r: Dictionary) -> Array:
	return ch.call(&"war_targets", int(r.ruler))


func _card_words(r: Dictionary) -> String:
	return str(r.get("words", ""))


## At peace, and his strongest neighbour can be declared war on.
func _can_war(ch: Object, r: Dictionary) -> bool:
	var ts := _targets(ch, r)
	ts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.enemy_levy) > int(b.enemy_levy))      # the one _declare names
	return not ts.is_empty() and int(ts[0].wars) == 0 and bool(ts[0].ok)


func _journey_there(gate: String, preset: String, seed_val: int, crown: String, march: bool) -> void:
	print("-- %s %s %d %s" % [gate, preset, seed_val, crown])
	if not await _boot("preset_" + gate.to_lower(), crown, seed_val, preset):
		_ok(gate, "New Journey boots the valley", false)
		return
	_ok(gate, "BEGIN: the realm's card and the crown's card were clicked, and the player rules", String(p.boot_info.get("preset", "")) == preset and bool(p.boot_info.get("crown_chosen", false)) and _is_ruler(),
		"%s | %s" % [p.boot_info.get("who", ""), p.boot_info.get("crown_card", "")])
	if gate == "CITIES":
		_ok(gate, "BEGIN: the ruler lives away from the capital, the card said so, and the journey begins in that town", String(p.boot_info.get("crown_card", "")).contains("lives in another town than the capital")
			and v.session.active_settlement_id != int(_pol().get("capital", 0)), "walked town %d, capital %d" % [v.session.active_settlement_id, int(_pol().get("capital", 0))])
		_ok(gate, "PACT: the neighbour bound by a pact is refused in words that say what can be done", not _pact_rows().is_empty() and _pact_rows().all(func(o: Dictionary) -> bool: return String(o.reason_text).contains("by marriage or by a league")), str(_pact_rows()).left(300))
	if (await _declare(gate, true)).is_empty():
		await _quit_journey()
		return
	if march:
		await _march(gate)
	else:
		await _flagon("sleep")
		await _close_cards()
		var vb := ValleyBattle.of(v)
		await _hours_until(func() -> bool: return not _told("battle").is_empty() or vb.is_active() or not vb.history.is_empty(), 30)
		var door := _told("battle").is_empty() and (vb.is_active() or not vb.history.is_empty())      # they met before his own door
		if door:
			var t_end := Time.get_ticks_msec() + 180000
			while vb.is_active() and Time.get_ticks_msec() < t_end:
				await _frames(10)
			await _frames(30)
			await _close_cards()
		_ok(gate, "the battle is fought and the ruler, who stayed, sees it or hears of it", not _told("battle").is_empty() or (door and not vb.history.is_empty() and String(vb.history.back().get("text", "")) != ""), str(_told("battle")).left(300) + str(vb.history).left(300))
		if _told("battle").is_empty() and not door:
			await _quit_journey()
			return
		if door:
			pass                                 # he saw it: no runner
		elif _told("word_left").is_empty():
			await _hear(gate)
		else:                                    # fought the evening it was declared: he slept, and the runner could not wait till morning
			_ok(gate, "MESSENGER: the runner found him asleep and left word at the board", String(_told("word_left")[0].text).contains(String(_told("battle")[0].text)), str(_told("word_left")).left(300))
	await _envoy(gate)                            # since 2026-12-23 the terms come with a man under a white branch
	var ids := _card_ids()
	var end := Array(ids).filter(func(id: String) -> bool: return id.begins_with("terms_take_tribute:") or id.begins_with("terms_pay_tribute:") or id.begins_with("terms_white:"))
	_ok(gate, "TERMS: after the battle a card offers terms that end the war", _wc().card_kind() == "terms" and not end.is_empty(), "%s %s" % [_wc().card_kind(), str(ids)])
	if not end.is_empty():
		await _click(String(end[0]))
		await _frames(20)
		_ok(gate, "PEACE: the click ends the war, and the reign goes on", int(_pol().get("wars", 0)) == 0 and _is_ruler() and not _told("peace").is_empty(), str(_told("peace")).left(300))
	await _quit_journey()


func _pact_rows() -> Array:
	return v.session.directive_desk().options(v.local_slot).filter(func(o: Dictionary) -> bool: return String(o.id).begins_with("declare_war:") and String(o.get("reason", "")) == "pacted")


## Pledges, sleeps, falls in at 08:00 and stands in the line until the field is decided.
func _march(gate: String) -> void:
	var got := await _pledge()
	_ok(gate, "MARCH: the muster rail takes the pledge", got.begins_with("march:") and got != "march:0", got)
	await _flagon("sleep")
	if _wc().card_kind() != "march":            # he slept past eight: the host's card is what he wakes to
		await _close_cards()
	var field := ValleyBattle.of(v)
	await _hours_until(func() -> bool: return _wc().card_kind() == "march" or field.is_active(), 3)
	# Two realms of a dark age can lie so near that the hosts meet at his own door as they set out: he stands in it, pledged, unasked.
	var door := field.is_active() and _wc().card_kind() != "march"
	_ok(gate, "MARCH: at 08:00 the host asks him to fall in, or the hosts meet at his door and he, pledged, is in it", _wc().card_kind() == "march" or (door and int(field.marching.get(v.local_slot, 0)) == int(field.battle.get("ours", -1))), "at the door %s; hour %d, card '%s', waiting %s, told %s, marching %s; %s" % [str(door), _hour(), _wc().card_kind(), str(_wc().pending()),
		str(_wc().log_lines.map(func(l: Dictionary) -> String: return String(l.kind))), str(ValleyBattle.of(v).marching), _card_text().left(300)])
	if not door:
		await _click("march_now")
	var vb := ValleyBattle.of(v)
	for _i in 2400:
		await _frames(1)
		if vb.is_active():
			break
	_ok(gate, "MARCH: the hours pass and the battle opens around him", vb.is_active(), str(_wc().log_lines.map(func(l: Dictionary) -> String: return String(l.kind))))
	await _press(&"warband_charge")
	var t_end := Time.get_ticks_msec() + 300000
	while vb.is_active() and Time.get_ticks_msec() < t_end:
		await _frames(10)
	var last: Dictionary = vb.history.back() if not vb.history.is_empty() else {}
	_ok(gate, "BATTLE: fought to its end, and the Chronicle takes it", not vb.is_active() and bool(last.get("ok", false)), str(last).left(300))


func _journey_old() -> void:
	print("-- OLD")
	# A crown in a war with battles behind it, more than two days old, that some terms would end. Which side has the better of it
	# is the world's to say (2026-12-23: the history has coups and longer sieges now, and no great crown of these worlds is winning one).
	var older := func(ch: Object, r: Dictionary) -> bool:
		var ws: Array = ch.call(&"war_terms", int(r.ruler))
		return ws.size() == 1 and _card_words(r).contains("It is at war with") and int(ws[0].won) + int(ws[0].lost) > 0 and int(ch.call(&"get_tick")) - int(ws[0].since) > 2880 \
			and (ws[0].terms as Array).any(func(t: Dictionary) -> bool: return bool(t.ok) and (String(t.token).contains("_tribute") or String(t.token).contains("white")))
	var preset := "daggerfall_classic"
	var crown := "beset"
	var sd := _seed_where(preset, crown, older, 2)
	if sd == 0:
		crown = "great"
		sd = _seed_where(preset, crown, older)
	if not await _boot("preset_old", crown, sd, preset):
		_ok("OLD", "New Journey boots the valley", false)
		return
	_ok("OLD", "the crown's card said it is at war", String(p.boot_info.get("crown_card", "")).contains("It is at war with"), String(p.boot_info.get("crown_card", "")))
	await _envoy("OLD")
	var old := _told("war_old")
	var war: Dictionary = v.session.directive_desk().wars(v.local_slot)[0]
	_ok("OLD", "the war is told once with its age and its battles, and no battle is told as news", old.size() == 1 and _told("battle").is_empty()
		and String(old[0].text).contains(ValleyWarCampaign.battles_told(int(war.won), int(war.lost))), "%s | %s" % [str(old), str(_told("battle"))])
	_ok("OLD", "the terms it has earned are on a card", _wc().card_kind() == "terms", "%s %s" % [_wc().card_kind(), str(_card_ids())])
	var t0 := _treasury()
	var way := ""
	for id: String in ["terms_take_tribute:", "terms_white:", "terms_pay_tribute:"]:
		if way == "" and Array(_card_ids()).any(func(x: Variant) -> bool: return String(x).begins_with(id)):
			way = id
	await _click(way)
	await _frames(20)
	var moved := _treasury() - t0
	_ok("OLD", "a click ends the war at the price the count gives", way != "" and int(_pol().get("wars", 0)) == 0 and (moved > 0 if way.contains("take") else (moved < 0 if way.contains("pay") else absi(moved) < 50)),
		"%s treasury %d -> %d" % [way, t0, _treasury()])
	await _quit_journey()


func _journey_bound() -> void:
	print("-- BOUND dark_age 1 great")
	if not await _boot("preset_bound", "great", _seed_where("dark_age", "great", func(_ch: Object, r: Dictionary) -> bool:
			return _card_words(r).contains("no war can be declared") and not _targets(_ch, r).is_empty() and _targets(_ch, r).all(func(t: Dictionary) -> bool: return bool(t.pacted))), "dark_age"):
		_ok("BOUND", "New Journey boots the valley", false)
		return
	var card := String(p.boot_info.get("crown_card", ""))
	_ok("BOUND", "a realm bound to every neighbour is offered as a crown, and the player rules", _is_ruler(), card)
	_ok("BOUND", "the card says before the start that no war can be declared", card.contains("no war can be declared between you"), card)
	await _decrees_page()
	var rows := _pact_rows()
	_ok("BOUND", "the decrees page names every bound neighbour, not enabled, with the reason", not rows.is_empty() and rows.all(func(o: Dictionary) -> bool: return not bool(o.enabled) and _card_text().contains(String(o.realm_name))), "%s | %s" % [_card_text().left(900), str(rows).right(500)])
	await _quit_journey()
