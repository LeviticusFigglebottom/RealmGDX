extends "res://scenes/valley/n/tests/test_n_week_e2e.gd"
## Lane N (docs/cloud/n/reach/hands.md): hired hands, lived with. New Journey, Needs: full; E at the bench, the strip and
## the hand, the cards' buttons, nights at the Flagon. Code places the hero, fills his purse, and opens the siege.
##   HD01 BENCH    without land the bench has nothing for him; with a strip up to three neighbours say what they are like
##   HD02 HIRE     one is taken on by a button; he is a person of the town, somebody's kin, and stands at the strip by day
##   HD03 WORK     he feeds, turns, sows and waters without the player: the crop comes in and lies in the shed
##   HD04 WAGE     on the seventh day it is told; the button pays the sum it says
##   HD05 SAVE     F5 and F9 bring the hands back as they were
##   HD06 TAKE     what is put by goes into the pack by the strip's card, once
##   HD07 COUNT    a light-fingered hand: counting shows what is missing; docked, the wage is less and he minds
##   HD08 RAID     a siege: the hand asks; told to stay in he is never hurt; sent out he is, sooner or later, and the
##                 matron halves the wound; his opinion of the player rises
##   HD09 LEFT     unpaid he goes, the town's kin think worse of the player, and the cousin will not come
##   WK06 ERRORS   0 script errors
## Planted (N_HANDS_PLANT=idle): the day's work is never called: HD03 must go red.
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/n/tests/test_n_hands_e2e.gd


func _rec() -> Dictionary:
	return land.hands.rec_of(v.local_slot)


func _coin(cp: int) -> void:
	v.session.surfaces.credit_coin(v.local_slot, cp)
	v.session.purse.reconcile(v.local_slot)


func _opinion(key: String) -> int:
	return int((v.session.deeds.store as Object).call(&"opinion", land._asker_id(key), v.session.deeds.person_of(v.local_slot)))


func _key(kc: Key) -> void:
	for down: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(3)


func _until(h: float) -> void:
	for _i in 24:
		if hour() >= h and hour() < 20.0:
			return
		ValleyRest.of(v).wait(60)
		await _frames(1)


## Speaks with a hand: at his work when he stands there, else at the bench. True with his card open.
func _speak(key: String) -> bool:
	land.hands.sync()
	if land.places.has("hand:" + key):
		return await open("hand:" + key)
	if not await open("hiring"):
		return false
	return not (await _go("hand:" + key)).is_empty()


func _go(id: String) -> Dictionary:
	if not offered(id):
		return {}
	land._card.choice_selected.emit(id)
	await _frames(2)
	return {"ok": true}


func _night(cp: int = 40) -> void:
	_coin(cp)                              # code: the night's money, this is no test of the purse
	await sleep()


