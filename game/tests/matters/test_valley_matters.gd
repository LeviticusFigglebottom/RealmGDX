extends SceneTree
## Cloud MQ, "the world draws him in", the half he sees (ValleyMatters; docs/cloud/mq/DRAWN_IN.md), in the walked valley from
## New Journey. Setup by code: the matter (its ground is said to be true), the hour, the purse; the rest is the town's own
## doing and the player's keys and buttons.
##   VM1  a full day and no quarrel is on: nobody is called (planted silence); then a matter begins
##   VM2a while his first line is open the town keeps still; once he has said no, it may come
##   VM2  the two leave their day and walk to the square; line and answer in his hearing, one at a time, in order
##   VM3  the key beside them: a card with both sides, a word and a work for each
##   VM4  his word and his work: purse and pack move, the matter leans his way, the other's work is shut
##   VM5  they go back to their day; no second quarrel the same day
##   VM6  quick save, quick load in the middle: the matter, his word and his work are still there
##   VM7  on its day it ends his way; the stalls' price of it moves
##   VM8  somebody walks up to him with the outcome; the card says it; he goes back
##   VM9  a week later both sides speak of it in their own talk or at their stall, with him in it; once
##   VM10 the council's matter: a motion lies before the realm's council; the paper: names asked in the town's own talk
##   VM11 the evening before the vote he is told of the hearing, both stand at the hall's door, he may speak there
##   VM15 (after VM9) he goes to nobody: a week later the one he stood by comes to him
##   VM14 (after VM9) the two do not stand about through a wait or a night
##   VM13 (before VM10's paper) away from the square's places they quarrel near him; the town's talk names who and what
##   VM38 (after VM13) asked, a side and a neighbour say where the paper is and what to do with it; asked again, more; the row
##        stands among the first of the talk's list
##   VM39 a keeper who is a side is spoken to from the stall's card; one who is none has no such row
##   VM40 nobody praises the harvest while bread is short or the notice board tells of hunger
##   VM16 (before VM8) a messenger of the war is due at the same hour: he comes first, the town's runner after him
##   VM12 the names turned the vote: the same council without them votes the other way or by fewer
##   godot --headless --path game --script res://tests/matters/test_valley_matters.gd              # VM1-VM8
##   godot --headless --path game --script res://tests/matters/test_valley_matters_2.gd            # VM9-VM12

const LJ := preload("res://tests/life/life_journey.gd")


class HungryBoard extends ValleyQuestBoard:
	func shows_hunger() -> bool:
		return true


var _failed := 0
var _checks := 0
var v: LivingValley
var vm: ValleyMatters
var t: TownMatters


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(600)])


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var two := _second()
	if two:
		await _run_two()
	else:
		await _run()
	Engine.time_scale = 1.0
	print("VALLEY MATTERS %s: %d/%d passed" % ["2" if two else "1", _checks - _failed, _checks])
	quit(1 if _failed > 0 else 0)


func _second() -> bool:
	return false


func _until(done: Callable, max_s: float) -> bool:
	var s := 0.0
	while s < max_s:
		if bool(done.call()):
			return true
		await process_frame
		s += minf(0.2, v.get_process_delta_time())
	return bool(done.call())


func _day() -> int:
	return int(v.session.chronicle.call(&"get_tick")) / 1440


## Time goes on to `hour` of the day `days` from now.
func _to(days: int, hour: float) -> void:
	var now := int(v.session.chronicle.call(&"get_tick"))
	v.living_clock.advance_minutes((_day() + days) * 1440 + int(hour * 60.0) - now)
	v.atmosphere_rig.set_hour(hour, true)
	v.living_clock.flush_jobs()
	for _i in 3:
		await process_frame


func _choices() -> PackedStringArray:
	return LJ.card_ids(v)


func _card_text() -> String:
	return String(vm.card_spec(v).get("body", "")) if not vm._ctx.is_empty() else ""


func _sq() -> Vector3:
	var pl := v.ai_director.residents.places
	var p := pl.anchor("market", "quarrel", 0)
	return Vector3(p.x + 0.6, 0.0, p.y + 5.0)


