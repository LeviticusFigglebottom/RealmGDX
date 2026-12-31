extends "res://tests/playtest3/test_town_dead.gd"
## Who has the law on his side when a blade is drawn in the street (QA AUDIT_13, rows 1, 8 and 10).
##   TW1  struck down by the watch after a killing he is taken: judged, he pays, he comes to behind the gate; saved and loaded he is still there
##   TW2  PLANTED: he wakes to a brawl's outcome and walks away
##   TW3  a sergeant who lies on the ground arrests nobody; he gets up and does it standing
##   TW4  PLANTED: the arrest is asked from the ground
##   TW5  a sergeant struck down with nobody else about reports it himself when he gets up
##   TW6  who argues in the street is struck as anybody is, and the quarrel lets go of them; PLANTED: nothing at all
##   TW7  a life is not bought off: the guard's card shows the fine shut, the road patrol's settling leaves the charge standing, going
##        quietly is the court, the coin, half of it to whoever stood nearest to the dead, and the cell. PLANTED: he pays and walks on
##   TW8  a killing denied before the assize, as a player does it: at the stone, by the key and the card; those who saw it are believed, he is
##        outlawed, serves the longest term, is let out, nobody comes for him, he walks to a stall and buys. PLANTED: it stands for ever
## Run: "$GODOT" --headless --path game --script res://tests/playtest3/test_taken_by_the_watch.gd


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "taken_by_the_watch")
	v = j.get("v")
	if not bool(j.ok):
		ok("TW0", false, "the journey opens", j.get("error"))
		quit(1)
		return
	await _physics(20)
	v.action_quick_save(true)
	await _physics(10)
	if "part=denied" in OS.get_cmdline_user_args():       # that part alone, for whoever mends it
		for planted: bool in [true, false]:
			await _fresh()
			await _denied(planted)
		print("DENIED: %d failed" % fails)
		quit(1 if fails > 0 else 0)
		return
	await _fresh()
	await _felled(false)
	await _fresh()
	await _felled(true)
	for planted: bool in [false, true]:
		await _fresh()
		await _on_the_ground(planted)
	await _fresh()
	await _his_own_word()
	await _fresh()
	await _quarrel()
	await _fresh()
	await _not_bought()
	for planted: bool in [true, false]:
		await _fresh()
		await _denied(planted)
	ValleyLaw.planted_outlaw_for_good = false
	LJ.finish(self, j)
	print("TAKEN BY THE WATCH: %d failed" % fails)
	quit(1 if fails > 0 else 0)


func _fresh() -> void:
	ValleyLawLife.of(v).close_card()          # (as a player must: F9 waits while a page is open)
	v._deeds_presenter().close_card()
	v.action_quick_load()
	await _physics(260)
	tf = v.town_fighters()
	res = v.ai_director.residents
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
	_blade()
	await _physics(6)


func _blade() -> void:
	v.action_equip_weapon_in_slot(1, "arming_sword")
	v.action_select_weapon_slot(1)


func _guard() -> ValleyResidents.Agent:
	for a: ValleyResidents.Agent in res.agents:
		if tf._is_guard(a) and a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and not a.hidden_as_duelist:
			return a
	return null


func _behind_the_gate() -> bool:
	var pl := ValleyLawLife.of(v).places(v)
	var p := v.player_actor.global_position
	return ValleyLaw.of(v.session).serving(0) and Vector2(p.x - (pl.cell as Vector3).x, p.z - (pl.cell as Vector3).z).length() < 3.0


