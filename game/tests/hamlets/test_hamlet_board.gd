extends SceneTree
## Cloud MQ (QA AUDIT_9: "the country is worth going to, and nobody tells him that it is there"): what sends a newcomer out. New Journey
## by its buttons, by keys. Set by code, and said so: the guided road is put aside by its own choice in the journal (OrientationLine).
##   HO1  while the first evening guides him nothing of this hangs or is said; as soon as he goes his own way a notice hangs there and the line of
##        one with nothing in hand names a village, the way there, and why; planted: an hour without a word. (Until 31 December the guided road
##        said it as its last word; the road has been Wilkin's line since, and has none.)
##   HO2  the free goal line at home names that village and the compass has its place; no goal breaks off in the middle of a sentence
##   HO3  the board's card has a notice from a village among its five; clicked, the journal, the goal and the compass lead there
##   HO4  on the road and in the village the free goal line knows where he is
##   HO4c on the road to the village that called, neither line nor compass turns to one that lies nearer (seed 2 has such places)
##   HO4b in the village the line names one person, the compass leads there, and they begin of themselves; the counters have heard of it
##   HO4d the card of a house whose keeper has a part in it has a row to speak with them, not about the shop
##   HO5  met again they do not say the same piece twice; the row to ask is there when there is something new
##   HO6  a day later another notice; a small errand taken is done by a word to somebody of a village, paid once, and saved (F5, F9)
##   HO7  whoever a notice calls missing is cast for nothing and asks for nobody (planted: without the rule the first one is)
##   HO8  0 SCRIPT ERROR
## godot --headless --path game --script res://tests/hamlets/test_hamlet_board.gd [-- seed=1]      (about 12 min)

const HL := preload("res://tests/hamlets/hamlet_play_lib.gd")
const QuestGoalT := preload("res://quests/quest_goal.gd")

var p: Object = null
var seed_val := 1
var fails := 0
var checks := 0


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
	print("%s %s %s%s" % ["ok  " if ok else "FAIL", id, what, "" if more == "" else "  [" + more.left(700) + "]"])


func _goal() -> String:
	return ValleyFirstHour.of(p.v).goal()


## Where the compass leads: the quest he follows, else the point of a free goal line (ValleyHUD).
func _point() -> Vector3:
	var e := QuestGoalT.tracked(p.v, 0)
	var at: Dictionary = QuestGoalT.place(p.v, 0, e) if not e.is_empty() else {}
	return at["pos"] if at.has("pos") else p.v.hud.get(&"goal_point")


func _run() -> void:
	p = HL.new(self, "hamletboard%d" % seed_val)
	p.own_way = false                                 # HO1 looks at the first evening, and lets it go
	if not await p.boot(seed_val):
		_gate("HO1", false, "New Journey boots")
	else:
		await _all()
	var errs: Array = (p.trap.lines as Array).filter(func(l: String) -> bool: return l.contains(".gd"))
	_gate("HO8", errs.is_empty(), "no SCRIPT ERROR", str(errs))
	print("HAMLET BOARD seed %d: %s" % [seed_val, "PASS" if fails == 0 else "%d FAILED" % fails])
	print("SUMMARY %d/%d" % [checks - fails, checks])
	await p.finish()
	quit(0 if fails == 0 else 1)


