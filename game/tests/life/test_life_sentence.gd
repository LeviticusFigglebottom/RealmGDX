extends "res://tests/life/test_life_curfew.gd"
## Cloud X, the night (docs/cloud/x/night.md): a sentence takes somebody away. From New Journey, by keys, card buttons and
## walking; the hours pass by the valley's one way.
## PLANTED for the journey: 60 coppers more in the purse; the thief is a stall keeper (the night's own choice falls on one
## or the next night's does), so that there is a post to be empty.
##   LS0  New Journey boots
##   LS1  a thief met in the dark, the watch called: a watchman comes, takes them by the arm and leads them to the lock-up; the
##        law's one record holds them until the bench sits, and the bench's docket has the case
##   LS2  the reeve hears it in the morning: the stocks (never gaol); the record says what, until when and who judged; the
##        verdict is told, the keeper has the money back
##   LS3  the sentenced kneels in the stocks in person, is not at the stall, and the stall says where, till when, who judged
##        and who stands in
##   LS4  F5 and F9 in the sentence: the same record, the body back in the stocks
##   LS5  PLANTED FAULT: a sentence without effect leaves them at the post
##   LS6  when it has run they are out of the stocks and back at the post
##   LS7  who judged and who told is remembered: the sentenced and the reeve, the sentenced and the player
##   LS8  the reeve's rule: weak word frees, a fine where one can pay, the stocks, never gaol
##   LS9  a save from before (the bench's own rows, no record) is read into the one record
##   LS10 zero script errors, zero orphan nodes
##   godot --headless --path game --script res://tests/life/test_life_sentence.gd

const TAG_S := "life_sentence"


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, TAG_S)
	v = j.get("v")
	if _gate("LS0", bool(j.get("ok", false)) and law() != null and night() != null, "New Journey boots the valley", String(j.get("error", ""))):
		slot = v.local_slot
		await _frames(4)
		law().pay(slot, 60)
		await _live()
	await _end(j, base)


func court() -> ValleyCourt:
	return ValleyCourt.of(v)


