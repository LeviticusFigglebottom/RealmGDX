extends SceneTree
## Cloud MQ (docs/cloud/mq/HAMLETS.md): one hamlet's matter lived by a newcomer, by keys. New Journey by its buttons (nothing but the seed
## is set), W along the roads, E, the number keys, the wait key, F5 and F9; where to go he reads off the journal's own goal.
##   HP1  he walks to the nearest hamlet; nobody there wants anything yet of one who has never been (planted: no run before)
##   HP2  there it begins without a board: things stand before the workhouse, and two people are overheard
##   HP3  anybody asked says whom to ask, and the journal has it with its place
##   HP4  the steps lead through its people, the thing outside by its place, and the neighbour hamlet, each found where the goal says
##   HP5  saved in the middle and loaded: the same marks, the same goal
##   HP6  an end by his word: the journal settles it, other things stand there, the price is other, and the next day people speak of it
##   HP6d the same evening: the thing that stays there is looked at by the key, its houses think other of him, and whoever is still about
##        speaks of it
##   HP7  a week after somebody has a word for him; whoever has gone away is not met
##   HP8  the neighbour hamlet, which he rode through and let be, has come to its own end
##   HP9  0 SCRIPT ERROR
## godot --headless --path game --script res://tests/hamlets/test_hamlet_play.gd [-- seed=5] [trade=trade]     (about 15 min; keep 6 GB free)

const HL := preload("res://tests/hamlets/hamlet_play_lib.gd")

var p: Object = null
var seed_val := 5
var fails := 0
var checks := 0
var worked := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_val = int(a.trim_prefix("seed="))
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, more := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["ok  " if ok else "FAIL", id, what, "" if more == "" else "  [" + more.left(500) + "]"])


func _end() -> void:
	var errs: Array = (p.trap.lines as Array).filter(func(l: String) -> bool: return not l.contains("res://") or l.contains(".gd"))
	_gate("HP9", errs.is_empty(), "no SCRIPT ERROR", str(errs))
	print("walked %d m by keys, answered %d who stopped him; keys %s" % [roundi(p.walked_m), p.stopped, str(p.keys_used)])
	print("HAMLET PLAY seed %d: %s" % [seed_val, "PASS" if fails == 0 else "%d FAILED" % fails])
	print("SUMMARY %d/%d" % [checks - fails, checks])
	await p.finish()
	quit(0 if fails == 0 else 1)


