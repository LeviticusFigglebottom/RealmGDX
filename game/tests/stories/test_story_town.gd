extends SceneTree
## Cloud MQ, ST: a great line that has ended stays in the town, and one strong thing comes to a man at a time (docs/cloud/mq/
## PLAY.md). A real Chronicle (ValleySession booted headless, old_empire seed 13), the engine and the provider on the
## bots' stand-in valley. The walked half (greeting, looking, the goal line on the HUD) is the play tests'.
##   ST1  every ending of every line has words of the town and a thing it leaves, in both themes; the thing's model exists;
##        no placeholder stays open. Planted: an ending without either is refused
##   ST2  the town says one line a day, each once, from the day after, for TOWN_DAYS; never a man about himself; not of one who
##        has died since as if he lived (planted: he lives, and the line comes); kept through a save (planted: a save
##        that forgets says it twice)
##   ST3  marks: one a line, the last ending's, with the names of its cast, through a save; the provider offers it by the key
##        beneath anyone who stands there, and the card says what is to be seen
##   ST4  one strong thing at a time: on a day of his line's neither the town's quarrels nor the roads' signs may come; on
##        another day of an open line one of the two; without a line each as it likes. Planted: planted_crowd
##   ST5  one mouth, one matter: a greeting that has one of the three takes no second (planted as ST4)
##   ST7  the trouble of a line somebody asks him about is talked of in town before he has met it: one line a day, each once, kept
##        through a save, not in the first hour's quiet, not once he has taken it up; the asker calls out once. Planted: no hook
##   ST8  a meeting on market day is on the days the valley's clock keeps market, by day; missed, it is the next week's
##   ST9  at one place the meeting he has agreed to goes before a new asker
##   ST6  the goal line's word: a meeting that is due, not one that waits; the pinned line before the older; planted: no way
##   godot --headless --path game --script res://tests/stories/test_story_town.gd   (exit = failures)

const HOST := preload("res://tests/stories/story_bot_host.gd")
const SEED := 13

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += int(not ok)
	var d := str(detail)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + d.left(1200) + "]") if d != "" else ""])


static func _at(snap: Dictionary, d: int, m := 720) -> Dictionary:
	var s := snap.duplicate()
	s["day"] = d
	s["tick"] = d * StoryEngine.TICKS_PER_DAY + m
	s.erase("_by_id")
	return s


## A run of `lid` in slot 0 that ends today in `en`.
static func _ended(e: StoryEngine, snap: Dictionary, lid: String, en: String) -> Dictionary:
	var run := _open(e, snap, lid, String(StoryEngine.line(lid)["start"]))
	e._finish(0, run, en, e.day)
	return run


static func _open(e: StoryEngine, snap: Dictionary, lid: String, stage: String) -> Dictionary:
	var cast := e.cast_line(snap, lid)
	var run := {"line": lid, "state": "active", "stage": stage, "cast": cast, "vars": {"past": "", "tie": "", "family": ""}, "started": e.day - 9,
		"stage_day": e.day, "clock_due": -1, "history": [], "ending": "", "notes": [], "world": e._watch_state(snap, cast), "seen": e.day}
	e.runs(0)[lid] = run
	return run


func _run() -> void:
	var s := ValleySession.new()
	var boot := s.boot({"preset": "old_empire", "seed": SEED, "jump_in_year": 2, "player_slots": [0], "threads": 2})
	_gate("ST0", bool(boot.get("ok", false)), "a real Chronicle boots headless", boot.get("error", ""))
	if fails > 0:
		_end(s)
		return
	var snap := ValleyStories.snapshot(s)
	snap["realms"] = (snap["realms"] as Array).duplicate(true)      # no realm holds half the land here: that land has a story of its own (petition), which
	(snap["realms"] as Array).append({"id": -1, "name": "elsewhere", "alive": true, "settlements": 9999, "leader": 0, "at_war_with": [], "government": "monarchy"})   # is talked of beside these
	_words(snap)
	_hooks(snap)
	_town(snap)
	var host := HOST.new()
	host.session = s
	root.add_child(host)
	_marks(snap, host)
	_one_voice(snap, host)
	_goal(snap, host)
	host.queue_free()
	_end(s)