func _felled(planted: bool) -> void:
	var id := "TW2" if planted else "TW1"
	var a := _agent(["dain_copper", "tobble", "orin_forge", "vela_loom", "wendel_marsh"])
	var g := _guard()
	if a == null or g == null:
		ok(id, false, "a townsman and a guard are out of doors", [a != null, g != null])
		return
	var stood := a.pos + Vector3(3.0, 0.0, 0.0)
	g.pos = stood
	var down := await _fell(a)
	await _physics(60)
	await _answered()
	for _i in 5:                          # HARNESS: who stands and fights is met first, by the rule; they are put back six steps, and the cut is for the one who lies there
		for x: Dictionary in tf.rows.values():
			if x["a"] != a and bool(x["f"]["aggro"]) and String(x["f"]["state"]) != "floored":
				x["f"]["pos"] = a.pos + Vector3(6.0, 0.0, 0.0)
		await _cuts(a, 1)
	var law := ValleyLaw.of(v.session)
	print("INFO %s dead %s, charges %s, bounty %d, purse %d" % [a.key, not _lives(a.key), law.charges_here(0).map(func(c: Dictionary) -> String: return String(c.kind)), law.bounty(0), law.purse(0)])
	ValleyLawLife.planted_goes_free = planted
	v._deeds_presenter().close_card()
	var purse := law.purse(0)
	var r := tf.row_of(g.key)
	if r.is_empty():
		r = tf._step_in(g)
	r["told"] = true
	r["f"]["pos"] = stood          # where he stood at the first blow (the dead one's own place is their door by now)
	if String(r["f"]["state"]) == "floored":
		ok(id, false, "the guard stands", down)
		return
	for _i in 1800:                       # he fights him, and wins
		await _physics(1)
		if v.player_actor.is_down():
			break
		if not bool(r["f"]["aggro"]):
			tf._turn_on_him(r)
		r["last_at"] = tf._t
		tf._still_s = 0.0
		v.player_actor.vitals.hp = minf(v.player_actor.vitals.hp, 1.0)
	var fell := v.player_actor.is_down()
	for _i in 1500:
		await _physics(1)
		if not v.player_actor.is_down() and v._downed_t < 0.0 and not ValleyPassage.is_running(v):
			break
	await _physics(30)
	var how := {"fell": fell, "woke": v.last_defeat.get("woke", ""), "outcome": v.last_defeat.get("outcome", ""), "sentence_h": law.sentence(0).get("hours", 0) if law.serving(0) else 0, "paid": purse - law.purse(0),
		"card": ValleyLawLife.of(v).card_kind(), "bounty": law.bounty(0)}
	ValleyLawLife.planted_goes_free = false
	if planted:
		ok(id, fell and not _behind_the_gate(), "PLANTED: he wakes and is free", how)
		return
	ok(id, fell and _behind_the_gate() and String(how["card"]) == "verdict", "struck down by the watch after a killing he is judged and wakes behind the gate", how)
	ok(id, int(how["paid"]) > 0, "... and has paid for it", how)
	ValleyLawLife.of(v).close_card()
	await _physics(60)
	ok(id, _behind_the_gate(), "the page put away, he is still there")
	v.action_quick_save(true)
	await _physics(10)
	v.action_quick_load()
	await _physics(260)
	ok(id, _behind_the_gate(), "saved and loaded, he is still there")
	# (the save the others start from is made again: a sentence served)
	tf = v.town_fighters()
	res = v.ai_director.residents
	ValleyLaw.of(v.session).release(0, true)
	v.action_quick_save(true)
	await _physics(10)


func _card() -> bool:
	return v._deeds_presenter().is_card_open() and v._deeds_presenter()._card_kind == "arrest"


## A sergeant struck down before others; the warrant is his.
func _on_the_ground(planted: bool) -> void:
	var id := "TW4" if planted else "TW3"
	var g := _guard()
	if g == null:
		ok(id, false, "a guard is out of doors")
		return
	v._deeds_presenter().planted_floored_arrest = planted
	if not await _fell(g):
		ok(id, false, "the guard is struck down", g.key)
		return
	var law := ValleyLaw.of(v.session)
	var r := tf.row_of(g.key)
	law.inform(0, int(r.get("ev", 0)), tf._pid(g), g.key)
	await _physics(4)                     # (the cry is with the watch now, and goes to another than the one struck: the warrant is put into this one's hand)
	var st: Object = v.session.deeds.store
	var me := int(v.session.deeds.person_of(0))
	for id2: int in (st.goals as Dictionary).keys():
		if int((st.goals[id2] as Dictionary).get("target", 0)) == me:
			st.goals.erase(id2)
			st._touch("goals", id2)
	PeopleSim._apply_goal(st, {"issuer": tf._pid(g), "target": me, "event": int(r.get("ev", 0))})
	var from_the_ground := false
	var standing := false
	for _i in 60 * 75:
		await _physics(1)
		v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
		if tf._warrant_key() != g.key and tf.is_floored(g.key):
			continue
		if _card():
			from_the_ground = tf.is_floored(g.key)
			standing = not from_the_ground
			break
		if tf.is_floored(g.key) and v.player_actor.global_position.distance_to(g.pos) > 2.0:
			LJ.stand(v, g.pos + Vector3(1.4, 0.0, 0.0), g.pos)
	var how := {"warrant": tf._warrant_key(), "guard": g.key, "standing": standing, "from_the_ground": from_the_ground}
	v._deeds_presenter().planted_floored_arrest = false
	if planted:
		ok(id, from_the_ground, "PLANTED: he asks for the fine from where he lies", how)
	else:
		ok(id, standing and not from_the_ground, "who lies on the ground arrests nobody; on his feet again he does", how)
	v._deeds_presenter().close_card()


