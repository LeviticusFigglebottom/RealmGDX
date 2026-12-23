extends SceneTree
## WS5 gate: the crime chain in the valley (GAME_PLAN M2 "crime -> witness -> rumour -> guard response", OPENING
## "next game day"), through the live session API (ValleySession + ValleyDeeds, the market stall card's path).
##   1. 11:00: the player lifts coin from a stall-keeper in Belorgard's square. Witnesses come from the residents'
##      schedule by facing cone, hearing and the notice roll (CrimeWitness); the keeper is the victim, not a witness.
##   2. The Theft lands at once: an Event (PLAYER_INVOLVED | WITNESSED), hops-0 memories for victim and witnesses,
##      witnesses think less of the player (DeedJudge), crime barks are queued.
##   3. Night: rumours reach people who did not see it, second-hand (hops >= 1) with a named source.
##   4. By the next morning the watch holds the fact and takes an arrest goal; the event is TRACED.
##   5. The arrest conversation opens with the guard; paying the fine closes the goal with a Judgement.
##   6. Killing the crag's outlaw captain is no crime: the watch hears it from the player, nobody comes to arrest.
##   7. Deterministic: the same run twice gives the same people hash.
##   godot --headless --path game --script res://scenes/valley/tests/test_valley_crime_chain.gd

const U := preload("res://people/tests/t_util.gd")
const E := preload("res://people/people_enums.gd")
const Judge := preload("res://people/deed_judge.gd")


func _initialize() -> void:
	var u = U.new("valley_crime_chain")
	var a := _theft_run(u, true)
	var b := _theft_run(null, false)
	u.check(int(a.get("hash", 0)) != 0 and int(a.get("hash", 0)) == int(b.get("hash", -1)), "deterministic: the same theft run twice gives the same people hash", [a.get("hash"), b.get("hash")])
	_outlaw_run(u)
	quit(u.finish())


func _boot() -> ValleySession:
	var s := ValleySession.new()
	var r := s.boot({"seed": 1, "player_slots": [0]})
	return s if bool(r.get("ok", false)) else null