func _words(snap: Dictionary) -> void:
	var bad: Array[String] = []
	var n := 0
	for theme: String in [ThemeData.DEFAULT_ID, "prehistoric"]:
		ThemeData.set_active(theme)
		StoryEngine.forget()
		for lid: String in StoryEngine.line_ids():
			bad.append_array(StoryEngine.validate_line(StoryEngine.line(lid)))
			for en: String in (StoryEngine.line(lid)["endings"] as Dictionary).keys():
				if en in StoryEngine.BUILTIN_ENDS:
					continue
				var e := StoryEngine.new()
				e.join(0)
				e.advance(_at(snap, 100))
				var run := _ended(e, snap, lid, en)
				var m: Dictionary = e.marks_left()[0]
				var texts: Array = [m["title"], m["look"], m["prompt"]] + (StoryEngine.line(lid)["endings"][en]["town"] as Array).map(func(x: String) -> String: return e.fmt(0, run, x))
				n += 1
				if not AiVoxelModels.has_model(String(m["prop"])):
					bad.append("%s %s.%s: no model %s" % [theme, lid, en, m["prop"]])
				for t: String in texts:
					if t.contains("{") or t.strip_edges() == "" or t.contains("  "):
						bad.append("%s %s.%s: %s" % [theme, lid, en, t])
	ThemeData.set_active(ThemeData.DEFAULT_ID)
	StoryEngine.forget()
	_gate("ST1", bad.is_empty() and n >= 82, "%d endings (both themes): what the town says and what is left to see" % n, bad)
	var no_town: Dictionary = StoryEngine.line("past").duplicate(true)
	(no_town["endings"]["named"] as Dictionary).erase("town")
	var no_mark: Dictionary = StoryEngine.line("past").duplicate(true)
	(no_mark["endings"]["named"] as Dictionary).erase("mark")
	_gate("ST1p", str(StoryEngine.validate_line(no_town)).contains("town words") and str(StoryEngine.validate_line(no_mark)).contains("leaves no mark"), "planted: an ending without either is refused")


func _town(snap: Dictionary) -> void:
	var e := StoryEngine.new()
	e.join(0)
	e.advance(_at(snap, 100))
	var run := _ended(e, snap, "crown", "old_king")
	var king := String(run["cast"]["king"]["name"])
	var heard: Array = []
	var say := func(who: String, day_snap: Dictionary) -> String:
		var t := e.town_line(0, day_snap, who)
		if not t.is_empty():
			e.town_told(0, t)
		return String(t.get("text", ""))
	heard.append(say.call("", _at(snap, 100)))                # the day itself: nothing yet
	e.advance(_at(snap, 101))
	heard.append(say.call("", _at(snap, 101)))
	heard.append(say.call("", _at(snap, 101)))                # another mouth the same day
	var e2 := StoryEngine.new()
	e2.load_shared_dict(e.save_shared_dict())
	e2.from_dict(0, e.to_dict(0))
	e2.advance(_at(snap, 102))
	var forgets := e.to_dict(0)
	((forgets["runs"] as Dictionary)["crown"] as Dictionary).erase("town_n")
	var e3 := StoryEngine.new()
	e3.load_shared_dict(e.save_shared_dict())
	e3.from_dict(0, forgets)
	e3.advance(_at(snap, 102))
	e.advance(_at(snap, 102))
	heard.append(say.call("", _at(snap, 102)))
	e.advance(_at(snap, 103))
	heard.append(say.call("", _at(snap, 103)))
	_gate("ST2", heard[0] == "" and heard[1].contains(king) and heard[2] == "" and heard[3].contains("Flour") and heard[4] == "", "one line a day, each once, from the day after", heard)
	_gate("ST2b", e2.town_line(0, _at(snap, 102)).get("text", "") == heard[3] and e3.town_line(0, _at(snap, 102)).get("text", "") == heard[1], "kept through a save; planted: a save that forgets says it twice")
	var f := StoryEngine.new()
	f.join(0)
	f.advance(_at(snap, 100))
	var fr := _ended(f, snap, "crown", "old_king")
	f.advance(_at(snap, 101))
	var self_said := String(f.town_line(0, _at(snap, 101), king).get("text", ""))
	var gone := _at(snap, 101)
	gone["notables"] = (snap["notables"] as Array).filter(func(x: Dictionary) -> bool: return int(x["id"]) != int(fr["cast"]["king"]["ref"]))
	var of_dead := String(f.town_line(0, gone).get("text", ""))
	var of_living := String(f.town_line(0, _at(snap, 101)).get("text", ""))
	f.advance(_at(snap, 100 + StoryEngine.TOWN_DAYS + 1))
	_gate("ST2c", String(fr["cast"]["king"]["kind"]) == "person" and not self_said.contains(king) and not of_dead.contains(king) and of_living.contains(king) and f.town_line(0, _at(snap, 100 + StoryEngine.TOWN_DAYS + 1)).is_empty(),
		"never himself, never one who has died since (planted: he lives, and it comes), and it passes", [self_said, of_dead, of_living])