func _his_own_word() -> void:
	var g := _guard()
	if g == null:
		ok("TW5", false, "a guard is out of doors")
		return
	var spot := g.pos
	for a: ValleyResidents.Agent in res.agents:                 # nobody else about
		if a != g and a.pos.distance_to(spot) < 60.0 and a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]:
			a.phase = ValleyResidents.PH_INDOORS
			a.final_phase = ValleyResidents.PH_INDOORS
	if not await _fell(g):
		ok("TW5", false, "the guard is struck down", g.key)
		return
	var law := ValleyLaw.of(v.session)
	var before := [law.bounty(0), tf._warrant_key()]
	for _i in 60 * 60:
		await _physics(1)
		if not tf.is_floored(g.key) and law.bounty(0) > 0 and tf._warrant_key() == g.key:
			break
	ok("TW5", law.bounty(0) > 0 and tf._warrant_key() == g.key, "struck down with nobody else about, he gets up and it is on the sheet, and the warrant his", [g.key, before, law.bounty(0), tf._warrant_key()])


func _quarrel() -> void:
	var a := _agent(["orin_forge", "dain_copper", "tobble", "vela_loom"])
	if a == null:
		ok("TW6", false, "somebody is out of doors")
		return
	for planted: bool in [true, false]:
		tf.planted_quarrel_shields = planted
		for _i in 6:
			res.external_hold[a.eid] = {"matters": true}
			await _before(a.pos, 1.25)
			await _blow()
			if tf.rows.has(a.eid):
				break
		var r := tf.row_of(a.key)
		if planted:
			ok("TW6", r.is_empty(), "PLANTED: six blows at one who argues, and nothing", a.key)
		else:
			ok("TW6", not r.is_empty() and not (res.external_hold[a.eid] as Dictionary).has("matters"), "one who argues in the street is struck at and answers, the quarrel has let go of them", [a.key, r.get("f", {}).get("state", ""), tf.last_said])
	tf.planted_quarrel_shields = false


func _row(id: String) -> Dictionary:
	for c: Dictionary in (v.hud_orchestrator.interaction_card.get(&"_spec") as Dictionary).get("choices", []):
		if String(c.get("id", "")) == id:
			return c
	return {}


