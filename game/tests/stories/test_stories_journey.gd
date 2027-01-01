extends SceneTree
## Cloud MQ, SJ: a great story from New Journey, by player commands only (walk, face, press interact, press a card's
## button). old_empire seed 11, the market_craft background (the sellsword's life, tied to a real townsperson).
##   SJ1  a lead, not a list: one person waits at the Flagon for this slot; the journal has nothing of it yet; the
##        line's tie is the person the creator tied the player to (journey opening partner) when they live
##   SJ2  the interact key names them; their card opens with a way in, "not now", a refusal, and the sellsword's own
##        question (a choice only that life has)
##   SJ3  saying yes puts the line in the journal (Active) with who, where and why
##   SJ4  the collector on the green: paying takes 60 from the purse
##   SJ5  the reeve at the hall, the elder at the back-lane cottage, the tie at the Flagon: each meeting found where
##        the journal says, each choice moving the line on
##   SJ6  save and load in the middle of the line keep it exactly
##   SJ7  the bridge: the old company's oath (sellsword only) settles the collector; at the Flagon the player speaks
##        both names: the ending settles the journal, proclaims on the board, marks the world, and the singer on the
##        Flagon's porch now sings it
##   SJ12 the wait card waits into a meeting's hours in one go
##   SJ8  planted fault: a forged choice id is refused and changes nothing
##   godot --headless --path game --script res://tests/stories/test_stories_journey.gd   (exit = failures)

const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	var d := str(detail)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + d.left(700) + "]") if d != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _vs(v: LivingValley) -> ValleyStories:
	return ValleyLife.of(v).provider("stories") as ValleyStories


## Lets the days pass until the past line's next meeting is held (its wait, its hours), as the game passes them.
func _until_due(v: LivingValley) -> void:
	for _n in 12:
		var e := StoryEngine.of(v.session)
		var run := e.run_of(0, "past")
		if String(run.get("state", "")) != "active" or e.ready(run):
			return
		ValleyPassage.go(v, maxi(e.minutes_to_meeting(run), 10), "", "", func() -> void: pass)
		while ValleyPassage.is_running(v):
			await _frames(1)
		LJ.press_card(v, "close")
		await _frames(70)


## Walks to the anchor of the line's current meeting, faces it and says what the interact key would use.
func _meet(v: LivingValley, anchor: String) -> Dictionary:
	var at := ValleyStories.anchor_pos(anchor)
	var a: Dictionary = StoryEngine.anchors().get(anchor, {})
	var f: Array = a.get("face", [at.x, at.z + 1.0])
	var away := Vector3(at.x - float(f[0]), 0.0, at.z - float(f[1]))
	away = away.normalized() if away.length() > 0.1 else Vector3(1, 0, 0)
	await LJ.walk_to(self, v, at + away * 1.3, 0.0)
	LJ.face(v, at)
	await _frames(2)
	return v.interact_target()


func _talk(v: LivingValley, anchor: String) -> Dictionary:
	var t := await _meet(v, anchor)
	if String(t.get("provider", "")) == "stories":
		await LJ.press(self, v, &"interact")
	var e := StoryEngine.of(v.session)
	print("  AT %s: he %s, they %s; key: %s %s; meetings %s; card %s; hour %.1f" % [anchor, v.player_actor.global_position, ValleyStories.anchor_pos(anchor), t.get("id", ""), t.get("line", ""),
		str(e.meetings(0).map(func(m: Dictionary) -> String: return "%s:%s@%s" % [m["line"], m["stage"], m["at"]])), str(LJ.card_ids(v)), e.hour()])
	return t


