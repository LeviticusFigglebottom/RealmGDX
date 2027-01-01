extends SceneTree
## Persuasion only where something is at stake (TalkStakes), in a journey, by the talk's own rows.
##   TS1  nothing at stake: no row to persuade, bribe or threaten; planted: one for nothing is seen
##   TS2  the bed: asked for less and won, the row, the room's rate and the door say the same lower price tonight, and the old one the next night
##   TS3  one try: lost, the row is gone for today, and the price stands
##   TS4  loaded again: the same throw; planted: thrown anew, it is not
##   TS5  somebody who cannot stand him: lost, he turns away; won, he hears him, with questions, today
##   TS6  the guard: half the fine, on the card and in the talk, and that is what the purse pays; the charge is answered
##   TS7  silence: the row has its word of the odds, and is asked once a day
##   TS9  one who mourns: a word, and to leave; planted: not known, they are asked for the news
##   TS10 he did it, and they know it: nothing but to go
##   TS11 roused from bed, nobody is asked for the news
##   TS8  the word is the real chance's; planted: made up, it is seen. No number stands on any row but a price
##   godot --headless --path game --script res://tests/people_p4/test_talk_stakes.gd

const LJ := preload("res://tests/life/life_journey.gd")

var _failed := 0
var _checks := 0
var v: LivingValley
var talk: ValleyTalk
var dl: ValleyDeeds
var slot := 0
var rows_seen: Array = []


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("  [%s] %s :: %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(700)])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _row(id: String) -> String:
	for r: Dictionary in talk.last_response.get("page", []):
		if String(r["id"]).begins_with(id):
			if not rows_seen.has(r["label"]):
				rows_seen.append(r["label"])
			return String(r["label"])
	return ""


func _said() -> Array:
	return (talk.last_response.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l["text"]))


func _hour(h: int) -> void:
	v.set_process(true)
	for _i in 24:
		if ValleyOrientation.visible_minute(v) % 1440 / 60 == h:
			break
		ValleyLawLife.pass_minutes(v, 60)
		for _f in 3:
			await process_frame
	for _i in 60:
		await process_frame
	v.set_process(false)


func _tries() -> Dictionary:
	return TalkMenu.register(v.session).tries(slot)


## A bed is asked for: by the row of her own scene while one runs with her, else by the room's.
func _ask_bed() -> void:
	talk.choose("scene:row:bed" if _row("scene:row:bed") != "" else String(FlagonRoom.ASK))


func _bed() -> void:
	var marta := dl.person_by_key("marta_quillfeather")
	var sf := v.session.surfaces
	ValleyManor.of(v.session).purse_move(slot, 500)
	var rate := sf.room_rate(FlagonRoom.INN_ID, slot)
	talk.talk_to(marta)
	_ask_bed()
	var row := _row("stake:bed")
	if row == "":
		_ok("TS2", false, "setup: she lets a room", [_said(), talk.last_response["page"]])
		return
	TalkStakes.planted = "won"
	talk.choose("stake:bed")
	TalkStakes.planted = ""
	var less := sf.room_rate(FlagonRoom.INN_ID, slot)
	_ok("TS2", less < rate and less >= rate / 2 and _row(FlagonRoom.TAKE).contains(str(less)) and RegEx.create_from_string("[0-9]{2}:[0-9]{2}").search(_row(FlagonRoom.TAKE)) != null and _row("stake:bed") == "", "won: the lower price on the row and at the counter", [rate, less, _row(FlagonRoom.TAKE), _said()])
	var again := TalkMenu.new()
	again.from_dict(slot, JSON.parse_string(JSON.stringify(TalkMenu.register(v.session).to_dict(slot))))
	_ok("TS2", JSON.stringify(again.tries(slot)) == JSON.stringify(_tries()) and not _tries().is_empty(), "and it is saved", _tries())
	talk.close()
	(_tries().values()[0] as Dictionary)["until"] = int(v.session.chronicle.call(&"get_tick")) - 1
	_ok("TS2", sf.room_rate(FlagonRoom.INN_ID, slot) == rate, "tomorrow it is what it was", sf.room_rate(FlagonRoom.INN_ID, slot))
	_tries().clear()
	talk.talk_to(marta)
	_ask_bed()
	TalkStakes.planted = "lost"
	talk.choose("stake:bed")
	TalkStakes.planted = ""
	var gone := _row("stake:bed") == ""
	talk.close()
	talk.talk_to(marta)
	_ask_bed()
	_ok("TS3", gone and _row("stake:bed") == "" and _row(FlagonRoom.TAKE).contains(str(rate)) and sf.room_rate(FlagonRoom.INN_ID, slot) == rate, "lost: no second try today, the price stands", [_said(), rate])
	talk.close()
	_tries().clear()


