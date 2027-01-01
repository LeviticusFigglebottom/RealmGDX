extends SceneTree
## Cloud PR gate, the second month's engine (the lead, 30 December; StoryEngine.season_due, may_begin; StoryCauses), on a real
## Chronicle and with lines of its own: the shapes' words are MQ's.
##   SS01 a cause is found and said with every name; an event goes before a state, the nearer before the farther; what cannot be
##        named is no cause (PLANTED: a word without its realm, a secret, an event eleven days old)
##   SS02 the great line that waits: not before day 12, then with its cause, said by the one who asks; at once where the land is at
##        war from the start; from day 24 with what there is, or with nothing: it is never lost. A save from before waits for no day
##   SS03 whoever plays ten days would meet four of the seven at the least, if no great line waited for another; SS03b with the rest between them
##        (one at a time, and a week after each) they come one by one, and none is lost
##   SS04 from day 20 one of the world's own matters is always open while there is one left to tell; never two at once, never one
##        family twice running for the same cause, none again within sixty days; the great lines go on beside it
##   SS05 his own past comes back only by whom he has met on two days, from day 22, once, with what he did in the asker's mouth
##   SS06 saved and loaded in the middle, the same days come the same way
##   SS07 PLANTED: shut off, not one comes; a season of no family, without a cause or with an unknown one, of two stages, is refused
##   SS08 what MQ's first four ask for: a reign of twenty years is a cause and one of nineteen is not; the ruler before by name (a figure
##        with a library that does not say); {far} is another town than his, the cause's own where it has one; all through a save
##   SS09 a choice with work in it (`hands`): the choice comes to pass with the last piece, not before; saved in the middle; PLANTED: a piece without
##        its word, and work that costs money, are refused
##   godot --headless --path game --script res://tests/stories/test_story_season.gd   (exit = failures)

const FAMILY_CAUSES := {"court": ["old_ruler", "heirless", "new_ruler", "claimant", "heir_waits"], "neighbour": ["battle", "siege", "raid", "their_war", "pact", "their_hunger"],
	"town": ["feud", "food_short", "food_long", "grown", "shrunk"], "own": ["own_lost", "own_helped"]}

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(1500)])


func _short(id: String, family: String) -> Dictionary:
	var st := {}
	for i in range(1, 4):
		st["s%d" % i] = {"act": i, "at": "green", "who": "a", "title": "T%d" % i, "body": "{a} speaks of it.", "journal": "go to {a}", "task": "speak with {a}",
			"choices": [{"id": "on", "text": "On", "next": "s%d" % (i + 1) if i < 3 else "end:one"}]}
	(st["s1"]["choices"] as Array).append({"id": "no", "text": "No", "next": "end:refused"})
	(st["s3"]["choices"] as Array).append({"id": "two", "text": "Two", "next": "end:two"})
	var ends := {}
	for e: String in ["one", "two"]:
		ends[e] = {"title": e, "text": e, "after": {"at": "flagon", "who": "a", "title": "A", "body": "a"}, "town": ["a"],
			"mark": {"at": "green", "off": [1.0, 1.0], "prop": "crate", "prompt": "p", "title": "t", "look": "l"}}
	return {"schema": StoryEngine.LINE_SCHEMA, "id": id, "title": id, "summary": "s", "start": "s1", "orphan": "one", "hook": {"call": "You there.", "town": ["a", "b"]},
		"season": {"family": family, "causes": FAMILY_CAUSES[family]}, "lead": {"priority": 70}, "requires": [],
		"roles": {"a": {"rule": "cause:who", "fallback": "figure:elder"}}, "stages": st, "endings": ends, "adapt": []}


func _at(snap: Dictionary, d: int, news: Array = []) -> Dictionary:
	var s := snap.duplicate()
	s["day"] = d
	s["news"] = news
	s.erase("_by_id")
	s.erase("tick")
	return s


## One day of a man who does what he is asked: each open line one step a day, the first choice.
func _live(e: StoryEngine) -> void:
	for lid: String in e.runs(0).keys():
		var r := e.run_of(0, lid)
		if not (String(r["state"]) in ["lead", "active"]) or not e.ready(r) or StoryEngine.beside(lid):
			continue
		for c: Dictionary in e.stage_of(r).get("choices", []):
			if not bool(c.get("stay", false)) and String(c.get("next", "")) != "end:refused" and bool(e.choose(0, lid, String(c["id"]), {"purse": 99999}).get("ok", false)):
				break


