extends "res://tests/life/test_life_friends.gd"
## Betrayal, earned and warned of (docs/cloud/x/companions.md; ledger P19), twice in one journey from New Journey, by the real
## keys, the cards' buttons and the talk's rows. STAGED: the days that pass (the valley's one way of passing time); as in
## test_life_lock_purse, that whose pocket is tried stays where he stands while he is crept up on; and that nobody makes a
## wish meanwhile (FA5 to FA7 have those).
##   BT0  Sister Maren, honest, walks with him
##   BT1  three purses lifted by night with her beside him; she says each time what she thinks of it
##   BT2  the first sign the next day: her own words, a plain notice, a line and two answers on her card; she is still there
##   BT3  F5 and F9 keep what stands between them
##   BT4  the second sign a day later, plainer; still she is there, and still it could be mended
##   BT5  the night after she goes to the captain: a true charge, of a purse he did lift, with her as its witness; the watch
##        comes for it and he can answer it
##   BT6  two days later she stands in the square again: he speaks with her, lets it lie, and may ask her again
##   BT7  Vespera, who despises charity, is given three gifts to look at: she turns; he has it out with her, and no night
##        brings anything; said once, it is not to be said again
##   BT8  two gifts more: both signs again, the second from Bram's mouth, who names her
##   BT9  in the night she goes with a quarter of his purse, no more than the cap, and it is written in his journal
##   BT10 met again she hands back half, once; let lie, she may be asked again
##   BT11 PLANTED FAULT: with the signs left out she turns unwarned, and the rule of two signs on two days is red
##   CR12 zero script errors, zero orphan nodes
##   godot --headless --path game --script res://tests/life/test_life_betrayal.gd

const NUN := "comp_maren"
const SOLDIER := "comp_bram"


func _heart() -> ValleyCompanionHeart:
	return _life().heart


## Every turn was shown twice before, on two days, both before the night it came.
func _warned() -> bool:
	var signs := {}
	for e: Dictionary in _heart().events:
		var cid := String(e["cid"])
		match String(e["kind"]):
			"sign":
				if int(e["n"]) == 1:
					signs[cid] = [int(e["day"])]
				elif signs.has(cid) and int(e["day"]) > int(signs[cid][-1]):
					(signs[cid] as Array).append(int(e["day"]))
			"turned":
				if (signs.get(cid, []) as Array).size() < 2:
					return false
				signs.erase(cid)
	return true


func _no_wishes() -> void:
	_cp().heart(slot, true)["wish_from"] = _today() + 1000


func _stage(cid: String) -> int:
	return _heart().stage(_cp().get_companion(slot, cid))


## Waits (up to a few seconds of play) until `cid` shows sign `n`.
func _sign(cid: String, n: int) -> bool:
	for _i in 40:
		if _stage(cid) >= n or _cp().get_companion(slot, cid).is_empty():
			break
		await _frames(10)
	return _stage(cid) == n


func _join(cid: String) -> bool:
	await _esc()
	var a := _life().candidate_body(cid)
	if a == null:
		return false
	await LJ.walk_to(self, v, a.global_position, 1.3)
	await _key(&"interact")
	await _press_card("join")
	await _esc()
	return not _cp().get_companion(slot, cid).is_empty()


func _lift_unseen(tried: Dictionary) -> Dictionary:
	for _round in 12:
		for a: ValleyResidents.Agent in _res().agents:
			if tried.has(a.key) or a.phase != ValleyResidents.PH_AT or a.age == "child" or v.session.deeds.store.person_by_key(StringName(a.key)) == 0:
				continue
			_res().external_hold[a.eid] = true
			Input.action_press(&"crouch")
			await _frames(12)
			await LJ.walk_to(self, v, a.pos - Vector3(sin(a.yaw), 0.0, cos(a.yaw)) * 1.3, 0.0)
			LJ.face(v, a.pos)
			await _frames(40)                                  # till she has come up and gone low
			var dl: ValleyDeeds = v.session.deeds
			var eyes := CrimeWitness.witnesses(dl.store, dl.person_of(slot), 0, v.player_actor.global_position, dp().observers(), dp()._los)
			var made := false
			if "[@steal]" in v.interact_prompt() and eyes.is_empty():
				var seq := dl.next_seq()
				await _key(&"steal")
				for id: String in LJ.card_ids(v):
					if id == "lift:purse" or (id.begins_with("lift:") and not "lift:purse" in LJ.card_ids(v)):
						await _press_card(id)
						break
				tried[a.key] = true
				made = dl.next_seq() > seq
			Input.action_release(&"crouch")
			_res().external_hold.erase(a.eid)
			await _esc()
			await _frames(10)
			if made:
				return dl.log[-1]
		ValleyLawLife.pass_minutes(v, 10)
		await _frames(40)
	return {}


