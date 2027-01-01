extends SceneTree
## Cloud MQ, SE: the story engine on a real Chronicle (ValleySession booted headless, old_empire seed 13), pure
## model calls only (the walked path is test_stories_journey).
##   SE1  cast from the living world: the first lead is "past" (priority 10); every role has a name; people are
##        living notables; distinct people within a line
##   SE1d two people of one first name are not cast in one line while somebody else would do (planted: whoever scores best)
##   SE2  one gentle lead at a time: one lead meeting, no journal entry before yes; turning it down holds the next
##        lead back LEAD_GAP_DAYS, then offers another
##   SE3  choices: a cost the purse cannot meet is refused; a hidden choice for another life is not shown; a taken
##        choice moves the stage and hands back its cost as a purse effect
##   SE4  a clock: left alone at the bridge, the story moves on without the player (stage s7, mood down, a rumour
##        queued for the provider)
##   SE5  the world answers: a cast person who dies is recast by rule (default) or the line's adapt rule fires
##        (fixture: dead:b goes to s8); a dead no_recast role ends the line in its orphan ending
##   SE6  endings change the world: marks, mood, songs, renown, the shared record; bounded (mood clamp, MAX_ACTIVE)
##   SE6d a week after an ending one of its cast waits with a word, once; after three weeks the moment has passed; a
##        dead speaker has none (planted: the speaker removed from the world); a year on the "later" words go round
##   SE7  save and load through the session's save file keep the engine exactly (digest)
##   SE8  deterministic: the same snapshots and choices give the same digest
##   SE9  planted faults: a forged choice and a choice at a stage not offered are refused and change nothing; a save
##        with a bad state or an unknown line is refused
##   SE10 whoever takes the first answer of the War and goes along every time is never gone longer than 28 hours behind
##        one card, and is met by somebody at the end of each; left alone, an evening on the way goes on without him
##        (planted: the three days' march of before)
##   godot --headless --path game --script res://tests/stories/test_story_engine.gd   (exit = failures)

const SL := preload("res://tests/stories/test_story_lines.gd")
const SEED := 13

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	var d := str(detail)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + d.left(800) + "]") if d != "" else ""])


func _at(snap: Dictionary, d: int) -> Dictionary:
	var s := snap.duplicate()
	s["day"] = d
	s.erase("_by_id")
	return s


func _without(snap: Dictionary, pid: int) -> Dictionary:
	var s := snap.duplicate()
	var keep: Array = []
	for n: Dictionary in snap["notables"]:
		if int(n.get("id", 0)) != pid:
			keep.append(n)
	s["notables"] = keep
	s.erase("_by_id")
	return s


var _base: Dictionary = {}         # the world the meetings wait in


## Waits for the line's next meeting: its day, and an hour it keeps.
func _wait(e: StoryEngine, line_id: String) -> void:
	for _n in 60:
		var run := e.run_of(0, line_id)
		if not (String(run.get("state", "")) in ["lead", "active"]) or e.ready(run):
			return
		var m := e.now_min + maxi(e.minutes_to_meeting(run), 60)
		var sn := _at(_base, m / StoryEngine.TICKS_PER_DAY)
		sn["tick"] = m
		e.advance(sn)


func _play(e: StoryEngine, line_id: String, seq: Array, ctx := {"purse": 9999}) -> Dictionary:
	var last := {}
	for c: Variant in seq:
		_wait(e, line_id)
		last = e.choose(0, line_id, String(c), ctx)
		if not bool(last.get("ok", false)):
			return last
	return last