func _all() -> void:
	await p.close_all()
	await p.idle(2.0)
	var b := ValleyHamlets.book(p.v)
	var o := ValleyOrientation.of(p.v)
	var before: bool = ValleyHamlets.guided(p.v) and b.board_rows(0).is_empty() and ValleyHamlets.free_goal(p.v) == ""
	print("  guided %s, status '%s', %d notices, free goal '%s'" % [ValleyHamlets.guided(p.v), o.line().status(0), b.board_rows(0).size(), ValleyHamlets.free_goal(p.v)])
	o.choose("skip")
	ValleyHamlets.planted_still_guided = true
	var mute: bool = ValleyHamlets.guided(p.v) and ValleyHamlets.free_goal(p.v) == ""
	ValleyHamlets.planted_still_guided = false
	await p.idle(3.3)
	var rows := b.board_rows(0)
	var said := ValleyHamlets.free_goal(p.v)
	var named: Array = p.recs().filter(func(r: Dictionary) -> bool: return said.contains(String(r["name"])))
	_gate("HO1", before and mute and not ValleyHamlets.guided(p.v) and rows.size() == 1 and named.size() == 1, "he goes his own way: a notice hangs, and the line says: %s" % said, "%s %s %s %s" % [before, mute, str(rows.size()), str(named.size())])
	if rows.is_empty():
		return
	var village := String(rows[0]["settlement_name"])
	var free := ValleyHamlets.free_goal(p.v)
	await p.idle(1.5)
	var broken: Array = []
	for t: String in ["What You Left Behind: Sallow Jack, the green. Sallow Jack wants sixty in coin, or a name, for a letter that says who you were.", free]:
		var w := ValleyFirstHour.whole(t, 96)
		if w.length() > 96 or not (w.ends_with(".") or w.ends_with("!") or w.ends_with("?") or w.ends_with("\"")) or not t.begins_with(w.trim_suffix(".")):
			broken.append(w)
	_gate("HO2", _goal().contains(village) and _point().is_finite() and Vector2(_point().x, _point().z).length() > 200.0 and broken.is_empty(), "the free goal line: %s" % _goal(), "%s %s" % [str(_point()), str(broken)])
	# the board, by the key
	await p.to_daytime(8.0, 17.0)
	var at := ValleyDeeds.NOTICE_BOARD_POS
	await p.go(Vector3(at.x, 0.0, at.z), 1.8)
	p.look_at(at)
	await p.frames(20)
	await p.key(KEY_E)
	await p.frames(12)
	var ids: PackedStringArray = p.card_ids()
	var mine := "accept:" + String(b.board_rows(0)[0]["quest_id"])
	var words := ""
	for c: Dictionary in p.card_spec().get("choices", []):
		if String(c.get("id", "")) == mine:
			words = "%s | %s" % [c["text"], c["hint"]]
	await p.press_card(mine)
	await p.frames(10)
	await p.close_all()
	await p.idle(2.0)
	var qid := mine.trim_prefix("accept:")
	var run := b.run_by_quest(0, qid)
	var e: Dictionary = p.v.session.quest_log.get_entry(p.v.local_slot, qid)
	_gate("HO3", ids.has(mine) and String(run.get("state", "")) == "asked" and String(e.get("status", "")) == "active" and _goal().contains(village) and _point().is_finite(), "the board: %s" % words, "%s | %s | %s" % [str(ids), _goal(), str(_point())])
	if run.is_empty():
		return
	# out there
	p.v.session.quest_log.pin_quest(p.v.local_slot, "")
	var who := String(HamletBook.goal(run)["who"])
	var rec: Dictionary = ValleyHamlets.town(p.v, String(run["id"])).rec
	var arr := Vector3(rec["arrival"].x, 0.0, rec["arrival"].y)
	# from home to that village and round about: wherever another one lies nearer, the line and the compass keep to the one that called
	var hero: Node3D = p.v.player_actor
	var stood := hero.global_position
	var others := 0
	var turned: Array = []
	var way: Vector2 = rec["pos"]
	for k in range(4, 10):
		for side: float in [-0.6, -0.4, -0.2, 0.0, 0.2, 0.4, 0.6]:
			var q := way * float(k) / 10.0 + way.orthogonal() * side
			if q.length() < ValleyHamlets.HOME_M or q.length() > way.length() or q.distance_to(way) < 200.0:
				continue
			hero.global_position = Vector3(q.x, stood.y, q.y)
			others += int(String(ValleyHamlets._by_nearness(p.v, q)[0].rec["hamlet_id"]) != String(run["id"]))
			var says := ValleyHamlets.free_goal(p.v)
			var to := ValleyHamlets.free_point(p.v, says)
			if not says.contains(village) or Vector2(to.x, to.z).distance_to(way) > float(rec["radius"]):
				turned.append("(%.0f, %.0f) %s" % [q.x, q.y, says])
	hero.global_position = stood
	_gate("HO4c", turned.is_empty(), "%s keeps the line on the road, also at the %d places where another is nearer" % [village, others], "%d turned: %s" % [turned.size(), str(turned.slice(0, 3))])
	await p.travel(arr * 0.6, 20.0, 400.0)
	var road := ValleyHamlets.free_goal(p.v)
	var road_at := ValleyHamlets.free_point(p.v, road)
	await p.travel(Vector3(rec["pos"].x, 0.0, rec["pos"].y), 14.0, 500.0)
	await p.idle(2.0)
	var here := ValleyHamlets.free_goal(p.v)
	var here_at := ValleyHamlets.free_point(p.v, here)
	var leads_in: bool = Vector2(road_at.x, road_at.z).distance_to(rec["pos"]) < float(rec["radius"])
	var him := ValleyHamlets.agent(p.v, String(run["people"][HamletBook.first_of(run)]["key"]))      # (of an evening he may well stand in the very middle)
	var by_him: bool = him == null or not him.drawn or him.phase == SettlementCrowd.PH_INDOORS or Vector2(him.pos.x - here_at.x, him.pos.z - here_at.z).length() < 2.0
	_gate("HO4", leads_in and road_at.is_finite() and here_at.is_finite() and by_him and road != "" and road != free and here.contains(village) and here != road, "on the road: %s  In the village: %s" % [road, here], "leads in %s, on the road to %s, there to %s (in '%s'), before '%s', at %.1f h, he: %s" % [leads_in, str(road_at), str(here_at), p.hamlets()._in, free, WildEncounters.hour_of(p.v), _of(run)])
	await p.to_daytime(8.5, 16.0)
	# the compass there: to the one the line names, who begins of themselves, with no row to press first
	var first := HamletBook.first_of(run)
	var begins := ""
	var line := ValleyHamlets.free_goal(p.v)
	run["marks"] = (run["marks"] as Array).filter(func(m: String) -> bool: return m == "notice" or m == "rich" or m == "poor")
	if await p.talk_with(String(run["people"][first]["key"])):
		for l: Dictionary in SettlementTalk.of(p.v).last_response.get("lines", []):
			if String(l.get("kind", "")) == "deed":
				begins += String(l["text"])
	await _leave()
	var counter: Array = TownHamlet.new().about_more(null, p.v, "s" + String(run["sid"]))
	_gate("HO4b", begins != "" and HamletBook.has(run, "met_" + first) and line.contains(String(HamletBook.args(run)[first])) and counter == [HamletBook.hint(run)],
		"'%s' There the first word is theirs: %s" % [line, begins.left(150)], str(counter))
	await _card(run)
	if "arrive" in OS.get_cmdline_user_args():          # by hand: only as far as the first word there
		return
	await p.travel(ValleyHamlets.person_pos(p.v, run, who), 5.0, 120.0)
	var met: bool = await p.talk_with(String(run["people"][who]["key"]))
	var again: String = str(SettlementTalk.of(p.v).last_response.get("lines", []))
	var row: bool = p.rows().has(ValleyHamlets.ASK + String(run["hid"]))
	await _leave()
	_gate("HO5", met and not again.contains(begins.left(60)) and row == HamletBook.has_news(run, who) and HamletBook.has(run, "met_" + who), "%s, in %s, has said it once and does not say it again" % [run["people"][who]["name"], village], "%s | %s %s" % [again, row, HamletBook.has_news(run, who)])
	await _errand(b)
	_missing()


