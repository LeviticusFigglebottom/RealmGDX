extends "res://tests/pr/test_town_riot.gd"
## Cloud PR gate: whoever spoke for a risen town stands before the bench (TownTrial; SIM_CONTRACT 20.30).
## Without a world:
##   TB1 what the Chronicle's events say: called, ended, by whom, how long it is spoken of; PLANTED: another town's end does not end it
##   TB2 each verdict is reached by what is said, and with nobody there it is the Chronicle's own; PLANTED: words that weigh nothing are caught
##   TB3 every end, for every side of his, has its words, for a woman, a man, and one of whom nothing is known; no blank is left in them
## A real journey, by keys, to a case the Chronicle itself has called (a rising that went unheard under a hard ruler; pr_riot_seeds.gd finds them):
##   TB4 the first he speaks with in that town tells him and asks him, and says why him; what if nobody comes; yes: it stands in the journal with its day
##   TB5 whoever saw it and is afraid says of what; the wrong answer ends it for the day, the right one the next day brings them
##   TB6 F5 and F9 in the middle: the same case, the same one brought, the same goal
##   TB7 on the day, at ten, by the door of the house where the bench sits: the case on the court's card, the charge, the witness, his word, the verdict; the
##       Chronicle has it as his doing, and the journal is closed
##   TB8 told as his doing, once; and the one accused stands about, knows him, and thinks well or ill of him
##   -- only=home seed=94: the same in his own town, at the assize stone, spoken with its own people; nobody of theirs is called to stand before it
##   -- way=against: he promises the clerk to speak against them, and is paid when he has
##   (seeds: for and against 15, fine 29, nothing 60)
##   -- way=fine: he pays the clerk before the day       -- way=nothing: he says yes and does not come: the Chronicle judges by its own weight, and he is told
##   godot --headless --path game --script res://tests/pr/test_town_trial.gd [-- only=pure|journey way=for|against|fine|nothing preset=dark_age seed=N years=50]   (exit = failures)

const SEED := "15"

var at_home := false
var heard_out := {}                 # whom he has spoken with already


func _go() -> void:
	opt["way"] = "for"
	opt["seed"] = SEED
	u = U.new("town_trial")
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	at_home = opt["only"] == "home"
	if not opt["only"] in ["journey", "home"]:
		_cases()
		_judged()
		_worded()
		_handed()
	if opt["only"] != "pure":
		await _tried()
	if launcher != null and is_instance_valid(launcher):
		(launcher as Node).queue_free()
	await process_frame
	await process_frame
	quit(u.finish())


func _cases() -> void:
	var ev := func(id: int, day: int, step: int, place: int, who: Array, p0: int, p1: int) -> Dictionary:
		return {"id": id, "kind": TownTrial.KIND, "subkind": step, "place": place, "tick": day * 1440 + 5, "payload0": p0, "payload1": p1,
			"actors": who.map(func(p: int) -> Dictionary: return {"id": p, "type": TownRiot.T_PERSON, "role": 0}) + [{"id": 9, "type": 5, "role": 0}]}
	var evs := [ev.call(1, 100, 1, 7, [70, 71], 105, 6), ev.call(2, 101, 1, 8, [80, 71], 106, 3), ev.call(3, 105, 4, 7, [70, 71, 55], 12, 1)]
	var a := TownTrial.rows(evs)
	u.check(a.size() == 2 and a[0]["end"] == "sent" and a[0]["to"] == 12 and a[0]["side"] == TownTrial.FOR and (a[0]["by"] as Array).has(55) and a[0]["how"] == "opened" and a[0]["bench"] == 105 and TownTrial.open(a[1]) and a[1]["who"] == 80,
		"TB1 the end of one town's case is its own", a)
	u.check(TownTrial.alive(a, 107, 60).size() == 2 and TownTrial.alive(a, 108, 60).size() == 1 and TownTrial.alive(a, 166, 60).is_empty(), "TB1b spoken of for sixty days, and one that nobody ended is not for ever", TownTrial.alive(a, 108, 60))


