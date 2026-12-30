extends "res://tests/life/test_life_curfew.gd"
## Cloud X, the night (docs/cloud/x/night.md): the night's thief, reported and caught, is a case for the bench of justice, and
## the law's one record carries what a townsman is sentenced to. From New Journey as somebody with a seat on the bench (the
## town's own judge: "live as someone who is already here"), by keys, card buttons and walking.
## Where the body is kept, the empty post and the town's own reeve are the people lane's (claude/people-bearing); here their
## source is proved: the record, its end, who judged.
## PLANTED for the journey: 60 coppers more in the purse.
##   BOOT New Journey, with a seat on the bench
##   LS1  a thief met in the dark, the watch called: a watchman comes, takes them by the arm and leads them to the lock-up; the
##        record holds them until the bench opens, and the bench's docket has the case with what was taken
##   LS1c they stay behind the lock-up's door while the record holds them, and the watchman walks away, he does not vanish
##   LS2  E at the bench by day, the case, the stocks: the record says what, until when and who judged; the bench's own rows
##        read the same; the keeper has his money back
##   LS3  the sentenced holds it against who judged and told, and so do his people
##   LS4  F5 and F9 inside the sentence bring the same record back; PLANTED FAULT: without it (the record wiped, as if it were
##        not saved) the stocks stand empty
##   LS5  a save from before (the bench's own rows, no record) is read into the record, once
##   LS6  let out at the stocks, the record is closed; run out, it is over by itself
##   LS7  a theft nobody told of is no case; told of, it is
##   LS8  PLANTED a curfew: who he is is an answer for the watch
##   CR12 zero script errors, zero orphan nodes
##   godot --headless --path game --script res://tests/life/test_life_sentence.gd


## New Journey as the first of the town's people who has a seat (its ruler's house).
func _journey() -> Dictionary:
	var tmp := OS.get_user_data_dir().path_join("life_tmp_life_sentence")
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher: RealmLauncher = LJ.FD.make_launcher(self, tmp, "life_sentence")
	await _frames(3)
	var menu := launcher.menu_node
	menu.select_preset("old_empire")
	menu.set_world_seed(11)
	if not bool(menu.start_watch_world(5).get("ok", false)):
		return {"ok": false, "launcher": launcher}
	var roster := menu.spawn_picker.inspect_settlements(menu.watch_mode.ch)
	var sid := int((roster[0] as Dictionary)["id"])
	menu.spawn_picker.generate_backgrounds(menu.watch_mode.ch, sid, 0)
	var people: Array = menu.spawn_picker.takeover_candidates(menu.watch_mode.ch, sid, 0)
	if people.is_empty():
		return {"ok": false, "launcher": launcher, "error": "nobody to live as"}
	menu.choose_takeover(int((people[0] as Dictionary)["id"]))
	menu.launch_new_world()
	await _frames(6)
	var w := launcher.active_world as LivingValley
	return {"ok": w != null and w.session != null, "launcher": launcher, "v": w}


var only_the_way := false      ## test_life_led_to_cell: the way to the lock-up alone, to be repeated


func court() -> ValleyCourt:
	return ValleyCourt.of(v)


func rows() -> Dictionary:
	return court().town(court()._sid())


