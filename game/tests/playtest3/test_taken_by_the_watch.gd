extends "res://tests/playtest3/test_town_dead.gd"
## Who has the law on his side when a blade is drawn in the street (QA AUDIT_13, rows 1, 8 and 10).
##   TW1  struck down by the watch after a killing he is taken: judged, he pays, he comes to behind the gate; saved and loaded he is still there
##   TW2  PLANTED: he wakes to a brawl's outcome and walks away
##   TW3  a sergeant who lies on the ground arrests nobody; he gets up and does it standing
##   TW4  PLANTED: the arrest is asked from the ground
##   TW5  a sergeant struck down with nobody else about reports it himself when he gets up
##   TW6  who argues in the street is struck as anybody is, and the quarrel lets go of them; PLANTED: nothing at all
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
	LJ.finish(self, j)
	print("TAKEN BY THE WATCH: %d failed" % fails)
	quit(1 if fails > 0 else 0)


func _fresh() -> void:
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