func _throws() -> Array:
	var out: Array = []
	for k: String in ["marta_quillfeather", "orin_forge", "harl_tenpenny", "wendel_marsh", "vela_loom", "tessa_road"]:
		out.append(TalkStakes.throw({"key": k, "npc": dl.person_by_key(k), "store": dl.store, "session": v.session}, "bed"))
	return out


func _hated() -> void:
	var her := dl.person_by_key("vela_loom")
	var pid := dl.person_of(slot)
	dl.store.nudge_rel(her, pid, -2000)
	talk.talk_to(her)
	var row := _row("stake:hear")
	var none := _row("topic:") == "" and _row("menu:questions") == ""
	TalkStakes.planted = "lost"
	talk.choose("stake:hear")
	TalkStakes.planted = ""
	var shut := bool(talk.last_response.get("closed", false))
	talk.close()
	talk.talk_to(her)
	_ok("TS5", row != "" and none and shut and _row("stake:hear") == "", "lost: she turns away, and will not be asked again today", [row, dl.store.opinion(her, pid), _said()])
	talk.close()
	_tries().clear()
	talk.talk_to(her)
	TalkStakes.planted = "won"
	talk.choose("stake:hear")
	TalkStakes.planted = ""
	_ok("TS5", talk.is_open() and _row("menu:questions") + _row("topic:") != "" and _row("stake:hear") == "", "won: she hears him", [_said(), talk.last_response["page"]])
	talk.close()
	dl.store.nudge_rel(her, pid, 2000)
	_tries().clear()


func _theft() -> Dictionary:
	var torwald := v.ai_director.residents.agent("torwald_reed")
	dl.record(slot, &"Theft", {"victim_key": "vela_loom", "pos": torwald.pos + Vector3(1.0, 0.0, 0.0), "observers": v.deeds_presenter.observers(), "magnitude": 1.0, "coin": 20, "report_to": "torwald_reed"})
	for _h in 24:
		if not dl.arrest_goal(slot).is_empty():
			break
		dl.advance_minutes(60)
	return dl.arrest_goal(slot)


func _silence() -> void:
	var seen := false
	for id: int in dl.store.persons:
		if dl.talk_stake(dl.person_of(slot), id).is_empty() or int(dl.arrest_goal(slot).get("guard", 0)) == id:
			continue
		talk.talk_to(id)
		var before := _row("attitude:bribe")
		if before == "":
			talk.close()
			continue
		seen = true
		var tm := TalkMenu.register(v.session)            # (and had they a wish besides, what he has to keep quiet stands above it)
		var now: Dictionary = (tm._now[slot] as Dictionary).duplicate(true)
		now["offers"] = [{"id": "hook:ask", "label": "What do you need?"}] + (now["offers"] as Array)
		var tops: Array = []
		for plant: bool in [false, true]:
			TalkMenu.planted_wants_first = plant
			tops.append(String(tm._rows(talk.menu_ctx(), now, now["offers"])[0]["id"]))
		TalkMenu.planted_wants_first = false
		_ok("TS7", String(tops[0]).begins_with("attitude:") and tops[1] == "hook:ask", "what he has to keep quiet stands above what they want of him; planted: below", tops)
		TalkStakes.planted = "word"
		talk.choose("menu:back")
		talk.close()
		talk.talk_to(id)
		var made_up := _row("attitude:threaten")
		TalkStakes.planted = ""
		talk.close()
		talk.talk_to(id)
		talk.choose("attitude:bribe")
		var after := _row("attitude:bribe")
		talk.close()
		talk.talk_to(id)
		_ok("TS7", before.contains("[") and after == "" and _row("attitude:bribe") == "", "the witness: a word of the odds, and one try", [before, after, _row("attitude:bribe"), _said()])
		var real := TalkStakes.word_of(float((dl.dialogue.odds(dl.person_of(slot), id, "threaten", true) as Dictionary)["p"]))
		_ok("TS8", real != "likely" and made_up.contains("[likely") , "planted: a made-up word is not the chance's", [real, made_up])
		talk.close()
		break
	if not seen:
		_ok("TS7", false, "setup: a witness he knows of")


