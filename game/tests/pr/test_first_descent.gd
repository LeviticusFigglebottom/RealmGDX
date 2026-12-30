extends SceneTree
## Cloud PR gate: the first descent begins, turns and ends inside three days (WaysDown `self`, `folk`, `next`), with him or
## without him. The rules alone, on the real Chronicle of The Wide Country's first seed, its clock moved by hand; by keys it is
## played in test_wide_country_down.gd.
##   FD01 the notice says until when she waits, and the day moves nearer; at noon of the third day she goes herself, once, and
##        not an hour before: whether he had never heard of it, had heard, had promised or had refused
##   FD02 who has the lamp in his hands is not gone before; what he promised and did not do stands in the journal as others' work
##   FD03 the whole truth can only be told by one who was told it: the third answer needs the man at the arch
##   FD04 each end stands about in the town the same evening, and moves a day later: somebody new, the board, other talk
##   FD05 the mother asks after what he kept back; every one of them is answered once, and knows him again
##   FD06 on the first days three people speak of it, each something else, nobody twice; later one a day
##   FD07 the rail of knots has a word for every state; to have stood at the mouth is not to have been below
##   FD08 a save keeps it; one from before has two days from now on, and an end from before brings nobody back
##   FD09 where old places are few nothing of it happens
##   FD10 PLANTED: an answer nobody gives, an end nobody comes to, a wait for what never comes: each is found
##   godot --headless --path game --script res://tests/pr/test_first_descent.gd   (exit = failures; no valley, about a minute)
##   --planted: she waits for nine days (FD01, FD02 and FD08 must fail)

const U := preload("res://people/tests/t_util.gd")
const DAY := 1440


class Clock extends RefCounted:
	var ch: Object
	var at := 0
	func get_tick() -> int: return at
	func get_settlements() -> Array: return ch.call(&"get_settlements")
	func get_realms() -> Array: return ch.call(&"get_realms")
	func events_since(a: int, b: float, c: bool) -> Array: return ch.call(&"events_since", a, b, c)
	func event_count() -> int: return ch.call(&"event_count")


class S extends RefCounted:
	var chronicle: Object
	var active_settlement_id := 0
	var config_overrides := {}
	var world_seed := 1
	var game_session: Object = null
	var journey := {}
	var quest_log := PlayerQuestLog.new()
	func settlement_name(_id := 0) -> String: return "Belorgard"


var u: Object
var vs: ValleySession
var deep := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	await process_frame
	u = U.new("first_descent")
	vs = ValleySession.new()
	vs.boot({"preset": "daggerfall_classic", "seed": 1, "jump_in_year": 5})
	deep = TownWorld.deep_of(vs)
	if "--planted" in OS.get_cmdline_user_args():
		_job()["self"]["days"] = 9
	_waits()
	_promised()
	_whole_truth()
	_ends()
	_mother()
	_talk()
	_rail()
	_saves()
	_thin()
	_faults()
	quit(u.finish())


## Is a {word} left unfilled in it?
static func _bare(t: String) -> bool:
	return RegEx.create_from_string("\\{[a-z]").search(t) != null


func _job() -> Dictionary:
	return WaysDown.job("lamp")


## A journey that begins on the afternoon of its first day.
func _fresh() -> S:
	var s := S.new()
	var c := Clock.new()
	c.ch = vs.chronicle
	c.at = 40 * DAY + 15 * 60
	s.chronicle = c
	s.active_settlement_id = vs.active_settlement_id
	s.config_overrides = {"world.dungeon_density": 2.0}
	WaysDown.begin(s.journey)
	WaysDown.state(s, 0)
	return s


func _at(s: S, day: int, hour: int) -> S:
	s.chronicle.at = (39 + day) * DAY + hour * 60
	return s


## To `state` as he would come there.
func _to(s: S, state: String, heard := false) -> S:
	if state in ["heard", "taken", "refused", "found"]:
		WaysDown.hear(s, 0, "lamp")
	if state in ["taken", "found"]:
		WaysDown.answer(s, 0, "lamp", "take")
	if state == "refused":
		WaysDown.answer(s, 0, "lamp", "no")
	if heard:
		WaysDown.folk_answer(s, 0, "lamp", "mate", "hear")
	if state == "found":
		WaysDown.take_up(s, 0, "lamp")
	return s


func _ids(s: S, hour := 18.0) -> Array:
	return WaysDown.folk(s, 0, hour).map(func(f: Dictionary) -> String: return String(f["id"]))