func _job(id: int) -> String:
	return String((store().extra.get(id, {}) as Dictionary).get("job", ""))


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _live() -> void:
	var af: Dictionary = {}
	for _i in 4:
		af = await _meet("theft")
		if af.is_empty() or _job(int(af["who"])) in ["merchant", "weaver", "broker", "caravaner"]:
			break
		await _await_step(af, ["end"], 5.0)
	if not _gate("LS1a", not af.is_empty(), "a thief is met"):
		return
	var who := int(af["who"])
	var victim := int(af["victim"])
	var a := _body(who)
	var till := wealth(victim)
	var pid := int(v.session.deeds.person_of(slot))
	var op0 := int(store().opinion(who, pid))
	await _await_step(af, ["carry"], 90.0)
	var coin := int(af["coin"])
	var up := await _step_up(af)
	await _press_card("watch")
	var called := night().last_line
	await _await_step(af, ["led", "flee"], 45.0)
	var led := String(af["step"])
	var held := law().sentence_of(who)
	_gate("LS1", up and led == "led" and String(held.get("what", "")) == ValleyLaw.HELD and int(held.get("until", 0)) % 1440 == 8 * 60 and court().town(court()._sid())["docket"].any(func(c: Dictionary) -> bool: return int(c["accused"]) == who and String(c["source"]) == "report"),
		"the watch is called, comes and takes them; held until the bench sits, the case on its docket", "%s | %s | %s" % [called, led, str(held)])
	var cell: Vector3 = ValleyLawLife.of(v).places(v)["cell"]
	var t0 := Time.get_ticks_msec()
	while ValleyCustody.body_of(v, who) == Vector3.INF and Time.get_ticks_msec() - t0 < 140000:
		await _frames(10)
	_gate("LS1b", _flat(a.pos, cell) < 2.0 and a.kept == &"gaol", "led to the lock-up on their own feet, and there", "%.1f m from it" % _flat(a.pos, cell))

	# ---- LS2: the reeve ----
	await _aside()
	var c2 := purse()
	await _to(8, 20)
	await _frames(40)
	var rec := law().sentence_of(who)
	var line := night().last_line
	_gate("LS2", String(rec.get("what", "")) == ValleyLaw.STOCKS and String(rec.get("judge_name", "")) != "" and int(rec.get("judge_slot", 0)) == -1 and int(rec.get("until", 0)) > now() + 20 * 60
		and String(rec.judge_name) in line and "stocks" in line and purse() > c2 and wealth(victim) >= till + coin - coin,
		"the reeve hears it in the morning and gives the stocks; it is told, with who judged and until when", "%s | %s" % [line, str(rec)])
	if rec.is_empty():
		return

	# ---- LS3: gone from the post, seen in the stocks ----
	await _to(10, 0)
	await _frames(60)
	var stocks: Vector3 = ValleyLordPlaces.find_lord(v).placed["stocks"]["pos"]
	var ins := court().in_stocks()
	var stall := ValleyCustody.stall_line(v)
	var at_stall := _manning(who)
	_gate("LS3", _flat(a.pos, stocks) < 1.0 and a.phase == ValleyResidents.PH_AT and a.pose_kind == &"kneel" and int(ins.get("accused", 0)) == who and court()._prisoner == null and not at_stall,
		"the sentenced kneels in the stocks in person and nowhere else", "%.1f m, %s" % [_flat(a.pos, stocks), a.activity])
	var shop := await _ask_after(a)
	_gate("LS3b", a.speaker in shop and "stocks" in shop and String(rec.judge_name) in shop and ("looks after the work" in shop or "The work waits" in shop) and a.speaker in stall,
		"at the stall one is told where, till when, who judged and who stands in", shop)
	await LJ.walk_to(self, v, ValleyLordPlaces.find_lord(v).placed["stocks"]["use"], 0.0)
	LJ.face(v, stocks)
	await _frames(2)
	print("  at the stocks: '%s'" % LJ.prompt(v))

	# ---- LS4: F5, F9 ----
	await _aside()
	await _key(&"quick_save")
	await _frames(6)
	law().end_sentence_of(who)                  # PLANTED: what the load must bring back
	await _frames(60)
	var freed := ValleyCustody.body_of(v, who) == Vector3.INF
	await _key(&"quick_load")
	await _frames(80)
	var rec4 := law().sentence_of(who)
	a = _body(who)
	_gate("LS4", freed and int(rec4.get("until", 0)) == int(rec.until) and int(rec4.get("judge", 0)) == int(rec.judge) and _flat(a.pos, stocks) < 1.0 and ValleyCustody.in_person(v, who),
		"saved and loaded inside the sentence: the same record, the body in the stocks", str(rec4))

	# ---- LS5: the planted fault ----
	ValleyCustody.planted_no_effect = true
	await _to(11, 0)
	await _frames(60)
	var t5 := Time.get_ticks_msec()
	while not _manning(who) and _flat(a.pos, stocks) < 6.0 and Time.get_ticks_msec() - t5 < 60000:
		await _frames(20)
	var loose := ValleyCustody.body_of(v, who) == Vector3.INF and _flat(a.pos, stocks) > 1.5 and ValleyCustody.stall_line(v) == ""
	ValleyCustody.planted_no_effect = false
	await _frames(60)
	_gate("LS5", loose and _flat(a.pos, stocks) < 1.0, "PLANTED FAULT: a sentence without effect leaves them at large and the stall says nothing; mended, they are back in the stocks", a.activity)

	# ---- LS6: run out ----
	await _to(9, 0)
	await _frames(60)
	var gone := law().sentence_of(who).is_empty()
	await _to(10, 30)
	await _frames(60)
	_gate("LS6", gone and a.kept == &"" and not a.summoned and not ValleyCustody.residents_of(v).external_hold.has(a.eid) and _flat(a.pos, stocks) > 1.5 and ValleyCustody.away_line(v, a.key) == "" and court().in_stocks().is_empty(),
		"when it has run they are out and at their day again", "%s in %s" % [a.activity, a.zone])

	# ---- LS7: remembered ----
	var judge := int(rec.judge)
	_gate("LS7", int(store().opinion(who, judge)) < 0 and int(store().opinion(who, pid)) < op0 and int(store().opinion(victim, pid)) > 0,
		"the sentenced holds it against the reeve and against who told; the keeper is glad of him", "reeve %d, player %d (was %d), keeper %d" % [int(store().opinion(who, judge)), int(store().opinion(who, pid)), op0, int(store().opinion(victim, pid))])

	# ---- LS8: the reeve's rule ----
	var seen := {}
	for proof in range(0, 101, 5):
		for purse_of: int in [0, 200]:
			seen[ValleyNight.reeve_verdict({"proof": proof}, purse_of, 30)] = true
	_gate("LS8", seen.keys().size() == 3 and seen.has("acquit") and seen.has("fine") and seen.has("stocks") and not seen.has("gaol")
		and ValleyNight.reeve_verdict({"proof": 45}, 200, 30) == "acquit" and ValleyNight.reeve_verdict({"proof": 70}, 200, 30) == "fine" and ValleyNight.reeve_verdict({"proof": 70}, 0, 30) == "stocks",
		"the reeve gives freedom, a fine or the stocks, never gaol", str(seen.keys()))

	# ---- LS9: an older save ----
	var towns: Dictionary = ValleyCourt.state_of(v.session)["towns"]
	var t9: Dictionary = towns[str(court()._sid())]
	t9["gaol"] = [{"accused": who, "name": "x", "until": now() + 3000}]
	ValleyCourt.state_of(v.session)["sentences"] = []
	court().town(court()._sid())
	var rec9 := law().sentence_of(who)
	_gate("LS9", String(rec9.get("what", "")) == ValleyLaw.GAOL and court().town(court()._sid())["gaol"].size() == 1, "the bench's own rows of an older save are read into the one record", str(rec9))
	law().end_sentence_of(who)


## Whether `person` stands behind a stall now.
func _manning(person: int) -> bool:
	return dp().observers().any(func(o: Dictionary) -> bool: return int(o.id) == person and ValleyPeople.is_manning(o))


## Round the market's stalls: what is said of `a` there, at the empty post or on the neighbour's card.
func _ask_after(a: ValleyResidents.Agent) -> String:
	var post := ValleyCustody.post_of(v, a)
	var places: Array = []
	if post != Vector2.INF:
		places.append(Vector3(post.x, 0.0, post.y))
	for i in ValleyCustody.residents_of(v).places.anchor_count("market", "stall_front"):
		places.append(dp().stall_front_at(i, 0.0))
	for p: Vector3 in places:
		await _esc()
		await LJ.walk_to(self, v, p, 0.6)
		await _frames(2)
		night().last_line = ""
		await _key(&"interact")
		await _frames(2)
		var said := _card_facts()
		if a.speaker in said:
			await _esc()
			return said
	await _esc()
	return ""
