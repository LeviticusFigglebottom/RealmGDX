extends "res://tests/matters/test_valley_matters.gd"
## Cloud MQ, "the world draws him in", part two (docs/cloud/mq/DRAWN_IN.md): the guild seat with its three claimants, the
## claimant on the wanted board, the great events, the messenger who goes first. A man with no rank from New Journey. By code:
## the day, the ground (a claimant, a herald's cry); the people, the keys, the cards and the desks are the game's own.
##   VM21  asked about themselves, the three name each other, no two in the same words (planted: without their words they do not)
##   VM22  the three walk up, speak in turn, and the key opens a card with a word for each and how the book stands
##   VM23  he speaks for one, and only that one's work is open; the paper; the evening before, all three at the hall's door
##   VM24  the book is read: the holder sits on the realm's council and votes; the losers think less of him; asked again, the
##         three say how it stands
##   VM29  (after VM23) what he took on is in his journal as an errand that comes from her thwarted wish (spec G047): the names
##         still wanted, the day; asked about themselves all three name the same day
##   VM30  it is decided on that day, and the errand is closed
##   VM25  nobody on the wanted board: no word of a claimant (planted silence); one there: whoever is asked knows the name
##   VM26  the two argue over it; what he writes down is evidence, and the wanted board takes it; the plot desk is shut to a
##         man of no standing and no plot is named to him
##   VM27  the herald cries a host on the road: two people with opposite stakes have it out, once; he tells one he sees it the
##         same way, and a week later that one seeks him out; saved in the middle
##   VM28  a messenger of the realm's is on the road to him: nobody of the town runs up until he has been heard
##   VM37 (before VM28) two have had it out before him today: no runner of the town's comes besides
##   godot --headless --path game --script res://tests/matters/test_valley_matters_3.gd


func _go() -> void:
	await _run_three()
	Engine.time_scale = 1.0
	print("VALLEY MATTERS 3: %d/%d passed" % [_checks - _failed, _checks])
	quit(1 if _failed > 0 else 0)


func _person(key: String) -> int:
	return int(v.session.deeds.store.person_by_key(StringName(key)))


func _opinion(key: String) -> int:
	return int(v.session.deeds.store.opinion(_person(key), v.session.deeds.join_slot(v.local_slot)))


## What `key` says when he is asked `topic` ("" = the greeting), all his lines.
func _ask(key: String, topic: String) -> String:
	var talk := ValleyTalk.of(v)
	talk.talking_key = key
	if talk.talk_to(_person(key)).is_empty():
		return ""
	if topic != "":
		talk.choose(topic)
	var out := PackedStringArray()
	for l: Dictionary in talk.last_response.get("lines", []):
		out.append(String(l["text"]))
	var rows := PackedStringArray()
	for r: Dictionary in talk.last_response.get("menu", []):
		rows.append(String(r.get("id", "")))
	_rows = rows
	talk.close()
	return " ".join(out)


var _rows := PackedStringArray()


## They come, speak to the end, and he steps up to them: the prompt he sees ("" when they never came).
## Nobody of the town has come to him today, and no runner does now: the town comes once a day (VM37), and here it is these two.
func _hear_them(max_s := 300.0) -> String:
	vm._cool = 0.0
	vm._end_run(v)
	vm._run_cool = 300.0
	t.came = {}
	if not await _until(func() -> bool: return String(vm.state()["phase"]) == "linger", max_s):
		print("  not heard: %s, why '%s', hour %.1f, he stands at %s" % [str(vm.state()).left(400), vm._why, v.ai_director.clock.hour_f(), v.player_actor.global_position])
		return ""
	var m := ValleyMatters._middle(vm._spot)
	await LJ.walk_to(self, v, Vector3(m.x, 0.0, m.y), 1.9)
	await _until(func() -> bool: return LJ.prompt(v).contains("Put in a word") or LJ.prompt(v).contains("Step up"), 6.0)
	return LJ.prompt(v)


func _said_since(n0: int, who: Array) -> Array:
	return v.ai_director.residents.gate.log.slice(n0).filter(func(l: Dictionary) -> bool: return String(l["speaker"]) in who).map(func(l: Dictionary) -> String: return "%s: %s" % [l["speaker"], l["text"]])