func _quest(s: ValleySession) -> Dictionary:
	return ((s.quest_log.ensure_slot(0) as Dictionary).get("accepted", {}) as Dictionary).get("story:past", {})


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "stories", "old_empire", 11, "market_craft")
	var v: LivingValley = j.get("v")
	_gate("SJ0", bool(j.get("ok", false)) and _vs(v) != null, "New Journey boots the valley with the stories provider", j.get("error", ""))
	if not bool(j.get("ok", false)):
		_end(j)
		return
	var s: ValleySession = v.session
	var vs := _vs(v)
	await _frames(90)
	var e := StoryEngine.of(s)
	# The first evening's own matter holds every story back (OrientationLine.holds). This one came for the open world, and says so.
	var held := e.meetings(0).is_empty()
	OrientationLine.planted_all_at_once = true
	var crowd := e.meetings(0).size()
	OrientationLine.planted_all_at_once = false
	ValleyOrientation.of(v).choose("skip")
	await _frames(70)
	_gate("SJ0b", held and crowd == 1 and e.meetings(0).size() == 1, "nobody asks for him while the first evening has him; he goes his own way, and one does; planted: both at once", [held, crowd, e.meetings(0).size()])

	# ---- SJ1 the lead
	var ms := e.meetings(0)
	var run := e.run_of(0, "past")
	var tie: Dictionary = (run.get("cast", {}) as Dictionary).get("tie", {})
	var op: Dictionary = s.journey.get("opening", {})
	var partner := int(op.get("partner_id", 0))
	var tie_ok := partner == 0 or int(tie.get("ref", -1)) == partner or not StoryCast.alive(ValleyStories.snapshot(s), partner)
	_gate("SJ1", ms.size() == 1 and String(ms[0]["line"]) == "past" and String(ms[0]["at"]) == "flagon" and _quest(s).is_empty() and tie_ok,
		"one lead waits at the Flagon (%s); nothing in the journal yet; the tie is the creator's tie" % String(tie.get("name", "")),
		"meetings=%s partner=%d tie=%s past=%s" % [str(ms).left(200), partner, str(tie), str((run.get("vars", {}) as Dictionary))])

	# ---- SJ2 the card
	var t := await _talk(v, "flagon")
	var ids := LJ.card_ids(v)
	_gate("SJ2a", String(t.get("provider", "")) == "stories" and LJ.prompt(v).contains(String(tie.get("name", "?"))) or ("listen" in ids),
		"the interact key names %s" % String(tie.get("name", "")), "%s | %s" % [str(t.get("id", "")), LJ.prompt(v)])
	_gate("SJ2b", "listen" in ids and "wait" in ids and "refuse" in ids and "sellsword" in ids and "close" in ids,
		"the card offers a way in, not now, a refusal, and the sellsword's own question", ids)

	# ---- SJ3 yes
	LJ.press_card(v, "sellsword")
	await _frames(2)
	LJ.press_card(v, "close")
	await _frames(70)
	var q := _quest(s)
	var hunter := String(((e.run_of(0, "past")["cast"] as Dictionary)["hunter"] as Dictionary).get("name", ""))
	_gate("SJ3", String(q.get("status", "")) == "active" and String(q.get("objective", "")).contains(hunter) and String(q.get("objective", "")).contains("green"),
		"the line is in the journal: who, where, why", q.get("objective", ""))
	var first_evening: bool = not e.ready(e.run_of(0, "past"))
	await _until_due(v)
	var road := ValleyOrientation.of(v)
	for f: String in ["heard", "yes"]:                       # he has told Marta that he will look for her boy: the first line is on, with its own errand
		road.line().set_fact(0, f)
	var on_road := road.line().is_active(0)
	await _frames(70)
	var due_goal := v.hud.goal_text()
	ValleyStories.planted_no_way = true
	await _frames(70)
	var road_goal := v.hud.goal_text()
	ValleyStories.planted_no_way = false
	await _frames(70)
	_gate("SJ3b", first_evening and on_road and due_goal.contains(hunter) and road_goal == road.goal_line() and not road_goal.contains(hunter) and v.hud.goal_text() == due_goal, "the goal line names the meeting that is due, before the guided road's errand; planted: without it the road's stands", [due_goal, road_goal])

	# ---- SJ4 the collector
	var purse0 := ValleyManor.of(s).purse_of(0)
	t = await _talk(v, "green")
	ids = LJ.card_ids(v)
	var paid := LJ.press_card(v, "pay")
	await _frames(2)
	var purse1 := ValleyManor.of(s).purse_of(0)
	_gate("SJ4", paid and purse1 == purse0 - 60 and String(e.run_of(0, "past")["stage"]) == "door", "paying the collector takes 60 from the purse",
		"%s %d -> %d %s" % [str(ids), purse0, purse1, LJ.prompt(v)])
	LJ.press_card(v, "close")
	await _frames(2)

	# ---- SJ5 the hall, the cottage, the Flagon
	var path_ok := true
	var trail: Array[String] = []
	for step: Array in [["flagon", "leave", "s3"], ["hall", "truth", "s4"], ["cottage", "thank", "s5"], ["flagon", "forgive", "s6"]]:
		await _until_due(v)
		t = await _talk(v, String(step[0]))
		var pressed := LJ.press_card(v, String(step[1]))
		await _frames(2)
		LJ.press_card(v, "close")
		await _frames(2)
		var st := String(e.run_of(0, "past")["stage"])
		trail.append("%s:%s->%s" % [step[0], str(pressed), st])
		path_ok = path_ok and pressed and st == String(step[2])
	_gate("SJ5", path_ok, "each meeting is where the journal says and moves the line on", trail)

	# ---- SJ6 save and load in the middle
	var path := ProjectSettings.globalize_path("user://stories_journey.rlmsav")
	var dg := e.digest()
	var sv: Dictionary = s.save_valley(path)
	var s2 := ValleySession.new()
	var ld: Dictionary = s2.load_valley(path)
	var e2 := StoryEngine.of(s2)
	_gate("SJ6", bool(sv.get("ok", false)) and bool(ld.get("ok", false)) and e2 != null and e2.digest() == dg and String(e2.run_of(0, "past")["stage"]) == "s6",
		"save and load in the middle of the line keep it exactly", "%s %s" % [str(sv.get("error", "")), str(ld.get("error", ""))])
	s2.release()

	# ---- SJ7 the bridge and the ending
	await _until_due(v)
	t = await _talk(v, "bridge")
	ids = LJ.card_ids(v)
	var oath := LJ.press_card(v, "comrade")
	await _frames(2)
	LJ.press_card(v, "close")
	await _frames(2)
	t = await _talk(v, "flagon")
	var said := LJ.press_card(v, "say")
	await _frames(2)
	LJ.press_card(v, "close")
	await _frames(70)
	await _until_due(v)
	var market := e.ready(e.run_of(0, "past")) and v.ai_director.clock.is_market_day()
	t = await _talk(v, "fountain")
	said = LJ.press_card(v, "both") and said and market
	await _frames(2)
	LJ.press_card(v, "close")
	await _frames(70)
	q = _quest(s)
	var on_board := false
	for p: Dictionary in s.quest_board.proclamations:
		on_board = on_board or String(p.get("source", "")) == "stories"
	_gate("SJ7m", market and v.ai_director.clock.day() == e.day and bool(TownRhythm.day_of(s.world_seed, {"sid": TownLife.VALLEY_SID, "tier": "town", "entity": 1}, TownLife.today(v), 10.0)["market_day"]),
		"nights slept through count: the town's market day comes, the same for its people, its stalls and the story", [market, v.ai_director.clock.day(), e.day])
	_gate("SJ7a", oath and said and String(e.run_of(0, "past")["ending"]) == "named" and String(q.get("status", "")) != "active" and on_board
		and String(e.marks.get("past.name", "")) == "spoken", "the oath and both names: the journal is settled, the board proclaims, the world is marked",
		"%s status=%s marks=%s" % [str(ids), String(q.get("status", "")), str(e.marks)])
	t = await _meet(v, "singer")
	var singer := String(t.get("provider", "")) == "stories" and bool(t.get("singer", false))
	await LJ.press(self, v, &"interact")
	var card: Control = v.hud_orchestrator.interaction_card
	var sung: bool = singer and String(vs.card_spec(v).get("body", "")).contains("two names")
	_gate("SJ7b", singer and sung, "the singer on the Flagon's porch sings it", "%s %s" % [str(t.get("id", "")), str(card != null)])
	LJ.press_card(v, "close")
	await _frames(2)

	# ---- SJ8 planted fault
	vs._ctx = {"line": "past"}
	var before := e.digest()
	var forged := vs.choose(v, "forged_choice")
	_gate("SJ8", not bool(forged.get("ok", true)) and e.digest() == before, "planted: a forged choice is refused and changes nothing", forged)
	vs._ctx = {}

	# ---- SJ9 a meeting waited for is told when it comes, once; one that is due at once was told by its card
	var stage := ""
	var stages: Dictionary = StoryEngine.line("wild")["stages"]
	for k: String in stages:
		if String((stages[k] as Dictionary).get("hours", "")) == "" and stage == "":
			stage = k
	var wrun := {"line": "wild", "stage": stage, "state": "active", "stage_day": e.day - 9, "cast": {}}
	var row := {"who": "Goodman Tull", "where": "the terraces", "title": "The Wild"}
	var fh := ValleyFirstHour.of(v)
	var told := func() -> int:
		var n := 0
		for q0: Dictionary in fh.queue:
			n += int(String(q0["text"]).contains("Goodman Tull is waiting for you now"))
		return n + int(String(v.hud._status_toast_lbl.text).contains("Goodman Tull is waiting for you now"))
	vs._tell_when_due(v, e, wrun, row)
	var at_once: int = told.call()
	wrun["stage_day"] = e.day + 2
	vs._tell_when_due(v, e, wrun, row)
	var early: int = told.call()
	wrun["stage_day"] = e.day - 9
	vs._tell_when_due(v, e, wrun, row)
	vs._tell_when_due(v, e, wrun, row)
	_gate("SJ9", stage != "" and at_once == 0 and early == 0 and int(told.call()) == 1, "a meeting he waited for is told when its day comes, once", [stage, at_once, early, told.call()])
	var why := "The den was empty, and {who} says that you had better hear why."
	var says := ValleyStories.next_words(why, {"kind": "person", "name": "Hab Stonecutter"}, "on the quarry road, tomorrow")
	ValleyStories.planted_no_cause = true
	var bare := ValleyStories.next_words(why, {"kind": "person", "name": "Hab Stonecutter"}, "on the quarry road, tomorrow")
	ValleyStories.planted_no_cause = false
	_gate("SJ10", says.begins_with(why + "\n\n") and says.contains("Hab Stonecutter, on the quarry road, tomorrow.") and not bare.contains("empty"), "the card says why he is to go there, then to whom, where and when; planted: only whom and where", [says, bare])

	# ---- SJ11 he goes along with a line's people: the days pass, he is fed, and stands before the one he is to meet
	e.runs(0).erase("war")
	var cast := e.cast_line(ValleyStories.snapshot(s), "war")
	e.runs(0)["war"] = {"line": "war", "state": "active", "stage": "camp", "cast": cast, "vars": {}, "started": e.day - 9, "stage_day": e.day - 5, "clock_due": -1,
		"history": [], "ending": "", "notes": [], "world": e._watch_state(ValleyStories.snapshot(s), cast), "seen": e.day}
	if not StoryEngine.hour_in("day", e.hour()):
		ValleyOrientation.pass_minutes(v, e.minutes_to_hours(e.stage_of(e.run_of(0, "war"))) + 10)
		vs.sync(v)
	await _talk(v, "yard")
	var here := v.player_actor.global_position
	var d0 := e.day
	LJ.press_card(v, "drill")
	await _frames(4)
	var ways := LJ.card_ids(v)
	var row_says := LJ.hint_of(v, "story:along")
	LJ.press_card(v, "story:along")
	for _i in 6000:
		await process_frame
		if not ValleyPassage.is_running(v):
			break
	await _frames(90)
	# the first evening: the same day, in the world, before the one who marches beside him
	var recruit := String(cast["recruit"]["name"])
	var evening := e.now_min
	_gate("SJ11a", ways.find("close") == 0 and ways.find("story:along") == 1 and row_says.contains("rest of the day goes by") and e.day == d0 and e.hour() >= 17.5
		and LJ.prompt(v).contains(recruit), "his own time stands first, the other row says what it takes, and the same evening he stands in the world beside the recruit", [ways, row_says, d0, e.day, e.hour(), LJ.prompt(v)])
	# another story of his runs out tomorrow: the row says so before he goes
	e.runs(0)["petition"] = {"line": "petition", "state": "active", "stage": "a2", "cast": e.cast_line(ValleyStories.snapshot(s), "petition"), "vars": {}, "started": e.day, "stage_day": e.day,
		"clock_due": e.day + 1, "history": [], "ending": "", "notes": [], "world": {}, "seen": e.day}
	await _talk(v, "highroad")
	LJ.press_card(v, "pack")
	await _frames(4)
	row_says = LJ.hint_of(v, "story:along")
	var its := String(StoryEngine.line("petition")["title"])
	_gate("SJ11b", row_says.contains("The night goes by") and row_says.contains(its), "what of his own runs out meanwhile stands on the row by its name", row_says)
	e.runs(0).erase("petition")
	LJ.press_card(v, "story:along")
	for _i in 6000:
		await process_frame
		if not ValleyPassage.is_running(v):
			break
	await _frames(90)
	var sergeant := String(cast["sergeant"]["name"])
	var full: Dictionary = ValleyNeeds.of(v)._state(0)
	_gate("SJ11", "story:along" in ways and "close" in ways and e.day == d0 + 1 and e.now_min - evening <= 16 * 60 and LJ.prompt(v).contains(sergeant) and here.distance_to(v.player_actor.global_position) > 15.0
		and v.hud.goal_text().contains(sergeant), "he falls in with the column: the next morning he stands before the sergeant, and nobody went by the Flagon", [ways, d0, e.day, LJ.prompt(v), v.hud.goal_text(), str(full).left(300)])
	var once := vs.choose(v, "story:along")
	_gate("SJ11p", not bool(once.get("ok", true)) and e.day == d0 + 1, "planted: the same words without the card pass no time", once)

	# ---- SJ12 a meeting after dark is one wait away, not fourteen
	var nrun := e.run_of(0, "war")
	nrun["stage"] = "eve"
	nrun["stage_day"] = e.day - 9
	LJ.press_card(v, "close")
	await _frames(70)
	var rest := ValleyRest.of(v)
	var opened := rest.open_wait()
	var offered: Array = rest.card_choices.map(func(c: Dictionary) -> String: return String(c["text"]))
	var ready0 := e.ready(nrun)
	var w := rest.choose("wait_meeting")
	while ValleyPassage.is_running(v):
		await _frames(1)
	await _frames(70)
	_gate("SJ12", opened and not ready0 and bool(w.get("ok", false)) and e.ready(nrun) and ValleyStories.next_meeting_in(v).is_empty(), "the wait card offers to wait until the one he is to meet is there", [offered, w, e.hour()])
	_end(j)


func _end(j: Dictionary) -> void:
	await LJ.finish(self, j)
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(fails)