func _waits() -> void:
	var s := _fresh()
	var said: Array = []
	for d in [1, 2, 3]:
		_at(s, d, 11)
		var n: Array = WaysDown.notices(s, 0).filter(func(x: Dictionary) -> bool: return String(x["quest_id"]) == "below:lamp")
		said.append([n[0]["offer"], n[0]["clock"]] if not n.is_empty() else [])
	var near: Array = said.map(func(x: Array) -> bool: return not x.is_empty() and not _bare(str(x)))
	u.check(near == [true, true, true] and str(said[0]).contains("the day after tomorrow") and str(said[1]).contains("noon tomorrow") and str(said[2]).contains("noon today"),
		"FD01 the notice says until when, and it comes nearer", said)
	s = _at(_fresh(), 1, 16)
	var left: Array = WaysDown.notices(s, 0).map(func(x: Dictionary) -> int: return int(x["days_said"]))
	u.check(left == [2, -1], "FD01 nobody says a day is left where it is two, or where there is no day at all", left)
	for was: String in ["", "heard", "taken", "refused"]:
		s = _to(_fresh(), was)
		_at(s, 3, 11)
		var early := WaysDown.overdue(s, 0, deep)
		_at(s, 3, 12)
		var due := WaysDown.overdue(s, 0, deep)
		var twice := WaysDown.overdue(s, 0, deep)
		var words := str(due)
		u.check(early.is_empty() and due.size() == 1 and twice.is_empty() and WaysDown.job_state(s, 0, "lamp") == "done" and String(WaysDown.run_of(s, 0, "lamp")["end"]) == "alone"
			and words.contains(String(WaysDown.args_of(s, "lamp")["who"])) and not _bare(words) and "her_alone" in _ids(s) and not "lamp" in WaysDown.out(s, 0, deep),
			"FD01 at noon of the third day she goes herself (he: '%s')" % was, [early, due, twice])
	var bodies := {}
	for was: String in ["", "taken", "refused"]:
		s = _at(_to(_fresh(), was), 3, 12)
		WaysDown.overdue(s, 0, deep)
		bodies[WaysDown.folk_body(s, 0, "lamp", "her_alone")] = true
	u.check(bodies.size() == 3, "FD01 and she answers to what he had said", bodies.keys())


func _promised() -> void:
	var s := _at(_to(_fresh(), "found"), 3, 20)
	var none := WaysDown.overdue(s, 0, deep)
	u.check(none.is_empty() and WaysDown.job_state(s, 0, "lamp") == "found", "FD02 she does not go when the lamp is on its way to her", none)
	s = _to(_fresh(), "taken")
	WaysDown.write_journal(s, 0)
	var had := String(s.quest_log.get_entry(0, "below:lamp").get("status", ""))
	_at(s, 3, 12)
	WaysDown.overdue(s, 0, deep)
	WaysDown.write_journal(s, 0)
	var e: Dictionary = s.quest_log.get_entry(0, "below:lamp")
	u.check(had == "active" and String(e.get("status", "")) == "moot" and str(e).contains("herself"), "FD02 a promise not kept is closed as others' work", [had, e])


func _whole_truth() -> void:
	var a := _to(_fresh(), "found")
	var b := _to(_fresh(), "found", true)
	var ids := func(s: S) -> Array: return WaysDown.back_choices(s, 0, "lamp").map(func(c: Dictionary) -> String: return String(c["id"]))
	var no := WaysDown.settle(a, 0, "lamp", "why")
	u.check(ids.call(a) == ["cut", "worn"] and ids.call(b) == ["cut", "why", "worn"] and not bool(no["ok"]) and WaysDown.job_state(a, 0, "lamp") == "found"
		and bool(WaysDown.settle(b, 0, "lamp", "why")["ok"]) and String(WaysDown.run_of(b, 0, "lamp")["end"]) == "fetched", "FD03 the whole truth needs him who told it", [ids.call(a), ids.call(b), no])
	for c: Dictionary in _job()["back"]["choices"]:
		u.check(String(c["hint"]).contains("{pay}") and String(c["hint"]).split(". ").size() >= 2, "FD03 the hint of '%s' says what it brings and what it costs" % c["id"], c["hint"])