func _run_three() -> void:
	var j := await LJ.begin(self, "matters3")
	if not bool(j.ok):
		_ok("VM21", false, "New Journey", j.error)
		return
	v = j.v
	vm = ValleyLife.of(v).provider("matters") as ValleyMatters
	t = TownMatters.of(v.session)
	var slot := v.local_slot
	var gate := v.ai_director.residents.gate
	var roll := VillainRoll.of(v.session)
	Engine.time_scale = 4.0
	for id: String in roll.order:                          # nobody on the wanted board to begin with
		(roll.villains[id] as Dictionary)["state"] = "fallen"

	# The first line holds everybody else's worries back (test_valley_matters VM2a): he says no to it, as he can to Marta.
	var line := OrientationLine.of(v.session)
	var his := line != null and line.holds_others(slot)
	var no := line != null and line.set_fact(slot, "no", 1)
	_ok("VM21a", his and no and not line.holds_others(slot), "the town keeps still while Wilkin's matter is his; he says no to it", [his, no])

	# VM21
	await _to(1, 10.0)
	vm.sync(v)
	var claim := {}
	for k: String in ["orin_forge", "marta_quillfeather", "lyra_fenwick"]:
		claim[k] = _ask(k, "topic:self")
	print("  topics ", _rows)
	var svc: Object = v.session.deeds.dialogue
	var kept: Variant = (svc.get(&"overrides") as Dictionary)["ambitions"]
	(svc.get(&"overrides") as Dictionary)["ambitions"] = {}
	var dumb := _ask("orin_forge", "topic:self")
	(svc.get(&"overrides") as Dictionary)["ambitions"] = kept
	print("  without our words: ", dumb)                       # the people's own wishes (X, wants.json) name one rival, never both
	var named := String(claim["orin_forge"]).contains("Marta") and String(claim["orin_forge"]).contains("Lyra") and String(claim["marta_quillfeather"]).contains("Orin") \
		and String(claim["marta_quillfeather"]).contains("Lyra") and String(claim["lyra_fenwick"]).contains("Orin") and String(claim["lyra_fenwick"]).contains("Marta")
	_ok("VM21", named and not (dumb.contains("Marta") and dumb.contains("Lyra")) and claim["orin_forge"] != claim["marta_quillfeather"] and claim["orin_forge"] != claim["lyra_fenwick"] and claim["marta_quillfeather"] != claim["lyra_fenwick"], "each names the other two, in words of their own", [claim, dumb])

	# VM22
	t.cur = {}
	t.rest_until = _day()
	t.day = _day() - 1
	t.ev = {}
	t.ev_seen = []
	var began := t.advance({"seed": 11, "day": _day(), "bands": {}, "situations": [], "motions": {}, "closed": {}, "can_table": [], "council": true})
	LJ.stand(v, _sq())
	var n0 := gate.log.size()
	var pr := await _hear_them()
	var heard := _said_since(n0, ["Orin", "Marta", "Lyra"])
	await LJ.press(self, v, &"interact")
	await process_frame
	var ids := _choices()
	var body := _card_text()
	_ok("VM22", began.size() == 1 and heard.size() >= 4 and pr.contains("Orin, Marta and Lyra") and "side:c" in ids and "side:a" in ids and not ("work:a" in ids) and body.contains("In the book now: Orin "),
		"three at it, line and answer; the card says how the book stands", [pr, heard, ids, body.right(60)])

	# VM23
	var b0 := t.tally()
	LJ.press_card(v, "side:c")
	await process_frame
	var ids2 := _choices()
	LJ.press_card(v, "work:c")
	await process_frame
	LJ.press_card(v, "close")
	var journal := func() -> String:
		vm.sync(v)
		return String((v.session.quest_log.call(&"get_entry", slot, ValleyMatters.journal_id("guild_seat", int(t.cur["began"]))) as Dictionary).get("objective", ""))
	var jr1: String = journal.call()
	var signed := 0
	for a: ValleyResidents.Agent in v.ai_director.residents.agents:
		if signed < 2 and a.speaker != "" and TownMatters.side_of("guild_seat", a.key) == "" and a.age != "child" and _person(a.key) != 0:
			_ask(a.key, "matters:name")
			signed = t.names_on(slot).size()
	var b1 := t.tally()
	var jr2: String = journal.call()
	await _to(int(t.cur["decide"]) - 1 - _day(), 18.0)
	var hall := (ValleyLife.of(v).provider("factions") as ValleyFactionHall).hall_pos(v)
	LJ.stand(v, Vector3(hall.x, 0.0, hall.z + 9.0))
	vm._let_go(v)
	var pr2 := await _hear_them(240.0)
	await LJ.press(self, v, &"interact")
	await process_frame
	var hall_body := _card_text()
	LJ.press_card(v, "close")
	var ql: Object = v.session.quest_log
	var qid := ValleyMatters.journal_id("guild_seat", int(t.cur["began"]))
	var page: Dictionary = ql.call(&"get_entry", slot, qid)
	var days: Array = []
	for k: String in ["orin_forge", "marta_quillfeather", "lyra_fenwick"]:
		days.append(_ask(k, "topic:self").contains("The book is read tomorrow."))
	_ok("VM29", jr1.contains("(0 of 2)") and jr1.contains("in %d days" % TownMatters.rule("decide_days")) and jr2.contains("done what you can for Lyra") and String(page.get("giver_name", "")) == "Lyra" and String(page.get("situation_kind", "")) == "ambition_blocked"
		and str(page.get("notes", [])).contains("Orin and Marta") and days == [true, true, true], "Lyra's thwarted wish is an errand in his journal: what is left to do, and the day all three know", [jr1, jr2, page, days])
	_ok("VM23", "work:c" in ids2 and not ("work:a" in ids2) and signed == 2 and int(b1["c"]) == int(b0["c"]) + 5 and int(b1["a"]) == int(b0["a"]) and pr2.contains("Step up beside Orin, Marta and Lyra") and hall_body.contains("book is closed tonight"),
		"his word and two names are in the book; heard at the hall the evening before", [ids2, b0, b1, pr2, hall_body.left(140)])

	# VM24
	var c := ValleyCouncil.of(v.session)
	var fid := c.town_faction()
	var council := func() -> Array: return ((c.ledger().factions[fid] as Dictionary)["councillors"] as Array).map(func(x: Dictionary) -> String: return String(x["name"]))
	var before: Array = council.call()
	var decide_day := int(t.cur["decide"])
	var op := {"orin_forge": _opinion("orin_forge"), "marta_quillfeather": _opinion("marta_quillfeather"), "lyra_fenwick": _opinion("lyra_fenwick")}
	await _to(1, 9.0)
	await _until(func() -> bool: return t.cur.is_empty(), 6.0)
	c.ledger().bind_chronicle(v.session.chronicle)                  # the daily reading of the council
	vm.sync(v)
	var after: Array = council.call()
	var won := String(t.past[0]["won"]) if not t.past.is_empty() else ""
	var orin2 := _ask("orin_forge", "topic:self")
	var lyra2 := _ask("lyra_fenwick", "topic:self")
	_ok("VM30", int(t.past[0]["day"]) == decide_day and String((ql.call(&"get_entry", slot, qid) as Dictionary)["status"]) == "completed", "it is decided on the day they named, and his errand is closed", [t.past[0]["day"], decide_day, ql.call(&"get_entry", slot, qid)])
	_ok("VM24", won == "c" and after.size() == before.size() + 1 and "Warden Lyra Fenwick" in after and not ("Warden Lyra Fenwick" in before) and _opinion("lyra_fenwick") > int(op["lyra_fenwick"]) and _opinion("orin_forge") < int(op["orin_forge"])
		and _opinion("marta_quillfeather") < int(op["marta_quillfeather"]) and orin2.contains("Lyra has the guild seat") and lyra2.contains("I hold the guild seat"),
		"Lyra sits with the council; the others remember whom he was for", [won, before, after, op, _opinion("orin_forge"), orin2])

	# VM25
	t.cur = {}
	t.rest_until = _day() + 90
	var quiet := _ask("vela_loom", "")
	var quiet_row := "matters:claim" in _rows
	var home_realm := 0
	for st: Dictionary in v.session.chronicle.call(&"get_settlements"):
		if int(st["id"]) == v.session.active_settlement_id:
			home_realm = int(st["owner"])
	var noble := {}
	for n: Dictionary in v.session.chronicle.call(&"get_notables", 0):
		if noble.is_empty() and int(n.get("liege", 0)) == home_realm and String(n["role"]) in ["noble", "official"]:
			noble = n
	roll.villains["v90"] = {"id": "v90", "person": int(noble["id"]), "name": String(noble["name"]), "kind": "usurper", "why": "plotting", "realm": home_realm, "home": v.session.active_settlement_id,
		"lair": {"site": 0, "x": 0, "z": 0, "occupant": "hall"}, "rival": 0, "rival_name": "", "followers": 20.0, "cap": 60.0, "heat": 0.0, "support": 0.0, "state": "rising", "since": _day(),
		"peak_day": -1, "fell_day": -1, "exposed": false, "fate": "", "by_slot": -1, "captive_of": -1, "captive_day": -1}
	roll.order.append("v90")
	var says := {}
	for k: String in ["harl_tenpenny", "edyth_barrow", "tessa_road", "dain_copper", "rowan_ash", "wendel_marsh"]:
		_ask(k, "")
		if "matters:claim" in _rows:
			says[k] = _ask(k, "matters:claim")
	var first := ValleyMatters.first_name(String(noble["name"]))
	_ok("VM25", quiet != "" and not quiet_row and says.size() == 6 and says.values().filter(func(x: String) -> bool: return x.contains(first)).size() >= 5 and says["dain_copper"] != says["rowan_ash"],
		"the board has a name, and whoever is asked knows it", [noble["name"], says])

	# VM26
	t.rest_until = _day()
	t.day = _day() - 1
	t.past = []
	t.seat = "lyra_fenwick"
	t.seat_until = _day() + 40
	var snap := ValleyMatters.snapshot(v.session)
	var u: Dictionary = snap["usurper"]
	t.advance({"seed": 11, "day": _day(), "bands": {}, "situations": [], "motions": {}, "closed": {}, "can_table": [], "usurper": u})
	await _to(0 if v.ai_director.clock.hour_f() < 11.0 else 1, 11.0)
	LJ.stand(v, _sq())
	n0 = gate.log.size()
	pr = await _hear_them()
	heard = _said_since(n0, ["Dain", "Rowan"])
	await LJ.press(self, v, &"interact")
	await process_frame
	ids = _choices()
	body = _card_text()
	var ev0 := roll.evidence(slot, "v90")
	LJ.press_card(v, "side:b")
	await process_frame
	LJ.press_card(v, "work:b")
	await process_frame
	LJ.press_card(v, "close")
	var vv := ValleyLife.of(v).provider("villains") as ValleyVillains
	vv._ctx = {"spot": "board", "vid": "", "board_i": roll.active_ids().find("v90")}
	var board: Array = (vv.card_spec(v)["choices"] as Array).filter(func(x: Dictionary) -> bool: return String(x["id"]) == "board:expose" and bool(x["enabled"]))
	vv._ctx = {}
	var heat0 := float(roll.villains["v90"]["heat"])
	await _to(TownMatters.rule("decide_days"), 9.0)
	await _until(func() -> bool: return t.cur.is_empty(), 6.0)
	_ok("VM26", heard.size() == 4 and body.contains(String(noble["name"])) and "work:b" in ids and not Array(ids).any(func(x: String) -> bool: return x.begins_with("act:")) and ev0 == 0 and roll.evidence(slot, "v90") == 1 and board.size() == 1
		and t.past.size() == 1 and String(t.past[0]["won"]) == "b" and float(roll.villains["v90"]["heat"]) > heat0 + 0.3, "they quarrel over the name; what he saw is evidence at the board; the town's doors shut", [pr, heard, ids, board.size(), t.past])

	# VM27
	t.rest_until = _day() + 90
	t.cur = {}
	t.past = []
	t.news = {}
	t.ev = {}
	t.ev_days = {}
	t.first_day = 0
	t.talk_day = -1
	var rw: RealmWatch = v.session.realm_watch
	rw.log.clear()
	vm.sync(v)
	var before_ev := t.ev.is_empty() or String(t.ev["id"]) != "host_near"
	t.ev = {}
	t.ev_days = {}
	rw._herald("army|77|%d" % v.session.active_settlement_id, "army_near", {"troops": "1,200", "owner": "Selorwyn", "enemy": "Selorwyn", "leader": "Lord Hale", "goal": "Belorgard", "place": "Belorgard", "valley": "Belorgard", "dist": "900 m"}, 0,
		int(v.session.chronicle.call(&"get_tick")), 0.6, "event.ArmyNear", [] as Array[int], {v.session.active_settlement_id: 1.0})
	vm.sync(v)
	var offered := String(t.ev.get("id", ""))
	await _to(0 if v.ai_director.clock.hour_f() < 11.0 else 1, 11.0)
	LJ.stand(v, _sq())
	n0 = gate.log.size()
	pr = await _hear_them()
	heard = _said_since(n0, ["Tessa", "Torwald"])
	await LJ.press(self, v, &"interact")
	await process_frame
	ids = _choices()
	body = _card_text()
	var op_t := _opinion("tessa_road")
	LJ.press_card(v, "side:a")
	await process_frame
	LJ.press_card(v, "close")
	var warmer := _opinion("tessa_road") > op_t
	await _until(func() -> bool: return String(vm.state()["phase"]) == "", 45.0)
	vm._cool = 0.0
	var twice := await _until(func() -> bool: return String(vm.state()["phase"]) != "", 20.0)
	var was := JSON.stringify(t.save_shared_dict())
	v.action_quick_save(true)
	t.ev = {}
	v.action_quick_load(true)
	for _i in 10:
		await process_frame
	t = TownMatters.of(v.session)
	vm = ValleyLife.of(v).provider("matters") as ValleyMatters
	var same := JSON.stringify(t.save_shared_dict()) == was
	await _to(TownMatters.rule("after_days") + 1, 12.0)
	LJ.stand(v, _sq())
	vm._run_cool = 0.0
	var came := await _until(func() -> bool: return bool(vm.state()["called"]), 160.0)
	var who := String(vm.state()["runner"])
	var text := ""
	if came:
		LJ.face(v, v.ai_director.residents.agent(who).pos)
		await process_frame
		await LJ.press(self, v, &"interact")
		await process_frame
		text = _card_text()
		LJ.press_card(v, "close")
		await process_frame
	_ok("VM27", before_ev and offered == "host_near" and heard.size() == 4 and body.contains("1,200 men") and not body.contains("Hear ye") and "side:b" in ids and warmer and not twice and same and came and who == "tessa_road" and text.contains("hide"),
		"the host is spoken of once, by two who stand to lose by the other's way; she remembers", [offered, pr, heard, body.left(120), ids, warmer, twice, same, who, text])

	# VM28
	t.past = [{"id": "cheap_grain", "day": _day(), "won": "a", "heard": 1, "said": {str(slot): "a"}, "worked": {}, "told": {}, "text": "The farmers held out."}]
	t.add_news(slot, "ends", "cheap_grain", "a")
	t.came = {str(slot): t.day}                               # two have had it out before him today: no runner besides
	vm._run_cool = 0.0
	var second := await _until(func() -> bool: return String(vm.state()["runner"]) != "", 20.0)
	OneVoice.planted_crowd = true
	var crowd := ValleyMatters._may_come(v, t)
	OneVoice.planted_crowd = false
	var may_today := ValleyMatters._may_come(v, t)
	t.came = {}
	_ok("VM37", not second and crowd and not may_today and ValleyMatters._may_come(v, t), "the town comes to him once a day, by two at odds or by a runner (planted: without the rule it would come again)", [second, crowd, may_today, vm.state()])
	var camp := ValleyWarCampaign.of(v)
	camp.auto_tick = false                                    # where the messenger is built he would walk; here only his word counts
	(camp.slot_state(slot))["word"] = {"text": "The field is ours.", "since": int(v.session.chronicle.call(&"get_tick"))}
	vm._run_cool = 0.0
	var ran := await _until(func() -> bool: return String(vm.state()["runner"]) != "", 30.0)
	(camp.slot_state(slot))["word"] = {}
	vm._run_cool = 0.0
	var then := await _until(func() -> bool: return String(vm.state()["runner"]) != "", 60.0)
	(camp.slot_state(slot))["word"] = {"text": "Another.", "since": int(v.session.chronicle.call(&"get_tick"))}
	await _until(func() -> bool: return String(vm.state()["runner"]) == "", 5.0)
	var goes_on := String(vm.state()["runner"]) != "" and ValleyMatters.runner_out(v)      # what the war's man waits for (WarMessenger.frame)
	(camp.slot_state(slot)).erase("word")
	_ok("VM28", not ran and then and goes_on, "one runner at a time: the realm's goes first; one of the town's who is on his way already finishes, and the realm's waits", [ran, then, goes_on])
	await LJ.finish(self, j)