func _live() -> void:
	var seat := bool(court().may_judge(slot).get("ok", false))
	var af := await _meet("theft")
	if not _gate("LS1a", seat and not af.is_empty(), "he has a seat on the bench, and a thief is met", str(seat)):
		return
	var who := int(af["who"])
	var victim := int(af["victim"])
	var pid := int(v.session.deeds.person_of(slot))
	var till := wealth(victim)
	var op0 := int(store().opinion(who, pid))
	await _await_step(af, ["carry"], 90.0)
	var coin := int(af["coin"])
	var unknown := ValleyNight.unknown_deed(v.session, int(af["ev"]))
	var a := _body(who)
	var up := await _step_up(af)
	await _press_card("watch")
	var called := night().last_line
	await _await_step(af, ["led", "flee"], 45.0)
	var step := String(af["step"])
	var from := a.pos
	var held := law().sentence_of(who)
	var cs := _case_of(who)
	_gate("LS1", up and step == "led" and String(held.get("what", "")) == ValleyLaw.HELD and int(held.get("until", 0)) % 1440 == 8 * 60
		and String(cs.get("source", "")) == "report" and int(cs.get("coin", 0)) == coin and int(cs.get("proof", 0)) == 90 and coin > 0,
		"the watch comes and takes them by the arm; held until the bench opens, the case on its docket", "%s | %s | %s" % [called, step, str(cs)])
	_gate("LS7", unknown and not ValleyNight.unknown_deed(v.session, int(af["ev"])), "a theft nobody told of is no case; told of, it is one")
	var cell: Vector3 = ValleyLawLife.of(v).places(v)["cell_door"]
	var d0 := Vector2(from.x - cell.x, from.z - cell.z).length()
	var t0 := Engine.get_physics_frames()          # (the game's seconds: a full machine drops steps, and he walks by the steps)
	var trail: Array = []                # each two metres of the way: seconds, how far from the door, from the player, still held, the walk's end
	var said_at := Vector3.INF
	while String(af["step"]) == "led" and Engine.get_physics_frames() - t0 < 140 * Engine.physics_ticks_per_second:
		if said_at == Vector3.INF or a.pos.distance_to(said_at) > 2.0:
			said_at = a.pos
			var h: Dictionary = night()._held.get(who, {})
			trail.append([snappedf(float(Engine.get_physics_frames() - t0) / Engine.physics_ticks_per_second, 0.1), roundi(Vector2(a.pos.x - cell.x, a.pos.z - cell.z).length()),
				roundi(a.pos.distance_to(v.player_actor.global_position)), not h.is_empty(), h.get("done")])
		await _frames(10)
	print("INFO LS1b from %s to the door %s, the step now '%s' after %.0f s of the game, the affair %s, trail %s" % [from, cell, af["step"], night()._at, night().affair(v).get("who", 0) == who, trail])
	var d1 := Vector2(a.pos.x - cell.x, a.pos.z - cell.z).length()
	_gate("LS1b", String(af["end"]) == "caught" and d1 < 6.0 and d1 < d0, "led to the lock-up on their own feet", "%.0f m, then %.1f m" % [d0, d1])
	var guard: ValleyResidents.Agent = night()._agent(v, night()._caller)
	var seen: Array = []
	for _i in 24:                        # two seconds and more: the record holds them there, and the watchman walks off, he does not vanish
		await _frames(5)
		if guard != null and guard.phase == ValleyResidents.PH_INDOORS and Vector2(guard.pos.x - cell.x, guard.pos.z - cell.z).length() < 12.0:
			seen.append("the watchman is gone")
	var d2 := Vector2(a.pos.x - cell.x, a.pos.z - cell.z).length()
	_gate("LS1c", d2 < 6.0 and a.phase == ValleyResidents.PH_INDOORS and seen.is_empty(), "and there they stay, behind the door", "%.1f m, %s, %s" % [d2, a.phase, seen])

	if only_the_way:
		return
	# ---- LS2: the bench ----
	await _to(9, 0)
	var bench: Dictionary = ValleyLordPlaces.find_lord(v).placed["court_bench"]
	await LJ.walk_to(self, v, bench["use"], 0.2)
	LJ.face(v, bench["pos"])
	await _frames(2)
	var free_now := law().sentence_of(who).is_empty()
	await _key(&"interact")
	await _frames(2)
	var ids := LJ.card_ids(v)
	var cid := int(_case_of(who).get("id", 0))
	await _press_card("case_%d" % cid)
	await _press_card("v_stocks")
	var rec := law().sentence_of(who)
	var st2: Dictionary = rows()["stocks"]
	_gate("LS2", free_now and ("case_%d" % cid) in ids and String(rec.get("what", "")) == ValleyLaw.STOCKS and int(rec.get("judge_slot", -1)) == slot and int(rec.get("judge", 0)) == pid
		and String(rec.get("judge_name", "")) != "" and int(rec.get("until", 0)) - int(rec.get("from", 0)) == 24 * 60 and int(st2.get("accused", 0)) == who and int(st2.get("until", 0)) == int(rec.get("until", 1)),
		"E at the bench, the case, the stocks: the one record says what, until when, who judged, and the bench reads it", str(rec))
	_gate("LS2b", wealth(victim) >= till, "the keeper has his money back", "till %d -> %d, taken %d" % [till, wealth(victim), coin])
	if rec.is_empty():
		return
	await _esc()

	# ---- LS3: remembered ----
	var kin_mad := true
	for q: int in court().kin_of(who):
		kin_mad = kin_mad and not (store().info_row(q, int(court().last_verdict["event"])) as Dictionary).is_empty()
	_gate("LS3", int(store().opinion(who, pid)) < op0 and kin_mad, "the sentenced holds it against who told and judged; his people know who it was", "%d -> %d" % [op0, int(store().opinion(who, pid))])

	# ---- LS4: F5, the record lost, F9 ----
	await _key(&"quick_save")
	await _frames(6)
	ValleyCourt.state_of(v.session)["sentences"] = []      # PLANTED FAULT: a sentence nobody wrote down
	court().refresh_visuals()
	var lost := law().sentence_of(who).is_empty() and (rows()["stocks"] as Dictionary).is_empty() and court().in_stocks().is_empty()
	await _key(&"quick_load")
	await _frames(30)
	var back := law().sentence_of(who)
	_gate("LS4", lost and back == rec and int(court().in_stocks().get("accused", 0)) == who, "saved and loaded inside the sentence: the same record, the stocks hold them; without the record they stand empty",
		"lost %s; %s" % [str(lost), str(back)])

	# ---- LS5: an older save ----
	var t5: Dictionary = (ValleyCourt.state_of(v.session)["towns"] as Dictionary)[str(court()._sid())]
	ValleyCourt.state_of(v.session)["sentences"] = []
	t5["stocks"] = {}
	t5["gaol"] = [{"accused": who, "name": "x", "until": tick() + 3000}]
	rows()
	rows()
	_gate("LS5", String(law().sentence_of(who).get("what", "")) == ValleyLaw.GAOL and law().sentenced().size() == 1 and (rows()["gaol"] as Array).size() == 1, "the bench's rows of an older save are read into the record, once", str(law().sentenced()))

	# ---- LS6: let out; run out ----
	law().sentence_person(who, ValleyLaw.STOCKS, 24 * 60, {"judge": pid, "judge_slot": slot})      # (LS5 had put another in its place)
	court().refresh_visuals()
	var sp: Dictionary = ValleyLordPlaces.find_lord(v).placed["stocks"]
	await LJ.walk_to(self, v, sp["use"], 0.2)
	LJ.face(v, sp["pos"])
	await _frames(2)
	await _key(&"interact")
	await _frames(2)
	var ids6 := LJ.card_ids(v)
	await _press_card("free")
	var out := law().sentence_of(who).is_empty() and court().in_stocks().is_empty()
	law().sentence_person(who, ValleyLaw.STOCKS, 24 * 60, {"judge": pid, "judge_slot": slot})
	await _aside()
	await _to(8, 0)
	await _to(12, 0)
	await _to(11, 0)
	_gate("LS6", "free" in ids6 and out and law().sentenced().is_empty() and (rows()["stocks"] as Dictionary).is_empty(), "let out by hand the record is closed; run out, it is over by itself", str(ids6))


	# ---- LS8: a word that counts ----
	await _to(22, 0)
	st()["rolled"] = ValleyNight.night_of(now())
	st()["on"] = false
	st()["curfew"] = {"reason": "unrest", "at": now() - 200, "until": now() + 1000}
	var c8 := purse()
	var met := await _asked()
	await _press_card("who")
	_gate("LS8", met and night().last_stop == "who" and purse() == c8 and night().mode == "", "in a curfew he says who he is, and the watchman lets him pass", night().last_line)


func _case_of(person: int) -> Dictionary:
	for c: Dictionary in rows()["docket"]:
		if int(c["accused"]) == person:
			return c
	return {}