func _not_bought() -> void:
	var a := _agent(["dain_copper", "tobble", "orin_forge", "vela_loom", "wendel_marsh"])
	if a == null:
		ok("TW7", false, "a townsman is out of doors")
		return
	var law := ValleyLaw.of(v.session)
	await _fell(a)
	await _physics(60)
	await _answered()
	for _i in 5:
		for x: Dictionary in tf.rows.values():
			if x["a"] != a and bool(x["f"]["aggro"]) and String(x["f"]["state"]) != "floored":
				x["f"]["pos"] = a.pos + Vector3(6.0, 0.0, 0.0)
		await _cuts(a, 1)
	var dp := v._deeds_presenter()
	for _i in 2400:                              # till one of the watch has the warrant
		v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
		if not (v.session.deeds.arrest_goal(0) as Dictionary).is_empty():
			break
		await _physics(1)
	for r: Dictionary in tf.rows.values():       # the fight is over: he stands with his hands down
		r["f"]["aggro"] = false
	dp.close_card()
	law.pay(0, 1000)
	var kinds: Array = law.charges_here(0).map(func(c: Dictionary) -> String: return String(c.kind))
	if not ("Kill" in kinds) or (v.session.deeds.arrest_goal(0) as Dictionary).is_empty():
		ok("TW7", false, "he is dead, it is on the sheet, and a guard comes for him", [kinds, _lives(a.key)])
		return
	ValleyLaw.planted_life_for_coin = true
	dp.open_arrest()
	ok("TW7", bool(_row("arrest:pay").get("enabled", false)), "PLANTED: the guard takes coin for a life", _row("arrest:pay"))
	dp.close_card()
	ValleyLaw.planted_life_for_coin = false
	dp.open_arrest()
	ok("TW7", not _row("arrest:pay").is_empty() and not bool(_row("arrest:pay").get("enabled", true)) and bool(_row("arrest:jail").get("enabled", false)), "the guard's card shows the fine shut", [_row("arrest:pay").get("hint", ""), _row("arrest:jail").get("hint", "")])
	dp.close_card()
	# Outlawed for it (he denied it, and was not believed), he would never get free of it by coin: the longest term answers it.
	var tr: Object = law.cc(0).trials
	var kept := [(tr.crimes_by_slot.get(0, []) as Array).duplicate(true), int(tr.bounty_by_slot.get(0, 0)), (tr.exiled_factions_by_slot.get(0, []) as Array).duplicate()]
	tr.exiled_factions_by_slot[0] = [ValleyLaw.JURISDICTION]
	tr.bounty_by_slot[0] = int(kept[1]) + 150
	law._answered_in_the_cell(0, law.charges_here(0))
	ok("TW7", law.charges_here(0).is_empty() and law.bounty(0) == 0 and not bool(tr.wanted_by_slot.get(0, true)), "outlawed for a life and the term laid on him: nothing stands against him afterwards", [law.charges_here(0).size(), law.bounty(0)])
	tr.crimes_by_slot[0] = kept[0]
	tr.bounty_by_slot[0] = kept[1]
	tr.exiled_factions_by_slot[0] = kept[2]
	tr.wanted_by_slot[0] = true
	law.settle(0)
	ok("TW7", law.charges_here(0).any(func(c: Dictionary) -> bool: return String(c.kind) == "Kill") and law.bounty(0) > 0, "the road patrol's settling leaves the life on the sheet", law.bounty(0))
	var s: Object = v.session.deeds.store
	var near := TownLives.close_to(s, tf._pid(a))
	var had := int(s.persons[near[0]].wealth) if not near.is_empty() else 0
	var purse := law.purse(0)
	dp.arrest_act("jail")
	var paid := purse - law.purse(0)
	ok("TW7", law.serving(0) and int(law.sentence(0).get("hours", 0)) >= ValleyLaw.SENTENCE_MAX_H / 2 and paid > 0, "he goes quietly: the court, his coin, and the cell", [law.sentence(0).get("hours", 0), paid, law.sentence(0).get("reason", "")])
	ok("TW7", not near.is_empty() and int(s.persons[near[0]].wealth) - had == paid / 2 * E.FX_ONE, "half of it goes to whoever stood nearest to the dead", [near.map(func(id: int) -> String: return s.first_name(id)), paid])
	ok("TW7", law.charges_here(0).is_empty(), "and the matter is answered", law.charges_here(0).size())