func _run() -> void:
	var s := ValleySession.new()
	var boot := s.boot({"preset": "old_empire", "seed": SEED, "jump_in_year": 2, "player_slots": [0], "threads": 2})
	_gate("SE0", bool(boot.get("ok", false)), "a real Chronicle boots headless", boot.get("error", ""))
	if not bool(boot.get("ok", false)):
		_end(s)
		return
	var snap := ValleyStories.snapshot(s)
	_base = snap
	var d0 := int(snap["day"])

	# ---- SE1 cast
	var e := StoryEngine.new()
	e.join(0)
	e.advance(snap)
	var lead := String(e.slots[0]["lead"])
	var run := e.run_of(0, lead)
	var cast: Dictionary = run.get("cast", {})
	var named := true
	var people_ok := true
	var seen := {}
	for r: String in cast.keys():
		var ce: Dictionary = cast[r]
		named = named and String(ce.get("name", "")) != ""
		if String(ce.get("kind", "")) == "person":
			people_ok = people_ok and StoryCast.alive(snap, int(ce["ref"])) and not seen.has(int(ce["ref"]))
			seen[int(ce["ref"])] = true
	_gate("SE1", lead == "past" and named and people_ok, "the first lead is 'past', cast from the living world",
		"lead=%s cast=%s" % [lead, str(cast).left(400)])
	# every line casts in this world
	var all_named := true
	var casts: Array[String] = []
	for lid: String in StoryEngine.line_ids():
		var c := e.cast_line(snap, lid)
		var nm: Array[String] = []
		for r: String in c.keys():
			all_named = all_named and String((c[r] as Dictionary).get("name", "")) != ""
			nm.append("%s=%s(%s)" % [r, String((c[r] as Dictionary).get("name", "")), String((c[r] as Dictionary).get("kind", ""))])
		casts.append("%s: %s" % [lid, ", ".join(nm)])
	print("  casts: " + " | ".join(casts))
	_gate("SE1b", all_named, "every line casts every role in this world")
	# two of one first name in a line: only where the world leaves no choice (its ruler, its heir, its trade master are who they are)
	var twins := {}
	for planted: bool in [false, true]:
		StoryCast.planted_same_name = planted
		twins[planted] = 0
		var crowd: Dictionary = snap.duplicate(true)
		crowd.erase("_by_id")
		for n: Dictionary in crowd["notables"]:                    # a land where every second one is a Hamon
			if int(n["id"]) % 2 == 0:
				n["name"] = "Hamon of " + String(n["name"]).get_slice(" of ", 1)
		for lid: String in StoryEngine.line_ids():
			var firsts := {}
			for ce: Dictionary in e.cast_line(crowd, lid).values():
				if String(ce.get("kind", "")) == "person" and String((StoryCast.PERSON_RULES.get(String(ce.get("rule", "")), {}) as Dictionary).get("special", "")) == "":
					twins[planted] += int(firsts.has(String(ce["name"]).get_slice(" ", 0)))
					firsts[String(ce["name"]).get_slice(" ", 0)] = true
	StoryCast.planted_same_name = false
	_gate("SE1d", int(twins[true]) >= 2 and int(twins[false]) * 3 <= int(twins[true]), "a line does not cast two of one first name while another would do; planted, it does", str(twins))
	var own: Array = StoryEngine.words()["figures"]["child"]
	var pip := String((e.cast_line(snap, "guilds")["pip"] as Dictionary)["name"])
	_gate("SE1c", pip in own and not (pip in (StoryEngine.words()["figures"]["townsfolk"] as Array)), "a role cast as a figure takes its own kind's names (the cutpurse is a child, not \"Old Tobin\")", pip)

	var nm := {"r": "the Free City", "w": "Hild"}
	var caps := ["{r} wants it.", "Called. {r} wants it, says {w}.", "\"No!\" {r} again.", "So {r} came.", "\"{r}, they say.\"", "He said, \"{r} wants it.\"", "{w} and {r}."].map(
		func(t: String) -> String: return StoryEngine.begin_well(t, nm).format(nm))
	_gate("SE1d", caps == ["The Free City wants it.", "Called. The Free City wants it, says Hild.", "\"No!\" The Free City again.", "So the Free City came.", "\"The Free City, they say.\"",
		"He said, \"the Free City wants it.\"", "Hild and the Free City."], "a realm's name that opens a sentence is written large, elsewhere not", caps)

	# ---- SE2 one lead at a time
	var ms := e.meetings(0)
	var leads := 0
	for m: Dictionary in ms:
		leads += int(bool(m["lead"]))
	_gate("SE2a", leads == 1 and e.journal(0).size() == 1 and String(e.journal(0)[0]["state"]) == "lead", "one lead meeting, nothing open in the journal", ms)
	var refused := e.choose(0, "past", "refuse")
	e.advance(_at(snap, d0 + 1))
	var none_yet := String(e.slots[0]["lead"]) == ""
	e.advance(_at(snap, d0 + StoryEngine.LEAD_GAP_DAYS))
	var next_lead := String(e.slots[0]["lead"])
	_gate("SE2b", bool(refused.get("ok", false)) and String(e.run_of(0, "past")["state"]) == "refused" and none_yet and next_lead != "" and next_lead != "past",
		"turning a lead down holds the next one back %d days" % StoryEngine.LEAD_GAP_DAYS, "next=%s" % next_lead)

	# ---- SE3 choices (a fresh engine, the past line)
	var e2 := StoryEngine.new()
	e2.join(0)
	e2.advance(snap)
	(e2.run_of(0, "past")["vars"] as Dictionary)["past"] = "pilgrim"
	var shown: Array[String] = []
	for c: Dictionary in e2.choices_of(0, e2.run_of(0, "past"), {"purse": 0}):
		shown.append(String(c["id"]))
	var r1 := _play(e2, "past", ["listen"], {"purse": 0})
	_wait(e2, "past")
	var poor := e2.choose(0, "past", "pay", {"purse": 10})
	var paid := e2.choose(0, "past", "pay", {"purse": 100})
	var purse_eff := false
	for ef: Dictionary in paid.get("effects", []):
		purse_eff = purse_eff or (String(ef.get("do", "")) == "purse" and int(ef.get("by", 0)) == -60)
	_gate("SE3", not ("sellsword" in shown) and "listen" in shown and bool(r1.get("ok", false)) and String(poor.get("why", "")) == "purse"
		and bool(paid.get("ok", false)) and purse_eff and String(e2.run_of(0, "past")["stage"]) == "door" and String(e2.run_of(0, "past")["state"]) == "active",
		"a cost the purse cannot meet is refused; another life's choice is hidden; paying moves on and costs 60", "%s %s" % [str(shown), str(poor)])

	# ---- SE4 a clock
	_play(e2, "past", ["scrub", "truth", "thank", "forgive"])
	var at6 := String(e2.run_of(0, "past")["stage"]) == "s6"
	var mood0 := e2.mood
	var dd := e2.day
	for k in range(1, 9):              # two days' wait, then the five of the clock
		e2.advance(_at(snap, dd + k))
	var ob: Array = e2.drain(0)
	var rumour := false
	for o: Dictionary in ob:
		for ef: Dictionary in o.get("effects", []):
			rumour = rumour or String(ef.get("do", "")) == "rumour"
	_gate("SE4", at6 and String(e2.run_of(0, "past")["stage"]) == "s7" and e2.mood == mood0 - 3 and rumour,
		"left alone at the bridge, the story moves on: s7, mood down, a rumour", "stage=%s mood=%d" % [String(e2.run_of(0, "past")["stage"]), e2.mood])

	# ---- SE5 the world answers (fixture line; and the past line's tie)
	StoryEngine.inject(SL.good_line())
	var e3 := StoryEngine.new()
	e3.join(0)
	e3.advance(snap)
	e3.slots[0]["runs"] = {}
	e3.slots[0]["lead"] = ""
	var fx := {"line": "fixture_good", "state": "active", "stage": "s2", "cast": e3.cast_line(snap, "fixture_good"), "vars": {}, "started": e3.day,
		"stage_day": e3.day, "clock_due": -1, "history": [], "ending": "", "notes": [], "world": {}, "seen": 0}
	fx["world"] = e3._watch_state(snap, fx["cast"])
	e3.runs(0)["fixture_good"] = fx
	var b_pid := int((fx["cast"]["b"] as Dictionary).get("ref", 0))
	var a_pid := int((fx["cast"]["a"] as Dictionary).get("ref", 0))
	var dead_b := _without(_at(snap, e3.day + 1), b_pid)
	e3.advance(dead_b)
	var went := String(fx["stage"]) == "s8"
	# default: no rule for a -> recast by the same rule
	var dead_a := _without(_without(_at(snap, e3.day + 1), b_pid), a_pid)
	e3.advance(dead_a)
	var new_a := int((fx["cast"]["a"] as Dictionary).get("ref", 0))
	var recast := new_a != a_pid and String((fx["cast"]["a"] as Dictionary).get("name", "")) != ""
	var noted := false
	for n: Dictionary in fx["notes"]:
		noted = noted or String(n.get("text", "")).contains("stands where they stood")
	_gate("SE5a", b_pid != 0 and went and recast and noted, "a dead cast member: the adapt rule fires (dead:b -> s8); without a rule the role is recast and noted",
		"b=%d went=%s a %d->%d" % [b_pid, str(went), a_pid, new_a])
	# no_recast: the orphan ending
	var def: Dictionary = SL.good_line()
	def["id"] = "fixture_orphan"
	(def["roles"]["a"] as Dictionary)["no_recast"] = true
	def["adapt"] = []
	StoryEngine.inject(def)
	var fo := fx.duplicate(true)
	fo["line"] = "fixture_orphan"
	fo["stage"] = "s3"
	fo["cast"] = e3.cast_line(snap, "fixture_orphan")
	fo["world"] = e3._watch_state(snap, fo["cast"])
	e3.runs(0)["fixture_orphan"] = fo
	var oa := int((fo["cast"]["a"] as Dictionary).get("ref", 0))
	e3.advance(_without(_at(snap, e3.day + 1), oa))
	_gate("SE5b", String(e3.run_of(0, "fixture_orphan")["state"]) == "done" and String(e3.run_of(0, "fixture_orphan")["ending"]) == "one",
		"a dead no_recast role ends the line in its orphan ending", e3.run_of(0, "fixture_orphan").get("ending", ""))

	_gate("SE5c", int(e3.run_of(0, "fixture_orphan").get("untold", 0)) == 1 and not e3.untold(0).is_empty(), "what the world ended while he was elsewhere waits to be told to him")
	var told: Array = []
	for planted: bool in [false, true]:
		StoryEngine.planted_untold_end = planted
		var e5 := StoryEngine.new()
		e5.join(0)
		e5.advance(snap)
		var ft := {"line": "war", "state": "active", "stage": "camp", "cast": e5.cast_line(snap, "war"), "vars": {}, "started": e5.day, "stage_day": e5.day, "clock_due": -1, "history": [], "ending": "", "notes": [], "world": {}, "seen": e5.day}
		e5.runs(0)["war"] = ft
		e5._answer(snap, 0, ft, StoryEngine.line("war"), "town_fallen", e5.day)
		told.append([ft["state"], int(ft.get("untold", 0)), StoryEngine.last_note(ft)])
	StoryEngine.planted_untold_end = false
	_gate("SE5c", told[0][0] == "done" and told[0][1] == 1 and String(told[0][2]).contains("fell") and told[1][1] == 0, "the town falls while he is with the levy: he is told so; planted: over without a word", told)

	# ---- SE6 endings change the world; bounded
	var e4 := StoryEngine.new()
	e4.join(0)
	e4.advance(snap)
	var fin := _play(e4, "past", ["listen", "time", "scrub", "truth", "thank", "forgive", "talk"], {"purse": 9999, "force_check": true})
	fin = _play(e4, "past", ["say", "both"])
	var marked := String(e4.marks.get("past.ending", "")) == "named" and String(e4.marks.get("past.name", "")) == "spoken"
	var world_effs: Array[String] = []
	for ef: Dictionary in fin.get("effects", []):
		world_effs.append(String(ef.get("do", "")))
	_gate("SE6a", String(fin.get("ending", "")) == "named" and marked and e4.songs.size() == 1 and int(e4.slots[0]["renown"]) >= 3
		and "nudge" in world_effs and "proclaim" in world_effs and e4.endings.filter(func(x: Dictionary) -> bool: return String(x["line"]) == "past").size() == 1,      # the town's own story ends by itself beside it
		"an ending marks the world, sings a song, raises renown and hands the Chronicle's part to the provider", "%s %s" % [str(world_effs), str(e4.marks)])
	for k in 20:
		e4._apply_pure(0, e4.run_of(0, "past"), [{"do": "mood", "by": 9}, {"do": "price", "by": 900}])
	_gate("SE6b", e4.mood == StoryEngine.MOOD_CAP and e4.price_bp == StoryEngine.PRICE_CAP_BP, "the mood and price terms stay inside their caps", "%d %d" % [e4.mood, e4.price_bp])
	var opened := 0
	var e5 := StoryEngine.new()
	e5.join(0)
	for k in 40:
		e5.advance(_at(snap, d0 + k))
		var ld := String(e5.slots[0]["lead"])
		if ld != "":
			var st0 := e5.stage_of(e5.run_of(0, ld))
			for c: Dictionary in st0.get("choices", []):
				if String(c.get("next", "")) != "end:refused" and not bool(c.get("stay", false)) and not bool(c.get("hidden", false)) and int(c.get("cost", 0)) == 0 and not c.has("check") and not c.has("fight"):
					if bool(e5.choose(0, ld, String(c["id"]), {"purse": 0}).get("ok", false)):
						opened += 1
					break
	_gate("SE6c", e5.active_count(0) <= StoryEngine.MAX_ACTIVE and opened >= 1, "taking every lead offered never opens more than %d lines" % StoryEngine.MAX_ACTIVE,
		"opened=%d active=%d" % [opened, e5.active_count(0)])

	# ---- SE6d a week later (one of the living cast of a finished line)
	var word_ok := true
	var said: Array = []
	for how: String in ["met", "missed", "dead"]:
		var ew := StoryEngine.new()
		ew.join(0)
		ew.advance(snap)
		var rw := ew.run_of(0, "past")
		var who_role := String(((StoryEngine.line("past")["endings"] as Dictionary)["named"]["after"] as Dictionary)["who"])
		for n: Dictionary in snap["notables"]:       # a real person speaks, so that the person can die
			if StoryCast.alive(snap, int(n.get("id", 0))):
				(rw["cast"] as Dictionary)[who_role] = StoryCast._person_entry(n, "elder")
				break
		var pid := int((rw["cast"] as Dictionary)[who_role]["ref"])
		ew._finish(0, rw, "named", d0)
		ew.drain(0)
		var mine := func(m: Dictionary) -> bool: return bool(m.get("after", false)) and String(m["line"]) == "past"
		ew.advance(_at(snap, d0 + StoryEngine.AFTER_DAYS - 1))
		var early := ew.meetings(0).any(mine)
		ew.advance(_at(_without(snap, pid) if how == "dead" else snap, d0 + StoryEngine.AFTER_DAYS))
		var there := ew.meetings(0).any(mine)
		var once := ew.meet_after(0, "past") == "after" if how == "met" else true
		var again := ew.meet_after(0, "past") != "" if how == "met" else false
		ew.advance(_at(snap, d0 + StoryEngine.AFTER_DAYS + StoryEngine.AFTER_LASTS_DAYS))
		var end_state := String(rw.get("after", ""))
		ew.drain(0)
		ew.advance(_at(snap, d0 + StoryEngine.LATER_DAYS))
		var talk := 0
		for o: Dictionary in ew.drain(0):
			for ef: Dictionary in o["effects"]:
				talk += int(String(ef.get("text", "")).begins_with("A year on, children"))
		ew.advance(_at(snap, d0 + StoryEngine.LATER_DAYS + 1))
		said.append([how, early, there, once, again, end_state, talk])
		word_ok = word_ok and not early and there == (how != "dead") and once and not again and not ew.meetings(0).any(mine) \
			and end_state == ("met" if how == "met" else "passed") and talk == 2 and ew.drain(0).filter(func(o: Dictionary) -> bool: return String(o["line"]) == "past").is_empty()
	_gate("SE6d", word_ok, "a week on somebody has a word, once, for three weeks; the dead have none; a year on it is talk", said)

	# ---- SE6e the morning after (the world's own stories): on the day after every ending somebody waits with a word, for three
	# days, once, also after a save; then the week's word comes as before; two people of the town speak of it that same day.
	# PLANTED: an ending without its morning has nobody there.
	var dawn_bad: Array = []
	var dawns := 0
	for lid: String in StoryEngine.line_ids():
		var d_line := StoryEngine.line(lid)
		if not StoryEngine.own_world(d_line):
			continue
		for en: String in (d_line["endings"] as Dictionary).keys():
			dawns += 1
			var em := StoryEngine.new()
			em.join(0)
			em.advance(snap)
			em.runs(0).erase(lid)
			em._begin_run(snap, 0, lid, d0)
			var rm := em.run_of(0, lid)
			if rm.is_empty():
				dawn_bad.append([lid, en, "no run"])
				continue
			em._finish(0, rm, en, d0)
			em.drain(0)
			var here := func(x: StoryEngine) -> Array: return x.meetings(0).filter(func(m: Dictionary) -> bool: return bool(m.get("after", false)) and String(m["line"]) == lid)
			var same_day := (here.call(em) as Array).size()
			em.advance(_at(snap, d0 + 1))
			var got: Array = here.call(em)
			var el := StoryEngine.new()                  # saved and loaded while somebody waits
			el.from_dict(0, JSON.parse_string(JSON.stringify(em.to_dict(0))))
			el.day = em.day
			var kept := (here.call(el) as Array).size()
			var who := String((StoryEngine.after_of(rm, "morning")).get("who", "?"))
			var words := 0
			for k in 2:
				var tl := em.town_line(0, snap)
				if String(tl.get("line", "")) == lid:
					words += 1
					em.town_told(0, tl)
			var was := em.meet_after(0, lid)
			var after_that := (here.call(em) as Array).size()
			em.advance(_at(snap, d0 + StoryEngine.AFTER_DAYS))
			var week: Array = here.call(em)
			if same_day != 0 or got.size() != 1 or String(got[0]["role"]) != who or String((got[0]["who"] as Dictionary).get("name", "")) == "" or kept != 1 \
					or words != 2 or was != "morning" or after_that != 0 or week.size() != 1 or em.meet_after(0, lid) != "after":
				dawn_bad.append([lid, en, same_day, got.size(), kept, words, was, after_that, week.size()])
			var late := StoryEngine.new()                # nobody came by: on the fourth day the moment has passed
			late.join(0)
			late.advance(snap)
			late.runs(0).erase(lid)
			late._begin_run(snap, 0, lid, d0)
			late._finish(0, late.run_of(0, lid), en, d0)
			late.advance(_at(snap, d0 + 1))
			late.advance(_at(snap, d0 + 1 + StoryEngine.MORNING_LASTS_DAYS))
			if not (here.call(late) as Array).is_empty():
				dawn_bad.append([lid, en, "still there"])
	_gate("SE6e", dawns >= 42 and dawn_bad.is_empty(), "the morning after every ending of a world's own story somebody comes, and two people speak of it (%d)" % dawns, dawn_bad)
	var mute := StoryEngine.new()
	mute.join(0)
	mute.advance(snap)
	mute.runs(0).erase("halls")
	mute._begin_run(snap, 0, "halls", d0)
	mute._finish(0, mute.run_of(0, "halls"), "peace", d0)
	var words_of: Dictionary = StoryEngine.line("halls")["endings"]["peace"]
	var its_morning: Dictionary = words_of["morning"]
	words_of.erase("morning")
	mute.advance(_at(snap, d0 + 1))
	var nobody := not mute.meetings(0).any(func(m: Dictionary) -> bool: return bool(m.get("after", false)))
	var told_off := StoryEngine.validate_line(StoryEngine.line("halls")).any(func(x: String) -> bool: return x.contains("no morning"))
	words_of["morning"] = its_morning
	_gate("SE6f", nobody and told_off, "PLANTED: an ending without its morning leaves the third day empty, and the lines' own check says so", [nobody, told_off])

	# ---- SE7 save and load through the session
	var se := StoryEngine.of(s)
	se.join(0)
	se.advance(snap)
	_play(se, "past", ["listen", "time", "scrub", "truth"])
	var path := ProjectSettings.globalize_path("user://story_engine_test.rlmsav")
	var dg := se.digest()
	var sv: Dictionary = s.save_valley(path)
	var s2 := ValleySession.new()
	var ld2: Dictionary = s2.load_valley(path)
	var se2 := StoryEngine.of(s2)
	_gate("SE7", bool(sv.get("ok", false)) and bool(ld2.get("ok", false)) and se2 != null and se2.digest() == dg and String(se2.run_of(0, "past")["stage"]) == "s4",
		"save and load keep the stories exactly", "%s %s %s" % [str(sv.get("error", "")), str(ld2.get("error", "")), se2.digest() if se2 != null else "null"])
	s2.release()

	# ---- SE8 deterministic
	var ea := StoryEngine.new()
	var eb := StoryEngine.new()
	for x: StoryEngine in [ea, eb]:
		x.join(0)
		x.advance(snap)
		_play(x, "past", ["listen", "time", "leave", "truth", "thank", "cast_out", "talk"])
		x.advance(_at(snap, d0 + 5))
	_gate("SE8", ea.digest() == eb.digest(), "the same snapshots and choices give the same state")

	# ---- SE9 planted faults
	var before := ea.digest()
	var forged := ea.choose(0, "past", "forged_choice", {"purse": 9999})
	var wrong := ea.choose(0, "past", "listen", {"purse": 9999})
	var bad := ea.to_dict(0)
	(bad["runs"]["past"] as Dictionary)["state"] = "haunted"
	var rb := StoryEngine.new().from_dict(0, bad)
	var bad2 := ea.to_dict(0)
	(bad2["runs"] as Dictionary)["no_such_line"] = (bad2["runs"]["past"] as Dictionary).duplicate(true)
	var rb2 := StoryEngine.new().from_dict(0, bad2)
	_gate("SE9", not bool(forged.get("ok", true)) and not bool(wrong.get("ok", true)) and ea.digest() == before and not bool(rb.get("ok", true)) and not bool(rb2.get("ok", true)),
		"planted: a forged choice, a choice from another stage, a bad state and an unknown line are refused; nothing moves", "%s %s %s" % [str(forged), str(rb), str(rb2)])

	# ---- SE10 the days a great line takes from him
	var w := _marched(snap)
	var stages: Array = w["at"]
	_gate("SE10", int(w["longest"]) <= 28 * 60 and str(stages).contains("tentless") and str(stages).contains("fires") and stages.size() >= 6 and int(w["days"]) <= 8,
		"the War by the first answer, always along: no card holds more than 28 hours", w)
	var war := StoryEngine.line("war")
	war["stages"]["march"]["wait_days"] = 3
	var w2 := _marched(snap)
	war["stages"]["march"]["wait_days"] = 1
	_gate("SE10p", int(w2["longest"]) > 28 * 60, "planted: a march of three days in one piece is caught", w2)
	var el := StoryEngine.new()
	el.join(0)
	_base = snap
	el.advance(snap)
	el.runs(0)["war"] = _enlisted(el, snap)
	_play(el, "war", ["drill"])
	var left := String(el.run_of(0, "war")["stage"])
	el.advance(_at(snap, el.day + 1))
	var on := String(el.run_of(0, "war")["stage"])
	_gate("SE10b", left == "tentless" and on == "march" and String(el.run_of(0, "war")["state"]) == "active" and StoryEngine.last_note(el.run_of(0, "war")).contains("went on without you"),
		"he stays at home: the levy goes on to the farm without him, and he is told so", [left, on, StoryEngine.last_note(el.run_of(0, "war"))])
	_end(s)