func _hooks(snap: Dictionary) -> void:
	var e := StoryEngine.new()
	e.join(0)
	e.advance(_at(snap, 100))
	var quiet_said := e.town_line(0, _at(snap, 100))
	e.slots[0]["runs"].clear()
	e.slots[0]["quiet_until"] = 0
	var run := _open(e, snap, "crown", "petition")
	run["state"] = "lead"
	run["started"] = 100
	var hook: Dictionary = StoryEngine.line("crown")["hook"]
	var heard: Array = []
	for d in range(100, 105):
		e.advance(_at(snap, d))
		for _twice in 2:
			var t := e.town_line(0, _at(snap, d), "")
			if not t.is_empty():
				e.town_told(0, t)
				heard.append([d, String(t["text"])])
		if d == 101:
			var e2 := StoryEngine.new()
			e2.load_shared_dict(e.save_shared_dict())
			e2.from_dict(0, e.to_dict(0))
			e = e2
	_gate("ST7", quiet_said.is_empty() and heard.size() == (hook["town"] as Array).size() and heard[0][0] == 100 and heard[1][0] == 101 and heard[2][0] == 102 and heard[2][1] != heard[1][1],
		"the trouble is talked of before he has met it, one line a day, through a save", heard)
	var c1 := e.call_line(0, "crown")
	e.called(0, "crown")
	var c2 := e.call_line(0, "crown")
	e.run_of(0, "crown").erase("called")
	e.run_of(0, "crown").erase("hook_n")
	e.run_of(0, "crown")["town_day"] = -1
	e.run_of(0, "crown")["state"] = "active"
	_gate("ST7b", c1 == String(hook["call"]) and c2 == "" and e.call_line(0, "crown") == "" and e.town_line(0, _at(snap, 104), "").is_empty(), "called once; once he has taken it up neither comes", [c1, c2])
	var bare: Dictionary = StoryEngine.line("crown").duplicate(true)
	bare.erase("hook")
	_gate("ST7p", str(StoryEngine.validate_line(bare)).contains("hook has no call"), "planted: a line nobody speaks of is refused")
	# two at one place: the one he has agreed to meet goes before one who only asks for him
	var f := StoryEngine.new()
	f.join(0)
	f.advance(_at(snap, 100))
	f.slots[0]["runs"].clear()
	f.slots[0]["quiet_until"] = 0
	_open(f, snap, "crown", "petition")["state"] = "lead"
	_open(f, snap, "past", "s5")
	var row: Array = f.meetings(0).map(func(x: Dictionary) -> String: return String(x["line"]))
	_gate("ST9", row == ["past", "crown"], "at one place the meeting agreed to goes before a new asker", row)
	# the market day: the meeting waits for the next one the valley's clock keeps, by day; missed, it is the next week's
	var m := _open(e, snap, "past", "market")
	m["stage_day"] = 104
	var mk := _at(snap, 104, 12 * 60)
	mk["market"] = [7, 107]
	e.advance(mk)
	var due := e.due_day(m)
	var days: Array = []
	for d in range(105, 116):
		var sn := _at(snap, d, 12 * 60)
		sn["market"] = [7, 107]
		e.advance(sn)
		if e.ready(m):
			days.append(d)
	var late := _at(snap, 121, 19 * 60)
	late["market"] = [7, 107]
	e.advance(late)
	_gate("ST8", due == 107 and days == [107, 114] and e.due_day(m) == 128 and e.minutes_to_meeting(m) > 6 * 1440, "the market day's meeting is on market days, by day, and comes again", [due, days, e.due_day(m), e.minutes_to_meeting(m)])


func _marks(snap: Dictionary, host: Node) -> void:
	var e := StoryEngine.of(host.session)
	e.join(0)
	e.advance(_at(snap, int(snap["day"])))
	var none := e.marks_left().size()
	_ended(e, snap, "crown", "old_king")
	var run := _ended(e, snap, "crown", "iron")
	_ended(e, snap, "past", "reckoned")
	var m := e.marks_left()
	var e2 := StoryEngine.new()
	e2.load_shared_dict(e.save_shared_dict())
	var iron := m.filter(func(x: Dictionary) -> bool: return x["line"] == "crown")
	_gate("ST3", none == 0 and m.size() == 2 and iron.size() == 1 and String(iron[0]["ending"]) == "iron" and String(iron[0]["look"]).contains(String(run["cast"]["hand"]["name"]).get_slice(" ", 0))
		and JSON.stringify(e2.marks_left()) == JSON.stringify(m), "one a line, the last ending's, with its names, through a save", m)
	var vs := ValleyStories.new()
	var spot: Vector3 = vs.marks(host)[0]["pos"]
	var c: Array = vs.interact_candidates(host, spot + Vector3(1.0, 0, 0), Vector3.FORWARD).filter(func(x: Dictionary) -> bool: return bool(x.get("mark", false)))
	var spec := {}
	if not c.is_empty():
		vs._ctx = {"line": String(c[0]["line"]), "mark": true}
		spec = vs.card_spec(host)
	var both: Array = [{"id": "someone", "pos": spot + Vector3(-0.3, 0, 0.3), "reach": 2.6, "fixed": true}] + c
	var won := InteractPick.choose(both, spot + Vector3(1.0, 0, 0), Vector3.LEFT)
	_gate("ST3b", c.size() == 1 and vs.interact_prompt(host, c[0]).contains(String(m.filter(func(x: Dictionary) -> bool: return x["line"] == c[0]["line"])[0]["prompt"])) and String(spec.get("body", "")).length() > 40
		and String(won.get("id", "")) == "someone", "the key looks at it, after anybody who stands there; the card says what is seen", [spec, won.get("id", "")])