func _run() -> void:
	var j := await LJ.begin(self, "matters")
	if not bool(j.ok):
		_ok("VM1", false, "New Journey", j.error)
		return
	v = j.v
	vm = ValleyLife.of(v).provider("matters") as ValleyMatters
	t = TownMatters.of(v.session)
	var slot := v.local_slot
	var res := v.ai_director.residents
	var gate := res.gate
	Engine.time_scale = 4.0

	# VM1
	TownMatters.planted_silent = true
	await _to(2, 10.0)
	LJ.stand(v, _sq())
	await _until(func() -> bool: return false, 12.0)
	var quiet := t.cur.is_empty() and String(vm.state()["phase"]) == "" and vm.log.is_empty()
	TownMatters.planted_silent = false
	t.first_day = 1 << 30                        # the realm's own great events keep out of this half (test_valley_matters_3 has them)
	t.rest_until = 0
	t.day = _day() - 1
	var began := t.advance({"seed": 11, "day": _day(), "bands": {"grain": "glut"}, "situations": [], "motions": {}, "closed": {}, "can_table": []})
	t.cur["lean"] = -2                           # the town alone would sell to Dain
	_ok("VM1", quiet and began.size() == 1 and String(t.cur["id"]) == "cheap_grain", "silent: nobody is called; then a matter begins", [quiet, began])

	# VM2a: while the first line is his (OrientationLine.holds_others) nobody is called; he says no to it, as he can to Marta
	OrientationLine.planted_all_at_once = OS.has_environment("MATTERS_ALL_AT_ONCE")      # the planted fault: everybody at once, as it was
	var line := OrientationLine.of(v.session)
	var his := line != null and line.holds_others(slot)
	var kept := not await _until(func() -> bool: return String(vm.state()["phase"]) != "", 12.0)
	var refused := line != null and line.set_fact(slot, "no", 1)
	_ok("VM2a", his and kept and refused and not line.holds_others(slot), "nobody is called while Wilkin's matter is his; he says no to it", [his, kept, refused])

	# VM2
	var w := res.agent("wendel_marsh")
	var dn := res.agent("dain_copper")
	var from := [w.pos, dn.pos]
	var n0 := gate.log.size()
	var called := await _until(func() -> bool: return String(vm.state()["phase"]) != "", 20.0)
	var jump := 0.0
	var last := [w.pos, dn.pos]
	var s := 0.0
	while s < 160.0 and String(vm.state()["phase"]) != "linger":
		await process_frame
		var d := v.get_process_delta_time()
		s += d
		if w.pos.distance_to(v.player_actor.global_position) > ValleyMatters.UNSEEN_M - 1.0 or last[0].distance_to(v.player_actor.global_position) > ValleyMatters.UNSEEN_M - 1.0:
			last[0] = w.pos                              # out of anyone's sight he may already be on his way
		jump = maxf(jump, maxf(w.pos.distance_to(last[0]), dn.pos.distance_to(last[1])) - 3.0 * d)
		last = [w.pos, dn.pos]
		if OS.has_environment("MATTERS_TRACE") and int(s) / 10 != int(s - d) / 10:
			print("    %.0f s %s %s w %s dn %s fps %d" % [s, vm.state()["phase"], vm.state()["spot"], w.pos, dn.pos, int(4.0 / maxf(d, 0.001))])
	var heard: Array = []
	for l: Dictionary in gate.log.slice(n0):
		if String(l["speaker"]) in ["Wendel", "Dain"]:
			heard.append([l["speaker"], l["text"], snappedf(float(l["t"]), 0.1), l["overhead"]])
	var turns := heard.size() == 4
	for i in range(1, heard.size()):
		turns = turns and heard[i][0] != heard[i - 1][0] and float(heard[i][2]) - float(heard[i - 1][2]) >= gate.caption_life_s - 0.1
	print("  state ", vm.state(), " ", w.pos, " ", dn.pos, " dropped ", gate.dropped)
	_ok("VM2", called and turns and jump < 0.6 and w.pos.distance_to(dn.pos) < 2.2, "they walk there and have it out, line and answer", [from, "%.0f s" % s, "jump %.2f" % jump, heard])
	if not turns:
		await LJ.finish(self, j)
		return

	# VM3
	var mid := (w.pos + dn.pos) * 0.5
	await LJ.walk_to(self, v, mid, 1.9)
	await _until(func() -> bool: return LJ.prompt(v).contains("Wendel and Dain"), 6.0)
	var said := LJ.prompt(v)
	ValleyManor.of(v.session).purse_move(slot, 100)
	await LJ.press(self, v, &"interact")
	await process_frame
	var ids := _choices()
	_ok("VM3", said.contains("Put in a word") and ids.size() == 5 and "side:a" in ids and "work:b" in ids, "the key beside them opens both sides' card", [said, ids, _card_text().left(80)])

	# VM4
	var c0 := ValleyManor.of(v.session).purse_of(slot)
	var g0 := v.session.deeds.pack_grain(slot)
	LJ.press_card(v, "side:a")
	await process_frame
	var word_said := _card_text().left(40)
	LJ.press_card(v, "work:a")
	await process_frame
	var ids2 := _choices()
	_ok("VM4", ValleyManor.of(v.session).purse_of(slot) == c0 - 40 and v.session.deeds.pack_grain(slot) == g0 + 10 and t.weight(slot) == 5 and not ("side:b" in ids2) and not LJ.press_card(v, "work:b"),
		"his word and his work count, once, for one side", [word_said, _card_text().left(80), c0, ValleyManor.of(v.session).purse_of(slot), v.session.deeds.pack_grain(slot), t.weight(slot), ids2])

	# VM5
	LJ.press_card(v, "close")
	await _until(func() -> bool: return String(vm.state()["phase"]) == "", 45.0)
	var free := not res.external_hold.has(w.eid) and not res.external_hold.has(dn.eid)
	var again := await _until(func() -> bool: return String(vm.state()["phase"]) != "", 25.0)
	_ok("VM5", free and not again, "they go back to their day, and once a day is enough", [free, again, vm.state()])

	# VM6
	var was := JSON.stringify(t.save_shared_dict())
	var saved: Variant = v.action_quick_save(true)
	t.cur = {}
	var loaded: Variant = v.action_quick_load(true)
	for _i in 10:
		await process_frame
	t = TownMatters.of(v.session)
	vm = ValleyLife.of(v).provider("matters") as ValleyMatters
	res = v.ai_director.residents
	_ok("VM6", JSON.stringify(t.save_shared_dict()) == was and t.weight(slot) == 5, "saved and loaded in the middle", [saved, loaded, t.cur])

	# VM7
	LJ.stand(v, _sq())
	var price := func() -> int: return int(v.session.surfaces.market.price_mult_bp.get(&"grain", v.session.surfaces.market.price_mult_bp.get("grain", 0)))
	v.session._sync_market_prices_from_chronicle(v.session.active_settlement_id)
	var p0: int = price.call()
	var war := ValleyWarCampaign.of(v)          # VM16: a man from a host is due at the same hour
	war.slot_state(slot)["word"] = {"text": "The host stands.", "since": war._now() + 30 * 1440}
	await _to(TownMatters.rule("decide_days"), 9.5)
	await _until(func() -> bool: return t.cur.is_empty() or t.day == _day(), 5.0)
	var p1: int = price.call()
	_ok("VM7", t.past.size() == 1 and String(t.past[0]["won"]) == "a" and p1 > p0, "it ends his way and the price of grain moves", [t.past, p0, p1, vm.log])

	# VM16
	var two := await _until(func() -> bool: return String(vm.state()["runner"]) != "", 12.0)
	_ok("VM16", not two and not t.next_news(slot).is_empty() and war.messenger != null and war.messenger.state in ["coming", "here"],
		"one messenger at a time: while the war's man is about, nobody of the town runs up", [vm.state(), war.messenger.state if war.messenger != null else "none", t.next_news(slot)])
	WarMessenger.planted_two = true
	var both := await _until(func() -> bool: return String(vm.state()["runner"]) != "", 12.0)
	WarMessenger.planted_two = false
	_ok("VM16b", both, "planted: without the rule he sets out beside the war's man", vm.state())
	war.slot_state(slot)["word"] = {}

	# VM8
	var came := await _until(func() -> bool: return bool(vm.state()["called"]), 120.0)
	var who := String(vm.state()["runner"])
	var pr := ""
	var text := ""
	if came:
		LJ.face(v, res.agent(who).pos)
		await process_frame
		pr = LJ.prompt(v)
		await LJ.press(self, v, &"interact")
		await process_frame
		text = _card_text()
		LJ.press_card(v, "close")
		await process_frame
	_ok("VM8", came and pr.contains("Hear ") and text.contains("held out") and String(vm.state()["runner"]) == "" and t.next_news(slot).is_empty(), "somebody finds him with the outcome", [who, pr, text])

	await LJ.finish(self, j)