## The card of a house whose keeper has a part in it: a row to speak with them of it, which opens the talk (the keeper is put there by
## hand: which of them keeps a house is the village's chance).
func _card(run: Dictionary) -> void:
	var tl := ValleyLife.of(p.v).provider("townlife") as TownLife
	var x: Dictionary = run["people"][HamletBook.first_of(run)]
	var biz: Dictionary = {}
	for e: Dictionary in tl.towns(p.v):
		if String(e["town"]["sid"]) == "s" + String(run["sid"]) and not (e["businesses"] as Array).is_empty():
			biz = ((e["businesses"] as Array)[0] as Dictionary).duplicate()
	var none := TownHamlet.part_of(p.v, biz.merged({"keeper": "Somebody Else"}, true)).is_empty()
	biz["keeper"] = x["name"]
	tl.open_card(p.v, biz)
	await p.frames(10)
	var id := "hamlet:" + String(x["key"])
	var has: bool = p.card_ids().has(id)
	await p.press_card(id)
	await p.frames(10)
	var talks: bool = SettlementTalk.of(p.v).is_open() and SettlementTalk.of(p.v).talking_key == String(x["key"])
	await _leave()
	_gate("HO4d", none and has and talks, "from the card of a house whose keeper has a part in it one speaks with them of it", "%s %s %s" % [none, has, talks])


func _of(run: Dictionary) -> String:
	var x: Dictionary = run["people"][HamletBook.first_of(run)]
	var a := ValleyHamlets.agent(p.v, String(x["key"]))
	return "%s hours %s; %s" % [x["name"], x["hours"], "not there" if a == null else "%s drawn %s at %s" % [a.phase, a.drawn, a.pos]]


func _agent_of(key: String) -> String:
	var a := ValleyHamlets.agent(p.v, key)
	return "is nobody there" if a == null else "%s, drawn %s, at %s" % [a.phase, a.drawn, a.pos.round()]