func _one_voice(snap: Dictionary, host: Node) -> void:
	var e := StoryEngine.of(host.session)
	var d := int(snap["day"])
	e.slots.clear()
	e.join(0)
	var t := TownMatters.of(host.session)
	t.day = d
	var log := OnwardLog.of(host.session)
	var both := func() -> Array: return [OneVoice.may(host, "matters"), OneVoice.may(host, "onward")]
	var free: Array = both.call()                               # no line open
	var run := _open(e, snap, "crown", "petition")
	var due: Array = both.call()                                # its meeting is due today
	run["stage_day"] = d - 2
	var idle: Array = both.call()                               # nothing of it today
	run["history"] = [[d, "petition", "carry"]]
	var met: Array = both.call()
	OneVoice.planted_crowd = true
	var crowd: Array = both.call()
	OneVoice.planted_crowd = false
	run["history"] = []
	t.came["0"] = d
	var after_quarrel: Array = both.call()
	t.came = {}
	log.slot(0)["sign_day"] = d
	var after_sign: Array = both.call()
	e.runs(0).erase("crown")
	var no_line: Array = both.call()
	log.slot(0)["sign_day"] = -1
	_gate("ST4", free == [true, true] and due == [false, false] and met == [false, false] and idle == [true, true] and after_quarrel == [true, false] and after_sign == [false, true] and no_line == [true, true],
		"his line's day is his line's; another day one of the two; no line, no bound", {"free": free, "due": due, "met": met, "idle": idle, "quarrel": after_quarrel, "sign": after_sign, "no line": no_line})
	_gate("ST4p", crowd == [true, true], "planted: with everybody speaking as he likes the check would see it", crowd)
	var out := {"lines": [{"who": 1, "text": "x", "kind": "stories"}]}
	OneVoice.planted_crowd = true
	var piled := OneVoice.spoken(out)
	OneVoice.planted_crowd = false
	_gate("ST5", OneVoice.spoken(out) and not OneVoice.spoken({"lines": [{"kind": "greeting"}]}) and not piled, "one mouth, one matter (planted: they pile up)")


func _goal(snap: Dictionary, host: Node) -> void:
	var e := StoryEngine.of(host.session)
	var ql: PlayerQuestLog = host.session.quest_log
	var d := int(snap["day"])
	e.slots.clear()
	e.join(0)
	ql.ensure_slot(0)
	for lid: String in ["crown", "below"]:
		var run := _open(e, snap, lid, String(StoryEngine.line(lid)["start"]))
		run["stage_day"] = d - (3 if lid == "crown" else 1)
		ql.accept_quest(0, {"quest_id": "story:" + lid, "state": "active", "state_token": "open", "quest_kind": "story", "settlement_id": 1, "giver_name": "x", "player_linked": true,
			"surfaces": {"title": lid, "objective": "%s: go there." % lid, "journal_full": "x"}, "clock": {"days_remaining": 1}}, 0)
	ql.pin_quest(0, "story:below")
	var pinned := ValleyStories.due_goal(host)
	e.runs(0)["below"]["stage_day"] = d + 2
	var waiting := ValleyStories.due_goal(host)
	e.runs(0)["crown"]["stage_day"] = d + 2
	var none := ValleyStories.due_goal(host)
	e.runs(0)["crown"]["stage_day"] = d
	ValleyStories.planted_no_way = true
	var planted := ValleyStories.due_goal(host)
	ValleyStories.planted_no_way = false
	e.runs(0)["crown"]["state"] = "lead"
	var lead := ValleyStories.due_goal(host)
	_gate("ST6", pinned.begins_with("below:") and waiting.begins_with("crown:") and none == "" and planted == "" and lead == "", "the goal line's word is the meeting that is due", [pinned, waiting, none, planted, lead])


func _end(s: ValleySession) -> void:
	if s != null:
		s.release()
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(fails)