func _run() -> void:
	p = HL.new(self, "hamlet%d" % seed_val)
	if not await p.boot(seed_val):
		_gate("HP0", false, "New Journey boots")
		await _end()
		return
	await p.close_all()
	var me: Vector3 = p.pos()
	var recs: Array = p.recs().duplicate()
	recs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["pos"] as Vector2).distance_to(Vector2(me.x, me.z)) < (b["pos"] as Vector2).distance_to(Vector2(me.x, me.z)))
	var rec: Dictionary = recs[0]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("trade="):                    # a matter no near seed has at its nearest village: this one lives by that trade, before he has been there
			rec["trade"] = a.trim_prefix("trade=")
	var hid := String(rec["hamlet_id"])
	var none: bool = p.runs().values().all(func(r: Dictionary) -> bool: return String(r["state"]) == "posted")      # (a notice at home may hang already)
	await p.to_daytime(7.0, 13.0)
	var c := Vector3(rec["pos"].x, 0.0, rec["pos"].y)
	var left: float = await p.travel(c, 14.0, 600.0)
	_gate("HP1", none and left < 40.0, "walked by the road to %s (%s, %s); no matter before he came" % [rec["name"], rec["trade"], rec.get("tier", "")], "%.0f m left, %d m walked" % [left, roundi(p.walked_m)])
	var run: Dictionary = p.runs().get(hid, {})
	if run.is_empty():
		_gate("HP2", false, "a matter begins on riding in", str(p.runs().keys()))
		await _end()
		return
	print("  the matter: %s, %s" % [run["matter"], str((run["people"] as Dictionary).values().map(func(x: Dictionary) -> String: return "%s %s" % [x["name"], str(x["hours"])]))])
	var stands: Array = p.hamlets().things(p.v).filter(func(t: Dictionary) -> bool: return String(t["rec"]) == String(rec["id"]))
	await p.to_daytime(8.0, 16.0)
	var talk := await _overheard(rec, hid)
	_gate("HP2", not stands.is_empty() and talk.size() == 2, "things stand before the workhouse, and two of the village are overheard", "%s; %s" % [str(stands.map(func(t: Dictionary) -> String: return t["model"])), str(talk)])
	if "hear" in OS.get_cmdline_user_args():
		await _end()
		return
	if "after" in OS.get_cmdline_user_args():      # by hand, to look at the weeks after alone: the end is set, not lived
		HamletBook.close(run, "shorn" if (HamletBook.def(run)["ends"] as Dictionary).has("shorn") else String((HamletBook.def(run)["ends"] as Dictionary).keys()[0]), p.day())
		await _after(rec, hid)
		await _end()
		return
	await _ask_anybody(run, rec)
	var saved := false
	var went := {}
	for step in 24:
		run = p.runs()[hid]
		if not HamletBook.open(run):
			break
		var g := HamletBook.goal(run)
		var who := String(g["who"])
		print("  %s day %d | %s" % [p.clock_str(), p.day(), HamletBook.objective(run)])
		if (run["marks"] as Array).size() >= 3 and not saved:
			saved = true
			await _save(hid)
			continue
		went[who] = int(went.get(who, 0)) + 1
		if went[who] > 5:
			break
		if who == HamletBook.HANDS:
			await _work(run)
		elif who == HamletBook.TRACE:
			await _outside(run)
		else:
			await _with(run, who)
	run = p.runs()[hid]
	var far_met := _been_next_door(run)
	_gate("HP4", went.has(HamletBook.TRACE) and went.size() >= 3 and far_met, "the goal led him to its people, outside, and into %s" % run["v"]["other"], "%s marks %s" % [str(went), str(run["marks"])])
	var e: Dictionary = p.v.session.quest_log.get_entry(p.v.local_slot, HamletBook.QUEST + hid)
	var looks: Array = p.hamlets().things(p.v).filter(func(t: Dictionary) -> bool: return String(t["rec"]) == String(rec["id"]))
	_gate("HP6", String(run["end"]) not in ["", HamletBook.LEFT] and String(e.get("status", "")) == "completed" and str(looks) != str(stands), "it ends by his word: '%s'; the village looks other than it did" % run["end"], "%s | %s" % [str(e.get("outcome_note", "")), str(looks.map(func(t: Dictionary) -> String: return t["model"]))])
	if HamletBook.open(run):
		await _end()
		return
	await _evening(rec, run)
	await _after(rec, hid)
	await _end()