const GREAT: Array[String] = ["past", "crown", "below", "guilds", "war", "faith", "wild"]


## Who begins in `days` days of a quiet land with a `raid` in it: {line: [day, cause, its words, the day it ended]}.
func _begun(quiet: Dictionary, d0: int, days: int, raid: Dictionary) -> Dictionary:
	var e := StoryEngine.new()
	e.join(0)
	e.seasons_on = false
	var out := {}
	for k in days:
		e.advance(_at(quiet, d0 + k, [raid] if k >= 15 else []))
		_live(e)
		for lid: String in e.runs(0):
			var r := e.run_of(0, lid)
			if not out.has(lid):
				out[lid] = [k, String(r.get("cause", "")), String(r.get("cause_text", "")), k]
			if String(r["state"]) in ["lead", "active"]:
				out[lid][3] = k
	return out


func _run() -> void:
	var s := ValleySession.new()
	var boot := s.boot({"preset": "old_empire", "seed": 13, "jump_in_year": 2, "player_slots": [0], "threads": 2})
	_gate("SS00", bool(boot.get("ok", false)), "a real Chronicle boots headless", boot.get("error", ""))
	var snap := ValleyStories.snapshot(s)
	var d0 := int(snap["day"])
	var home := int(snap["home"])
	var ours := int(snap["realm"])
	var far := 0
	var near := 0
	for sid: int in snap["settlements"]:
		if sid != home and (near == 0 or StoryCauses._dist(snap, sid) < StoryCauses._dist(snap, near)):
			near = sid
		if sid != home and (far == 0 or StoryCauses._dist(snap, sid) > StoryCauses._dist(snap, far)):
			far = sid
	var other := 0
	for r: Dictionary in snap["realms"]:
		if int(r["id"]) != ours and bool(r["alive"]):
			other = int(r["id"])
	_gate("SS01a", snap["news"] is Array and (snap["news"] as Array).all(func(n: Dictionary) -> bool: return String(n["kind"]) != "" and int(n["day"]) >= d0 - StoryCauses.NEWS_DAYS),
		"the snapshot has the news of thirty days", (snap["news"] as Array).slice(0, 3))

	# ---- SS01
	var raid := func(id: int, place: int, day: int) -> Dictionary: return {"id": id, "day": day, "kind": "MonsterRaid", "place": place, "realms": [other], "people": []}
	var two := StoryCauses.best(_at(snap, d0, [raid.call(1, far, d0 - 1), raid.call(2, near, d0 - 3)]), ["heirless", "old_ruler", "food_short", "raid"])
	var old := StoryCauses.find(_at(snap, d0, [raid.call(3, near, d0 - 11)]), "raid")
	var nameless := StoryCauses.find(_at(snap, d0, [{"id": 4, "day": d0, "kind": "WarDeclared", "place": near, "realms": [other], "people": []}]), "war_theirs")
	var state := StoryCauses.best(_at(snap, d0), ["heirless", "old_ruler", "new_ruler", "claimant", "heir_waits"])
	var said: Array = [StoryCauses.said(snap, two), StoryCauses.said(snap, state)]
	_gate("SS01", int(two.get("event", 0)) == 2 and old.is_empty() and nameless.is_empty() and not state.is_empty() and int(state["event"]) == 0
		and not said.any(func(x: String) -> bool: return x == "" or x.contains("{")), "an event before a state, the nearer first, and nothing that cannot be named", [said, old, nameless])

	# ---- SS02, SS03
	var quiet := _at(snap, d0)
	quiet["realms"] = (snap["realms"] as Array).map(func(r: Dictionary) -> Dictionary: return r.merged({"at_war_with": [], "wars": 0}, true))
	# The waiting by itself: as if nothing rested between two great lines (StoryEngine.rests is MQ's, of 1 January: one at a time, and a week
	# between). The War is not among them: it is offered only while his realm is at war (SE17 of test_story_engine), and here it is not.
	StoryEngine.planted_no_rest = true
	var began := _begun(quiet, d0, 41, raid.call(9, near, d0 + 15))
	StoryEngine.planted_no_rest = false
	var great: Array = began.keys().filter(func(l: String) -> bool: return l in GREAT)
	var early := great.filter(func(l: String) -> bool: return int(began[l][0]) <= 10)
	_gate("SS02a", great.size() == 6 and not began.has("war") and int(began["wild"][0]) >= 12 and int(began["faith"][0]) >= 24 and String(began["wild"][1]) in ["raid", "grown", "food_short"],
		"two of them wait for the world, and none is lost", began)
	_gate("SS03", early.size() >= 4, "whoever plays ten days would meet four of them, if none waited for another", early)
	var rested := _begun(quiet, d0, 200, raid.call(9, near, d0 + 15))
	var came: Array = rested.keys().filter(func(l: String) -> bool: return l in GREAT)
	came.sort_custom(func(x: String, y: String) -> bool: return int(rested[x][0]) < int(rested[y][0]))
	var close: Array = range(1, came.size()).filter(func(i: int) -> bool: return StoryEngine._great(came[i - 1]) and int(rested[came[i]][0]) - int(rested[came[i - 1]][3]) < StoryEngine.REST_DAYS)
	_gate("SS03b", came.size() == 6 and close.is_empty(), "with the week's rest they come one after another, and none is lost", rested)
	var war_land := _at(snap, d0)
	war_land["realms"] = (snap["realms"] as Array).map(func(r: Dictionary) -> Dictionary: return r.merged({"at_war_with": [other], "wars": 1}, true) if int(r["id"]) == ours else r)
	var w := StoryEngine.new()
	w.join(0)
	w.advance(war_land)
	var may := w.may_begin(war_land, 0, StoryEngine.line("war"), d0 + 1)
	var must := w.may_begin(quiet, 0, StoryEngine.line("war"), d0 + 1)
	var before := StoryEngine.new()
	var rec := w.to_dict(0)
	rec.erase("born")
	before.from_dict(0, JSON.parse_string(JSON.stringify(rec)))
	var old_save := before.may_begin(quiet, 0, StoryEngine.line("war"), d0 + 1)
	_gate("SS02b", String(may.get("id", "")) == "our_war" and must.is_empty() and old_save == {"id": ""}, "a land at war does not wait, a quiet one does, and an old save goes on as it was", [may, must, old_save])

	# ---- SS04 .. SS06
	for f: String in FAMILY_CAUSES:
		for n in 3:
			StoryEngine.inject(_short("t_%s_%d" % [f, n], f))
	var folk: Array = (snap["notables"] as Array).filter(func(x: Dictionary) -> bool: return int(x["residence"]) == home)
	var harl: Dictionary = folk[0]
	var juta: Dictionary = folk[1]
	var rows := [{"key": "q1|lost", "id": int(harl["id"]), "name": harl["name"], "how": "lost", "sum": "You took the loom from %s." % harl["name"], "day": d0 + 5},
		{"key": "q2|lost", "id": int(juta["id"]), "name": juta["name"], "how": "lost", "sum": "You sold what %s had lost." % juta["name"], "day": d0 + 6}]
	var go := func(on: bool, reload: bool) -> Array:
		var e := StoryEngine.new()
		e.join(0)
		e.seasons_on = on
		var log: Array = []
		var open: Array = []
		for k in 81:
			var sn := _at(snap, d0 + k, [raid.call(20 + k, near, d0 + k)] if k % 9 == 0 else [])
			sn["own"] = {0: rows}
			e.advance(sn)
			if k == 12:
				e.saw(0, int(harl["id"]))           # Harl he has spoken with since; Juta never again
			var of: Array = e.runs(0).keys().filter(func(l: String) -> bool: return StoryEngine.family_of(l) != "" and String(e.run_of(0, l)["state"]) in ["lead", "active"])
			open.append(of.size())
			for l: String in of:
				if log.is_empty() or String(log[-1][1]) != l or int(log[-1][0]) != int(e.run_of(0, l)["started"]) - d0:
					log.append([int(e.run_of(0, l)["started"]) - d0, l, String(e.run_of(0, l).get("cause", "")), String(e.run_of(0, l).get("cause_text", "")), String((e.run_of(0, l)["cast"].get("a", e.run_of(0, l)["cast"].get("foe", {})) as Dictionary).get("name", ""))])
			_live(e)
			if reload and k == 33:
				var e2 := StoryEngine.new()
				e2.from_dict(0, JSON.parse_string(JSON.stringify(e.to_dict(0))))
				e2.day = e.day
				e2.seed_v = e.seed_v
				e2.now_min = e.now_min
				e = e2
		return [log, open]
	var run: Array = go.call(true, false)
	var log: Array = run[0]
	var open: Array = run[1]
	var bad: Array = []
	for i in log.size():
		if int(log[i][0]) < StoryEngine.SEASON_FROM or String(log[i][3]) == "" or String(log[i][3]).contains("{"):
			bad.append(["when or why", log[i]])
		if i > 0 and StoryEngine.family_of(String(log[i][1])) == StoryEngine.family_of(String(log[i - 1][1])) and String(log[i][2]) == String(log[i - 1][2]):
			bad.append(["one family twice for one cause", log[i - 1], log[i]])
		for j in i:
			if String(log[j][1]) == String(log[i][1]) and int(log[i][0]) - int(log[j][0]) < StoryEngine.SEASON_AGAIN_DAYS:
				bad.append(["again too soon", log[i]])
	var idle := 0                          # the longest run of days with none open, from day 20 to day 45
	var worst := 0
	for k in range(StoryEngine.SEASON_FROM + 1, 46):
		idle = idle + 1 if int(open[k]) == 0 else 0
		worst = maxi(worst, idle)
	_gate("SS04", bad.is_empty() and open.max() == 1 and worst <= StoryEngine.LEAD_GAP_DAYS and log.size() >= 8, "one of the world's own matters after another, no two alike", [log.size(), "longest gap %d" % worst, bad, log.map(func(x: Array) -> Array: return x.slice(0, 3))])
	var own: Array = log.filter(func(x: Array) -> bool: return StoryEngine.family_of(String(x[1])) == "own")
	_gate("SS05", own.size() == 1 and int(own[0][0]) >= StoryEngine.OWN_FROM and String(own[0][4]) == String(harl["name"]) and String(own[0][3]) == String(rows[0]["sum"]),
		"his own past comes back by whom he has met twice, once, and says what he did", own)
	var again: Array = go.call(true, true)
	_gate("SS06", str(again) == str(run), "the same through a save", [again[0].size(), log.size()])
	var off: Array = go.call(false, false)
	var faults := {}
	var broke := {"family": func(d: Dictionary) -> void: d["season"]["family"] = "weather", "no cause": func(d: Dictionary) -> void: d["season"]["causes"] = [],
		"unknown cause": func(d: Dictionary) -> void: d["season"]["causes"] = ["the_moon"], "two stages": func(d: Dictionary) -> void: (d["stages"] as Dictionary).erase("s3"),
		"waits for nothing": func(d: Dictionary) -> void: d["lead"] = {"waits": {"day": 12, "last": 24, "causes": []}}, "waits backwards": func(d: Dictionary) -> void: d["lead"] = {"waits": {"day": 24, "last": 12, "causes": ["raid"]}}}
	for k: String in broke:
		var d: Dictionary = StoryEngine.line("t_court_0").duplicate(true)
		(broke[k] as Callable).call(d)
		faults[k] = StoryEngine.validate_line(d).size()
	_gate("SS07", (off[0] as Array).is_empty() and StoryEngine.validate_line(StoryEngine.line("t_court_0")).is_empty() and faults.values().all(func(n: int) -> bool: return n > 0),
		"PLANTED: shut off none comes; a faulty season is refused", [off[0].size(), StoryEngine.validate_line(StoryEngine.line("t_court_0")), faults])

	# ---- SS08
	var reign := func(years: int) -> Dictionary:
		var w8 := _at(snap, 30 * 360)
		w8["realms"] = (snap["realms"] as Array).map(func(r: Dictionary) -> Dictionary: return r.merged({"last_succession_tick": (30 - years) * 360 * 1440, "ruler_before_name": "Old Wend"}, true) if int(r["id"]) == ours else r)
		return w8
	var long: Dictionary = StoryCauses.find(reign.call(21), "long_reign")
	var short: Dictionary = StoryCauses.find(reign.call(19), "long_reign")
	var line8: Dictionary = StoryEngine.line("t_court_0").duplicate(true)
	line8["id"] = "t_reign"
	line8["roles"]["late"] = {"rule": "ruler_before", "fallback": "figure:ruler"}
	line8["stages"]["s1"]["body"] = "{late} knew them, over in {far}."
	StoryEngine.inject(line8)
	var e8 := StoryEngine.new()
	e8.join(0)
	e8._begin_run(reign.call(21), 0, "t_reign", 30 * 360, long)
	var told := e8.fmt(0, e8.run_of(0, "t_reign"), String(line8["stages"]["s1"]["body"]))
	var kept8 := StoryEngine.new()
	kept8.from_dict(0, JSON.parse_string(JSON.stringify(e8.to_dict(0))))
	var older := StoryCast.cast_role(snap.merged({"realms": (snap["realms"] as Array).map(func(r: Dictionary) -> Dictionary: return r.merged({"ruler_before_name": ""}, true))}, true), "t_reign", "late", line8["roles"]["late"], {})
	var away := StoryCauses.far_name(snap, {"place": home})
	_gate("SS08", not long.is_empty() and short.is_empty() and StoryEngine.validate_line(line8).is_empty() and told == "Old Wend knew them, over in %s." % away and away != "" and away != String(snap["home_name"])
		and StoryCauses.far_name(snap, {"place": far}) == String(snap["settlements"][far]["name"]) and kept8.fmt(0, kept8.run_of(0, "t_reign"), String(line8["stages"]["s1"]["body"])) == told
		and String(older["name"]) != "" and String(older["kind"]) == "figure", "a long reign, who ruled before, and where the others come from; an older library names a figure", [told, short, older])

	# ---- SS09
	var line9: Dictionary = StoryEngine.line("t_court_0").duplicate(true)
	line9["id"] = "t_hands"
	(line9["stages"]["s1"]["choices"][0] as Dictionary).merge({"result": "It holds.", "effects": [{"do": "renown", "by": 1}],
		"hands": {"at": "terraces", "n": 2, "model": "rubble", "prompt": "Set a stone", "why": "build a wall for {a}", "begin": "Big ones first.", "steps": ["One.", "Two, says {a}."]}}, true)
	StoryEngine.inject(line9)
	var bad9: Dictionary = line9.duplicate(true)
	(bad9["stages"]["s1"]["choices"][0]["hands"]["steps"] as Array).pop_back()
	bad9["stages"]["s1"]["choices"][0]["cost"] = 5
	var e9 := StoryEngine.new()
	e9.join(0)
	e9.day = d0
	e9._begin_run(snap, 0, "t_hands", d0, long)
	var said9 := e9.choose(0, "t_hands", "on", {"by_hand": true})
	var j9: Dictionary = e9.journal(0)[0]
	var first := e9.lend_a_hand(0, "t_hands")
	var twice := e9.choose(0, "t_hands", "on", {"by_hand": true})
	var k9 := StoryEngine.new()
	k9.from_dict(0, JSON.parse_string(JSON.stringify(e9.to_dict(0))))
	k9.day = d0
	var at9 := k9.next_at(k9.run_of(0, "t_hands"))
	var last9 := k9.lend_a_hand(0, "t_hands")
	var none9 := k9.lend_a_hand(0, "t_hands")
	var by_word := StoryEngine.new()                 # the bots, who have no hands
	by_word.join(0)
	by_word.day = d0
	by_word._begin_run(snap, 0, "t_hands", d0, long)
	var passed := by_word.choose(0, "t_hands", "on")
	_gate("SS09", StoryEngine.validate_line(line9).is_empty() and StoryEngine.validate_line(bad9).size() >= 2 and bool(said9["ok"]) and bool(said9["hands"]) and (said9["effects"] as Array).is_empty()
		and String(j9["task"]).contains("0 of 2") and String(j9["where"]) == StoryEngine.where_name("terraces") and (first["over"] as Dictionary).is_empty() and bool(twice["hands"]) and at9 == "terraces"
		and String(last9["say"]).begins_with("Two") and not String(last9["say"]).contains("{") and bool((last9["over"] as Dictionary).get("ok", false)) and String(k9.run_of(0, "t_hands")["stage"]) == "s2"
		and none9.is_empty() and k9.next_at(k9.run_of(0, "t_hands")) == "green" and String(passed["next"]) == "s2",
		"work he does with his own hands: said, done piece by piece, through a save, once; the bots pass it by word", [said9, j9["task"], first, last9, StoryEngine.validate_line(line9), StoryEngine.validate_line(bad9)])
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(fails)