func _judged() -> void:
	# [the Chronicle's weight, what was done, brought, his side, he was there, believed, the verdict]
	var t := [[85, "opened", false, 0, false, 1.0, 4], [60, "cleared", false, 0, false, 1.0, 3], [50, "unheard", false, 0, false, 1.0, 2],
		[85, "opened", false, 1, true, 1.0, 3], [85, "opened", true, 1, true, 1.0, 2], [60, "unheard", false, 1, false, 1.0, 2], [85, "opened", false, 1, false, 1.0, 4],
		[50, "unheard", false, 2, false, 1.0, 3], [50, "unheard", false, 2, true, 1.0, 4], [85, "opened", true, 0, true, 1.0, 3]]
	var pass_ := func() -> Array: return t.filter(func(r: Array) -> bool: return TownTrial.weigh(r[0], r[1], r[2], r[3], r[4], r[5])["verdict"] != r[6])
	var bad: Array = pass_.call()
	var known: int = TownTrial.weigh(85, "opened", false, 1, true, 1.3)["sum"]
	var thief: int = TownTrial.weigh(85, "opened", false, 1, true, 0.7)["sum"]
	u.check(bad.is_empty() and known < thief, "TB2 let go, fined and sent away, each by what is said; with nobody there by the Chronicle's own scale; a known man weighs more than a thief", [bad.map(func(r: Array) -> Array: return [r, TownTrial.weigh(r[0], r[1], r[2], r[3], r[4], r[5])]), known, thief])
	TownTrial.planted_deaf = true
	var turned := t.filter(func(r: Array) -> bool: return r[6] != (4 if r[0] >= 70 else (3 if r[0] >= 53 else 2)))      # those where a word turned it
	u.check(turned.size() == 6 and pass_.call() == turned, "TB2 PLANTED: a bench that hears nobody is caught", pass_.call())
	TownTrial.planted_deaf = false


## A log as MQ's branch has it: what is written into the entry, and how often.
class TaskLog extends RefCounted:
	var e := {"status": "active"}
	var n := 0

	func accepted_entry(_slot: int, _qid: String) -> Dictionary:
		return e

	func set_task(_slot: int, _qid: String, f: Dictionary) -> bool:
		n += 1
		e["task"] = f.duplicate()
		return true


## TB3b: his task is handed over once, and again when what he has to do has changed; a log without the record is left alone.
func _handed() -> void:
	var l := TaskLog.new()
	var k := {"aim": "Ask Wenna", "scale": 1, "due": 30}
	for _i in 3:
		TownTrial.hand_over(l, 0, "q", k)
	var once := l.n
	TownTrial.hand_over(l, 0, "q", k.merged({"aim": "Speak"}, true))
	TownTrial.hand_over(PlayerQuestLog.new(), 0, "q", k)
	u.check(once == 1 and l.n == 2 and l.e["task"]["aim"] == "Speak" and int(l.e["task"]["scale"]) == 1, "TB3b his task's record is handed over once, and again when it changes", [once, l.n, l.e])


func _worded() -> void:
	var d := TownTrial.doc()
	var bad: Array = []
	for e: String in ["free", "fined", "sent"]:
		for s: String in ["", "_for", "_against"]:
			if not (d["end"] as Dictionary).has(e + s) or not (d["met"] as Dictionary).has(e + s):
				bad.append(e + s)
	for k: String in ["fined_paid", "broken"]:
		if not (d["end"] as Dictionary).has(k) or not (d["met"] as Dictionary).has(k):
			bad.append(k)
	for f: String in TownTrial.FEARS:
		for t: String in ["fear", "say", "fear_yes"]:
			if String((d[t] as Dictionary).get(f, "")) == "":
				bad.append([t, f])
	var a := {}
	for k: String in ["who", "town", "ruler", "day", "in", "house", "wit", "asker", "to", "wage", "fine", "much", "end", "n"]:
		a[k] = "x"
	for sex: String in ["he", "she", "they"]:
		a.merge({"he": d[sex][0], "He": String(d[sex][0]).capitalize(), "him": d[sex][1], "his": d[sex][2]}, true)
		for s: String in _strings(d):
			if s.format(a).contains("{"):
				bad.append(s)
	u.check(bad.is_empty(), "TB3 every end and every side has its words, and no blank is left", bad)


