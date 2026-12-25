extends "res://tests/matters/test_valley_matters_3.gd"
## Cloud MQ, "the world draws him in", part two: the same matters give a man of rank more to do, by the verbs that exist. A
## noble of the valley's realm is taken over (old_empire seed 42, as in test_plot_live PL1). By code: the day, the ground.
##   VM31  he holds his rank by birth; when a matter begins one of the two sends a runner to ask him; a man of no rank is not
##         asked (planted: his rank taken away for the moment)
##   VM32  the grain for the war: his own decree on the card, by the directive desk; it is enacted and decides the matter; a
##         decree the court refuses is shown shut, with the court's reason
##   VM33  the hearing: he takes a councillor aside, for or against, and that councillor's vote moves; a councillor votes himself
##   VM34  the claimant: he may back him by the plot desk; a plot of the realm's about somebody else is never named on the card
##   VM35  every great event is found where the world really tells it: the herald's own cries and the refugees' (RealmWatch), a
##         caravan the Chronicle lost; planted: after the days they are news, none of them
##   VM36  the guild seat is told to the people lane's PeopleAmbitions once a claimant, won or not, with his deed (a stand-in
##         here), and nothing is written besides; without it the town remembers by itself
##   godot --headless --path game --script res://tests/matters/test_valley_matters_4.gd


class StandIn extends RefCounted:
	var calls: Array = []
	func settle(store: Object, holder: int, template: StringName, won: bool, deed: int) -> void:
		calls.append([store != null, holder, template, won, deed])


const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"


func _go() -> void:
	await _run_four()
	Engine.time_scale = 1.0
	print("VALLEY MATTERS 4: %d/%d passed" % [_checks - _failed, _checks])
	quit(1 if _failed > 0 else 0)


func _lord() -> int:
	var probe := ValleySession.new()
	var out := 0
	if bool(probe.boot({"preset": "old_empire", "seed": 42, "jump_in_year": 2, "player_slots": [0], "threads": 2}).get("ok", false)):
		var realm := 0
		for st: Dictionary in probe.chronicle.call(&"get_settlements"):
			if int(st["id"]) == probe.active_settlement_id:
				realm = int(st["owner"])
		for n: Dictionary in probe.chronicle.call(&"get_notables", 0):
			if out == 0 and int(n["liege"]) == realm and String(n["role"]) in ["official", "noble"]:
				out = int(n["id"])
	probe.release()
	return out


