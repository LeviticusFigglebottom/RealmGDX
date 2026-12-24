extends "res://tests/war/test_war_campaign_journey.gd"
## Cloud U (war from both sides, 2026-12-23): the wars a ruler did not begin. The beset crown of The Old Empire, seed 11, from New
## Journey by buttons, walking, the interact key and clicks.
##   CALL     a league partner is attacked and calls: his rider comes on foot and is heard by the interact key, a card with three
##            hosts in numbers and the last hour for an answer; let wait, he stands by the inn, is there after F5/F9, and can be
##            spoken to; a day later he comes again; stay at home, and the league is gone; F9 again, march, and the realm is at war beside him.
##   BROUGHT  the great neighbour declares war on the player: his herald walks in, before and after F5/F9; kept waiting, his
##            card opens by itself; heard, it names who stands beside him; "To arms"; at 08:00 the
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


func _until(pred: Callable, sec: float) -> void:
	var t_end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < t_end and not bool(pred.call()):
		await _frames(2)


func _people() -> String:
	return str(_wc().messenger.people.map(func(q: WarMessenger.Person) -> String: return "%s %s at %s" % [q.kind, q.state, str(q.pos)]))


func _rider_at_inn() -> bool:
	var door: Vector3 = FlagonDoor.of(v).entry()["door"]
	return _wc().messenger.people.any(func(q: WarMessenger.Person) -> bool: return q.kind == "call" and q.state == "waiting" and Vector2(q.pos.x - door.x, q.pos.z - door.z).length() < 12.0)


## A day later the rider comes from the inn, not from the road: the player waits for him across the square.
func _hear_from_inn() -> Dictionary:
	var door: Vector3 = FlagonDoor.of(v).entry()["door"]
	await _until(func() -> bool: return _wc().messenger.state != "", 20.0)
	var w := _wc().messenger.walker()
	var near := w != null and Vector2(w.pos.x - door.x, w.pos.z - door.z).length() < 16.0
	_ok("RIDER", "a day later he comes from the inn to ask once more", near, _people())
	return await _hear_person("call", "Hear the rider", 120.0, 0.0)      # the inn may be a few steps away


func _journey_call() -> void:
	print("-- CALL")
	if not await _boot("call", "beset", WW.crown_where("", "beset", WW.called_to_arms)):
		_ok("CALL", "New Journey boots the valley", false)
		return
	var th := _threat()
	_ok("CALL", "the small realms are leagued against the great one", not th.is_empty(), str(th).left(300))
	if th.is_empty():
		await _quit_journey()
		return
	# The league's member he can attack: one bound to him by a pact of its own is not attacked (the first of them, in this world).
	var partner: Dictionary = {}
	for b: Dictionary in th.bound:
		_declares(int(th.realm), int(b.realm))
		if int((v.session.chronicle.call(&"get_realm_policy", int(b.realm)) as Dictionary).get("wars", 0)) > 0:
			partner = b
			break
	if partner.is_empty():
		_ok("CALL", "one of the league can be attacked", false, str(th.bound))
		await _quit_journey()
		return
	_ok("RIDER", "no card opens by itself while the rider is on the road", not _wc().is_card_open())
	var r := await _hear_person("call", "Hear the rider")
	_ok("RIDER", "the league's rider finds the ruler, and is heard by the interact key", bool(r.ok), String(r.detail))
	var text := String(r.text)
	_ok("CALL", "a partner is attacked: his rider asks, with three hosts by number and the last hour for an answer", text.contains("called to arms") and text.contains(String(partner.realm_name))
		and text.contains(String(th.name)) and text.contains("3 days from now") and text.count(" men") >= 3 and not _at_war_with(int(th.realm)), text.left(700))
	_ok("CALL", "and nobody has answered for him: his realm is at peace", int(_pol().get("wars", 0)) == 0)
	await _click("call_later")
	var m := _wc().messenger
	await _until(func() -> bool: return m.state != "here", 5.0)
	var walks := m.state == "to_post"
	await _until(func() -> bool: return _rider_at_inn(), 150.0)
	_ok("RIDER", "let wait, he walks to the inn and stands there", walks and _rider_at_inn(), "walks %s, %s" % [str(walks), _people()])
	await _press(&"quick_save")
	await _frames(4)
	await _press(&"quick_load")
	await _frames(20)
	await _until(func() -> bool: return _rider_at_inn(), 20.0)
	_ok("RIDER", "after F5/F9 he stands by the inn still, and asks nothing", _rider_at_inn() and not _wc().is_card_open() and _wc().pending().is_empty(), _people())
	if _rider_at_inn():
		await _walk(m.people[0].pos, 1.6)
		await _until(func() -> bool: return m.last_prompt != "", 5.0)
	var again := m.last_prompt
	await _press(&"interact")
	await _frames(4)
	_ok("RIDER", "spoken to there, he asks again before his day is up", again.contains("Speak to the rider") and _wc().card_kind() == "call", "prompt '%s', card '%s'" % [again, _wc().card_kind()])
	await _close_cards()
	await _frames(40)
	_ok("RIDER", "and waits on where he stood when the card is closed", _rider_at_inn(), _people())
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
	await _until(func() -> bool: return not _rider_at_inn(), 10.0)
	_ok("RIDER", "his errand is over, and he goes home", not _rider_at_inn(), _people())
	# The other road, from the save: the rider's card is asked again a day after it was let wait.
	await _press(&"quick_load")
	await _frames(20)
	_ok("CALL", "after F9 the call stands again", v.session.directive_desk().calls(v.local_slot).size() == 1)
	await _hours_until(func() -> bool: return _wc().pending().has("call") or _wc().card_kind() == "call", 26)
	await _close_cards()
	r = await _hear_from_inn()
	text = String(r.text)
	_ok("CALL", "the rider who was let wait asks again a day later", _wc().card_kind() == "call" and text.contains(String(partner.realm_name)), text.left(300))
	await _click("declare_war:")
	await _frames(6)
	_ok("MARCH", "he answers: his realm is at war beside his partner, and his levy is called out", _at_war_with(int(th.realm)) and int(_pol().get("army_troops", 0)) >= 40 and not _told("call_answered").is_empty(),
		"%s %s" % [str(_told("call_answered")), str(_told("call_refused"))])
	await _quit_journey()


