extends "res://tests/gauges/rows/e_law_base.gd"
## Rows V123, O18, G155, A33, A36, A37, A38, G042, P10, V128, G053: one thief's month by keys and cards.
##   T1 a theft before witnesses: charged for what it is; T2 the watch comes; T3 he resists and runs: hunted again within the hour, dearer;
##   T4 the bench: who speaks, what he may do; T5 the cell to its end; T6 the hooded man's rows by night; T7 what the witnesses say to his face
##   the same day, by their nature; T8 the same witness on day 7 and day 30.
##   T0 CONTROL (must be so, or T1 means nothing): before the theft nothing is owed and nobody is after him. plant=blind: the witness rule sees
##   nobody (CrimeWitness gets no observers): T1 comes out red.
var witness := 0


func wait_arrest(secs: float) -> float:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		await _frames(5)
		if dp().is_card_open() and ("arrest:pay" in LJ.card_ids(v) or "arrest:jail" in LJ.card_ids(v)):
			return float(Time.get_ticks_msec() - t0) / 1000.0
	return -1.0


func key_of(pid: int) -> String:
	for o: Dictionary in dp().observers():
		if int(o.id) == pid:
			return String(o.key)
	return _talk()._resident_key(pid)


func nature(pid: int) -> String:
	var t: Array = v.session.deeds.store.persons[pid].traits
	return "bold %d kind %d honest %d greedy %d pious? %s" % [int(t[0]), int(t[1]), int(t[2]), int(t[3]), str(t.slice(4))]


func say_deeds(pid: int, when_: String) -> String:
	var k := key_of(pid)
	if not await speak(k):
		say("%s: %s (%s) could not be spoken with" % [when_, v.session.deeds.store.first_name(pid), k])
		await _esc()
		return ""
	var open_ := _said()
	var ids := menu_ids()
	var d := await ask("topic:your_deeds")
	var w := await ask("topic:why")
	say("%s: %s (%s): opens '%s' | deeds '%s' | why '%s' | rows %s" % [when_, v.session.deeds.store.first_name(pid), nature(pid), open_, d, w, str(ids)])
	await _esc()
	return open_ + " // " + d + " // " + w