func _run_four() -> void:
	AudioServer.set_bus_mute(0, true)
	root.size = Vector2i(1600, 900)
	var lord := _lord()
	var tmp := OS.get_user_data_dir().path_join("matters4")
	DirAccess.make_dir_recursive_absolute(tmp)
	v = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	v.apply_session_config({"seed": 42, "adopt_person": lord, "saves_root": tmp, "prefs_dir": tmp, "enable_autosave": false})
	root.add_child(v)
	for _i in 12:
		await process_frame
	vm = ValleyLife.of(v).provider("matters") as ValleyMatters
	t = TownMatters.of(v.session)
	var slot := v.local_slot
	var c := ValleyCouncil.of(v.session)
	var fid := c.town_faction()
	var roll := VillainRoll.of(v.session)
	await _until(func() -> bool: return t.day >= 0, 5.0)
	t.first_day = 1 << 30                          # no great event of this world's comes between
	Engine.time_scale = 4.0

	# VM31
	await _to(1, 10.0)
	vm.sync(v)
	var frep: Dictionary = (c.ledger()._slots[slot]["factions"] as Dictionary)[fid]
	var rank := int(frep["rank_index"])
	var begin := func(extra: Dictionary) -> void:
		t.cur = {}
		t.news = {}
		t.rest_until = _day()
		t.day = _day() - 1
		t.talk_day = -1
		t.came = {}
		var snap := {"seed": 11, "day": _day(), "bands": {}, "situations": [], "motions": {}, "closed": {}, "can_table": []}
		snap.merge(extra, true)
		for e: Dictionary in t.advance(snap):
			if e.has("began"):
				vm._began(v.session, t, c)
	frep["rank_index"] = 0
	begin.call({"war": true})
	var nobody := t.next_news(slot).is_empty()
	frep["rank_index"] = rank
	begin.call({"war": true})
	t.cur["lean"] = 2                              # the town alone would send the sacks
	LJ.stand(v, _sq())
	vm._run_cool = 0.0
	vm._cool = 900.0
	var came := await _until(func() -> bool: return bool(vm.state()["called"]), 160.0)
	var text := ""
	if came:
		LJ.face(v, v.ai_director.residents.agent(String(vm.state()["runner"])).pos)
		await process_frame
		await LJ.press(self, v, &"interact")
		await process_frame
		text = _card_text()
		LJ.press_card(v, "close")
	_ok("VM31", lord != 0 and rank >= 4 and nobody and came and text.contains("sent me") and text.to_lower().contains("grain for the war"), "a man the realm knows is sent for", [rank, nobody, came, text])

	# VM32
	t.came = {}                                    # as on the day after: a runner and a quarrel do not both come on one
	var pr := await _hear_them()
	await LJ.press(self, v, &"interact")
	await process_frame
	var spec: Array = vm.card_spec(v)["choices"]
	var acts := spec.filter(func(x: Dictionary) -> bool: return String(x["id"]).begins_with("act:"))
	var ev0 := int(v.session.chronicle.call(&"event_count"))
	var open := acts.filter(func(x: Dictionary) -> bool: return bool(x["enabled"]))
	var pick := String((open[0] as Dictionary)["id"]) if not open.is_empty() else ""
	var side := String(((TownMatters.matter("war_grain")["acts"] as Array)[pick.get_slice(":", 1).to_int()] as Dictionary)["side"]) if pick != "" else ""
	t.cur["lean"] = 2 if side == "b" else -2       # the town alone would have gone the other way
	LJ.press_card(v, pick)
	await process_frame
	var said := _card_text()
	var enacted := 0
	for e: Dictionary in v.session.chronicle.call(&"events_since", ev0, 0.0, false):
		enacted += int(String(DirectiveDesk._event_kind_name(int(e["kind"]))) == "PolicyEnacted")
	var again := (vm.card_spec(v)["choices"] as Array).any(func(x: Dictionary) -> bool: return String(x["id"]).begins_with("act:"))
	LJ.press_card(v, "close")
	vm._let_go(v)
	var shut := acts.filter(func(x: Dictionary) -> bool: return not bool(x["enabled"]))
	var by_desk: bool = shut.is_empty() or String((shut[0] as Dictionary)["hint"]) != ""
	t.advance({"seed": 11, "day": int(t.cur["decide"]), "bands": {}, "situations": [], "motions": {}, "closed": {}, "can_table": [], "war": true})
	_ok("VM32", pr != "" and acts.size() == 2 and pick != "" and enacted >= 1 and said != "" and not again and by_desk and not t.past.is_empty() and String(t.past[-1]["won"]) == side,
		"his decree is the realm's, and settles it", [pr, acts, said.left(160), enacted, t.past])

	# VM33
	await _to(posmod(-_day(), ValleyCouncil.sits_every()) + 1, 10.0)
	begin.call({"can_table": ["lower_tariff"]})
	var mid := String(t.cur.get("motion", ""))
	var known := ValleyMatters.acts(v, "tariff", true)
	var at_market := ValleyMatters.acts(v, "tariff", false)
	var lob := known.filter(func(x: Dictionary) -> bool: return String(x["do"]) == "lobby" and String(x["side"]) == "b")
	var cid := String((lob[0] as Dictionary)["id"]).get_slice(":", 2).to_int() if not lob.is_empty() else 0
	var score := func() -> float:
		for cd: Dictionary in (c.ledger().factions[fid] as Dictionary)["councillors"]:
			if int(cd["id"]) == cid:
				return c.ledger().councillor_score(cd, c.ledger().get_motion(fid, mid), fid)
		return 0.0
	var s0: float = score.call()
	await _to(c.sits_in_days() - 1, 18.0)
	var hall := (ValleyLife.of(v).provider("factions") as ValleyFactionHall).hall_pos(v)
	LJ.stand(v, Vector3(hall.x, 0.0, hall.z + 9.0))
	pr = await _hear_them(240.0)
	await LJ.press(self, v, &"interact")
	await process_frame
	var ids := _choices()
	var lobbed := LJ.press_card(v, "lobby:b:%d" % cid)
	await process_frame
	var s1: float = score.call()
	frep["rank_index"] = 5
	frep["standing"] = 900
	vm._present(v)
	await process_frame
	var ids5 := _choices()
	LJ.press_card(v, "vote:b")
	await process_frame
	LJ.press_card(v, "close")
	var votes: Dictionary = c.ledger().get_motion(fid, mid).get("player_votes", {})
	_ok("VM33", mid != "" and at_market.is_empty() and pr.contains("Step up") and lobbed and s1 < s0 - 10.0 and not ("vote:b" in ids) and "vote:b" in ids5 and votes.has(str(slot)),
		"a councillor taken aside, and then a vote of his own", [pr, vm.state(), vm.log.slice(-4), c.sits_in_days(), known.size(), ids, s0, s1, ids5, votes])

	# VM34
	var realm := 0
	for st: Dictionary in v.session.chronicle.call(&"get_settlements"):
		if int(st["id"]) == v.session.active_settlement_id:
			realm = int(st["owner"])
	var desk := v.session.plot_desk()
	var backable := desk.options(slot).filter(func(o: Dictionary) -> bool: return String(o["id"]).begins_with("back:") and bool(o["enabled"]))
	var person := String((backable[0] as Dictionary)["id"]).get_slice(":", 1).to_int() if not backable.is_empty() else 0
	var name := ""
	var other := 0
	for n: Dictionary in v.session.chronicle.call(&"get_notables", 0):
		if int(n["id"]) == person:
			name = String(n["name"])
		elif int(n.get("liege", 0)) == realm and int(n["id"]) != lord and String(n["role"]) == "noble":
			other = int(n["id"])
	for id: String in roll.order:
		(roll.villains[id] as Dictionary)["state"] = "fallen"
	roll.villains["v90"] = {"id": "v90", "person": person, "name": name, "kind": "usurper", "why": "plotting", "realm": realm, "home": v.session.active_settlement_id,
		"lair": {"site": 0, "x": 0, "z": 0, "occupant": "hall"}, "rival": 0, "rival_name": "", "followers": 20.0, "cap": 60.0, "heat": 0.0, "support": 0.0, "state": "rising", "since": _day(),
		"peak_day": -1, "fell_day": -1, "exposed": false, "fate": "", "by_slot": -1, "captive_of": -1, "captive_day": -1}
	roll.order.append("v90")
	begin.call({"usurper": ValleyMatters.claimant(v.session)})
	var rows := ValleyMatters.acts(v, "usurper", false)
	vm._ctx = {"kind": "matter"}
	var res: Dictionary = vm.act(v, String((rows[0] as Dictionary)["id"])) if not rows.is_empty() else {}
	vm._ctx = {}
	var st_after := desk.state(slot)
	# The plot he is in now is about `person`: the card may name what the desk lets him do in it. Were somebody else on the
	# wanted board, it would not breathe a word of it.
	var about_him := ValleyMatters._plot_row(v.session, slot, "leave", person)
	var about_other := ValleyMatters._plot_row(v.session, slot, "leave", other)
	_ok("VM34", person != 0 and other != 0 and rows.size() == 1 and String(rows[0]["do"]) == "plot:back" and bool(res.get("ok", false)) and String(res["text"]) != "" and int(st_after.get("plot", 0)) != 0 and not about_him.is_empty() and about_other.is_empty(),
		"he may back the claimant; a plot about another is not named", [name, rows, res, st_after.get("claimant_name"), about_him.get("id", ""), about_other])

	# VM35
	var rw: RealmWatch = v.session.realm_watch
	var sid := v.session.active_settlement_id
	var now := int(v.session.chronicle.call(&"get_tick"))
	t.day = _day()
	rw.log.clear()
	for tpl: String in ["war_new", "peace", "new_ruler", "crisis", "army_near"]:
		rw._herald("test|" + tpl, tpl, {}, 0, now, 0.1, "event.WarDeclared", [] as Array[int], {})
	rw._refugees("test|ref", "refugees_sacked", {"place": "Draidor", "valley": "Belorgard", "dist": "2 km", "owner": "nobody"}, sid, now)
	var found := {}
	for e: Dictionary in ValleyMatters.events(v):
		found[String(e["id"])] = String((e["args"] as Dictionary).get("text", ""))
	# How soon a caravan is lost is the world's affair: where this one has lost none, the same realm is lived on by itself until
	# it does (two years at most), and that Chronicle is read by the same call.
	var lost_ev := {}
	var teller := v.session
	var months := 0
	while lost_ev.is_empty() and months <= 24:
		for e: Dictionary in teller.chronicle.call(&"events_since", 0, 0.0, false):
			if int(e["kind"]) == ValleyMatters._K_LOST and int(e.get("place", 0)) != 0:
				lost_ev = e
		if lost_ev.is_empty():
			if teller == v.session:
				teller = ValleySession.new()
				teller.boot({"preset": "old_empire", "seed": 42, "jump_in_year": 2, "player_slots": [0], "threads": 2})
			teller.chronicle.call(&"advance_days", 30)
			months += 1
	if not lost_ev.is_empty():
		teller.active_settlement_id = int(lost_ev["place"])
		t.day = int(lost_ev["tick"]) / 1440
		t.ev_index = int(lost_ev["index"])
		t.lost = []
		ValleyMatters._note_lost(teller, t)
	v.session.active_settlement_id = sid
	if teller != v.session:
		teller.release()
	var lost_found := ValleyMatters.events(v).any(func(e: Dictionary) -> bool: return String(e["id"]) == "caravan_lost")
	t.day = maxi(_day(), t.day) + 30
	var old := ValleyMatters.events(v).filter(func(e: Dictionary) -> bool: return String(e["id"]) != "feast_soon")
	var want := ["war_goes_on", "peace_made", "new_ruler", "two_claimants", "host_near", "refugees"]
	_ok("VM35", want.all(func(x: String) -> bool: return found.has(x) and String(found[x]) != "") and not str(found).contains("Hear ye") and not lost_ev.is_empty() and lost_found and old.is_empty(),
		"each great event has its true source", [found.keys(), lost_ev.get("text", "none lost"), "after %d months" % months, lost_found, old.size()])

	# VM36
	var tell := func(with: Object) -> Array:
		ValleyMatters.people_ambitions = with
		begin.call({"council": true})
		t.cur["lean"] = 0
		t.seat = ""
		ValleyManor.of(v.session).purse_move(slot, 50)
		vm._ctx = {"kind": "matter"}
		vm.act(v, "side:b")
		var worked := vm.act(v, "work:b")
		vm._ctx = {}
		var was := [_opinion("marta_quillfeather"), _opinion("orin_forge")]
		var row := {}
		for e: Dictionary in t.advance({"seed": 11, "day": int(t.cur["decide"]), "bands": {}, "situations": [], "motions": {}, "closed": {}, "can_table": [], "council": true}):
			if e.has("ended"):
				row = e["ended"]
		vm._ended(v, t, row)
		return [bool(worked.get("ok", false)), row, _opinion("marta_quillfeather") - int(was[0]), _opinion("orin_forge") - int(was[1])]
	var si := StandIn.new()
	var with_it: Array = tell.call(si)
	t.day = _day()
	t.seat = ""
	var without: Array = tell.call(null)
	var theirs := ValleyMatters._ambitions() != null                 # their class is in this build: then it writes, not we
	var row36: Dictionary = with_it[1]
	var deed_id := int((row36["deeds"] as Dictionary).get(str(slot), 0))
	var seen := {}
	for c36: Array in si.calls:
		seen[int(c36[1])] = c36
	var right := si.calls.size() == 3 and seen.size() == 3
	for s36: String in ["a", "b", "c"]:
		var pid := _person(String((TownMatters.matter("guild_seat")[s36] as Dictionary)["key"]))
		right = right and seen.has(pid) and bool(seen[pid][0]) and String(seen[pid][2]) == String(TownMatters.matter("guild_seat")["settles"]) and bool(seen[pid][3]) == (s36 == String(row36["won"])) \
			and int(seen[pid][4]) == (deed_id if String(row36["won"]) == "b" else 0)
	_ok("VM36", bool(with_it[0]) and right and deed_id != 0 and int(with_it[2]) == 0 and int(with_it[3]) == 0 and (theirs or int(without[2]) > 0) and si.calls.size() == 3,
		"told once a claimant, and written once", [si.calls, row36.get("won"), with_it.slice(2), without.slice(2), theirs])
	v.queue_free()
	for _i in 3:
		await process_frame