func _journey_brought() -> void:
	print("-- BROUGHT")
	if not await _boot("brought", "beset", WW.crown_where("", "beset", WW.called_to_arms)):
		_ok("BROUGHT", "New Journey boots the valley", false)
		return
	var th := _threat()
	if th.is_empty():
		_ok("BROUGHT", "the small realms are leagued against the great one", false)
		await _quit_journey()
		return
	_declares(int(th.realm), _realm())
	await _until(func() -> bool: return _wc().messenger.state == "coming", 30.0)
	_ok("HERALD", "war is declared: a herald is on the road, no card opens, and the news waits for his mouth", _wc().messenger.state == "coming" and not _wc().is_card_open() and _told("declared").is_empty(), _people())
	await _press(&"quick_save")
	await _frames(4)
	# Kept waiting: the ruler sits in the common room and does not hear him.
	var h := await _hours_until(func() -> bool: return _wc().card_kind() == "brought", 6)
	_ok("LATE", "a herald nobody hears for three hours: his card opens by itself, and nothing is lost", _wc().card_kind() == "brought" and h >= 3 and not _told("declared").is_empty(), "after %d h, card '%s', %s" % [h, _wc().card_kind(), _people()])
	await _close_cards()
	_wc().log_lines.clear()                       # what was told in the hours F9 takes back
	await _press(&"quick_load")
	await _frames(20)
	var r := await _hear_person("brought", "Hear the herald")
	_ok("HERALD", "after F9 he sets out again, finds the ruler, and is heard by the interact key", bool(r.ok), String(r.detail))
	var text := String(r.text)
	var men := int(_pol().get("army_troops", 0))
	var bound := DirectiveDesk.answer_men(th.bound)
	_ok("BROUGHT", "the herald's card: who comes, both hosts by number, and who stands beside him", text.contains("War is brought to you") and text.contains(String(th.name)) and text.contains("%d men" % men)
		and (text.contains("the herald says") or text.contains("names no wrong")) and (text.contains("It is said of") or text.contains("What "))
		and (th.bound as Array).all(func(a: Dictionary) -> bool: return text.contains(String(a.realm_name))), text.left(800))
	# Who stands with him is on the card, a realm a line: ours, theirs, then the partners (the league's, and a friend's by pact).
	var by_card := RegEx.create_from_string("(?<= / )(\\d+) men(?= / )").search_all(text).map(func(m: RegExMatch) -> int: return int(m.get_string(1)))
	if by_card.size() > 2:
		bound = by_card.slice(2).reduce(func(a: int, b: int) -> int: return a + b, 0)
	_ok("BROUGHT", "his levy is out already, and it is told what the war costs", men >= 40 and not _told("declared").is_empty() and String(_told("declared")[0].text).contains("declares war on"), str(_told("declared")).left(400))
	await _click("stand")
	await _close_cards()
	await _frames(60)
	_ok("HERALD", "answered, he goes home, and has nothing more to say", _wc().messenger.state in ["leaving", ""] and _wc().messenger.last_prompt == "" and _wc().pending().is_empty(), _people())
	await _flagon("sleep")
	await _close_cards()
	await _hours_until(func() -> bool: return not _told("league").is_empty(), 6)
	_ok("BROUGHT", "at the march the league stands in his host", not _told("league").is_empty() and String(_told("league")[0].text).contains("%d men in all" % (men + bound)), "own %d, league %d: %s" % [men, bound, str(_told("league"))])
	var vb := ValleyBattle.of(v)
	await _hours_until(func() -> bool: return not _told("battle").is_empty() or vb.is_active() or not vb.history.is_empty(), 30)
	_ok("BROUGHT", "and the hosts meet: a battle told, or one at his own door", not _told("battle").is_empty() or vb.is_active() or not vb.history.is_empty(), str(_told("battle")).left(300))
	await _quit_journey()