func _strings(x: Variant) -> Array:
	if x is String:
		return [x]
	var out: Array = []
	for y: Variant in ((x as Dictionary).keys().filter(func(k: Variant) -> bool: return k != "doc").map(func(k: Variant) -> Variant: return x[k]) if x is Dictionary else (x if x is Array else [])):
		out.append_array(_strings(y))
	return out


# ------------------------------------------------------------------ a journey

func trial() -> TownTrial:
	return TownTrial.part_of(v)


func _near_case() -> Dictionary:
	if at_home:
		var h := trial().of_town(v, AwayTown.home_of(v))
		return {"rec": {"settlement_id": AwayTown.home_of(v), "name": "home", "pos": Vector2(0, 0)}, "c": h} if TownTrial.phase(v, h) == "before" and int(h["bench"]) - TownLife.today(v) >= 3 else {}
	for rec: Dictionary in v.world.region.design.settlement_recs:
		var c := trial().of_town(v, int(rec["settlement_id"]))
		if TownTrial.phase(v, c) == "before" and int(c["bench"]) - TownLife.today(v) >= 3 and (CityDay.has_day(rec) or VillageDay.has_day(rec)):
			return {"rec": rec, "c": c}
	return {}


func talk() -> ResidentTalk:
	return ValleyTalk.of(v) if at_home else SettlementTalk.of(v)


func wait_live(sid: int) -> bool:
	if not at_home:
		return await super.wait_live(sid)
	await D.frames(60)
	return true


## Who can be spoken with now: [[key, where he stands]].
func about(sid: int, key: String) -> Array:
	if at_home:
		return v.ai_director.residents.agents.filter(func(a: ValleyResidents.Agent) -> bool: return (a.key == key if key != "" else a.age == "adult") and a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and a.activity != "stall_front").map(func(a: ValleyResidents.Agent) -> Array: return [a.key, a.pos])
	return town(sid).agents.filter(func(a: SettlementCrowd.Agent) -> bool: return (a.key == key if key != "" else a.age == "adult" and not a.r.has("watch")) and a.phase != SettlementCrowd.PH_INDOORS and a.place_kind != "stall").map(func(a: SettlementCrowd.Agent) -> Array: return [a.key, a.pos])


func lines() -> Array:
	return (talk().last_response.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l["text"]))


## Up to `key` ("" for the next grown one he has not spoken with), and the interact key, till the talk that opens is theirs.
func talk_with(sid: int, key := "") -> String:
	for _try in 40:
		await D.frames(20)
		if key != "" and not at_home:                    # where the compass has them: it may be a field outside the place
			var w := SettlementTalk.crowd_of(v).whereabouts(sid, key)
			if not bool(w["indoors"]) and Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z).distance_to(w["pos"]) > 12.0:
				LJ.stand(v, Vector3((w["pos"] as Vector2).x + 2.0, 0, (w["pos"] as Vector2).y))
				await D.frames(120)
		var can := about(sid, key).filter(func(x: Array) -> bool: return key != "" or not heard_out.has(x[0]))
		if can.is_empty():
			if key != "" and _try % 8 == 0:
				print("NOTE %s is not to be met at %.1f: %s" % [key, TownLife.hour_of(v), "" if at_home else str(SettlementTalk.crowd_of(v).whereabouts(sid, key)).left(300)])
			ValleyOrientation.pass_minutes(v, 15)
			continue
		var x: Array = can[_try % can.size()]
		var p: Vector3 = x[1]
		LJ.stand(v, Vector3(p.x + 0.9, 0, p.z + 0.9), Vector3(p.x, 0, p.z))
		await D.frames(12)
		for y: Array in about(sid, x[0]):
			p = y[1]
		LJ.face(v, Vector3(p.x, 0, p.z))
		await D.frames(4)
		await D.press(&"interact")
		await D.frames(8)
		if talk().is_open():
			if key == "" or talk().talking_key == key:
				heard_out[talk().talking_key] = true
				return talk().talking_key
			talk().close()
		elif bool(v.call(&"_is_any_modal_open")):
			await D.click("leave")
	return ""