func _grain(n: int) -> int:
	for _t in 8:
		if v.session.surfaces.goods_of(slot, &"grain") >= n:
			break
		var st := await _manned_stall(func(_r: Dictionary) -> float: return 1.0)
		if st.is_empty() or _t >= 3:                      # nobody at the stalls yet, or nothing left there: a while later
			print("  no grain yet at %02d:%02d (stall %s, price %d, purse %d)" % [posmod(tick(), 1440) / 60, posmod(tick(), 60), str(st.get("i", -1)), v.session.surfaces.buy_price_for(slot, &"grain"), purse()])
			ValleyLawLife.pass_minutes(v, 40)
			await _frames(40)
			if st.is_empty():
				continue
		var kp: Vector3 = st.front
		for o: Dictionary in st.obs:
			if int(o.id) == int(st.keeper):
				kp = o.pos
		await LJ.walk_to(self, v, st.front + (Vector3(kp.x, st.front.y, kp.z) - st.front) * 0.35, 0.0)
		LJ.face(v, kp)
		await _frames(1)
		var said := LJ.prompt(v)
		await _key(&"interact")
		var ids := LJ.card_ids(v)
		if not await _press_card("buy_grain"):
			# Somebody stood nearer than the counter (whoever walks with him, a passer-by with a word): he lets it go and steps back.
			print("  no grain at stall %d: prompt '%s', card %s '%s', left %d" % [int(st.i), said, str(ids), _card_facts().left(160), ValleyLand.of(v).day_stock_left("grain")])
		await _esc()
	return v.session.surfaces.goods_of(slot, &"grain")


## One measure bought and given, `n` times: each a gift of its own, before whoever walks with him.
func _gifts(n: int) -> int:
	var given := 0
	for _i in n:
		if await _grain(1) < 1:
			break
		await LJ.walk_to(self, v, ValleyDeeds.GRANARY_POS, 2.0)
		await _key(&"interact")
		if await _press_card("deliver"):
			given += 1
		await _esc()
	return given


## The watch comes with its card: he pays, or sits it out.
func _answer_watch() -> String:
	for _i in 700:
		if "arrest:pay" in LJ.card_ids(v):
			var facts := _card_facts()
			if not LJ.press_card(v, "arrest:pay"):
				LJ.press_card(v, "arrest:jail")
			await _frames(6)
			if "wait_out" in LJ.card_ids(v):
				await _press_card("wait_out")
			await _esc()
			return facts
		await _frames(1)
	return ""


func _live() -> void:
	v.set_live_weather("clear")
	await _maren()
	await _vesperas()


