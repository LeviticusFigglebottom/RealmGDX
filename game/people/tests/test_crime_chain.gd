extends SceneTree
## M2 gate: the crime chain end to end (GAME_PLAN §6 M2 "crime → witness → rumour → guard response", + defeat →
## situation, owner decision 5). Headless:
##   godot --headless --path game --script res://people/tests/test_crime_chain.gd
## 1. 19:00 day 120: the player lifts 5 crowns from Tobble at the long table. Witnesses come from sight lines
##    (facing cones, a pillar occluder, hearing range, PPL_Witness notice roll) via CrimeWitness.
## 2. The Deed lands at the next tick: Event(Deed/Theft) + hops-0 Info rows for victim and witnesses only;
##    witnesses' opinion of the player drops by the canonical judgement; crime barks fire.
## 3. Night: rumours spread hop by hop with named sources; the victim reports to the watch.
## 4. Next morning the guard holds the fact (hops >= 1) and takes an arrest goal; the event is TRACED.
## 5. The guard's conversation is the arrest flow; "resist" -> the Bubble's fight -> Defeat Deed (law) ->
##    a Situation (missing_person/jailed or debt) whose causes are [defeat, theft]. A second run pays the fine.
## 6. The whole chain is deterministic (same state hash twice) and survives snapshot + deltas.
## 7. A guard who took a bribe neither arrests for it nor tells it.

const Seed := preload("res://people/inn_seed.gd")
const E := preload("res://people/people_enums.gd")
const W := preload("res://people/crime_witness.gd")
const Layout := preload("res://people/inn_layout.gd")
const Svc := preload("res://dialogue/dialogue_service.gd")
const Barks := preload("res://dialogue/bark_director.gd")
const U := preload("res://people/tests/t_util.gd")


func _init() -> void:
	var u = U.new("crime_chain")
	var a := _run(u, true, "resist")
	var b := _run(null, false, "resist")
	u.check(a.hash == b.hash, "deterministic: identical state hash on a second run", "%d vs %d" % [a.hash, b.hash])
	u.check(a.delta_ok, "snapshot + per-hour deltas reproduce the live state hash", "")
	var c := _run(u, false, "pay")
	u.check(c.hash != a.hash, "the pay branch diverges from the resist branch", "")
	# 7. Who took coin to see nothing neither arrests for the bribe nor tells it (QA: the sergeant kept ten coppers and
	#    fined the player next morning); PLANTED: with no coin taken the same deed is a crime he acts on.
	var paid := _bribe(10)
	var refused := _bribe(0)
	u.check(paid.holders == 1 and not paid.goal, "7. a guard who took the coin keeps his word", paid)
	u.check(refused.goal, "7. PLANTED: a guard who took nothing does act on it", refused)
	quit(u.finish())


func _bribe(coin: int) -> Dictionary:
	var s = Seed.build()
	var player: int = s.player_join(0, "Aaron Wayfarer", {"location": s.venue, "look_phrase": "a red hood and muddy boots"})
	var guard: int = s.person_by_key(&"rusk")
	s.submit_deed({"kind": "Bribe", "agent": player, "targets": [guard], "place": s.venue, "magnitude": 0.3, "payload": [coin, 0],
		"witnesses": [guard], "attribution": 0, "slot": 0})
	var goal := false
	for _h in 20:
		s.advance_to(s.tick + 60)
		var gl: Dictionary = s.goals.get(guard, {})        # (the scene has a theft of its own that he may act on)
		goal = goal or int(gl.get("target", 0)) == player
	var holders := 0
	for id: int in s.persons:
		for r: Dictionary in s.info_of(id):
			if int(s.event(int(r.event)).get("deed_kind", -1)) == E.deed_kind(&"Bribe") and id != player:
				holders += 1
	return {"goal": goal, "holders": holders}


