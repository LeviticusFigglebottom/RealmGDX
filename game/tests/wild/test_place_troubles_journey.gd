extends "res://tests/townlife/test_town_crisis_matters.gd"
## Cloud Y (G128; docs/cloud/y/ENTERING.md): what is wrong in a town, found on coming into it. New Journey by clicks (the realm card
## "Shattered Provinces", seed 5, the country's two rules), then by player commands (town_drive.gd says what is one). The unrest is
## the Chronicle's own on the day the journey begins; nobody writes it in. Set by code, and said so: the purse, the trip that sets
## him down (ET5), the hour's reading in the planted check.
##   ET1  he walks into the quiet town: nothing is opened there
##   ET2  he walks into the troubled one: one Situation, of its crisis, in that town, and somebody calls out to him
##   ET3  the interact key beside a townsman: he is told what it is and whom to see; the journal has it
##   ET4  F5, F9: one Situation still, he has been told, coming in anew opens nothing
##   ET5  out on the road and set down in the town again, as a trip does: not entered twice for the same trouble
##   ET2p planted: the same town with its crisis taken out of the hour's reading opens nothing
## The country is heavy, so what follows is a journey of its own (test_place_troubles_journey_2.gd, `whole`):
##   CM2 to CM7  he goes straight there and lives the matter to its end over three days (test_town_crisis_unrest's own steps)
##   ET6  taken up it was accepted at the director; carried to its end it is closed there, and the town's people say so
##   ET6b what they say is how it came out, not that others settled it
##   ET7  one opening in all of it, and none stands open
## Run: godot --headless --path game --script res://tests/wild/test_place_troubles_journey.gd   (full profile; keep 5 GB free)

var whole := false              # the second file sets it
var et: PlaceTroubles = null
var et_sid := 0
var et_quest := ""


func _here() -> Array:
	return (v.session.quest_board.density.beat_engine.get_quests_by_state("active") as Array).filter(func(q: Dictionary) -> bool: return int(q["settlement_id"]) == et_sid)


func _rec() -> Dictionary:
	return EnteringLog.of(v.session).towns(v.local_slot).get(str(et_sid), {})


func _bind_et() -> void:
	et = ValleyLife.of(v).provider("entering") as PlaceTroubles


## Beside the nearest drawn townsman, by the key: what he said.
func _talk() -> Array:
	var said: Array = []
	for _try in 60:
		var best: SettlementCrowd.Agent = null
		var here := v.player_actor.global_position
		for a: SettlementCrowd.Agent in SettlementTalk.crowd_of(v).drawn_agents():
			if best == null or a.pos.distance_to(here) < best.pos.distance_to(here):
				best = a
		if best == null:
			await D.frames(30)
			continue
		await D.run_to(best.pos, best.pos, 1.5)
		await D.press(&"interact")
		await D.frames(3)
		var tk := SettlementTalk.of(v)
		if tk.is_open():
			for l: Dictionary in (tk.last_response.get("lines", []) as Array):
				said.append(String(l["text"]))
			tk.close()
			await D.frames(4)
			return said
		if tl.card_open():
			await D.click("leave")
		await D.frames(20)
	return said