func _theft_run(u: Variant, verbose: bool) -> Dictionary:
	var ok := func(cond: bool, what: String, detail: Variant = "") -> void:
		if u != null:
			u.check(cond, what, detail)
	var s := _boot()
	ok.call(s != null, "the valley session boots")
	if s == null:
		return {}
	var dl: ValleyDeeds = s.deeds
	var pid := dl.join_slot(0, "Aaron Wayfarer", "a red hood")
	dl.advance_to_hour(11)
	var table := ResidentScheduleTable.new(1, true)
	var places := BelorgardPlaces.new()
	places.setup(null)
	var obs := ValleyPeople.observers_from_schedule(dl.store, table, places, dl.chronicle_tick() % 1440, false)
	var keeper_o: Dictionary = {}
	for o: Dictionary in obs:
		if String(o.key) == "vela_loom":
			keeper_o = o
	ok.call(not keeper_o.is_empty(), "Vela Ashcombe keeps her stall at 11:00 (the schedule table)")
	if keeper_o.is_empty():
		return {}
	var at: Vector3 = (keeper_o.pos as Vector3) + (keeper_o.facing as Vector3) * 1.0
	at.y = 1.0
	var victim := int(keeper_o.id)
	var guards: Array = []
	for k in ["torwald_reed", "garren_pike", "lyra_fenwick"]:
		guards.append(dl.person_by_key(k))
	var before_op := {}
	for o: Dictionary in obs:
		before_op[int(o.id)] = int(dl.store.opinion(int(o.id), pid))
	var coin_before := int(s.surfaces.player_state(0).coin)
	var rec := dl.steal_from_stall(0, at, obs)
	var wit: Array = rec.get("witnesses", [])
	if verbose:
		print("observers: ", obs.map(func(o): return String(o.key)), "  witnesses: ", wit.map(func(i): return dl.store.display_name(int(i))))
	ok.call(bool(rec.get("ok", false)) and int(rec.get("victim", 0)) == victim, "the stall theft is recorded against the stall-keeper", rec.get("error", ""))
	ok.call(not wit.is_empty(), "someone in the square saw it (CrimeWitness)", wit.size())
	ok.call(not (victim in wit) and not (pid in wit), "neither the victim nor the thief counts as a witness")
	ok.call(int(s.surfaces.player_state(0).coin) > coin_before, "the coin is in the player's purse", [coin_before, s.surfaces.player_state(0).coin])
	var ev_id := int(rec.get("event", 0))
	var ev: Dictionary = dl.store.event(ev_id)
	ok.call(not ev.is_empty() and int(ev.deed_kind) == E.deed_kind(&"Theft"), "the Theft is an Event in Belorgard's store")
	ok.call((int(ev.get("flags", 0)) & E.E_PLAYER_INVOLVED) != 0 and (int(ev.get("flags", 0)) & E.E_WITNESSED) != 0, "event flags PLAYER_INVOLVED | WITNESSED", ev.get("flags", 0))
	var all_w := true
	var judged_ok := true
	var any_drop := false
	for w in wit:
		all_w = all_w and int(dl.store.info_row(int(w), ev_id).get("hops", -1)) == 0
		var dop := int(dl.store.opinion(int(w), pid)) - int(before_op.get(int(w), 0))
		var j := Judge.judge(dl.store, int(w), ev)
		judged_ok = judged_ok and (signi(dop) == signi(j) or j == 0)
		any_drop = any_drop or dop < 0
	ok.call(all_w and int(dl.store.info_row(victim, ev_id).get("hops", -1)) == 0, "victim and every witness hold a hops-0 memory")
	ok.call(judged_ok and any_drop, "each witness's opinion of the player moves with their own judgement (DeedJudge), and honest folk think less of it",
		wit.map(func(w): return "%s %d (J %d)" % [dl.store.first_name(int(w)), dl.store.opinion(int(w), pid), Judge.judge(dl.store, int(w), ev)]))
	var guard_knew_at_once := false
	for g in guards:
		guard_knew_at_once = guard_knew_at_once or (not dl.store.info_row(int(g), ev_id).is_empty() and not (int(g) in wit))
	ok.call(not guard_knew_at_once, "the watch does not know yet (unless a guard saw it)")
	var crime_barks := 0
	for q: Dictionary in dl.barks._queue:
		if String(q.get("kind", "")) == "crime":
			crime_barks += 1
	ok.call(crime_barks >= 1, "crime barks are queued for the victim and the witnesses", crime_barks)
	var day0 := []
	for id in dl.store.persons.keys():
		if not dl.store.info_row(int(id), ev_id).is_empty():
			day0.append(int(id))
	# Night passes; the next morning.
	dl.advance_to_hour(9)
	var spread: Array = []
	var named := true
	for id in dl.store.persons.keys():
		var r: Dictionary = dl.store.info_row(int(id), ev_id)
		if not r.is_empty() and not (int(id) in day0):
			spread.append(int(id))
			named = named and int(r.hops) >= 1 and int(r.source) != 0
	if verbose:
		print("spread: ", spread.map(func(i): return "%s(h%d, from %s)" % [dl.store.first_name(i), dl.store.info_row(i, ev_id).hops, dl.store.first_name(int(dl.store.info_row(i, ev_id).source))]))
	ok.call(spread.size() >= 2, "the rumour reached people who did not see it", spread.size())
	ok.call(named, "second-hand rows carry hops >= 1 and a named source")
	var goal := dl.arrest_goal(0)
	ok.call(not goal.is_empty() and int(goal.cause) == ev_id, "guard response: the watch takes an arrest goal on the player for the theft", goal)
	ok.call((int(dl.store.event(ev_id).flags) & E.E_TRACED) != 0, "the crime is now TRACED")
	if goal.is_empty():
		return {"hash": int(dl.store.state_hash())}
	var g_row: Dictionary = dl.store.info_row(int(goal.guard), ev_id)
	ok.call(not g_row.is_empty() and int(g_row.hops) >= 1, "%s heard it second-hand" % String(goal.guard_name), g_row)
	var r1 := dl.arrest_choice(0, "open")
	if verbose:
		print("  %s: %s" % [goal.guard_name, " / ".join(r1.get("lines", []))])
	ok.call(bool(r1.get("ok", false)) and (r1.menu as Array).map(func(m): return String(m.id)).has("arrest:pay"), "the guard opens with the arrest (pay / jail / resist)", r1.get("menu", []))
	var r2 := dl.arrest_choice(0, "pay")
	ok.call(String(r2.get("outcome", "")) == "fined", "paying the fine", r2.get("outcome", ""))
	dl.advance_minutes(5)
	ok.call(dl.arrest_goal(0).is_empty(), "the fine closes the arrest goal")
	var judged := false
	for id in dl.store.events_since(ev_id, {"kind": "Judgement"}, 16):
		judged = judged or int(dl.store.event(int(id)).causes[0]) == ev_id
	ok.call(judged, "a Judgement event cites the theft")
	return {"hash": int(dl.store.state_hash())}