func _guard() -> void:
	var law := ValleyLaw.of(v.session)
	var g := dl.arrest_goal(slot)
	law.charge_known(slot)
	var full := law.fine_due(slot, law.charges_here(slot))
	v.deeds_presenter.open_arrest()
	var ids: PackedStringArray = (v.hud_orchestrator.interaction_card as Object).call(&"choice_ids")
	_ok("TS6", ids.has("stake:fine") and ids.find("stake:fine") < ids.find("arrest:resist"), "the card at his arrest has the row", ids)
	v.deeds_presenter.close_card()
	talk.talk_to(int(g.get("guard", 0)))
	var row := _row("stake:fine")
	full = int(_row("arrest:pay").get_slice("(", 1))              # (what the talk asks: the days since may have added to it)
	TalkStakes.planted = "won"
	talk.choose("stake:fine")
	TalkStakes.planted = ""
	var pay := _row("arrest:pay")
	var p0 := dl.purse_coin(slot)
	var said := _said()
	talk.choose("arrest:pay")
	var paid := p0 - dl.purse_coin(slot)
	_ok("TS6", row != "" and paid == full - full / 2 and pay.contains(str(paid)) and law.open_charges(slot).is_empty() and dl.arrest_goal(slot).is_empty(), "half the fine, and it is answered", [row, said, pay, full, paid])
	talk.close()


## Somebody near of `npc` dies: what he may say to them is a word, and to leave.
func _grief() -> void:
	var st: Object = dl.store
	var npc := 0
	var dead := 0
	for k: String in ["wendel_marsh", "marta_quillfeather", "orin_forge", "vela_loom", "edyth_barrow", "odile_vane", "tessa_road"]:
		for r: Dictionary in st.relationships(dl.person_by_key(k)):
			if npc == 0 and (int(r.bonds) & (PeopleEnums.B_KIN | PeopleEnums.B_SPOUSE)) != 0 and (int(st.persons[int(r.to)].flags) & PeopleEnums.P_ALIVE) != 0 and not st.is_player(int(r.to)):
				npc = dl.person_by_key(k)
				dead = int(r.to)
	if npc == 0:
		npc = dl.person_by_key("wendel_marsh")
		dead = dl.person_by_key("tessa_road")
		st.nudge_rel(npc, dead, 0, 0, PeopleEnums.B_KIN)
	var p: Dictionary = st.persons[dead]
	var was := [int(p.flags), int(p.death_tick)]
	p.flags = int(p.flags) & ~PeopleEnums.P_ALIVE
	p.death_tick = int(st.tick)
	talk.talk_to(npc)
	var ids: Array = talk.last_response["page"].map(func(x: Dictionary) -> String: return String(x["id"]))
	var opens := _said()
	var row := _row("menu:sorry")
	talk.choose("menu:sorry")
	_ok("TS9", ids[-2] == "menu:sorry" and not ids.any(func(i: String) -> bool: return i.begins_with("menu:q") or i.begins_with("topic:") or i.begins_with("stake:") or i.begins_with("flagon:")) and row.contains(st.first_name(dead)) \
		and _row("menu:sorry") == "" and opens.size() == 1, "one who mourns: a word, and to leave", [opens, ids, row, _said()])
	talk.close()
	TalkWords.planted_glue = true
	talk.talk_to(npc)
	_ok("TS9", _row("menu:sorry") == "" and talk.last_response["page"].size() > 1, "planted: not known, he is asked for the news", talk.last_response["page"])
	TalkWords.planted_glue = false
	talk.close()
	st.submit_deed({"kind": "Kill", "agent": dl.person_of(slot), "targets": [dead], "place": st.venue, "magnitude": 1.0, "payload": [0, 0], "witnesses": [npc], "trace": 2, "slot": slot})
	st.advance_ticks(0)
	talk.talk_to(npc)
	_ok("TS10", talk.last_response["page"].size() == 1 or not dl.arrest_goal(slot).is_empty(), "he did it, and they know: nothing to say", [_said(), talk.last_response["page"]])
	talk.close()
	p.flags = was[0]
	p.death_tick = was[1]