## Speaks with one after another till somebody has the news. Who has a grave matter of their own speaks of that alone (cloud MQ), and is no fault.
func talk_till(sid: int, told: Callable) -> String:
	for _i in 8:
		var k := await talk_with(sid)
		if k == "" or told.call():
			return k
		print("NOTE %s has other things to say: %s" % [k, " ".join(lines()).left(90)])
		talk().close()
		await D.frames(10)
	return ""


func rows_of_talk() -> Array:
	return talk().panel.choice_buttons().map(func(b: Button) -> String: return String(b.get_meta(&"choice_id", "")))


## The row `id` of the open talk, by its button.
func say(id: String) -> String:
	for b: Button in talk().panel.choice_buttons():
		if String(b.get_meta(&"choice_id", "")) == id:
			b.pressed.emit()
			await D.frames(6)
			return " ".join(lines())
	return ""


func entry() -> Dictionary:
	return (v.session.quest_log as PlayerQuestLog).get_entry(TownLife._slot(v), TownTrial.QUEST + String(TownTrial.book(v).get("id", "")))


func card() -> Dictionary:
	return (ValleyLife.of(v).provider("townlife") as TownLife).last_card


## To the house where the bench sits, by its door, the court's row, and the case on the court's card.
func to_bench(sid: int) -> Array:
	if at_home:
		var c: Vector3 = ValleyLawLife.of(v).home_places(v)["court"]
		LJ.stand(v, c + Vector3(0.8, 0.0, 0.0), c)
		await D.frames(40)
		var q := v.interact_prompt()
		await D.press(&"interact")
		await D.frames(8)
		var ids := Array(D.card_ids())
		var ok: bool = await D.click(TownTrial.ROW)
		await D.frames(8)
		return [ok, q, ids]
	var tl := ValleyLife.of(v).provider("townlife") as TownLife
	var hs := TownDuties.house_of(tl, v, "s%d" % sid, "court")
	LJ.stand(v, (hs["pos"] as Vector3) + Vector3(0.0, 0.0, 0.6), hs["pos"])
	await wait_live(sid)
	await D.go_to(hs)
	await D.frames(20)
	var p := v.interact_prompt()
	await D.press(&"interact")
	await D.frames(8)
	var one := Array(D.card_ids())
	var a: bool = await D.click("service:court")
	await D.frames(8)
	var two := Array(D.card_ids())
	var b: bool = await D.click(TownTrial.ROW)
	await D.frames(8)
	return [a and b, p, one, two]


func _reload(sid: int) -> void:
	await D.press(&"quick_save")
	await D.frames(120)
	await D.press(&"quick_load")
	await D.frames(5)
	for _i in 18000:
		await physics_frame
		var w: Variant = launcher.get(&"active_world")
		if not (w is LivingValley) or (w as LivingValley).world == null or (w as LivingValley).world.region == null:
			continue
		v = w
		D.v = v
		if (at_home or town(sid) != null and town(sid).live and not town(sid).ctx.is_empty()) and not v.world.is_held(v.player_actor):
			break
	await D.frames(200)