## The second half stands on a matter that ended his way a week ago (set by code; the first half's test ends one by play).
func _run_two() -> void:
	var j := await LJ.begin(self, "matters2")
	if not bool(j.ok):
		_ok("VM9", false, "New Journey", j.error)
		return
	v = j.v
	vm = ValleyLife.of(v).provider("matters") as ValleyMatters
	t = TownMatters.of(v.session)
	var slot := v.local_slot
	var res := v.ai_director.residents
	Engine.time_scale = 4.0
	var came := false
	var pr := ""
	var text := ""
	var ids := PackedStringArray()

	# VM9
	t.first_day = 1 << 30                        # the realm's own great events keep out of this half (test_valley_matters_3 has them)
	t.day = _day()
	t.rest_until = _day() + 100
	t.past = [{"id": "cheap_grain", "day": _day() - 1, "won": "a", "heard": 1, "said": {str(slot): "a"}, "worked": {str(slot): "a"}, "told": {}, "text": "", "sought": [str(slot)]}]
	await _to(TownMatters.rule("after_days"), 11.0)
	await _until(func() -> bool: return t.day == _day(), 4.0)
	var talk := ValleyTalk.of(v)
	var words: Array = []
	for key: String in ["wendel_marsh", "dain_copper"]:
		for hour: float in [11.0, 19.0, 11.0, 17.0]:
			if t.after_line(slot, key).is_empty():
				break
			await _to(0 if hour > float(v.ai_director.clock.hour_f()) else 1, hour)
			var a := res.agent(key)
			print("    %s %.0f h: %s %s at %s" % [key, hour, a.phase, a.activity, a.pos])
			if a.phase == ValleyResidents.PH_INDOORS or a.phase == ValleyResidents.PH_AWAY:
				continue
			LJ.stand(v, a.pos + Vector3(4.0, 0.0, 0.0))
			await LJ.walk_to(self, v, a.pos, 1.3)
			await process_frame
			print("      prompt %s" % LJ.prompt(v))
			await LJ.press(self, v, &"interact")
			await process_frame
			if talk.is_open():
				print("      said %s" % str(talk.last_response.get("lines", [])))
				for l: Dictionary in talk.last_response.get("lines", []):
					if String(l.get("kind", "")) == "matters":
						words.append([key, l["text"]])
				talk.close()
			elif String(vm._ctx.get("kind", "")) == "after":
				words.append([key, vm._ctx["text"]])
				LJ.press_card(v, "close")
			else:
				for id: String in ["close", "leave"]:
					LJ.press_card(v, id)
			await process_frame
	_ok("VM9", words.size() == 2 and String(words[0][1]).contains("paid my price") and String(words[1][1]).contains("barnful") and t.after_line(slot, "wendel_marsh").is_empty(), "a week later both name what he did, once", words)

	# VM15: he looks for nobody; the one he stood by comes to him, once
	t.past = [{"id": "cheap_grain", "day": _day() - TownMatters.rule("after_days"), "won": "a", "heard": 1, "said": {str(slot): "a"}, "worked": {str(slot): "a"}, "told": {}, "text": ""}]
	t.call_after()
	await _to(0 if v.ai_director.clock.hour_f() < 11.0 else 1, 12.0)
	LJ.stand(v, _sq())
	vm._run_cool = 0.0
	came = await _until(func() -> bool: return bool(vm.state()["called"]), 150.0)
	var seeks := String(vm.state()["runner"])
	if came:
		LJ.face(v, res.agent(seeks).pos)
		await process_frame
		await LJ.press(self, v, &"interact")
		await process_frame
		text = _card_text()
		LJ.press_card(v, "close")
	t.call_after()
	_ok("VM15", came and seeks == "wendel_marsh" and text.contains("paid my price") and t.next_news(slot).is_empty() and t.after_line(slot, seeks).is_empty(), "he seeks nobody out: the one he stood by comes to him, once", [came, seeks, text])

	# VM14: two at it, and he sleeps: nobody stands there the next noon. (Found by the thirty days.)
	t.rest_until = 0
	t.day = _day() - 1
	t.cur = {}
	t.past = []
	t.advance({"seed": 11, "day": _day(), "bands": {"grain": "glut"}, "situations": [], "motions": {}, "closed": {}, "can_table": []})
	await _to(0 if v.ai_director.clock.hour_f() < 10.0 else 1, 11.0)
	LJ.stand(v, _sq())
	vm._cool = 0.0
	var on := await _until(func() -> bool: return String(vm.state()["phase"]) in ["wait", "talk", "linger"], 90.0)
	await _to(0, 20.0)
	await process_frame
	var kinds: Array = ValleyMatters.snapshot(v.session)["situations"]
	_ok("VM14", on and String(vm.state()["phase"]) == "" and res.external_hold.is_empty() and kinds.all(func(k: Variant) -> bool: return k is String), "he waits for the evening: they have long gone home", [on, vm.state(), res.external_hold, kinds])

	# VM10
	var c := ValleyCouncil.of(v.session)
	var fid := c.town_faction()
	await _to(posmod(-_day(), ValleyCouncil.sits_every()) + 1, 10.0)
	t.cur = {}
	t.rest_until = _day()
	t.day = _day() - 1
	var snap := ValleyMatters.snapshot(v.session)
	var can: Array = snap["can_table"]
	for e: Dictionary in t.advance({"seed": 11, "day": _day(), "bands": {}, "situations": [], "motions": {}, "closed": {}, "can_table": ["lower_tariff"]}):
		if e.has("began"):
			vm._began(v.session, t, c)
	var mid_id := String(t.cur.get("motion", ""))

	# VM13
	LJ.stand(v, Vector3(6.0, 0.0, 9.0))                     # by the well side of the green, away from the square's places
	vm._cool = 0.0
	var near := await _until(func() -> bool: return String(vm.state()["phase"]) == "linger", 300.0)      # their lines wait for a gap in the street's talk
	var state13 := str(vm.state()).left(300)
	var at2: Array = vm.state()["spot"]
	var off := Vector2(6.0, 9.0).distance_to((at2[0] + at2[1]) * 0.5) if at2.size() == 2 else -1.0
	vm._let_go(v)
	var open_line := ""
	var folk := ""
	var others: Array = []
	for a: ValleyResidents.Agent in res.agents:
		if (folk != "" and open_line != "") or not (a.key in ["rowan_ash", "odile_vane", "edyth_barrow", "marta_quillfeather"]):
			continue
		talk.talking_key = a.key
		if talk.talk_to(talk._person_for({"key": a.key, "name": a.speaker, "role": String(a.person.get("role", "")), "age": a.age})).is_empty():
			continue
		if OneVoice.spoken(talk.last_response) and not (talk.last_response.get("lines", []) as Array).any(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "matters"):
			others.append([a.key, talk.last_response["lines"]])      # one mouth, one matter: this one has the road's news or a great line's
		for l: Dictionary in talk.last_response.get("lines", []):
			if String(l.get("kind", "")) == "matters":
				open_line = String(l["text"])
		talk.choose("matters:folk")
		var fl: Array = talk.last_response.get("lines", [])
		if folk == "":          # the first one asked tells it whole; who comes after takes it as known (VM40)
			folk = String((fl[0] as Dictionary)["text"]) if not fl.is_empty() else ""
		talk.close()
	_ok("VM13", near and off > 0.0 and off < 9.0 and open_line.to_lower().contains("the stall toll") and folk.contains("toll") and folk.contains("I hold with"), "they have it out near where he is; anyone he asks says who, over what, and whom they side with", ["%.1f m" % off, near, state13, open_line, folk, others])
	# VM38: where the paper is, and a second answer that goes further; the row has a number key
	var hear := func(key: String, row: String) -> Array:
		talk.talking_key = key
		talk.talk_to(v.session.deeds.person_by_key(key))
		var menu: Array = (talk.last_response.get("menu", []) as Array).map(func(r: Dictionary) -> String: return String(r["id"]))
		talk.choose(row)
		var said := PackedStringArray((talk.last_response.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l["text"])))
		var next: Array = (talk.last_response.get("menu", []) as Array).map(func(r: Dictionary) -> String: return String(r["id"]))
		talk.close()
		return [menu.find(row), " | ".join(said), next.find("matters:work:b")]
	vm._asked_of.clear()
	var about1: Array = hear.call("torwald_reed", "matters:about")
	var about2: Array = hear.call("torwald_reed", "matters:about")
	var folk1: Array = hear.call("odile_vane", "matters:folk")
	var folk2: Array = hear.call("odile_vane", "matters:folk")
	_ok("VM38", String(about1[1]).contains("The paper is here") and String(about1[1]).contains("ask 3 people") and not String(about2[1]).contains("The realm's council is to vote") and String(about2[1]).contains("would sign for Torwald") and String(about2[1]).contains("hall's door")
		and String(folk1[1]).contains("carries a paper for names") and folk2[1] != folk1[1] and not String(folk2[1]).contains("The realm's council is to vote") and String(folk2[1]).contains("carries a paper for names")
		and [about1, about2, folk1, folk2].all(func(r: Array) -> bool: return int(r[0]) >= 0 and int(r[0]) < 5) and int(about1[2]) >= 0 and int(about1[2]) < 5, "asked, they say where the paper is and what to do with it; asked again, more; by a number key", [about1, about2, folk1, folk2])

	# VM40: the tale is told whole once a day; the next ones asked say in their own words whom they hold with. PLANTED: everybody tells it.
	var tale: Array = []
	for planted: bool in [false, true]:
		ValleyMatters.planted_one_tale = planted
		var said: Array = []
		for k: String in ["odile_vane", "edyth_barrow", "marta_quillfeather"]:
			if said.is_empty():
				vm._asked_of.clear()
			said.append(String((hear.call(k, "matters:folk") as Array)[1]))
		tale.append(said)
	ValleyMatters.planted_one_tale = false
	var whole := func(t: String) -> bool: return t.contains("The realm's council is to vote")
	_ok("VM40", whole.call(tale[0][0]) and not whole.call(tale[0][1]) and not whole.call(tale[0][2]) and tale[0][1] != tale[0][2] and String(tale[0][2]).length() > 8
		and (tale[1] as Array).all(whole), "the first one asked tells it whole, the next two whom they hold with; PLANTED: everybody tells it again", tale)

	# VM39: a keeper who is a side is spoken to from the stall's own card; planted: one who is none has no such row
	var dp: ValleyDeedsPresenter = v._deeds_presenter()
	dp.open_stall(v.session.deeds.person_by_key("dain_copper"))
	await process_frame
	var other_card := _choices()
	LJ.StallHand.shut(v)
	dp.close_card()
	dp.open_stall(v.session.deeds.person_by_key("vela_loom"))
	await process_frame
	var her_card := _choices()
	LJ.press_card(v, "talk")
	await process_frame
	var opened := talk.is_open() and talk.talking_key == "vela_loom" and (talk.last_response.get("menu", []) as Array).any(func(r: Dictionary) -> bool: return String(r["id"]) == "matters:about")
	talk.close()
	_ok("VM39", "talk" in her_card and not ("talk" in other_card) and "buy_grain" in her_card and opened, "a word with the keeper, from the stall's card", [her_card, other_card, opened])

	# VM40: nobody praises the harvest while bread is short or the board tells of hunger (planted: a board that tells of none)
	var dl: Object = v.session.deeds
	var real_board: ValleyQuestBoard = v.session.quest_board
	var hungry := HungryBoard.new(v.session)
	v.session.quest_board = hungry
	var short := bool(dl.call(&"bread_short", v.session.active_settlement_id))
	dl.call(&"update_town_pressure")
	var praised := "plenty" in (dl.get(&"store").get(&"town_reasons") as Array)
	v.session.quest_board = real_board
	var rich := {"prosperity": 0.9, "food_security": 0.9}
	_ok("VM40", short and not praised and "plenty" in (TownPressure.from_settlement(rich, false)["reasons"] as Array) and not ("plenty" in (TownPressure.from_settlement(rich.merged({"bread_short": true}), false)["reasons"] as Array))
		and not ("plenty" in (TownPressure.from_settlement({"prosperity": 0.9, "food_security": 0.65}, false)["reasons"] as Array)), "no full barns in the talk beside a hungry town", [short, praised, dl.get(&"store").get(&"town_reasons")])
	t.cur["heard"] = 1
	var lean0 := c.ledger().leaning(fid, mid_id)
	var side := "a" if lean0.x <= lean0.y else "b"          # he takes up the side that would lose
	var took: Dictionary = vm.act(v, "work:" + side)
	var signed := 0
	var answers: Array = []
	for a: ValleyResidents.Agent in res.agents:
		if t.names_on(slot).size() >= 3:
			break
		if a.speaker == "" or a.activity == "stall_front" or not (a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]):
			continue
		talk.talking_key = a.key
		var npc := talk._person_for({"key": a.key, "name": a.speaker, "role": String(a.person.get("role", "")), "age": a.age})
		if npc == 0 or talk.talk_to(npc).is_empty():
			continue
		var row := false
		for r: Dictionary in talk.last_response.get("menu", []):
			row = row or String(r.get("id", "")) == "matters:name"
		if row:
			talk.choose("matters:name")
			var ls: Array = talk.last_response.get("lines", [])
			answers.append([a.key, String((ls[0] as Dictionary)["text"]).left(60) if not ls.is_empty() else ""])
		talk.close()
		await process_frame
	signed = t.names_on(slot).size()
	var lean1 := c.ledger().leaning(fid, mid_id)
	_ok("VM10", "lower_tariff" in can and mid_id != "" and bool(took.get("ok", false)) and signed == 3 and answers.size() >= 3 and lean1 != lean0, "a motion lies before the council; three names, asked in talk", [can, mid_id, side, lean0, lean1, answers])

	# VM11
	LJ.stand(v, _sq())
	await _to(c.sits_in_days() - 1, 10.0)
	vm._run_cool = 0.0
	came = await _until(func() -> bool: return bool(vm.state()["called"]), 120.0)
	text = ""
	if came:
		LJ.face(v, res.agent(String(vm.state()["runner"])).pos)
		await process_frame
		await LJ.press(self, v, &"interact")
		await process_frame
		text = _card_text()
		LJ.press_card(v, "close")
	await _to(0, 18.0)
	vm._let_go(v)
	vm._cool = 0.0
	var hall := (ValleyLife.of(v).provider("factions") as ValleyFactionHall).hall_pos(v)
	LJ.stand(v, Vector3(hall.x, 0.0, hall.z + 9.0))
	var at_hall := await _until(func() -> bool: return bool(vm.state()["hearing"]) and String(vm.state()["phase"]) == "linger", 200.0)
	ids = PackedStringArray()
	var body := ""
	if at_hall:
		var sp: Array = vm.state()["spot"]
		var m2: Vector2 = (sp[0] + sp[1]) * 0.5
		await LJ.walk_to(self, v, Vector3(m2.x, 0.0, m2.y), 1.8)
		pr = LJ.prompt(v)
		await LJ.press(self, v, &"interact")
		await process_frame
		ids = _choices()
		body = _card_text()
		LJ.press_card(v, "side:" + side)
		await process_frame
		LJ.press_card(v, "close")
	_ok("VM11", came and text.contains("sits tonight") and at_hall and "side:" + side in ids and body.contains("council sits tonight"), "told of it, he comes to the hall and is heard", [text, at_hall, pr, ids, body.left(200)])

	# VM12
	await _to(1, 8.0)
	await _until(func() -> bool: return t.cur.is_empty(), 6.0)
	var mot := c.ledger().get_motion(fid, mid_id)
	var r2: Dictionary = mot.get("result", {})
	var won := bool(r2.get("passed", false)) == (side == "a")
	_ok("VM12", String(mot["status"]) != "open" and t.past.size() == 1 and String(t.past[0]["won"]) == (side if won else TownMatters.other(side)) and won, "the vote is taken, his side has it", [mot["status"], side, r2.get("ayes"), r2.get("nays"), r2.get("baseline_npc_ayes"), r2.get("baseline_npc_nays")])
	await LJ.finish(self, j)