func _evening(rec: Dictionary, run: Dictionary) -> void:
	await p.close_all()
	await p.travel(c_of(rec), 14.0, 500.0)
	var at := ValleyHamlets.keep_spot(p.v, run)
	await p.travel(at, 1.2, 60.0)
	p.look_at(at)
	await p.frames(20)
	var asked: String = p.prompt()
	await p.key(KEY_E)
	await p.frames(10)
	var read := String(p.card_spec().get("body", ""))
	await p.close_all()
	var n := int(HamletBook.end_of(run)["regard"])
	var tl := ValleyLife.of(p.v).provider("townlife") as TownLife
	var friends: Array = []
	for e: Dictionary in tl.towns(p.v):
		if String(e["town"]["sid"]) == "s" + String(run["sid"]):
			friends = (e["businesses"] as Array).map(func(b: Dictionary) -> int: return int(tl.state_of(p.v, b).get("friend", 0)))
	# (the house of one he has made an enemy of is shut to him, whatever the others think)
	var foe := HamletBook.shut(run)
	var shut_n := friends.count(-100)
	var foes: int = 0 if foe.is_empty() or n < 0 else (tl.towns(p.v).filter(func(e: Dictionary) -> bool: return String(e["town"]["sid"]) == "s" + String(run["sid"]))[0]["businesses"] as Array).filter(func(b: Dictionary) -> bool: return String(b.get("keeper", "")) == String(foe["name"])).size()
	if shut_n == foes and foes > 0:
		friends = friends.filter(func(f: int) -> bool: return f != -100)
	if not HamletBook.known(run, p.chron()):
		await p.wait_for(["wait_hour"])
	var eve := HamletBook.says_of_it(run, String(rec["id"]), p.chron())
	var there: Array = SettlementTalk.crowd_of(p.v).drawn_agents().filter(func(a: SettlementCrowd.Agent) -> bool: return String(a.town.rec["id"]) == String(rec["id"]) and HamletBook.role_of(run, a.key) == "" and a.age != "child" and a.phase != SettlementCrowd.PH_INDOORS)
	there.sort_custom(func(a: SettlementCrowd.Agent, b: SettlementCrowd.Agent) -> bool: return a.pos.distance_to(p.pos()) < b.pos.distance_to(p.pos()))
	var met := false
	for a: SettlementCrowd.Agent in there.slice(0, 4):
		if not met and await p.talk_with(a.key):
			met = true
			await _leave()
	var spoke: bool = p.heard.any(func(h: String) -> bool: return eve != "" and h.contains(eve))
	_gate("HP6d", read == String(HamletBook.keep(run)["say"]) and not friends.is_empty() and friends.all(func(f: int) -> bool: return signi(f) == signi(n)) and (spoke or not met), "the same evening: '%s' %s" % [asked, read], "%s; friends %s of %d; met somebody %s, spoke of it %s: %s" % [p.clock_str(), str(friends), n, met, spoke, eve])


func _overheard(rec: Dictionary, hid: String) -> Array:
	var said := func() -> Array: return p.hamlets().log.filter(func(l: Dictionary) -> bool: return l["what"] == "overheard" and l["hid"] == hid).map(func(l: Dictionary) -> String: return l["text"])
	var by := ""
	for t: Dictionary in p.runs()[hid]["talkers"]:
		by = String(t["hours"][0][3])
	var gossip := Vector3.INF
	for b: Dictionary in rec["buildings"]:
		if String(b["id"]) == by:
			gossip = Vector3(b["door"].x, 0.0, b["door"].y)
	var spots: Array = p.hamlets().things(p.v).filter(func(t: Dictionary) -> bool: return String(t["rec"]) == String(rec["id"])).map(func(t: Dictionary) -> Vector3: return t["pos"])
	var mid := Vector3(rec["pos"].x, 0.0, rec["pos"].y)
	for i in 14:
		await p.travel(gossip if i % 3 != 2 and gossip.is_finite() else (spots[0] if i % 2 == 0 else mid), 5.0, 60.0)
		for _k in 12:
			await p.idle(1.0)
			if (said.call() as Array).size() >= 2:
				return said.call()
	print("  nobody was overheard (%s; the strip %.1f s, taken till %.1f): near %s, barks of the gate %s" % [p.hamlets().quiet_why, p.v.ai_director.gate.now_s, p.v.ai_director.gate._current_until_s, str(SettlementTalk.crowd_of(p.v).drawn_agents().filter(func(a: SettlementCrowd.Agent) -> bool: return a.pos.distance_to(p.pos()) < 14.0).map(func(a: SettlementCrowd.Agent) -> String: return a.key)), str(p.v.ai_director.gate.log.slice(-4))])
	return said.call()