func _run() -> void:
	print("test_n_hands_e2e: hired hands")
	var j := await _boot("hands")
	if v == null:
		_ok("BOOT", "New Journey reaches the valley", false)
		quit(1)
		return
	var sl := v.local_slot
	if OS.get_environment("N_HANDS_PLANT") == "idle":
		v.session.livelihoods.before_day = Callable()
	_coin(600)
	await sleep()
	await open("hiring")
	var bare := String(land.card_spec(sl, "hiring")["body"])
	var none := not land.card_choices.any(func(c: Dictionary) -> bool: return String(c["id"]).begins_with("hire:"))
	await leave()
	await trade("field", "rent")
	await trade("pen", "buy:hen")
	await trade("pen", "buy:hen")
	await trade("pen", "buy:goat")
	if hour() >= 11.0:
		await _night()
	await open("hiring")
	var hires := land.card_choices.filter(func(c: Dictionary) -> bool: return String(c["id"]).begins_with("hire:land:"))
	var body := String(land.card_spec(sl, "hiring")["body"])
	var key := String((hires[0] as Dictionary)["id"]).get_slice(":", 2) if not hires.is_empty() else ""
	for c: Dictionary in hires:                # one whose hands are honest, so the shed's count is plain here
		var k := String(c["id"]).get_slice(":", 2)
		if ValleyHands.trait_of(ValleyHands.person_row(k)["traits"], &"honest") > 30.0:
			key = k
	_ok("HD01", "nothing for a man without land; with a strip up to three say what they are like and what they ask", none and bare != "" and hires.size() >= 1 and hires.size() <= 3 and hires.all(func(c: Dictionary) -> bool: return body.contains(String(ValleyHands.person_row(String(c["id"]).get_slice(":", 2))["says"]))), "%s\n%s" % [bare, body])
	if key == "":
		_ok("HD02", "somebody can be hired", false)
		quit(1)
		return
	var hired := await pick("hire:land:" + key)
	await leave()
	var kin := String(ValleyHands.person_row(key)["kin"])
	var st: Object = v.session.deeds.store
	var pid := land._asker_id(key)
	await _night()
	await _until(8.0)
	land.hands.sync()
	var stood := land.places.has("hand:" + key)
	var spoke := await _speak(key)
	var ids := land.card_choices.map(func(c: Dictionary) -> String: return String(c["id"]))
	await leave()
	_ok("HD02", "taken on; kin to somebody of the town; by day he stands at the strip and E speaks with him", bool(hired.get("ok", false)) and pid != 0 and (int(st.call(&"bonds", pid, land._asker_id(kin))) & 1) == 1 and stood and spoke and ids.has("send_off:" + key), "%s of %s: %s" % [key, kin, str(ids)])

	# The week: the player only sleeps. The hand's own card says what he did.
	var told_due := false
	var stages: Array[String] = []
	var had_shed := 0
	for _d in 20:
		await _night()
		var h := land.hands.hand(sl, key)
		if h.is_empty():
			break
		stages.append("%s/%d" % [",".join(h.get("did", [])), ValleyHands.shed_count(_rec())])
		had_shed = maxi(had_shed, int((_rec()["shed"] as Dictionary).get("grain", 0)))
		if int(h["since"]) == 7 and not told_due:
			told_due = land.hands.log_lines.any(func(x: String) -> bool: return x.contains(land.hands.full_name(key)) and x.contains("due"))
			await _until(8.0)
			var before := purse()
			_coin(100)
			before = purse()
			var owes := ValleyHands.owed(h)
			await _speak(key)
			var paid := await pick("pay:" + key)
			await leave()
			_ok("HD04", "on the seventh day it is told, and the button pays the sum it says", told_due and bool(paid.get("ok", false)) and before - purse() == owes and ValleyHands.owed(h) == 0 and owes >= int(h["wage"]), "%d paid, wage %d" % [owes, int(h["wage"])])
		if had_shed > 0:
			break
	_ok("HD03", "with nobody else touching it the strip is turned, sown, watered and cut, and the beasts are fed", had_shed > 0 and " ".join(stages).contains("feed"), "grain put by %d; %s" % [had_shed, str(stages)])

	var h0 := land.hands.hand(sl, key).duplicate()
	var shed0: Dictionary = (_rec()["shed"] as Dictionary).duplicate()
	await _until(8.0)
	await _key(KEY_F5)
	await _frames(20)
	(_rec()["list"] as Array).clear()
	(_rec()["shed"] as Dictionary).clear()
	await _key(KEY_F9)
	await _frames(60)
	land = ValleyLand.of(v)
	n = ValleyNeeds.of(v)
	var h1 := land.hands.hand(sl, key)
	_ok("HD05", "F5 and F9 bring the hand and the shed back", not h1.is_empty() and int(h1["mood"]) == int(h0["mood"]) and int(h1["since"]) == int(h0["since"]) and (_rec()["shed"] as Dictionary) == shed0 and v.session.livelihoods.before_day.is_valid(), "%s | %s" % [str(h1), str(_rec()["shed"])])

	var g0 := goods()
	await open("field")
	var said := String((land.card_choices[0] as Dictionary)["text"]) if not land.card_choices.is_empty() else ""
	var took := await pick("shed")
	var again := offered("shed")
	await leave()
	var g1 := goods()
	_ok("HD06", "what is put by goes into the pack, once", bool(took.get("ok", false)) and not again and shed0.keys().all(func(g: String) -> bool: return int(g1.get(g, 0)) - int(g0.get(g, 0)) == int(shed0[g])), "%s: %s -> %s" % [said, str(g0), str(g1)])

	# Pell, whom one should count after: spoken for by code, so that he is on the bench.
	_rec()["vouched"]["hand_pell"] = key
	if land.hands.hand(sl, "hand_pell").is_empty():
		if hour() >= 11.0:
			await _night()
		await open("hiring")
		await pick("hire:land:hand_pell")
		await leave()
	var p := land.hands.hand(sl, "hand_pell")
	for _d2 in 12:
		if p.is_empty() or int(p["taken"]) > 0:
			break
		_rec()["shed"]["grain"] = 6            # code: something lies in the shed, and nobody waits for his wage
		h1["since"] = 0
		await _night()
	await _until(8.0)
	_rec()["shed"]["grain"] = 6
	await _speak("hand_pell")
	var cnt := await pick("count:hand_pell")
	var due0 := ValleyHands.owed(p) if not p.is_empty() else 0
	var mood0 := int(p.get("mood", 0))
	var dock := await pick("dock:hand_pell")
	await leave()
	_ok("HD07", "counting shows what is missing; docked, the wage is less and he minds it", int(cnt.get("short", 0)) > 0 and bool(dock.get("ok", false)) and ValleyHands.owed(p) < due0 and int(p["mood"]) < mood0 and int(p["taken"]) == 0, "%s | owed %d -> %d, mood %d -> %d" % [String(cnt.get("line", "")), due0, ValleyHands.owed(p), mood0, int(p.get("mood", 0))])

	# A siege: raiders about the fields.
	var sid := int(v.session.active_settlement_id)
	var row := ValleySiege.town_row(v.session, sid)
	var other := 0
	for r_v: Dictionary in v.session.chronicle.call(&"get_realms"):
		if int(r_v["id"]) != int(row.get("owner", 0)):
			other = int(r_v["id"])
			break
	ValleySiege.of(v).begin(v.session, sid, 0, other, int(row.get("owner", 0)), Vector2(1.0, 0.0), true)
	await _frames(4)
	await _night()
	var asked := land.hands.log_lines.any(func(x: String) -> bool: return x.contains("armed men"))
	await _until(8.0)
	await _speak(key)
	var kept := await pick("keep_in:" + key)
	await leave()
	var kept_hurt := false
	var hurt_day := -1
	for d3 in 14:
		p["since"] = 0                         # code: Pell's wage is no part of this
		h1["since"] = 0
		p["mood"] = maxi(int(p["mood"]), 50)
		await _night()
		kept_hurt = kept_hurt or int(h1["hurt"]) > 0
		if int(p["hurt"]) > 0:
			hurt_day = d3
			break
	var op0 := _opinion("hand_pell")
	var wound := int(p["hurt"])
	_coin(60)
	await _until(8.0)
	await _speak("hand_pell")
	var tend := await pick("tend:hand_pell")
	var keep := await pick("wage_on:hand_pell")
	await leave()
	_ok("HD08", "he asks; who stays in is not hurt; who goes out is, in the end; the matron halves it and he does not forget", asked and bool(kept.get("ok", false)) and not kept_hurt and hurt_day >= 0 and bool(tend.get("ok", false)) and bool(keep.get("ok", false)) and int(p["hurt"]) <= maxi(1, wound / 2) and _opinion("hand_pell") > op0,
		"hurt after %d nights, %d days, then %d; opinion %d -> %d" % [hurt_day + 1, wound, int(p["hurt"]), op0, _opinion("hand_pell")])
	h1["since"] = 0
	ValleySiege.of(v).lift(v.session)
	await _frames(4)
	await _night()
	var back := int(h1["kept"]) == 0 and land.hands.log_lines.any(func(x: String) -> bool: return x.contains("danger is past"))
	_ok("HD08", "the siege over, he goes back to work of himself", back)

	# Nobody is paid any more.
	var kin0 := _opinion(kin)
	for _d4 in 18:
		if land.hands.hand(sl, key).is_empty():
			break
		await _night()
	var cousin := String(ValleyHands.person_row(key)["cousin"])
	_rec()["vouched"][cousin] = key
	if hour() >= 11.0 or hour() < 6.0:
		await _night()
	await open("hiring")
	var no := await pick("hire:land:" + cousin)
	await leave()
	_ok("HD09", "unpaid he goes; his kin think worse of the player; the cousin will not come", land.hands.hand(sl, key).is_empty() and _opinion(kin) < kin0 and (cousin == "" or (not bool(no.get("ok", true)) and String(no.get("line", "")) != "")), "%s's opinion %d -> %d; %s: %s" % [kin, kin0, _opinion(kin), cousin, String(no.get("line", ""))])
	print("  told: %s" % " | ".join(land.hands.log_lines))
	_ok("WK06", "0 script errors", trap.count == 0, "\n".join(trap.lines))
	print("test_n_hands_e2e: %d passed, %d failed" % [_passed, _failed])
	await LJ.finish(self, j)
	quit(_failed)