func _to_day(day: int, hour: float) -> void:
	while TownLife.today(v) < day:
		ValleyOrientation.pass_minutes(v, 60)
		await D.frames(3)
	await hour_to(hour)
	LJ.dry_sky(v)


func _tried() -> void:
	if not await _arrive():
		u.check(false, "TB4 New Journey lays the country")
		return
	await hour_to(9.0)
	var f := _near_case()
	var days := 0
	while f.is_empty() and days < 300:
		ValleyOrientation.pass_minutes(v, 1440)
		await D.frames(2)
		days += 1
		f = _near_case()
	if f.is_empty():
		u.check(false, "TB4 somebody of the near country is called before the bench within %d days" % days, [opt, trial().cases(v)])
		return
	var way := String(opt["way"])
	var rec: Dictionary = f["rec"]
	var c: Dictionary = f["c"]
	var sid := int(rec["settlement_id"])
	var at: Vector2 = rec["pos"]
	var base := int((v.session.chronicle.call(&"trial_state", sid) as Dictionary)["weight"])
	print("NOTE after %d days: %s (%s), weight %d, %s" % [days, rec["name"], rec.get("tier", "?"), base, str(c)])
	v.session.surfaces.credit_coin(TownLife._slot(v), 600)
	LJ.stand(v, Vector3(at.x, 0, at.y))
	await wait_live(sid)
	await hour_to(9.5)
	LJ.dry_sky(v)
	trial().look(v)
	# ---- told, and asked
	var name_ := String(TownTrial.accused(v, c)["call"])
	var asker := await talk_till(sid, func() -> bool: return rows_of_talk().has("trial:yes"))
	var heard := " ".join(lines())
	var r1 := rows_of_talk()
	print("NOTE told by %s: %s | %s" % [asker, heard, str(r1.filter(func(i: String) -> bool: return i.begins_with(TownTrial.PREFIX)))])
	var else_ := await say("trial:what")
	print("NOTE %s" % else_)
	var yes := await say("trial:yes")
	print("NOTE %s" % yes)
	talk().close()
	await D.frames(150)
	var e := entry()
	print("NOTE journal: %s | %s | %s | %s days" % [e.get("title"), e.get("objective"), str(e.get("notes")), str(e.get("days_remaining"))])
	print("NOTE goal line: %s" % v.hud.goal_text())
	var b := TownTrial.book(v)
	u.check(heard.contains(name_) and heard.contains(trial().words(v, c, String((TownTrial.doc()["why"] as Dictionary)["own" if at_home else "stranger"]))) and r1.has("trial:yes") and r1.has("trial:no") and else_ != "" and yes != "" and not (heard + else_ + yes).contains("{"),
		"TB4 the first he speaks with tells him, asks him, and says why him", [asker, heard, r1, yes])
	u.check(e.get("status") == "active" and int(e["days_remaining"]) == int(c["bench"]) - TownLife.today(v) and String(e["objective"]).contains(name_) and v.hud.goal_text().contains(name_) and (e["notes"] as Array).size() == 1, "TB4b in the journal and on the goal line, with its days", [e, v.hud.goal_text()])
	if String(b.get("wit", "")) == "" and way != "nothing":
		u.check(false, "TB5 somebody saw it", b)
	match way:
		"for":
			await _by_word(sid, c, base)
		"against":
			await _against(sid, c)
		"fine":
			await _paid(sid, c, base)
		_:
			await _left(sid, c, base)
	await _afterwards(sid, rec)