func _live(e: Dictionary, inn: Dictionary, other: Dictionary) -> void:
	_bind_et()
	et_sid = int((e["town"] as Dictionary)["settlement_id"])
	if whole:
		await _to_its_end(e, inn, other)
		return
	var q_sid := int((other["town"] as Dictionary)["settlement_id"])
	await _walk_to(other)
	await D.frames(150)
	_gate("ET1", int(et.last.get("sid", 0)) == q_sid and not bool(et.last["opened"]) and String(et.last["why"]) == "calm" and EnteringLog.of(v.session).towns(v.local_slot).is_empty(),
		"%s is calm: nothing is opened" % (other["town"] as Dictionary)["name"], str(et.last))
	await _walk_to(e)
	await D.frames(150)
	var cr := tl.crises_at(v, String((e["town"] as Dictionary)["sid"]))
	et_quest = String(et.last.get("quest", ""))
	var here := _here()
	var called := ""
	for _i in 40:
		await D.frames(60)
		for r: Dictionary in v.ai_director.gate.log:
			for b: Variant in (PlaceTroubles._trouble(String(_rec().get("crisis", ""))).get("bark", []) as Array):
				if str(r).contains(String(b)):
					called = String(b)
		if called != "":
			break
	_gate("ET2", bool(et.last.get("opened", false)) and String(et.last["crisis"]) in cr and here.size() == 1 and String(here[0]["quest_id"]) == et_quest,
		"%s has %s: one Situation, '%s'" % [(e["town"] as Dictionary)["name"], str(cr), String(here[0]["situation_kind"]) if not here.is_empty() else "-"], str(et.last))
	_gate("ET2b", called != "", "somebody in the street calls out to him", called)
	var said := await _talk()
	var who := _people(String((e["town"] as Dictionary)["sid"]))
	var told := false
	for s: Variant in said:
		told = told or (String(s).contains(String(who["teller"].get("name", "?"))) and not String(s).contains("{"))
	_gate("ET3", told and bool(_rec().get("heard", false)), "a townsman says what it is and whom to see", str(said).left(420))
	var again := await _talk()
	_gate("ET3b", not again.is_empty() and not again.any(func(s: Variant) -> bool: return said.has(s) and String(s).contains(String(who["teller"].get("name", "?")))), "the next one does not say it again")
	await D.press(&"quick_save")
	await D.frames(6)
	_rec()["heard"] = false                # spoilt, so that only the save can put it right
	et.last = {}
	await _reload()
	_bind_et()
	await D.frames(150)
	_gate("ET4", _here().size() == 1 and String(_here()[0]["quest_id"]) == et_quest and bool(_rec().get("heard", false)) and not bool(et.last.get("opened", false)),
		"quick save, quick load: the one Situation, and he has been told", "%s %s %s" % [str(et.last), str(_rec()), str(_here().size())])
	var c: Vector2 = (e["town"] as Dictionary)["centre"]
	LJ.stand(v, Vector3(20.0, 0.0, 20.0), Vector3.ZERO)
	await D.wait_ground()
	await D.frames(90)
	var out_at := et._at
	LJ.stand(v, Vector3(c.x, 0.0, c.y), Vector3.ZERO)
	await D.wait_ground()
	await D.frames(150)
	_gate("ET5", out_at == 0 and et._at == et_sid and String(et.last["why"]) == "known" and _here().size() == 1, "set down there by a trip: known, no second one", str(et.last))
	# planted: nothing known, nothing open, and the crisis not in the Chronicle's answer of this hour
	var keep := _rec().duplicate()
	var sid := String((e["town"] as Dictionary)["sid"])
	EnteringLog.of(v.session).towns(v.local_slot).erase(str(et_sid))
	var live: Array = tl.crises_at(v, sid).duplicate()
	tl._crises[sid] = []
	var calm := et._enter(v, tl, v.local_slot, tl.town_of(v, sid))
	tl._crises[sid] = live
	_gate("ET2p", not bool(calm["opened"]) and String(calm["why"]) == "calm", "planted: without its crisis the same town opens nothing", str(calm))
	EnteringLog.of(v.session).towns(v.local_slot)[str(et_sid)] = keep


## The matter lived to its end, and what the director has of it.
func _to_its_end(e: Dictionary, inn: Dictionary, other: Dictionary) -> void:
	await super._live(e, inn, other)
	await D.frames(150)
	et_quest = String(_rec().get("quest", ""))
	var st: Dictionary = v.session.quest_board.density.get_slot_state(v.local_slot)
	var acc: Dictionary = (st.get("accepted_quests", {}) as Dictionary).get(et_quest, {})
	var q: Dictionary = v.session.quest_board.density.beat_engine.get_quest(et_quest)
	var news := SettlementReasons.news_for(v.session, v.local_slot, et_sid)
	_gate("ET6", not acc.is_empty() and String(q.get("state", "")) in ["resolved", "moot"] and not bool(_rec()["open"]) and not news.is_empty(),
		"taken up and carried through: the Situation is %s, and it is spoken of" % q.get("state", "-"), str(news).left(300))
	var own := String(TownMatter.mark_on(tm.record(tl, v, "s%d" % et_sid), TownLife.today(v)).get("about", "?")).format({"town": String((e["town"] as Dictionary)["name"])})
	_gate("ET6b", news.has(own) and not news.any(func(n: String) -> bool: return n.contains("other hands than yours")), "in the town's own words for how it came out, not as if others had done it", own)
	_gate("ET7", EnteringLog.of(v.session).towns(v.local_slot).size() == 1 and _here().is_empty(), "one opening in all of it, and none stands open")


func _run() -> void:
	part = "unrest"
	await super._run()