func play() -> void:
	law().pay(slot, 400)      # HARNESS: 400 coppers more in the purse, so that every fine can be paid
	await to_hour(9.0)
	_gate("T0", law().bounty(slot) == 0 and v.session.deeds.arrest_goal(slot).is_empty(), "CONTROL: before the theft nothing is owed", _charges())
	var rec := {}
	var tried := {}
	for _i in 14:
		var st := await _manned_stall(func(r: Dictionary) -> float: return -1.0 if tried.has(int(r.i)) else float(_near(r, 12.0)), 40.0)
		if st.is_empty():
			tried.clear()
			await pass_min(20)
			continue
		tried[int(st.i)] = true
		if String(opt.get("plant", "")) == "blind":
			v.session.deeds.eyes[slot] = func() -> Dictionary: return {"pos": v.player_actor.global_position, "observers": [], "los": Callable()}
		rec = await _steal_at(st)
		say("theft at stall %d: %s | %s" % [int(st.i), str(rec).left(420), new_toasts()])
		if not (rec.get("witnesses", []) as Array).is_empty() and bool(rec.get("identified", false)):
			break
		if law().bounty(slot) > 0:
			break
	var ws: Array = rec.get("witnesses", [])
	var b1 := law().bounty(slot)
	_gate("T1", not ws.is_empty() and b1 > 0 and "Theft" in _kinds(), "a theft before witnesses is charged as a theft", "witnesses %s, owed %d, %s" % [str(ws.map(func(i: int) -> String: return v.session.deeds.store.first_name(i))), b1, _charges()])
	var t2 := await wait_arrest(240.0)
	say("after %.0f s the card: %s | %s" % [t2, card(), new_toasts()])
	_gate("T2", t2 >= 0.0, "the watch comes to him and names the charge", "%.0f s" % t2)
	if t2 >= 0.0:
		var h0 := hp()
		var ids := LJ.card_ids(v)
		await _press_card("arrest:resist")
		await _frames(30)
		var b2 := law().bounty(slot)
		say("he resists (%s): owed %d -> %d, health %d -> %d, %s | %s" % [str(ids), b1, b2, h0, hp(), _charges(), new_toasts()])
		var g0 := p.fine_tick()
		var from := v.player_actor.global_position
		await LJ.walk_to(self, v, from + Vector3(-30, 0, 26), 0.0)
		var t3 := await wait_arrest(200.0)
		if t3 < 0.0:
			await _esc()
			await LJ.walk_to(self, v, Vector3(-6, 0, -18), 0.0)
			t3 = await wait_arrest(120.0)
		say("the second time after %d min of the clock (%.0f s): %s | %s" % [p.fine_tick() - g0, t3, card(), new_toasts()])
		_gate("T3", t3 >= 0.0 and b2 > b1, "he walks off and the watch meets him again within the hour, dearer than before", "%d -> %d, %d min" % [b1, b2, p.fine_tick() - g0])
	await _esc()
	# the bench, before the watch has him again
	var pl := ValleyLawLife.of(v).places(v)
	say("the law's places: %s" % str(pl).left(500))
	var court: Vector3 = pl.get("court", Vector3.INF)
	if court != Vector3.INF:
		await LJ.walk_to(self, v, court, 0.6)
		await _frames(20)
		say("before the bench the words are '%s'" % LJ.prompt(v))
		await _key(&"interact")
		await _frames(6)
		say("the bench: %s" % card())
		var had := LJ.card_ids(v).has("plead_not_guilty")
		if had:
			await _press_card("plead_not_guilty")
			say("he pleads not guilty: %s | %s" % [card(), new_toasts()])
			await _press_card("plead_guilty")
			say("then: %s | %s" % [card(), new_toasts()])
			await _press_card("leave")
		_gate("T4", had, "the bench hears him", _charges())
	await _esc()
	if not law().serving(slot):
		say("not in the cell after the bench: owed %d, purse %d" % [law().bounty(slot), purse()])
		await to_hour(10.0)
		var st5 := await _manned_stall(func(r: Dictionary) -> float: return float(_near(r, 12.0)), 60.0)
		for _k in 6:
			if law().bounty(slot) > 0 or st5.is_empty():
				break
			say("a second theft: %s" % str(await _steal_at(st5)).left(200))
			await _esc()
			st5 = await _manned_stall(func(r: Dictionary) -> float: return float(_near(r, 12.0)), 60.0)
		if await wait_arrest(200.0) >= 0.0:
			say("taken again: %s" % card())
			await _press_card("arrest:jail")
			await _frames(8)
	if law().serving(slot):
		var sn := law().sentence(slot)
		var sk0 := str(v.session.progression.weapon_skills.get_all_skills(slot)).hash() if v.session.progression != null else 0
		var t5 := tick()
		say("in the cell: %s, %s" % [str(sn).left(260), v.player_actor.global_position])
		await LJ.walk_to(self, v, pl.cell, 0.0)
		await _key(&"interact")
		await _frames(4)
		say("the cell's card: %s" % card())
		await _press_card("wait_out")
		await _frames(30)
		say("out: serving %s, %d min on, skills changed: %s, owed %d | %s" % [law().serving(slot), tick() - t5, (str(v.session.progression.weapon_skills.get_all_skills(slot)).hash() if v.session.progression != null else 0) != sk0, law().bounty(slot), new_toasts()])
		_gate("T5", not law().serving(slot) and tick() - t5 >= int(sn.get("hours", 0)) * 60 - 61, "the sentence is sat out and the gate opens", str(sn.get("hours", 0)))
	await _esc()
	# what they say to his face the same day
	await to_hour(10.5)
	var n7 := 0
	for w: int in ws.slice(0, 4):
		n7 += int((await say_deeds(w, "after the theft")) != "")
	if ws.size() > 0:
		witness = ws[0]
	var others: Array = dp().observers().filter(func(o: Dictionary) -> bool: return String(o.get("age", "adult")) != "child" and not ws.has(int(o.id)))
	for o: Dictionary in others.slice(0, 5):
		n7 += int((await say_deeds(int(o.id), "one who was not there")) != "")
	_gate("T7", n7 >= 2, "at least two people speak of him to his face", str(n7))
	# the hooded man
	await to_hour(23.5)
	pl = ValleyLawLife.of(v).places(v)
	await LJ.walk_to(self, v, pl.get("fence", Vector3.ZERO), 1.0)
	await _frames(20)
	say("behind the tavern: '%s'" % LJ.prompt(v))
	await _key(&"interact")
	await _frames(6)
	say("the hooded man: %s" % card())
	_gate("T6", LJ.card_ids(v).size() > 1, "the hooded man answers by night", str(LJ.card_ids(v)))
	await _esc()
	# a week, a month
	if witness != 0:
		for d: Array in [[6, "day 7"], [23, "day 30"]]:
			for _i in int(d[0]):
				await pass_min(1440)
			await to_hour(10.5)
			for w: int in ws.slice(0, 3):
				await say_deeds(w, String(d[1]))