func _by_word(sid: int, c: Dictionary, base: int) -> void:
	var b := TownTrial.book(v)
	var wit := String(b["wit"])
	var fear := String(b["fear"])
	var wrong: String = TownTrial.FEARS.filter(func(x: String) -> bool: return x != fear)[0]
	var to := TownTrial.where(v, TownTrial.QUEST + String(b["id"]))
	var got := await talk_with(sid, wit)
	var said := " ".join(lines())
	var rows := rows_of_talk()
	print("NOTE %s: %s | %s" % [b["wit_name"], said, str(talk().panel.choice_buttons().map(func(x: Button) -> String: return x.text).slice(0, 3))])
	var no := await say("trial:say:" + wrong)
	print("NOTE %s" % no)
	var shut := rows_of_talk().filter(func(i: String) -> bool: return i.begins_with(TownTrial.PREFIX)).is_empty()
	talk().close()
	await _to_day(TownLife.today(v) + 1, 10.0)
	var again := await talk_with(sid, wit)
	var ok := await say("trial:say:" + fear)
	print("NOTE next day: %s" % ok)
	talk().close()
	await D.frames(80)
	print("NOTE goal line: %s" % v.hud.goal_text())
	u.check(got == wit and again == wit and said.contains(String((TownTrial.doc()["fear"] as Dictionary)[fear]).left(12)) and rows.has("trial:say:" + fear) and shut and int(TownTrial.book(v).get("ok", 0)) == 1 and ok != "" and not to.is_empty(),
		"TB5 the frightened one: the wrong answer ends it for the day, the right one brings them", [got, wit, said, rows, shut, again, ok, to])
	var goal := String(entry()["objective"])
	await _reload(sid)
	b = TownTrial.book(v)
	u.check(String(b["id"]) == str(int(c["id"])) and int(b["ok"]) == 1 and String(b["wit"]) == wit and String(entry()["objective"]) == goal and entry()["status"] == "active", "TB6 F5 and F9 in the middle: the same case, the same goal", [b, goal, entry().get("objective")])
	var early := await to_bench(sid)
	var ids := Array(D.card_ids())
	print("NOTE before the day: %s | %s" % [card().get("body"), str(ids)])
	await D.click("leave")
	u.check(bool(early[0]) and ids.has("trial:fine") and ids.has("trial:promise") and not ids.has("trial:for"), "TB6b before the day the clerk takes the fine, and nobody is judged", [early, ids])
	await _to_day(int(c["bench"]), 10.2)
	if not at_home:
		LJ.stand(v, Vector3(town(sid).rec["pos"].x, 0, town(sid).rec["pos"].y))
		await wait_live(sid)
	for _i in 0 if at_home else 3000:                                      # he is there by ten, and so are they, walking
		await physics_frame
		var him := String(TownTrial.resident(town(sid), int(c["who"])).get("id", ""))
		if [wit, him].all(func(k: String) -> bool: return k == "" or town(sid).agents.any(func(a: SettlementCrowd.Agent) -> bool: return a.key == k and a.place_kind == WorksCrew.KIND and a.phase == SettlementCrowd.PH_AT)):
			break
	if not at_home:
		print("NOTE crew: %s, %d called" % [town(sid).working.get("id", ""), (town(sid).working.get("who", {}) as Dictionary).size()])
	var on := await to_bench(sid)
	_stands(sid)
	var stood: Array = [] if at_home else town(sid).agents.filter(func(a: SettlementCrowd.Agent) -> bool: return a.place_kind == WorksCrew.KIND)
	print("NOTE the bench: %s | %s | %s | %d stand before it, the witness among them: %s" % [str(on), card().get("body"), str(D.card_ids()), stood.size(), stood.any(func(a: SettlementCrowd.Agent) -> bool: return a.key == wit)])
	var charge := String(card().get("body", ""))
	var want: Dictionary = TownTrial.weigh(base, String(c["how"]), true, TownTrial.FOR, false, TownTrial._cred(v, sid))
	await D.click("trial:for")
	await D.frames(10)
	print("NOTE the verdict: %s | %s" % [card().get("body"), str(card().get("facts"))])
	_ended(sid, on[0] and charge.contains(String(b["wit_name"]).get_slice(" ", 0)) and (at_home or stood.any(func(a: SettlementCrowd.Agent) -> bool: return a.key == wit)), TownTrial.FOR, int(want["verdict"]), [on, charge, want, stood.size()])