func _ends() -> void:
	for c: Array in [["cut", "cut", "her_cut", "mother"], ["why", "fetched", "her_fetched", "mate_after"], ["worn", "worn", "her_worn", "lad"]]:
		var s := _at(_to(_fresh(), "found", true), 2, 16)
		var r := WaysDown.settle(s, 0, "lamp", c[0])
		var evening := _ids(s, 18.0)
		var same := WaysDown.overdue(s, 0, deep)
		_at(s, 3, 13)
		var before := _ids(s)
		var next := WaysDown.overdue(s, 0, deep)
		var after := _ids(s)
		var again := WaysDown.overdue(s, 0, deep)
		var night := _ids(s, 23.5)
		var words := str([r, next]) + "".join(PackedStringArray((_job()["folk"] as Array).map(func(f: Dictionary) -> String: return WaysDown.folk_body(s, 0, "lamp", String(f["id"])))))
		var noon := _ids(s, 12.0)
		_at(s, 9, 12)
		u.check(bool(r["ok"]) and int(r["pay"]) == 24 and evening == [c[2]] and same.is_empty() and before == [c[2]] and next.size() == 1 and String(next[0]["toast"]) != "" and after == [c[2], c[3]]
			and again.is_empty() and night.is_empty() and noon == [c[3]] and _ids(s) == [c[2]] and not _bare(words), "FD04 the end '%s' is there that evening and goes on the next day" % c[1], [evening, same, before, next, after, _ids(s)])
	u.check(_ids(_to(_fresh(), "heard")).is_empty() and _ids(_to(_fresh(), "taken")) == ["mate"], "FD04 the man sits at the arch for him who goes there", _ids(_to(_fresh(), "taken")))


func _mother() -> void:
	var bodies: Array = []
	for heard: bool in [true, false]:
		var s := _at(_to(_fresh(), "found", heard), 2, 16)
		WaysDown.settle(s, 0, "lamp", "cut")
		_at(s, 3, 10)
		WaysDown.overdue(s, 0, deep)
		var ids: Array = WaysDown.folk_choices(s, 0, "lamp", "mother").map(func(c: Dictionary) -> String: return String(c["id"]))
		var first := WaysDown.folk_body(s, 0, "lamp", "mother")
		var r := WaysDown.folk_answer(s, 0, "lamp", "mother", ids[0])
		bodies.append(first)
		u.check(ids == (["tell", "keep"] if heard else ["keep"]) and bool(r["ok"]) and String(r["text"]) != "" and not bool(WaysDown.folk_answer(s, 0, "lamp", "mother", ids[-1])["ok"])
			and WaysDown.folk_choices(s, 0, "lamp", "mother").is_empty() and WaysDown.folk_body(s, 0, "lamp", "mother") != first, "FD05 his mother is answered once (told at the arch: %s)" % heard, [ids, r])
	u.check(bodies[0] != bodies[1], "FD05 and asks after what he kept back", bodies)


func _talk() -> void:
	var s := _at(_to(_fresh(), "found"), 2, 16)
	WaysDown.settle(s, 0, "lamp", "worn")
	var day := func() -> Array:
		var out: Array = []
		for npc: int in [11, 11, 12, 13, 14, 15]:
			out.append(WaysDown.town_line(s, 0, npc))
		return out.filter(func(t: String) -> bool: return t != "")
	var one: Array = day.call()
	_at(s, 3, 8)
	var early: Array = day.call()
	_at(s, 3, 10)
	WaysDown.overdue(s, 0, deep)
	var two: Array = day.call()
	_at(s, 5, 10)
	var later: Array = day.call()
	var uniq := {}
	for t: String in one:
		uniq[t] = true
	var news: Array = _job()["ends"]["worn"]["next"]["town"]
	u.check(one.size() == 3 and uniq.size() == 3 and early.size() == 3 and two.size() == 3 and String(two[0]) == WaysDown.say(s, "lamp", news[0]) and later.size() == 1, "FD06 three speak of it at first, each something else", [one, two, later])