func _run(u: Variant, verbose: bool, branch: String) -> Dictionary:
	var s = Seed.build()
	var player: int = s.player_join(0, "Aaron Wayfarer", {"location": s.venue, "look_phrase": "a red hood and muddy boots"})
	var keyframe: PackedByteArray = s.snapshot()   # save keyframe; every later change travels as a delta
	s.encode_delta()
	var deltas: Array = []
	var svc = Svc.new(s)
	var barks = Barks.new(s)
	var ok := func(cond: bool, what: String, detail: Variant = "") -> void:
		if u != null:
			u.check(cond, "[%s] %s" % [branch, what], detail)
	s.advance_to(s.tick + 60)                     # 19:00
	deltas.append(s.encode_delta())
	var tobble: int = s.person_by_key(&"tobble")
	var rusk: int = s.person_by_key(&"rusk")
	var harl: int = s.person_by_key(&"harl")
	var seats := Layout.seats()
	var act := Layout.eye_m(seats[&"sleeper"])
	var bard_eye := Layout.eye_m(seats[&"bard"])
	var pillar := AABB((act + bard_eye) * 0.5 - Vector3(0.3, 1.0, 0.3), Vector3(0.6, 2.5, 0.6))
	var obs := Layout.observers(s)
	# The scene needs somebody with his back to the theft and out of hearing. Since the sleeper sits across the long table
	# (InnLayout.MOVED, 18 December) the carter is 3.8 m from him and rightly hears it, so here he stands at the far end of
	# the bar, 6 m off, his back turned.
	for o: Dictionary in obs:
		if int(o.id) == harl:
			var away := ((o.pos as Vector3) - act).normalized()
			o["pos"] = act + away * 6.0
			o["facing"] = away
	var wit: Array = W.witnesses(s, player, tobble, act, obs, W.los_boxes([pillar]))
	var pip: int = s.person_by_key(&"pip")
	if verbose:
		print("observers: ", obs.map(func(o): return s.first_name(int(o.id))), "  witnesses: ", wit.map(func(i): return s.first_name(i)))
	ok.call(wit.size() >= 1, "someone saw the theft", wit.size())
	ok.call(not (rusk in wit), "the guard (away on patrol) is not a witness")
	ok.call(not (pip in wit), "the bard behind the pillar (> hearing range) is not a witness")
	ok.call(not (harl in wit), "the carter facing away at the bar is not a witness")
	var omni: Array = W.witnesses(s, player, tobble, act, obs, Callable(), "omniscient")
	ok.call(omni.size() > wit.size(), "omniscient mode sees more than realistic", "%d > %d" % [omni.size(), wit.size()])
	var before_op: Dictionary = {}
	for w in wit:
		before_op[w] = s.opinion(w, player)
	var deed := W.deed("Theft", player, [tobble], s.venue, 0.6, wit, 2 if wit.size() > 0 else 0, [5, 0], 0, "purse")
	s.submit_deed(deed)
	barks.on_deed(deed)
	var hearers := [{"id": player, "pos": act}]
	var speakers := {}
	for o in obs:
		speakers[int(o.id)] = o.pos
	for i in 40:
		barks.update(0.1, hearers, speakers)
	var crime_barks: Array = barks.log.filter(func(l): return l.kind == "crime")
	ok.call(crime_barks.size() >= 2, "witnesses and victim shout (crime barks)", crime_barks.map(func(l): return "%s: %s" % [s.first_name(int(l.speaker)), l.text]))
	s.advance_ticks(1)
	deltas.append(s.encode_delta())
	var ev_id := 0
	for id in s.events_since(0, {"kind": "Deed"}, 999):
		var ev: Dictionary = s.event(id)
		if int(ev.deed_kind) == E.deed_kind(&"Theft") and int(ev.actors[0][0]) == player:
			ev_id = id
	ok.call(ev_id != 0, "the Theft Deed became an Event at the next tick")
	var ev: Dictionary = s.event(ev_id)
	ok.call((int(ev.flags) & E.E_PLAYER_INVOLVED) != 0 and (int(ev.flags) & E.E_WITNESSED) != 0, "event flags PLAYER_INVOLVED|WITNESSED", ev.flags)
	ok.call(int(s.persons[tobble].wealth) < 8 * E.FX_ONE, "the victim's purse is lighter", s.persons[tobble].wealth / E.FX_ONE)
	var day0_holders := []
	for id in s.persons.keys():
		if not s.info_row(id, ev_id).is_empty():
			day0_holders.append(id)
	ok.call(not s.info_row(tobble, ev_id).is_empty() and int(s.info_row(tobble, ev_id).hops) == 0, "the victim remembers it (hops 0)")
	var all_w := true
	for w in wit:
		all_w = all_w and int(s.info_row(w, ev_id).get("hops", -1)) == 0
	ok.call(all_w, "every witness holds a hops-0 memory")
	ok.call(s.info_row(rusk, ev_id).is_empty(), "the guard does not know yet")
	var dropped := true
	for w in wit:
		dropped = dropped and s.opinion(w, player) < int(before_op[w])
	ok.call(dropped, "witnesses think less of the player (canonical judgement)", wit.map(func(w): return s.opinion(w, player)))
	# Night passes: hourly table talk, then the 03:00 reports and mingling.
	var next_morning: int = (s.day_of(s.tick) + 1) * 1440 + 9 * 60
	while s.tick < next_morning:
		s.advance_ticks(60)
		deltas.append(s.encode_delta())
	var spread: Array = []
	for id in s.persons.keys():
		var r: Dictionary = s.info_row(id, ev_id)
		if not r.is_empty() and not (id in day0_holders):
			spread.append(id)
	ok.call(spread.size() >= 2, "the rumour reached people who did not see it", spread.map(func(i): return "%s(h%d,src %s)" % [s.first_name(i), s.info_row(i, ev_id).hops, s.first_name(int(s.info_row(i, ev_id).source))]))
	var named := true
	for i in spread:
		named = named and int(s.info_row(i, ev_id).source) != 0 and int(s.info_row(i, ev_id).hops) >= 1
	ok.call(named, "second-hand rows carry hops >= 1 and a named source")
	var rr: Dictionary = s.info_row(rusk, ev_id)
	ok.call(not rr.is_empty() and int(rr.hops) >= 1, "the guard heard of it by morning", rr)
	var goal: Dictionary = s.goals_of(rusk)
	ok.call(StringName(goal.get("goal", "")) == &"arrest" and int(goal.get("target", 0)) == player and int(goal.get("cause", 0)) == ev_id,
		"guard response: Rusk takes an arrest goal on the player for the theft", goal)
	ok.call((int(s.event(ev_id).flags) & E.E_TRACED) != 0, "the crime is now TRACED")
	# The guard's conversation is the arrest flow.
	var r1: Dictionary = svc.choose(player, rusk, "open")
	s.advance_ticks(1)
	deltas.append(s.encode_delta())
	if verbose:
		for l in r1.lines:
			print("  Rusk: ", l.text)
		print("  menu: ", r1.menu.map(func(m): return m.id))
	ok.call(r1.menu.map(func(m): return m.id).has("arrest:resist") and r1.lines.size() >= 1, "Rusk opens with the arrest", r1.lines.map(func(l): return l.text))
	var r2: Dictionary = svc.choose(player, rusk, "arrest:" + branch)
	if verbose:
		for l in r2.lines:
			print("  Rusk: ", l.text)
	if branch == "resist":
		ok.call(r2.outcome == "combat", "resisting hands over to the Bubble's fight", r2.outcome)
		# The Bubble resolves the brawl: the player goes down. Its DeedResolver submits Defeat (victor kind law).
		var dd := W.deed("Defeat", rusk, [player], s.venue, 0.5, Layout.observers(s).map(func(o): return int(o.id)), 2, [0, 0], 0, "law")
		s.submit_deed(dd)
		s.advance_ticks(1)
		deltas.append(s.encode_delta())
		var sits: Array = s.open_situations().filter(func(x): return player in x.subjects)
		ok.call(sits.size() == 1, "defeat became a Situation about the player", sits)
		if sits.size() == 1:
			var st: Dictionary = sits[0]
			var kind: StringName = E.SITUATION_KINDS[int(st.kind)]
			ok.call(kind in [&"missing_person", &"debt"], "law outcome kind (captured -> missing_person, or debt)", kind)
			var dev: Dictionary = s.event(int(st.causes[0]))
			ok.call(int(dev.deed_kind) == E.deed_kind(&"Defeat") and int(st.causes[1]) == ev_id, "situation causes = [defeat, theft]", st.causes)
			if kind == &"missing_person":
				ok.call((int(s.persons[player].flags) & E.P_CAPTIVE) != 0, "the player wakes in the cells (CAPTIVE)")
			var chain: Array = s.why(int(st.event), 4).map(func(e): return E.EVENT_KINDS[int(e.kind)])
			if verbose:
				print("  why(): ", chain, "  situation: ", kind, " subkind ", s.token(int(st.subkind)))
		ok.call(s.goals_of(rusk).is_empty(), "the guard's goal is done")
	else:
		ok.call(r2.outcome == "fined", "paying the fine", r2.outcome)
		s.advance_ticks(1)
		deltas.append(s.encode_delta())
		ok.call(s.goals_of(rusk).is_empty(), "the fine closes the arrest goal")
		var judged := false
		for id in s.events_since(ev_id, {"kind": "Judgement"}, 10):
			judged = judged or int(s.event(id).causes[0]) == ev_id
		ok.call(judged, "a Judgement event cites the theft")
		ok.call(s.open_situations().filter(func(x): return player in x.subjects).is_empty(), "no Situation for a paid fine")
	# A fresh store from the keyframe + every delta reproduces the live hash (MULTIPLAYER_READY rule 6).
	var rep = load("res://people/person_store.gd").new()
	rep.load_snapshot(keyframe)
	for d in deltas:
		rep.apply_delta(d)
	var delta_ok: bool = rep.state_hash() == s.state_hash()
	if verbose:
		print("  keyframe + %d deltas -> hash %d (live %d)" % [deltas.size(), rep.state_hash(), s.state_hash()])
	return {"hash": s.state_hash(), "delta_ok": delta_ok}