func _leave() -> void:
	var tk := SettlementTalk.of(p.v)
	if tk.is_open() and await p.say("farewell") == "" and tk.is_open():
		tk.close()
	await p.frames(8)
	await p.close_all()


func _errand(b: HamletBook) -> void:
	var first := int(b.posts(0)["n"])
	var kinds: Array = []
	for _i in 6:
		await p.travel(Vector3.ZERO, 20.0, 600.0)
		await p.until_day(p.day() + 1)
		await p.to_daytime(8.0, 14.0)
		await p.idle(2.0)
		kinds = b.errands(0).filter(func(e: Dictionary) -> bool: return String(e["state"]) == "posted")
		if not kinds.is_empty():
			break
	if kinds.is_empty():
		_gate("HO6", false, "no small errand in six days", str(b.posts(0)))
		return
	var e: Dictionary = kinds[0]
	var qid := HamletBook.QUEST + String(e["id"])
	var bd: ValleyQuestBoard = p.v.session.quest_board
	var hangs: bool = bd.notices(0).slice(0, 5).any(func(n: Dictionary) -> bool: return String(n["quest_id"]) == qid)
	var took := bd.accept(0, qid)
	await p.key(KEY_F5)
	await p.frames(20)
	e["state"] = "lapsed"
	await p.key(KEY_F9)
	await p.idle(4.0)
	p.v = p.launcher.get(&"active_world") as LivingValley
	p.roads = null
	for _i in 60:
		if SettlementTalk.crowd_of(p.v) != null:
			break
		await p.idle(1.0)
	b = ValleyHamlets.book(p.v)
	e = b.errand_by_quest(0, qid)
	var kept := String(e.get("state", "")) == "taken"
	var at: Dictionary = ValleyHamlets.quest_at(p.v, 0, qid).get("at", {})
	await p.travel(at.get("pos", Vector3.ZERO), 6.0, 700.0)
	var came: float = WildEncounters.hour_of(p.v)
	await p.to_daytime(8.5, 16.0)
	print("  HO6: came at %04.1f, goes to her at %04.1f; she %s" % [came, WildEncounters.hour_of(p.v), _agent_of(String(e["key"]))])
	var purse: int = p.purse()
	var said := ""
	var met: bool = await p.talk_with(String(e["key"]))
	print("  HO6: %s, met %s, he at %s, sent to %s; she %s; rows %s" % [p.clock_str(), met, p.pos().round(), at.get("pos", Vector3.ZERO), _agent_of(String(e["key"])), p.rows().keys()])
	if met:
		said = await p.say(ValleyHamlets.ERRAND + String(e["id"]))
		if said == "" or p.rows().has(ValleyHamlets.ERRAND + String(e["id"])):
			print("  HO6: she answers with %s" % JSON.stringify(SettlementTalk.of(p.v).last_response).left(900))
		await p.frames(6)
		if p.rows().has(ValleyHamlets.ERRAND + String(e["id"])):
			said = ""
	await _leave()
	_gate("HO6", hangs and bool(took["ok"]) and kept and int(b.posts(0)["n"]) > first and said != "" and p.purse() == purse + int(e["pay"]) and String(p.v.session.quest_log.get_entry(0, qid).get("status", "")) == "completed",
		"the errand '%s' to %s of %s: %s" % [HamletBook.errand_text(e, "title"), e["name"], e["v"]["village"], said], "hangs %s, saved %s, %d -> %d of %d" % [hangs, kept, purse, p.purse(), int(e["pay"])])


## The cast of every line, before and after the board calls one of its people missing.
func _missing() -> void:
	var snap := ValleyStories.snapshot(p.v.session)
	var se := StoryEngine.of(p.v.session)
	var wrong: Array = []
	var planted := 0
	var tried := 0
	for id: String in StoryEngine.lines().keys():
		snap["missing"] = {}
		for r: Dictionary in se.cast_line(snap, id).values():
			if String(r.get("kind", "")) != "person":
				continue
			var pid := int(r["ref"])
			tried += 1
			var again := func() -> bool: return se.cast_line(snap, id).values().any(func(x: Dictionary) -> bool: return String(x.get("kind", "")) == "person" and int(x["ref"]) == pid)
			snap["missing"] = {}
			planted += int(again.call())
			snap["missing"] = {pid: true}
			if again.call():
				wrong.append("%s %s" % [id, r.get("name", "")])
			snap["missing"] = {}
	_gate("HO7", wrong.is_empty() and planted == tried and tried > 10, "%d people of the great lines, each called missing in turn: none is cast then" % tried, str(wrong))
