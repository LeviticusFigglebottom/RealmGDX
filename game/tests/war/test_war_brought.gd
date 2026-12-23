extends "res://tests/war/test_war_campaign_journey.gd"
## Cloud U (war from both sides, 2026-12-23): the wars a ruler did not begin. The beset crown of The Old Empire, seed 11, from New
## Journey by buttons, walking, the interact key and clicks.
##   CALL     a league partner is attacked and calls: a rider's card with three hosts in numbers and the last hour for an answer;
##            F5/F9 brings it back; stay at home, and the league is gone; F9 again, march, and the realm is at war beside him.
##   BROUGHT  the great neighbour declares war on the player: the herald's card with who stands beside him; "To arms"; at 08:00 the
##            league's men stand in his host; the battle is told.
## Setup by hand (labelled): Chronicle.debug_declare_war gives the attacker's order, because no seed promises the day it comes.
## Run: godot --headless --path game --script res://tests/war/test_war_brought.gd   (U_BROUGHT_ONLY=call|brought: one of the two)
## Planted faults: docs/cloud/u/WAR.md ("The wars he did not begin").


func _run() -> void:
	print("== the wars a ruler did not begin ==")
	var only := OS.get_environment("U_BROUGHT_ONLY")
	if only != "brought":
		await _journey_call()
	if only != "call":
		await _journey_brought()
	print("war_campaign_journey: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)


func _me() -> int:
	return int(v.session.directive_desk().person_of(v.local_slot))


func _realm() -> int:
	return int(_pol().get("faction", 0))


## The great neighbour the league is against, and who is bound: {realm, name, target, bound: [{realm, realm_name, men}]}.
func _threat() -> Dictionary:
	for t: Dictionary in v.session.chronicle.call(&"war_targets", _me()):
		if not (t.get("league", []) as Array).is_empty():
			return {"realm": int(t.realm), "name": String(t.realm_name), "target": int(t.settlement), "bound": t.league}
	return {}


func _at_war_with(realm: int) -> bool:
	return v.session.directive_desk().wars(v.local_slot).any(func(w: Dictionary) -> bool: return int(w.realm) == realm)


## SETUP: `a`'s ruler declares war on `b`.
func _declares(a: int, b: int) -> void:
	v.session.chronicle.call(&"debug_declare_war", a, b)
	v.session.chronicle.call(&"run_to_tick", int(v.session.chronicle.call(&"get_tick")) + 2)


func _card_of(kind: String) -> String:
	for _i in 120:
		await _frames(1)
		if _wc().card_kind() == kind:
			await _frames(2)
			return _card_text()
	return ""


func _journey_call() -> void:
	print("-- CALL")
	if not await _boot("call", "beset"):
		_ok("CALL", "New Journey boots the valley", false)
		return
	var th := _threat()
	_ok("CALL", "the small realms are leagued against the great one", not th.is_empty(), str(th).left(300))
	if th.is_empty():
		await _quit_journey()
		return
	var partner: Dictionary = (th.bound as Array)[0]
	_declares(int(th.realm), int(partner.realm))
	var text := await _card_of("call")
	_ok("CALL", "a partner is attacked: his rider asks, with three hosts by number and the last hour for an answer", text.contains("called to arms") and text.contains(String(partner.realm_name))
		and text.contains(String(th.name)) and text.contains("3 days from now") and text.count(" men") >= 3 and not _at_war_with(int(th.realm)), text.left(700))
	_ok("CALL", "and nobody has answered for him: his realm is at peace", int(_pol().get("wars", 0)) == 0)
	await _close_cards()
	await _press(&"quick_save")
	await _frames(4)
	await _table()
	await _click("war_stands")
	_ok("STANDS", "the war's card at the map table says who calls, and until when", (await _card_of("stands")).contains("calls you to war against"), _card_text().left(500))
	await _close_cards()
	# He stays at home: by the decrees page, where the league's row has its way out.
	await _decrees_page()
	var leave := ""
	for id: String in _card_ids():
		if id.begins_with("decree_leave_league:"):
			leave = id
	_ok("REFUSE", "the decrees page has the way out of the league", leave != "")
	await _click(leave)
	await _frames(6)
	_ok("REFUSE", "he is out of it, at peace, and is called no more", _threat().is_empty() and not _at_war_with(int(th.realm)) and v.session.directive_desk().calls(v.local_slot).is_empty())
	await _close_cards()
	# The other road, from the save: the rider's card is asked again a day after it was let wait.
	await _press(&"quick_load")
	await _frames(20)
	_ok("CALL", "after F9 the call stands again", v.session.directive_desk().calls(v.local_slot).size() == 1)
	await _hours_until(func() -> bool: return _wc().card_kind() == "call", 26)
	text = _card_text()
	_ok("CALL", "the rider who was let wait asks again a day later", _wc().card_kind() == "call" and text.contains(String(partner.realm_name)), text.left(300))
	await _click("declare_war:")
	await _frames(6)
	_ok("MARCH", "he answers: his realm is at war beside his partner, and his levy is called out", _at_war_with(int(th.realm)) and int(_pol().get("army_troops", 0)) >= 40 and not _told("call_answered").is_empty(),
		"%s %s" % [str(_told("call_answered")), str(_told("call_refused"))])
	await _quit_journey()


func _journey_brought() -> void:
	print("-- BROUGHT")
	if not await _boot("brought", "beset"):
		_ok("BROUGHT", "New Journey boots the valley", false)
		return
	var th := _threat()
	if th.is_empty():
		_ok("BROUGHT", "the small realms are leagued against the great one", false)
		await _quit_journey()
		return
	_declares(int(th.realm), _realm())
	var text := await _card_of("brought")
	var men := int(_pol().get("army_troops", 0))
	var bound := DirectiveDesk.answer_men(th.bound)
	_ok("BROUGHT", "the herald's card: who comes, both hosts by number, and who stands beside him", text.contains("War is brought to you") and text.contains(String(th.name)) and text.contains("%d men" % men)
		and (text.contains("the herald says") or text.contains("names no wrong")) and (text.contains("It is said of") or text.contains("What "))
		and (th.bound as Array).all(func(a: Dictionary) -> bool: return text.contains(String(a.realm_name))), text.left(800))
	_ok("BROUGHT", "his levy is out already, and it is told what the war costs", men >= 40 and not _told("declared").is_empty() and String(_told("declared")[0].text).contains("declares war on"), str(_told("declared")).left(400))
	await _click("stand")
	await _close_cards()
	await _flagon("sleep")
	await _close_cards()
	await _hours_until(func() -> bool: return not _told("league").is_empty(), 6)
	_ok("BROUGHT", "at the march the league stands in his host", not _told("league").is_empty() and String(_told("league")[0].text).contains("%d men in all" % (men + bound)), "own %d, league %d: %s" % [men, bound, str(_told("league"))])
	var vb := ValleyBattle.of(v)
	await _hours_until(func() -> bool: return not _told("battle").is_empty() or vb.is_active() or not vb.history.is_empty(), 30)
	_ok("BROUGHT", "and the hosts meet: a battle told, or one at his own door", not _told("battle").is_empty() or vb.is_active() or not vb.history.is_empty(), str(_told("battle")).left(300))
	await _quit_journey()