## The nearest who has no part in it.
func _ask_anybody(run: Dictionary, rec: Dictionary) -> void:
	var told := ""
	for _i in 8:
		var some: Array = SettlementTalk.crowd_of(p.v).drawn_agents().filter(func(a: SettlementCrowd.Agent) -> bool:
			return String(a.town.rec["id"]) == String(rec["id"]) and a.age != "child" and HamletBook.role_of(run, a.key) == "" and a.phase == SettlementCrowd.PH_AT)
		some.sort_custom(func(a: SettlementCrowd.Agent, b: SettlementCrowd.Agent) -> bool: return a.pos.distance_to(p.pos()) < b.pos.distance_to(p.pos()))
		if some.is_empty() or not await p.talk_with(some[mini(_i, some.size() - 1)].key, 4):      # (who keeps a stall sells: then the next)
			await p.idle(2.0)
			continue
		print("  %s asks somebody of %d about; rows %s" % [p.clock_str(), some.size(), str(p.rows().keys())])
		told = await p.say(ValleyHamlets.ASK + String(run["hid"]))
		await _leave()
		if told != "":
			break
	var e: Dictionary = p.v.session.quest_log.get_entry(p.v.local_slot, HamletBook.QUEST + String(run["hid"]))
	var at: Dictionary = ValleyHamlets.quest_at(p.v, p.v.local_slot, HamletBook.QUEST + String(run["hid"]))
	_gate("HP3", told == HamletBook.hint(run) and String(e.get("status", "")) == "active" and String(e.get("objective", "")).contains(String(HamletBook.goal(run)["why"])) and (at.get("at", {}) as Dictionary).has("pos"),
		"one who has no part in it says whom to ask; the journal has it, and its place", "%s | %s" % [told, e.get("objective", "")])


func _leave() -> void:
	var tk := SettlementTalk.of(p.v)
	if tk.is_open():
		if await p.say("farewell") == "" and tk.is_open():
			tk.close()
	await p.frames(8)
	await p.close_all()


## To the person of the goal, at their hour: asked, and then what he has to say to them; never for coin.
func _with(run: Dictionary, role: String) -> void:
	await p.to_daytime(8.0, 16.0)
	await p.travel(ValleyHamlets.person_pos(p.v, run, role), 6.0, 500.0)
	await p.to_daytime(8.0, 16.5)
	var asked_n := func() -> int: return p.hamlets().log.filter(func(l: Dictionary) -> bool: return l["what"] == "asked" and l["hid"] == run["hid"]).size()
	var asked0: int = asked_n.call()
	if not await p.talk_with(String(run["people"][role]["key"])):
		print("  %s was not met: %s" % [run["people"][role]["name"], str(ValleyHamlets.person_pos(p.v, run, role))])
		return
	var hid := String(run["hid"])
	var opened: Array = SettlementTalk.of(p.v).last_response.get("lines", [])
	if asked_n.call() > asked0:
		var beside: Array = opened.filter(func(l: Dictionary) -> bool: return not (String(l.get("kind", "")) in ["deed", "hook", "place"]))
		_gate("HP2m", beside.is_empty(), "the matter is said alone: no greeting, news or gossip in the same breath", str(beside))
	print("  %s: %s" % [run["people"][role]["name"], await p.say(ValleyHamlets.ASK + hid)])
	for _i in 3:
		var mine: Array = p.rows().keys().filter(func(k: String) -> bool: return k.begins_with(ValleyHamlets.DO + hid) and not (p.rows()[k] as Button).text.contains("("))
		if not _been_next_door(p.runs()[hid]):            # he hears the other village first, before he ends anything
			var ends: Array = HamletBook.ways(p.runs()[hid], role).filter(func(w: Dictionary) -> bool: return String(w["end"]) != "").map(func(w: Dictionary) -> String: return "%s%s:%s" % [ValleyHamlets.DO, hid, w["id"]])
			mine = mine.filter(func(k: String) -> bool: return not (k in ends))
		if mine.is_empty():
			break
		print("  he says: %s" % (p.rows()[mine[0]] as Button).text)
		print("  %s: %s" % [run["people"][role]["name"], await p.say(mine[0])])
		if not HamletBook.open(p.runs()[hid]) or not HamletBook.hands(p.runs()[hid]).is_empty():
			break
	await _leave()