func _rail() -> void:
	var row: Dictionary = {}
	for t: Dictionary in TownSights.kit_row("many_holes")["things"]:
		if String(t["id"]) == "knots":
			row = t
	var said := {}
	var states := {"open": _to(_fresh(), "taken"), "found": _to(_fresh(), "found")}
	for c: Array in [["cut", "cut"], ["why", "fetched"], ["worn", "worn"]]:
		var s := _at(_to(_fresh(), "found", true), 2, 16)
		WaysDown.settle(s, 0, "lamp", c[0])
		states[c[1]] = s
	var al := _at(_to(_fresh(), "taken"), 3, 12)
	WaysDown.overdue(al, 0, deep)
	states["alone"] = al
	var bad: Array = []
	for k: String in states:
		var w := TownSights.below_words(states[k], 0, row["below"])
		if WaysDown.seen_state(states[k], 0, "lamp") != k or w == "" or _bare(w) or said.has(w):
			bad.append([k, w])
		said[w] = true
	u.check(bad.is_empty() and said.size() == 6, "FD07 the rail has a word for every state", [bad, said.keys()])
	bad.clear()
	for k: String in ["cut", "fetched", "worn"]:            # and it goes on having one when the next day has come
		WaysDown.overdue(_at(states[k], 3, 13), 0, deep)
		var w := TownSights.below_words(states[k], 0, row["below"])
		if WaysDown.seen_state(states[k], 0, "lamp") != k + ":next" or w == "" or _bare(w):
			bad.append([k, w])
	u.check(bad.is_empty(), "FD07 and the day after", bad)
	var s := _fresh()
	var rec := TownSights.record(s, 0)
	var tied := bool(TownSights.take(s, 0, "tie", 0)["ok"])
	_to(s, "taken")                                 # sent, and standing at the mouth: no step inside
	var day := WaysDown.today(s) + 1
	var mouth := TownSights.state(rec, day)
	TownSights.went_below(s, 0)
	WaysDown.take_up(s, 0, "lamp")
	var home := TownSights.state(rec, day)
	var un := TownSights.take(s, 0, "undo", 0)
	u.check(String(rec["kit"]) == "many_holes" and tied and mouth == "tied" and home == "home" and String(un.get("text", "")).contains(String(WaysDown.args_of(s, "lamp")["lost"])),
		"FD07 undone only by one who was below; and they have seen the lamp", [rec["kit"], mouth, home, un])


func _saves() -> void:
	var s := _at(_to(_fresh(), "found", true), 2, 16)
	WaysDown.settle(s, 0, "lamp", "cut")
	WaysDown.town_line(s, 0, 11)
	var back := _at(_fresh(), 2, 16)
	back.journey = JSON.parse_string(JSON.stringify(s.journey))
	var same := str(back.journey) == str(JSON.parse_string(JSON.stringify(back.journey)))
	var twice := WaysDown.town_line(back, 0, 11)
	_at(back, 3, 13)
	var next := WaysDown.overdue(back, 0, deep)
	u.check(same and twice == "" and next.size() == 1 and WaysDown.folk_body(back, 0, "lamp", "mother") == WaysDown.folk_body(s, 0, "lamp", "mother"), "FD08 out of a save as it was", [twice, next])
	var old := _at(_fresh(), 30, 9)                 # sent long ago, in a journey that knew no noon
	old.journey[WaysDown.KEY]["0"] = {"first_day": 20, "jobs": {"lamp": {"state": "taken", "day": 21, "end": ""}}, "been": {}, "known": ["barrow"], "told_day": -1}
	var now := WaysDown.overdue(old, 0, deep)
	_at(old, 32, 11)
	now += WaysDown.overdue(old, 0, deep)
	_at(old, 32, 12)
	var then := WaysDown.overdue(old, 0, deep)
	var done := _at(_fresh(), 30, 9)
	done.journey[WaysDown.KEY]["0"] = {"first_day": 20, "jobs": {"lamp": {"state": "done", "day": 40 + 28, "end": "cut"}}, "been": {}, "known": [], "told_day": -1}
	u.check(now.is_empty() and then.size() == 1 and WaysDown.overdue(done, 0, deep).is_empty() and _ids(done).is_empty() and WaysDown.town_line(done, 0, 3) != "", "FD08 a journey from before: two days from now, and no ghosts", [now, then, _ids(done)])


func _thin() -> void:
	var s := _at(_fresh(), 4, 12)
	s.config_overrides = {}
	var none := WaysDown.overdue(s, 0, 0)
	var bare := S.new()
	bare.chronicle = s.chronicle
	u.check(none.is_empty() and WaysDown.job_state(s, 0, "lamp") == "" and WaysDown.overdue(bare, 0, 3).is_empty() and WaysDown.folk(bare, 0, 12.0).is_empty(), "FD09 nothing of it where old places are few, nor in a journey without the record", none)


func _faults() -> void:
	var sound := WaysDown.validate()
	var j := _job()
	var keep := j.duplicate(true)
	var found: Array = []
	for f: Callable in [func() -> void: j["back"]["choices"][1]["need"] = "mate:sing",
			func() -> void: j["back"]["choices"].remove_at(1),
			func() -> void: (j["ends"]["cut"] as Dictionary).erase("next"),
			func() -> void: j["folk"][0]["choices"][0]["hint"] = "",
			func() -> void: j["self"].erase("hour")]:
		f.call()
		found.append(WaysDown.validate().size())
		j.clear()
		j.merge(keep.duplicate(true))
	u.check(sound.is_empty() and not found.has(0) and WaysDown.validate().is_empty(), "FD10 PLANTED: five faults in the data, each found", [sound, found])