## TB7b: while the bench sits whoever is accused stands before it, one body, his face to it, and the key there is the bench's, not his.
func _stands(sid: int) -> void:
	trial().look(v)
	var at: Dictionary = trial().before_bench(v, sid)
	var f: Array = trial().folk_now(v).filter(func(x: Dictionary) -> bool: return int(x["sid"]) == sid)
	var pc := (v.player_actor as Node3D).global_position
	var who := int(trial().of_town(v, sid)["who"])
	var a: Array = [] if sid == TownTrial._home(v) else town(sid).agents.filter(func(x: SettlementCrowd.Agent) -> bool: return int(x.r.get("person", 0)) == who)
	# after a load he is one of the town's people, and comes as they do
	var own: bool = f.is_empty() and a.size() == 1 and a[0].place_kind == WorksCrew.KIND and a[0].phase == SettlementCrowd.PH_AT
	u.check(own or (f.size() == 1 and bool(f[0]["bench"]) and f[0]["pos"] == at.get("pos") and Vector2(pc.x, pc.z).distance_to(f[0]["pos"]) < 6.0 and trial().part_candidates(null, v, Vector3((f[0]["pos"] as Vector2).x, pc.y, (f[0]["pos"] as Vector2).y)).is_empty()),
		"TB7b the one accused stands before the bench", [own, a.map(func(x: SettlementCrowd.Agent) -> Array: return [x.key, x.place_kind, x.phase, TownTrial.resident(town(sid), who).get("id", "")]), town(sid).working.get("who", {}) if town(sid) != null else {}, at, f.map(func(x: Dictionary) -> Array: return [x["call"], x["pos"], x["yaw"], x["bench"]]), pc])


## TB7: the Chronicle has it so, by him; the journal is closed; the card says what it hung on.
func _ended(sid: int, ok: bool, side: int, verdict: int, more: Variant) -> void:
	var c := trial().of_town(v, sid)
	var e := entry()
	print("NOTE journal: %s | %s" % [e.get("status"), str(e.get("notes"))])
	u.check(ok and int(c["side"]) == side and (c["by"] as Array).has(TownRiot.person_of(v)) and c["end"] == TownTrial.ENDS[verdict] and e.get("status") == "completed" and (side == TownTrial.PAID or (card().get("facts", []) as Array).size() >= 2),
		"TB7 it ends as it was weighed (%s), by him, and the journal is closed" % c["end"], [c, e, more])


func _against(sid: int, c: Dictionary) -> void:
	await to_bench(sid)
	print("NOTE the clerk: %s | %s" % [card().get("body"), str(D.card_ids())])
	await D.click("trial:promise")
	await D.frames(8)
	print("NOTE %s | %s | %s" % [card().get("body"), entry().get("title"), entry().get("objective")])
	await D.click("leave")
	await _to_day(int(c["bench"]), 10.2)
	var p0 := purse()
	var base := int((v.session.chronicle.call(&"trial_state", sid) as Dictionary)["weight"])
	var want: Dictionary = TownTrial.weigh(base, String(c["how"]), false, TownTrial.AGAINST, false, TownTrial._cred(v, sid))
	var on := await to_bench(sid)
	_stands(sid)
	print("NOTE the bench: %s" % card().get("body"))
	await D.click("trial:against")
	await D.frames(10)
	print("NOTE the verdict: %s | %s" % [card().get("body"), str(card().get("facts"))])
	_ended(sid, on[0] and purse() - p0 == int(TownTrial.doc()["wage"]), TownTrial.AGAINST, int(want["verdict"]), [on, want, purse() - p0])


func _paid(sid: int, c: Dictionary, base: int) -> void:
	var on := await to_bench(sid)
	print("NOTE the clerk: %s | %s | %s" % [str(on), card().get("body"), str(D.card_ids())])
	var p0 := purse()
	await D.click("trial:fine")
	await D.frames(8)
	print("NOTE %s" % card().get("body"))
	_ended(sid, on[0] and p0 - purse() == TownTrial.fine_of(base) and TownLife.today(v) < int(c["bench"]), TownTrial.PAID, 3, [on, p0 - purse()])