static func _been_next_door(run: Dictionary) -> bool:
	return (run["people"] as Dictionary).keys().any(func(r: String) -> bool: return int(run["people"][r]["far"]) == 1 and HamletBook.has(run, "met_" + r))


## The work he has said he will do, piece by piece, each by the key where it lies.
func _work(run: Dictionary) -> void:
	for _i in 12:
		var h := HamletBook.hands(run)
		if h.is_empty():
			break
		var at: Vector3 = p.hamlets().work_spots(p.v, run)[0]
		await p.travel(at, 0.9, 500.0)
		at = p.hamlets().work_spots(p.v, run)[0]
		await p.travel(at, 0.9, 40.0)
		p.look_at(at)
		await p.frames(20)
		var asked: String = p.prompt()
		await p.key(KEY_E)
		await p.frames(10)
		print("  by hand, '%s': %s" % [asked, str((p.hamlets().log.back() as Dictionary).get("text", p.hamlets().log.back()))])
		if HamletBook.hands(run).is_empty():
			print("  %s" % str(p.card_spec().get("body", "")))
			worked += 1
			await p.press_card("close")
		await p.close_all()


func _outside(run: Dictionary) -> void:
	var at: Vector3 = p.hamlets().trace_spot(p.v, run)
	await p.travel(at, 12.0, 500.0)
	at = p.hamlets().trace_spot(p.v, run)
	await p.travel(at, 1.6, 60.0)
	p.look_at(at)
	await p.frames(30)
	print("  by %s: '%s' (he at %s, it at %s, the place at %s)" % [run["v"]["place"], p.prompt(), str(p.pos().round()), str(at.round()), str(run["place"]["cm"])])
	await p.key(KEY_E)
	await p.frames(10)
	print("  %s" % str(p.card_spec().get("body", "")))
	for w: Dictionary in HamletBook.ways(run, HamletBook.TRACE):
		await p.press_card(String(w["id"]))
	await p.press_card("close")
	await p.close_all()


func _save(hid: String) -> void:
	var was: Dictionary = (p.runs()[hid] as Dictionary).duplicate(true)
	await p.key(KEY_F5)
	await p.frames(20)
	(p.runs()[hid]["marks"] as Array).clear()          # spoilt, so that only the save can put it right
	await p.key(KEY_F9)
	await p.idle(4.0)
	p.v = p.launcher.get(&"active_world") as LivingValley
	p.roads = null
	for _i in 60:
		if SettlementTalk.crowd_of(p.v) != null:
			break
		await p.idle(1.0)
	var now: Dictionary = p.runs().get(hid, {})
	_gate("HP5", JSON.stringify(now.get("marks", [])) == JSON.stringify(was["marks"]) and HamletBook.objective(now) == HamletBook.objective(was), "saved in the middle, loaded: the same knowledge, the same goal", str(now.get("marks", [])))