func _enlisted(e: StoryEngine, snap: Dictionary) -> Dictionary:
	var cast := e.cast_line(snap, "war")
	return {"line": "war", "state": "active", "stage": "camp", "cast": cast, "vars": {}, "started": e.day, "stage_day": e.day, "clock_due": -1,
		"history": [], "ending": "", "notes": [], "world": e._watch_state(snap, cast), "seen": e.day}


## The War from the camp, the first open answer each time, going along with them each time: {longest: minutes behind one card, days, at: stages met}.
func _marched(snap: Dictionary) -> Dictionary:
	var e := StoryEngine.new()
	e.join(0)
	e.advance(snap)
	e.runs(0)["war"] = _enlisted(e, snap)
	e._enter(0, e.runs(0)["war"], "camp", e.day)          # as when he signs, whatever the hour
	var out := {"longest": 0, "days": 0, "at": []}
	for _n in 12:
		var run := e.run_of(0, "war")
		if String(run.get("state", "")) != "active":
			break
		var m := e.minutes_to_meeting(run)
		out["longest"] = maxi(int(out["longest"]), m)
		var sn := _at(snap, (e.now_min + m) / StoryEngine.TICKS_PER_DAY)
		sn["tick"] = e.now_min + m
		e.advance(sn)
		(out["at"] as Array).append("%s %s h" % [e.run_of(0, "war")["stage"], snappedf(m / 60.0, 0.1)])
		if String(e.run_of(0, "war")["stage"]) in ["wall", "lost"]:      # the march out is over; what the dice bring after it is another matter
			break
		var done := false
		for c: Dictionary in e.choices_of(0, e.run_of(0, "war"), {"purse": 9999}):
			if bool(c["enabled"]) and not done:
				done = bool(e.choose(0, "war", String(c["id"]), {"purse": 9999}).get("ok", false))
	out["days"] = e.day - int(snap["day"])
	return out


func _end(s: ValleySession) -> void:
	if s != null:
		s.release()
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(fails)
