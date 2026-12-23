extends "res://tests/war/test_war_campaign_journey.gd"
## Cloud U (the lead's slice plan, 2026-12-22: small realms with weight): a small crown's road beside its own forty men, from
## New Journey by buttons, walking, the interact key and clicks. "Rule a Realm", the beset crown: at the map table call a
## league against the great neighbour (who would answer, their men and the price before the click); it stands by treaty and
## costs coin and good will; the war's own row counts it; the war declared, the partners' banners stand beside ours at the
## march; the battle is told. F5/F9 between the call and the war.
## Run: godot --headless --path game --script res://tests/war/test_small_crown.gd
## Planted faults: docs/cloud/u/WAR.md ("Small realms with weight").


func _run() -> void:
	print("== a small crown calls a league ==")
	await _journey_league()
	print("war_campaign_journey: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)


func _league_row() -> Dictionary:
	for o: Dictionary in v.session.directive_desk().options(v.local_slot):
		if String(o.id).begins_with("call_league:"):
			return o
	return {}


func _own_host() -> int:
	return int(_pol().get("army_troops", 0))


func _journey_league() -> void:
	if not await _boot("small_crown", "beset"):
		_ok("LEAGUE", "New Journey boots the valley", false)
		return
	await _decrees_page()
	var row := _league_row()
	var hint := String(row.get("hint", ""))
	var would: Array = row.get("would", [])
	_ok("LEAGUE", "the decrees page offers a league against the great neighbour, with those who would answer, their men and the price",
		bool(row.get("enabled", false)) and _card_ids().has("decree_" + String(row.get("id", ""))) and not would.is_empty()
		and would.all(func(a: Dictionary) -> bool: return hint.contains(String(a.realm_name))) and hint.contains("%d men beside your" % DirectiveDesk.answer_men(would)), hint)
	if row.is_empty():
		await _quit_journey()
		return
	var t0 := _treasury()
	await _click("decree_" + String(row.id))
	var res := v.session.directive_desk().last_result(v.local_slot)
	_ok("LEAGUE", "one click: the realms are bound, the envoys' gifts are paid, history has it", bool(res.get("ok", false)) and _treasury() == t0 - int(row.cost) and String(res.get("text", "")).contains("league"),
		"%s; treasury %d -> %d" % [str(res.get("text", res.get("reason_text", ""))), t0, _treasury()])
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
	var alone := _own_host()
	await _flagon("sleep")
	await _close_cards()
	await _hours_until(func() -> bool: return not _told("league").is_empty() or not _told("battle").is_empty(), 6)
	_ok("LEAGUE", "at the march the partners' banners stand in the small crown's own host", not _told("league").is_empty() and String(_told("league")[0].text).contains("%d men in all" % (alone + bound)),
		"alone %d, bound %d: %s" % [alone, bound, str(_told("league"))])
	await _hours_until(func() -> bool: return not _told("battle").is_empty(), 30)
	_ok("LEAGUE", "and the battle is fought by them all", not _told("battle").is_empty(), str(_told("battle")).left(300))
	await _hear("LEAGUE")
	await _quit_journey()