func _after(rec: Dictionary, hid: String) -> void:
	var run: Dictionary = p.runs()[hid]
	var bp := HamletBook.price_bp(run, p.day())
	# the days go by in the country, by the wait key, away from both villages
	var c := Vector2(rec["pos"].x, rec["pos"].y)
	var place := Vector3(float(run["place"]["cm"][0]) / 100.0, 0.0, float(run["place"]["cm"][1]) / 100.0)
	await p.travel(c_of(rec), 14.0, 500.0)
	await p.until_day(int(run["end_day"]) + 1)
	await p.to_daytime(8.5, 15.0)
	var folk := ""
	for _i in 6:
		if folk != "":
			break
		await p.travel(c_of(rec), 14.0, 200.0)
		var there: Array = SettlementTalk.crowd_of(p.v).drawn_agents().filter(func(a: SettlementCrowd.Agent) -> bool: return String(a.town.rec["id"]) == String(rec["id"]) and HamletBook.role_of(run, a.key) == "" and a.age != "child")
		there.sort_custom(func(a: SettlementCrowd.Agent, b: SettlementCrowd.Agent) -> bool: return a.pos.distance_to(p.pos()) < b.pos.distance_to(p.pos()))
		print("  %s day %d, he is at %s, %d of the village about" % [p.clock_str(), p.day(), str(p.pos().round()), there.size()])
		if there.is_empty():
			await p.to_daytime(8.5, 15.0)
			await p.idle(3.0)
		elif await p.talk_with(there[mini(_i, there.size() - 1)].key):      # (who keeps a stall sells: then the next)
			await _leave()
			folk = HamletBook.folk(run, String(rec["id"]))
	var greeted := false
	for _i in 40:
		greeted = p.hamlets().log.any(func(l: Dictionary) -> bool: return l["what"] == "greeted" and l["hid"] == hid)
		if greeted:
			break
		await p.idle(1.0)
	_gate("HP6c", greeted, "somebody of the village calls out to him: %s" % HamletBook.end_of(run)["greet"])
	_gate("HP6b", bp != 0 and folk != "" and p.heard.any(func(h: String) -> bool: return h.contains(folk)), "the day after, the first he speaks with says what the village is now; its prices are other by %d in the thousand" % (bp / 10), folk)
	await p.travel(place, 16.0, 500.0)
	var want := int(run["end_day"]) + int(HamletBook.rule("after_days"))
	await p.until_day(want)
	await p.to_daytime(8.0, 14.0)
	run = p.runs()[hid]
	var w := HamletBook.after(run, p.day())
	var gone: Array = HamletBook.end_of(run).get("gone", [])
	if not w.is_empty():
		await p.travel(ValleyHamlets.person_pos(p.v, run, String(w["role"])), 6.0, 600.0)
		await p.to_daytime(8.0, 16.5)
		await p.talk_with(String(run["people"][String(w["role"])]["key"]))
		print("  week: %s, state %s, %s" % [p.clock_str(), run["state"], JSON.stringify(SettlementTalk.of(p.v).last_response).left(900)])
		await _leave()
	var away: bool = gone.all(func(r: String) -> bool:
		var a := ValleyHamlets.agent(p.v, String(run["people"][r]["key"]))
		return a == null or a.phase == SettlementCrowd.PH_INDOORS)
	_gate("HP7", not w.is_empty() and String(run["state"]) == "said" and p.heard.any(func(h: String) -> bool: return h.contains(String(w["say"])) or (not (w["gift"] as Dictionary).is_empty() and h.contains(String(w["gift"]["say"])))) and away, "a week after, %s has a word for him; %d gone away" % [run["people"].get(String(w.get("role", "")), {}).get("name", "nobody"), gone.size()], str(w.get("say", "")))
	# (A notice at home makes a run too, of a village he has never seen: "posted", neither open nor over. Only where he has been counts.)
	var others: Array = p.runs().values().filter(func(r: Dictionary) -> bool: return String(r["hid"]) != hid and String(r["state"]) != "posted")
	for _i in 40:
		if others.is_empty() or others.any(func(r: Dictionary) -> bool: return not HamletBook.open(r)):
			break
		await p.travel(place, 16.0, 500.0)
		await p.until_day(p.day() + 1)
	_gate("HP8", others.any(func(r: Dictionary) -> bool: return String(r["end"]) == HamletBook.LEFT), "the hamlet he rode through and let be came to its own end without him", str(others.map(func(r: Dictionary) -> String: return "%s %s %s: %s" % [r["v"]["village"], r["state"], r["end"], r["sum"]])))


static func c_of(rec: Dictionary) -> Vector3:
	return Vector3(rec["pos"].x, 0.0, rec["pos"].y)
