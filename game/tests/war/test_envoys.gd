extends "res://tests/war/test_war_campaign_journey.gd"
## Cloud U: envoys in peace, from New Journey by buttons, walking, the interact key and clicks. The middling crown of The Old Empire,
## seed 11: at the map table "Send an envoy"; a court's card with its ruler, what he thinks and his men; a gift in coin; refused twice
## in a month, saying when; a pact refused by a cold court or sworn by a warm one; F5/F9; no war on a friend; a friend attacked
## calls, and his attacker is met with him; the pact broken, and remembered.
## Setup by hand (labelled): days pass by the Chronicle where a month must go by; Chronicle.debug_declare_war gives the attacker's order.
## Run: godot --headless --path game --script res://tests/war/test_envoys.gd
## Planted faults: docs/cloud/u/WAR.md ("Envoys").


func _run() -> void:
	print("== envoys in peace ==")
	var only := OS.get_environment("U_ENVOYS_ONLY")                               # "" | envoys | embassy
	if only != "embassy":
		await _journey()
	if only != "envoys":
		await _journey_embassy()
	print("war_campaign_journey: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)


func _court(realm: int) -> Dictionary:
	for k: Dictionary in v.session.directive_desk().courts(v.local_slot):
		if int(k.realm) == realm:
			return k
	return {}


func _wait_card(kind: String) -> String:
	for _i in 120:
		await _frames(1)
		if _wc().card_kind() == kind:
			await _frames(2)
			return _card_text()
	return ""


func _to_court(k: Dictionary) -> String:
	await _table()
	await _click("envoys")
	var list := await _wait_card("envoys")
	await _click("court:%d" % int(k.realm))
	await _frames(12)
	var one := await _wait_card("envoys")
	return one if list != "" else ""


func _journey() -> void:
	if not await _boot("envoys", "middling"):
		_ok("ENVOYS", "New Journey boots the valley", false)
		return
	var courts := v.session.directive_desk().courts(v.local_slot).filter(func(c: Dictionary) -> bool: return not bool(c.at_war))
	_ok("ENVOYS", "there are courts to send to", not courts.is_empty(), str(courts).left(400))
	if courts.is_empty():
		await _quit_journey()
		return
	var k: Dictionary = courts[0]
	var text := await _to_court(k)
	_ok("ENVOYS", "the court's card names its ruler, what he thinks, his men and the gift's price", text.contains(String(k.ruler_name)) and text.contains(EnvoyDesk.regard(int(k.opinion)))
		and text.contains("%d men" % int(k.men)) and text.contains("gifts worth %d" % int(k.gift_cost)), text.left(600))
	var t0 := _treasury()
	await _click("envoy_gift:")
	text = await _wait_card("envoys")
	var now := _court(int(k.realm))
	_ok("GIFT", "the treasury pays, their ruler thinks better of him, and the card says when the next may go", _treasury() == t0 - int(k.gift_cost) and int(now.opinion) > int(k.opinion)
		and not bool(now.gift_ok) and text.contains("still talked of there"), "treasury %d -> %d, opinion %d -> %d: %s" % [t0, _treasury(), int(k.opinion), int(now.opinion), text.left(400)])
	var months := 0
	while not bool(_court(int(k.realm)).pact_ok) and months < 6:                    # SETUP: a month goes by between gifts
		await _close_cards()
		v.session.chronicle.call(&"run_to_tick", int(v.session.chronicle.call(&"get_tick")) + 31 * 1440)
		await _to_court(k)
		await _click("envoy_gift:")
		await _wait_card("envoys")
		months += 1
	_ok("PACT", "no court swears before its ruler thinks as well of him as it asks; gifts enough, and it will", bool(_court(int(k.realm)).pact_ok) and int(_court(int(k.realm)).opinion) >= int(k.wants)
		and (months > 0 or int(k.wants) <= 120), "%d months, %s" % [months, str(_court(int(k.realm)))])
	await _click("envoy_pact:")
	text = await _wait_card("envoys")
	_ok("PACT", "sworn by the click; the card has the way out of it", bool(_court(int(k.realm)).pact) and text.contains("Break the pact"), text.left(300))
	await _close_cards()
	await _press(&"quick_save")
	await _frames(4)
	await _press(&"quick_load")
	await _frames(20)
	_ok("PACT", "after F5/F9 it stands, and no war can be declared on a friend", bool(_court(int(k.realm)).pact)
		and v.session.directive_desk().options(v.local_slot).all(func(o: Dictionary) -> bool: return String(o.id) != "declare_war:%d" % int(k.town) or not bool(o.enabled)))
	# SETUP: a third realm attacks the friend.
	var me := int(_pol().get("faction", 0))
	var foe := 0
	for r: Dictionary in v.session.chronicle.call(&"get_realms"):
		if bool(r.get("alive", false)) and int(r.id) != me and int(r.id) != int(k.realm) and int(r.get("leader", 0)) != 0 and int(r.get("wars", 0)) == 0 \
				and not Array(r.get("pacts", [])).has(int(k.realm)) and not Array(r.get("pacts", [])).has(me) and (foe == 0 or courts.any(func(c: Dictionary) -> bool: return int(c.realm) == int(r.id))):
			foe = int(r.id)
	v.session.chronicle.call(&"debug_declare_war", foe, int(k.realm))
	v.session.chronicle.call(&"run_to_tick", int(v.session.chronicle.call(&"get_tick")) + 2)
	var rider := await _hear_person("call", "Hear the rider")
	_ok("FRIEND", "his rider finds the ruler and is heard by the interact key", bool(rider.ok), String(rider.detail))
	text = String(rider.text)
	_ok("FRIEND", "the friend is attacked and calls on the pact, in numbers", foe != 0 and text.contains("A friend is attacked") and text.contains("the pact you sealed") and text.count(" men") >= 3, text.left(500))
	await _click("declare_war:")
	await _frames(6)
	_ok("FRIEND", "he comes: at war beside his friend, the pact stands", v.session.directive_desk().wars(v.local_slot).any(func(w: Dictionary) -> bool: return int(w.realm) == foe) and bool(_court(int(k.realm)).get("pact", false)),
		str(_told("call_answered")) + str(_told("call_refused")))
	var rb := ValleyBattle.of(v).realm_battle()
	var met := rb.find_meeting(v.local_slot)
	RealmBattle.planted_at_once = true
	var at_once := rb.find_meeting(v.local_slot)
	RealmBattle.planted_at_once = false
	_ok("MUSTER", "before the hour of the march nobody fights, though the hosts muster side by side; planted, they fall on each other at once", met.is_empty() and not ValleyBattle.of(v).is_active() and not at_once.is_empty(), str(at_once))
	await _to_court(k)
	await _click("break_pact:")
	text = await _wait_card("envoys")
	now = _court(int(k.realm))
	_ok("BREAK", "a pact broken is gone, and their ruler does not forgive it", not bool(now.get("pact", true)) and int(now.opinion) < 0 and text.contains("Nothing binds you"), text.left(300))
	await _quit_journey()


## A small crown and its great neighbour: the seasons go by (SETUP: by the Chronicle) until an embassy stands at his court.
func _journey_embassy() -> void:
	if not await _boot("embassy", "beset", WW.crown_where("", "beset", WW.embassy_first, 11, true)):
		_ok("EMBASSY", "New Journey boots the valley", false)
		return
	var desk := v.session.directive_desk()
	var ch: Object = v.session.chronicle
	var days := 0
	while desk.embassies(v.local_slot).is_empty() and days < 900 and int(_pol().get("wars", 0)) == 0:
		ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 1440)
		days += 1
	var asked: Array = desk.embassies(v.local_slot)
	_ok("EMBASSY", "within two years and a half a neighbour's court turns to him by itself", not asked.is_empty(), "after %d days, wars %d" % [days, int(_pol().get("wars", 0))])
	if asked.is_empty():
		await _quit_journey()
		return
	var k: Dictionary = asked[0]
	var came := await _hear_person("embassy", "Hear the envoy")
	_ok("EMBASSY", "the envoy walks in and is heard by the interact key; no card opens before that", bool(came.ok), String(came.detail))
	var text := String(came.text)
	var now: Array = desk.embassies(v.local_slot)          # as it stands when he is heard: hours go by while he walks up, and their levy with them
	if not now.is_empty():
		k = now[0]
	_ok("EMBASSY", "the card says who asks what, both hosts, and until when", text.contains(String(k.ruler_name)) and text.contains("%d men" % int(k.men)) and text.contains("days from now")
		and (text.contains("%d coin" % int(k.coin)) if bool(k.demand) else text.contains("pact")), text.left(700))
	await _click("embassy_later")
	await _press(&"quick_save")
	await _frames(4)
	await _press(&"quick_load")
	await _frames(20)
	_ok("EMBASSY", "let wait, and after F5/F9 he waits still", v.session.directive_desk().embassies(v.local_slot).size() == 1)
	ch = v.session.chronicle
	ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 1441)                       # SETUP: a day
	came = await _hear_person("embassy", "Hear the envoy")
	text = String(came.text)
	_ok("EMBASSY", "he is asked in again a day later", text != "", text.left(200))
	var t0 := _treasury()
	var row: Dictionary = v.session.directive_desk().embassies(v.local_slot)[0]
	if bool(row.demand) and t0 >= int(row.coin):
		await _click("pay_demand:")
		await _frames(6)
		_ok("EMBASSY", "the tribute paid: the coin is gone, the embassy too, and there is peace", _treasury() == t0 - int(row.coin) and v.session.directive_desk().embassies(v.local_slot).is_empty() and int(_pol().get("wars", 0)) == 0,
			"treasury %d -> %d; %s" % [t0, _treasury(), str(_told("embassy_answered"))])
	else:
		await _click("send_home:" if bool(row.demand) else "envoy_pact:")
		await _frames(6)
		_ok("EMBASSY", "his answer is given and the embassy is gone", v.session.directive_desk().embassies(v.local_slot).is_empty(), str(_told("embassy_answered")))
	await _quit_journey()