func _left(sid: int, c: Dictionary, base: int) -> void:
	await _reload(sid)
	await _to_day(int(c["bench"]) + 1, 12.0)
	await _to_day(int(c["bench"]) + 2, 9.5)
	var now := trial().of_town(v, sid)
	var e := entry()
	print("NOTE journal: %s | %s" % [e.get("status"), str(e.get("notes"))])
	u.check(now["end"] == ("sent" if base >= TownTrial.SENT else ("fined" if base >= TownTrial.FINED else "free")) and int(now["side"]) == 0 and e.get("status") == "failed" and String(e["notes"][-1]).contains(String(TownTrial.accused(v, now)["call"])),
		"TB7 nobody came: the Chronicle has judged it by its own weight (%s), and the journal says so" % now["end"], [now, base, e])


func _afterwards(sid: int, rec: Dictionary) -> void:
	await D.click("leave")
	await D.frames(20)
	await hour_to(12.0)
	var c := trial().of_town(v, sid)
	var at: Vector2 = rec["pos"]
	LJ.stand(v, Vector3(at.x, 0, at.y))
	await wait_live(sid)
	var key := "broken" if String(opt["way"]) == "nothing" else String(c["end"]) + TownTrial.mine(v, c)
	var pool: Array = ((TownTrial.doc()["end"] as Dictionary)[key] as Array).map(func(t: String) -> String: return trial().words(v, c, t))
	heard_out.clear()
	await talk_till(sid, func() -> bool: return pool.any(func(t: String) -> bool: return " ".join(lines()).contains(t)))
	var after := " ".join(lines())
	talk().close()
	print("NOTE told afterwards: %s" % after)
	trial().look(v)
	var folk := trial()._folk.filter(func(f: Dictionary) -> bool: return int(f["case"]["id"]) == int(c["id"]))
	var said := ""
	var prompt := ""
	var self_ := TownTrial.resident(town(sid), int(c["who"])) if String(c["end"]) != "sent" and not at_home else {}
	if not self_.is_empty():                             # after a load he has a house there, and is one body, not two
		if await talk_with(sid, String(self_["id"])) != "":
			said = " ".join(lines())
			talk().close()
	elif not folk.is_empty():
		var p: Vector2 = folk[0]["pos"]
		LJ.stand(v, Vector3(p.x + 1.2, 0, p.y), Vector3(p.x, 0, p.y))
		await D.frames(300 if int(folk[0]["sid"]) != sid else 60)
		LJ.face(v, Vector3(p.x, 0, p.y))
		await D.frames(20)
		prompt = v.interact_prompt()
		await D.press(&"interact")
		await D.frames(8)
		said = String(card().get("body", ""))
	var near: bool = folk.is_empty() != self_.is_empty() or String(c["end"]) == "sent"      # sent to a town outside the near country: nobody meets them here
	var op := int(v.session.chronicle.call(&"opinion_of", int(c["who"]), TownRiot.person_of(v)))
	print("NOTE %s | %s | thinks %d of him" % [prompt, said, op])
	u.check(pool.any(func(t: String) -> bool: return after.contains(t)), "TB8 told afterwards, as what he did", [key, after])
	var want := trial().words(v, c, String((TownTrial.doc()["met"] as Dictionary)[key]))
	u.check(near and (said == "" and String(c["end"]) == "sent" and folk.is_empty() or said.contains(want if self_.is_empty() else TownTrial.spoken(want))) and signi(op) == int({"for": 1, "fine": 1, "against": -1, "nothing": 0}[String(opt["way"])]), "TB8b whoever stood accused is met again, and knows him", [folk, prompt, said, op])