func _denied(planted: bool) -> void:
	ValleyLaw.planted_outlaw_for_good = planted
	var law := ValleyLaw.of(v.session)
	var a := _agent(["dain_copper", "tobble", "orin_forge", "vela_loom", "wendel_marsh"])
	if a == null:
		ok("TW8", false, "a townsman is out of doors")
		return
	var k := 0
	for x: ValleyResidents.Agent in res.agents:          # five of the town stand about and see it
		if k < 5 and x != a and x.age != "child" and tf._pid(x) != 0 and not tf._is_guard(x) and x.phase == ValleyResidents.PH_AT and not res.external_hold.has(x.eid):
			x.pos = a.pos + Vector3(sin(k * TAU / 5.0), 0.0, cos(k * TAU / 5.0)) * 4.5
			x.yaw = atan2(a.pos.x - x.pos.x, a.pos.z - x.pos.z)
			k += 1
	await _physics(10)
	await _fell(a)
	await _physics(60)
	for _i in 5:
		for x: Dictionary in tf.rows.values():
			if x["a"] != a and bool(x["f"]["aggro"]) and String(x["f"]["state"]) != "floored":
				x["f"]["pos"] = a.pos + Vector3(6.0, 0.0, 0.0)
		await _cuts(a, 1)
	v._deeds_presenter().close_card()
	v.session.surfaces.credit_coin(0, 1500)
	v.session.deeds.reconcile_purse(0)
	var life := ValleyLawLife.of(v)
	var court: Vector3 = life.places(v)["court"]
	for r: Dictionary in tf.rows.values():
		r["f"]["aggro"] = false
	await _before(court, 1.2)
	v._deeds_presenter().close_card()
	await _physics(4)
	await LJ.press(self, v, &"interact")
	await _physics(6)
	var ids := LJ.card_ids(v)
	print("INFO at the stone: %s, the card %s, %s" % [LJ.prompt(v), ids, life.last_spec.get("facts", [])])
	if _lives(a.key) or not LJ.press_card(v, "plead_not_guilty"):
		ok("TW8", false, "he is dead, and it can be denied at the stone", [_lives(a.key), ids])
		return
	await _physics(20)
	var tr: Object = law.cc(0).trials
	var past: Array = tr.trial_history_by_slot.get(0, [])
	var said := String(past.back()["verdict"]) if not past.is_empty() else ""
	print("INFO the bench: %s %s" % [said, past.back()["scores"] if not past.is_empty() else {}])
	ok("TW8", said == "exiled_outlaw", "denied, and those who saw it are believed: outlawed", said)
	if planted:
		ok("TW8", not law.charges_here(0).is_empty() and law.bounty(0) > 0 and law.past_fining(0), "PLANTED: outlawed, it stands against him, and no coin takes it off", [law.charges_here(0).size(), law.bounty(0)])
		return
	ok("TW8", _behind_the_gate() and int(law.sentence(0).get("hours", 0)) == ValleyLaw.SENTENCE_MAX_H, "he serves the longest term", law.sentence(0).get("hours", 0))
	life.close_card()
	await _physics(10)
	await LJ.press(self, v, &"interact")
	await _physics(6)
	var cell := LJ.card_ids(v)
	ok("TW8", LJ.press_card(v, "wait_out"), "in the cell the key sits it out", cell)
	for _i in 2400:
		await _physics(1)
		if not law.serving(0):
			break
	await _physics(60)
	ok("TW8", not law.serving(0) and not _behind_the_gate() and law.charges_here(0).is_empty() and law.bounty(0) == 0, "let out, nothing stands against him", [law.serving(0), law.charges_here(0).size(), law.bounty(0)])
	ValleyOrientation.pass_minutes(v, posmod(11 * 60 - FlagonDoor.valley_minute_of_day(v), 1440))
	await _physics(600)
	ok("TW8", (v.session.deeds.arrest_goal(0) as Dictionary).is_empty(), "nobody of the watch comes for him", v.session.deeds.arrest_goal(0))
	v._deeds_presenter().close_card()
	var from := v.player_actor.global_position
	var got := await _buys()
	ok("TW8", got and v.player_actor.global_position.distance_to(from) > 3.0, "he walks to a stall and buys a measure of grain", [got, snappedf(v.player_actor.global_position.distance_to(from), 0.1), law.purse(0), LJ.card_ids(v)])


## Walks to a kept stall, the key, the card's own row.
func _buys() -> bool:
	var dp := v._deeds_presenter()
	for _try in 20:
		for i in int(res.places.anchor_count("market", "stall_front")):
			var front: Vector3 = dp.stall_front_at(i, v.player_actor.global_position.y)
			var keeper: int = ValleyPeople.stall_keeper_near(v.session.deeds.ensure(), dp.observers(), front, ValleyDeedsPresenter.STALL_REACH_M)
			if keeper == 0:
				continue
			var kp := front
			for o: Dictionary in dp.observers():
				if int(o.id) == keeper:
					kp = o.pos
			await LJ.walk_to(self, v, front + (Vector3(kp.x, front.y, kp.z) - front) * 0.35, 0.0)
			LJ.face(v, kp)
			await _physics(2)
			await LJ.press(self, v, &"interact")
			await _physics(6)
			if "buy_grain" in LJ.card_ids(v):
				var had: int = v.session.surfaces.goods_of(0, &"grain")
				LJ.press_card(v, "buy_grain")
				await _physics(4)
				dp.close_card()
				return v.session.surfaces.goods_of(0, &"grain") == had + 1
			dp.close_card()
		await _physics(60)
	return false