func _asleep() -> void:
	await _hour(2)
	for _i in 30:
		await process_frame
	var one := ""
	for a: ValleyResidents.Agent in talk._residents().agents:
		if a.activity == "asleep" and a.age != "child" and dl.person_by_key(a.key) != 0:
			one = a.key
			break
	if one == "":
		_ok("TS11", false, "setup: somebody asleep at two", talk._residents().agents.map(func(a: ValleyResidents.Agent) -> String: return a.activity))
		return
	talk.talking_key = one
	talk.talk_to(dl.person_by_key(one))
	_ok("TS11", _row("menu:questions") + _row("topic:") + _row("menu:who") == "", "roused from bed, nobody is asked for the news", [one, _said(), talk.last_response["page"]])
	talk.close()


func _go() -> void:
	LJ.FD.rooms = RoomsSwitch.NEW_JOURNEYS               # the rooms a player has
	var j := await LJ.begin(self, "talk_stakes")
	FlagonDoor.one_verb = true
	if not bool(j.ok):
		_ok("TS1", false, "New Journey", j.error)
		quit(1)
		return
	v = j.v
	slot = v.local_slot
	for _i in 20:
		await process_frame
	v.set_process(false)
	talk = ValleyTalk.of(v)
	dl = v.session.deeds
	var wrong: Array = []
	for k: String in ["orin_forge", "wendel_marsh", "tessa_road", "harl_tenpenny", "odile_vane", "rowan_ash"]:
		talk.talk_to(dl.person_by_key(k))
		if _row("stake:") + _row("attitude:") != "":
			wrong.append([k, talk.last_response["page"]])
		talk.close()
	TalkStakes.planted = "always"
	talk.talk_to(dl.person_by_key("orin_forge"))
	var planted := _row("stake:") != ""
	TalkStakes.planted = ""
	talk.close()
	_ok("TS1", wrong.is_empty() and planted, "nothing at stake, no row; planted: one is seen", wrong)
	await _hour(20)
	_bed()
	var a := _throws()
	var same := a == _throws()
	TalkStakes.planted = "dice"
	var other := a != _throws()
	TalkStakes.planted = ""
	await _asleep()
	_ok("TS4", same and other and a.min() < a.max(), "the throw stands; planted: thrown anew it does not", a)
	var fair := true
	for p: float in [0.2, 0.5, 0.8]:
		var won := 0
		for i in 2000:
			won += int(TalkStakes.throw({"key": "somebody_%d" % i, "npc": 1, "store": dl.store, "session": v.session}, "bed") < p)
		fair = fair and absf(won / 2000.0 - p) < 0.04
	_ok("TS4", fair, "over 2000 people it falls as often as the chance says")
	await _hour(10)                                  # (awake: one roused from bed answers no questions either)
	_hated()
	var g := _theft()
	_ok("TS6", not g.is_empty(), "setup: the watch wants him", g)
	_silence()
	_guard()
	_grief()
	var numbers := rows_seen.filter(func(l: String) -> bool: return l.contains("%") or (l.begins_with("(Persuade)") and RegEx.create_from_string("[0-9]").search(l) != null))
	_ok("TS8", numbers.is_empty() and rows_seen.any(func(l: String) -> bool: return l.contains("likely:") or l.contains("even:")), "a word and a reason, no number", rows_seen)
	v.set_process(true)
	await LJ.finish(self, j)
	print("TALK STAKES: %s (%d checks, %d failed)" % ["PASS" if _failed == 0 else "FAIL", _checks, _failed])
	quit(1 if _failed > 0 else 0)