func _outlaw_run(u: Variant) -> void:
	var s := _boot()
	if s == null:
		u.check(false, "the valley session boots (outlaw run)")
		return
	var dl: ValleyDeeds = s.deeds
	dl.join_slot(0)
	dl.advance_to_hour(16)
	var rec := dl.bandit_slain(0, ValleyDeeds.CAPTAIN_KEY, Vector3(-60.0, 1.0, -120.0), [])
	u.check(bool(rec.get("ok", false)) and bool(rec.get("chronicle_ok", false)), "the crag captain's death is a Kill deed and the Chronicle's DEED_KILL_BANDIT_CAPTAIN")
	var ev_id := int(rec.get("event", 0))
	# QA audit 4: the player was told the man he had just killed "knows your face", and that the watch would hear of it.
	var pres := ValleyDeedsPresenter.new()
	var host := _PresenterHost.new()
	host.session = s
	pres.valley = host
	u.check(pres.where_you_stand(rec) == "", "no word of the watch after an outlaw's fall", pres.where_you_stand(rec))
	var flags := int(dl.store.persons[int(rec.victim)].flags)
	var pay: Array = dl.store.events[ev_id].payload
	var pay1: Variant = pay[1]
	dl.store.persons[int(rec.victim)].flags = flags & ~E.P_OUTLAW
	pay[1] = int(pay1) & ~E.DF_SELF_DEFENCE
	var planted := pres.where_you_stand(rec)
	u.check(planted != "" and not planted.contains("knows your face"), "PLANTED: the same blow on an honest man is a crime, and still the dead name nobody", planted)
	dl.store.persons[int(rec.victim)].flags = flags
	pay[1] = pay1
	pres.free()
	host.free()
	var tw := dl.person_by_key("torwald_reed")
	var row: Dictionary = dl.store.info_row(tw, ev_id)
	u.check(not row.is_empty() and int(row.hops) == 1 and int(row.source) == dl.person_of(0), "Captain Torwald hears it from the player (hops 1, named source)", row)
	u.check(int(dl.store.opinion(tw, dl.person_of(0))) > 0, "the watch captain thinks better of the player for it", dl.store.opinion(tw, dl.person_of(0)))
	dl.advance_to_hour(10)
	dl.advance_to_hour(10)
	u.check(dl.arrest_goal(0).is_empty(), "killing an outlaw brings no arrest (two nights on)")
	var heard := 0
	for h: Dictionary in dl.second_hand_holders(0):
		heard += 1
	u.check(heard >= 2, "word of the captain's death goes round the town", heard)
	u.check(bool(s.get_structure_state(0).get("bandits_cleared", false)), "the road is marked clear of raiders")


class _PresenterHost extends Node:
	var session: ValleySession = null