func _maren() -> void:
	var dl: ValleyDeeds = v.session.deeds
	_gate("BT0", await _join(NUN), "Sister Maren walks with him")
	_no_wishes()

	await _hour(20.75)
	var tried := {}
	var lifted: Array = []
	var n1 := _life().spoken.size()
	var a1 := _app(NUN)
	for _i in 6:
		if int((_cp().get_companion(slot, NUN).get("grudge", {}) as Dictionary).get("n", 0)) >= 3:
			break
		var rec := await _lift_unseen(tried)
		if rec.is_empty():
			break
		lifted.append(int(rec["event"]))
	await _put_off_seen()
	var said := _life().spoken.slice(n1).filter(func(e: Dictionary) -> bool: return String(e["cid"]) == NUN and String(e["kind"]) in ["reaction", "warning_bark"]).size()
	_gate("BT1", lifted.size() >= 3 and said >= 3 and _app(NUN) <= -20 and _heart().unsaid(v, _cp(), slot, NUN) in lifted, "three purses, and three times she says what she thinks",
		"%d lifted, approval %d -> %d, unsaid %d" % [lifted.size(), a1, _app(NUN), _heart().unsaid(v, _cp(), slot, NUN)])

	await _next_day(9.0)
	var n2 := _life().spoken.size()
	var s1 := await _sign(NUN, 1)
	var spec := await _open(NUN)
	var ids := LJ.card_ids(v)
	await _esc()
	print("  sign 1: %s" % str(_life().spoken.slice(maxi(0, n2 - 3)).map(func(e: Dictionary) -> String: return String(e["line"]))))
	_gate("BT2", s1 and _told(0, "turning against you") and _facts(spec).has("Between you") and "grudge_talk" in ids and "grudge_gift" in ids, "the first sign, and what can be done about it is on her card",
		"%s | %s" % [str(_facts(spec).get("Between you", "")), str(ids)])

	var g3 := JSON.stringify(_cp().get_companion(slot, NUN).get("grudge", {}))
	var saw3 := JSON.stringify(_cp().heart(slot).get("saw", {}))
	await _key(&"quick_save")
	await _frames(10)
	_cp().note_member(slot, NUN, "grudge", {})
	await _key(&"quick_load")
	await _frames(60)
	await _esc()
	dl = v.session.deeds
	_gate("BT3", JSON.stringify(_cp().get_companion(slot, NUN).get("grudge", {})) == g3 and JSON.stringify(_cp().heart(slot).get("saw", {})) == saw3, "F5 and F9 keep it", g3)

	await _next_day(9.0)
	var s2 := await _sign(NUN, 2)
	var f4 := String(_facts(await _open(NUN)).get("Between you", ""))
	await _esc()
	_gate("BT4", s2 and _told(0, "could still be mended today") and "watch house" in f4, "the second sign a day later, and she is still there", f4)

	var pid5 := ValleyWarBand.of(v).member_person(slot, ValleyWarBand.of(v).band().member(slot, NUN))
	var b5 := law().bounty(slot)
	await _hour(3.0)
	await _frames(30)
	var turned: Dictionary = {}
	for e: Dictionary in _heart().events:
		if String(e["kind"]) == "turned" and String(e["cid"]) == NUN:
			turned = e
	var sheet := law().open_charges(slot)
	var ev5 := int((sheet[0] as Dictionary)["ev"]) if not sheet.is_empty() else 0
	var true_one := ev5 in lifted and String((sheet[0] as Dictionary)["kind"]) == "Pickpocket" and not (dl.store.info_row(pid5, ev5) as Dictionary).is_empty()
	var words5 := _told(0, "went to the captain of the watch")
	var facts5 := ""
	for _i in 5:                                 # by night the captain sleeps: he comes when he is up
		facts5 = await _answer_watch()
		if facts5 != "":
			break
		ValleyLawLife.pass_minutes(v, 120)
		await _frames(40)
	_gate("BT5", not turned.is_empty() and _cp().get_companion(slot, NUN).is_empty() and _life()._body_actor(v, slot, NUN) == null and sheet.size() == 1 and true_one
		and law().bounty(slot) == 0 and b5 == 0 and words5 and facts5 != "" and law().open_charges(slot).is_empty(), "in the night she goes to the captain with what she truly saw; the watch comes, and he answers it",
		"%s | sheet %s | card '%s'" % [str(turned), str(sheet), facts5.left(120)])

	await _next_day(10.0)
	var early := _life().candidate_body(NUN) != null
	await _next_day(10.0)
	await _next_day(10.0)
	var a6 := _life().candidate_body(NUN)
	var prompt := ""
	var ids6 := PackedStringArray()
	if a6 != null:
		await LJ.walk_to(self, v, a6.global_position, 1.3)
		prompt = LJ.prompt(v)
		await _key(&"interact")
		ids6 = LJ.card_ids(v)
		await _press_card("met_forgive")
	var after := LJ.card_ids(v)
	await _esc()
	_gate("BT6", not early and a6 != null and "Speak with" in prompt and "met_forgive" in ids6 and not "met_back" in ids6 and "join" in after and _told(0, "could be asked along again"),
		"some days later she is met again; he lets it lie and may ask her again", "%s | %s -> %s" % [prompt, str(ids6), str(after)])


## What somebody did see that evening is answered at once, so that only what nobody saw is left.
func _put_off_seen() -> void:
	if not law().open_charges(slot).is_empty():
		law().answer_charges(slot, law().open_charges(slot))
		await _frames(4)
	await _esc()


func _vesperas() -> void:
	var dl: ValleyDeeds = v.session.deeds
	await _next_day(10.0)
	var sk := ValleyLife.of(v).provider("skills")
	await LJ.walk_to(self, v, sk.call(&"trainer_pos", v), 1.4)
	await _key(&"interact")
	for c: String in LJ.card_ids(v):
		if c.begins_with("lesson_") and LJ.press_card(v, c):
			break
	await _frames(4)
	await _esc()
	law().pay(slot, maxi(0, 200 - purse()))                   # STAGED: some days' work, for grain, a lesson and something to steal
	var both := await _join(SOLDIER)
	both = await _vespera() and both
	_no_wishes()
	var a7 := _app(THIEF)
	var g7 := await _gifts(3)
	var s7 := await _sign(THIEF, 1)
	var from := _today()
	await _open(THIEF)
	var pressed := await _press_card("grudge_talk")
	await _esc()
	var calm := _stage(THIEF) == 0
	await _next_day(3.0)
	await _next_day(9.0)
	_gate("BT7", both and g7 == 3 and s7 and pressed and calm and _told(0, "mended between you and Vespera") and not _cp().get_companion(slot, THIEF).is_empty() and _stage(THIEF) == 0,
		"she turns on three gifts; had out with her, two nights bring nothing", "joined %s, gifts %d, approval %d -> %d, days %d" % [both, g7, a7, _app(THIEF), _today() - from])

	var n8 := _life().spoken.size()
	var g8 := await _gifts(2)
	var s8 := await _sign(THIEF, 1)
	await _open(THIEF)
	var shut := "grudge_talk" in LJ.card_ids(v) and not LJ.press_card(v, "grudge_talk")
	await _esc()
	await _next_day(9.0)
	var s8b := await _sign(THIEF, 2)
	var hint := _spoken(0, SOLDIER, ["hint"])
	_gate("BT8", g8 == 2 and s8 and shut and s8b and "Vespera" in hint, "she turns again; sorry is not said twice; the next day Bram names her", "gifts %d, sign %s, shut %s, second %s '%s' | %s" % [g8, s8, shut, s8b, hint, str(_heart().events)])

	var p9 := purse()
	await _hour(3.0)
	await _frames(30)
	var want := clampi(p9 / ValleyFriends.num("grudge", "share"), 0, ValleyFriends.num("grudge", "take_max"))
	_gate("BT9", _cp().get_companion(slot, THIEF).is_empty() and want > 0 and p9 - purse() == want and _told(0, "from your purse and went") and _life()._body_actor(v, slot, THIEF) == null
		and "Vespera the Cutpurse turned on you" in var_to_str(v.session.surfaces._players[slot]) and _warned(), "in the night she goes with a share of his purse", "%d -> %d" % [p9, purse()])

	for _d in 3:
		await _next_day(10.0)
	var a10 := _life().candidate_body(THIEF)
	var stood := a10 != null                 # (their waiting body is gone once they walk with him)
	var p10 := purse()
	var ids10 := PackedStringArray()
	if a10 != null:
		await LJ.walk_to(self, v, a10.global_position, 1.3)
		await _key(&"interact")
		ids10 = LJ.card_ids(v)
		await _press_card("met_back")
	var got := purse() - p10
	var once := not "met_back" in LJ.card_ids(v)
	await _press_card("met_forgive")
	var again := "join" in LJ.card_ids(v)
	await _press_card("join")
	await _esc()
	_gate("BT10", stood and "met_back" in ids10 and got == want / 2 and once and again and not _cp().get_companion(slot, THIEF).is_empty(), "met again she gives back half, once; let lie, she walks with him again",
		"%s, %d back of %d, once %s, again %s, joined %s" % [str(ids10), got, want, once, again, not _cp().get_companion(slot, THIEF).is_empty()])

	# ---- BT11: the same grudge with the signs left out ----
	_cp().note_member(slot, THIEF, "grudge", {"n": 3})
	_cp().move_approval(slot, THIEF, -40)
	var ok := _warned()
	ValleyCompanionHeart.planted_no_signs = true
	await _frames(60)
	ValleyCompanionHeart.planted_no_signs = false
	_gate("BT11", ok and _cp().get_companion(slot, THIEF).is_empty() and not _warned(), "planted fault: a turn without its signs breaks the rule")
	_heart().events.clear()
	if dl == null:
		return
