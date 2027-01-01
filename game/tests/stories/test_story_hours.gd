extends SceneTree
## Cloud MQ, SH: night scenes happen at night, and nothing of a line speaks in the first hour before the player has
## asked (AUDIT1_ORDERS item 7; INBOX_MQ 06:10 ET item 3). A real Chronicle (ValleySession booted headless,
## old_empire seed 13); the engine on snapshots at chosen game minutes, the provider on the bots' stand-in valley.
##   SH1  the lines keep their hours: every stage whose words are set at night keeps "night" or "midnight" (the feast
##        at the mill, the long stair, the strongbox...), and the validator refuses an unknown span or a first-hour
##        lead whose first meeting keeps hours (planted)
##   SH2  a night meeting is not offered at noon: not among the meetings, the card refuses a choice (planted: the same
##        stage without hours is offered at noon, and the check catches it)
##   SH3  it is offered at night; the journal says when ("the mill, after dark"); the card has a When row; through a
##        save and reload it is still offered at night and not at the next noon (planted: a save whose clock was
##        forged to noon is caught)
##   SH4  the first hour: from New Journey's first minute, hour by hour, no lead but "Your own past" and no story
##        notice, rumour, proclamation, song or pin; after the hour a lead comes (planted: a slot without the quiet
##        hour offers another lead at once, and the check catches it)
##   SH6  asking again: she names another lead, each once before the first comes round, and none has to be refused
##   SH5  asking: "Anyone need a hand?" at the innkeeper (the talk row, not at a farmer: planted) ends the quiet and
##        names who and where; the flag survives a save and reload; at MAX_ACTIVE nothing is offered (planted)
##   SH8  who asks for him and keeps hours has them on the map's pin before he goes there (Owed, at dusk: 27 nights slept past
##        them), and none while they are kept; in every theme's words (planted: the pin's words without {when} say nothing)
##   SH9  two at one place, and one of them only has a word about what is over (Eleven Names, sold: behind one who asked for him at
##        the Flagon she never came): her word goes before who asks, after whoever he has agreed to meet, and then the asker stands there
##   SH10 a matter begun and ended on one card (Eleven Names, burned) stands settled in the journal, which knew nothing of it; what
##        ended without him, after his "not today", does not
##   SH11 a short story that comes a second time has a page of its own in the journal, and is the goal again; the settled one stays
##   godot --headless --path game --script res://tests/stories/test_story_hours.gd   (exit = failures)

const HOST := preload("res://tests/stories/story_bot_host.gd")
const SEED := 13
const NOON := 12 * 60
const NIGHT := 23 * 60
const LOUD: Array[String] = ["rumour", "notice", "proclaim", "pin", "song"]

var checks := 0
var fails := 0


## A talk partner stand-in for ValleyStories.talk_decorate: a host whose residents know one person by key.
class FakeAgent:
	extends RefCounted
	var person := {}


class FakeResidents:
	extends RefCounted
	var role := ""

	func agent(_key: String) -> Object:
		var a := FakeAgent.new()
		a.person = {"role": role}
		return a


class FakeAi:
	extends Node
	var residents: Object = null


class FakeHost:
	extends Node
	var ai_director: Object = null


class FakeTalk:
	extends RefCounted
	var host: Node = null
	var talking_key := "someone"


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	var d := str(detail)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + d.left(800) + "]") if d != "" else ""])


## The snapshot on day d at minute m of the day.
func _at(snap: Dictionary, d: int, m: int) -> Dictionary:
	var s := snap.duplicate()
	s["day"] = d
	s["tick"] = d * StoryEngine.TICKS_PER_DAY + m
	s.erase("_by_id")
	return s


## An active run of a line, standing at `stage` since long ago (its wait is over).
func _put(e: StoryEngine, snap: Dictionary, lid: String, stage: String) -> Dictionary:
	var cast := e.cast_line(snap, lid)
	var run := {"line": lid, "state": "active", "stage": stage, "cast": cast, "vars": {"past": "", "tie": "", "family": ""}, "started": e.day - 20,
		"stage_day": e.day - 10, "clock_due": -1, "history": [], "ending": "", "notes": [], "world": e._watch_state(snap, cast), "seen": e.day}
	e.runs(0)[lid] = run
	return run


func _offered(e: StoryEngine, lid: String) -> bool:
	for m: Dictionary in e.meetings(0):
		if String(m["line"]) == lid:
			return true
	return false


## Leads other than "past" on offer to slot 0 (the first hour's check).
func _other_leads(e: StoryEngine) -> Array[String]:
	var out: Array[String] = []
	var cur := String(e.slots[0].get("lead", ""))
	if cur != "" and cur != "past":
		out.append(cur)
	for m: Dictionary in e.meetings(0):
		if bool(m["lead"]) and String(m["line"]) != "past" and not (String(m["line"]) in out):
			out.append(String(m["line"]))
	return out


func _loud(e: StoryEngine) -> int:
	var n := e.songs.size()
	for o: Dictionary in (e.slots[0]["outbox"] as Array):
		for ef: Dictionary in o.get("effects", []):
			n += int(String(ef.get("do", "")) in LOUD)
	return n


func _run() -> void:
	var s := ValleySession.new()
	var boot := s.boot({"preset": "old_empire", "seed": SEED, "jump_in_year": 2, "player_slots": [0], "threads": 2})
	_gate("SH0", bool(boot.get("ok", false)), "a real Chronicle boots headless", boot.get("error", ""))
	if not bool(boot.get("ok", false)):
		_end(s)
		return
	var snap := ValleyStories.snapshot(s)
	var d0 := int(snap["day"])

	# ---- SH1 the lines keep their hours; the validator refuses what is not a span
	var want := {"below": {"s5": "night", "s6": "night"}, "crown": {"feast": "night"}, "guilds": {"g4": "night", "g5": "midnight", "g6": "night", "g12": "noon"},
		"faith": {"f5": "dawn", "f5n": "dawn"}, "war": {"eve": "night"}, "wild": {"w3": "dusk", "w10": "midnight"}, "past": {"s10": "dusk"}}
	var miss: Array[String] = []
	for lid: String in want.keys():
		for sid: String in (want[lid] as Dictionary).keys():
			var got := String(((StoryEngine.line(lid).get("stages", {}) as Dictionary).get(sid, {}) as Dictionary).get("hours", ""))
			if got != String(want[lid][sid]):
				miss.append("%s.%s=%s" % [lid, sid, got])
	var bad_span: Dictionary = StoryEngine.line("crown").duplicate(true)
	(bad_span["stages"]["feast"] as Dictionary)["hours"] = "teatime"
	var bad_lead: Dictionary = StoryEngine.line("past").duplicate(true)
	(bad_lead["stages"]["s1"] as Dictionary)["hours"] = "night"
	var e_span := StoryEngine.validate_line(bad_span)
	var e_lead := StoryEngine.validate_line(bad_lead)
	_gate("SH1", miss.is_empty() and StoryEngine.validate_line(StoryEngine.line("crown")).is_empty() and str(e_span).contains("teatime")
		and str(e_lead).contains("first-hour") and bool((StoryEngine.line("past").get("lead", {}) as Dictionary).get("first_hour", false)),
		"night scenes keep their hours; planted: an unknown span and a first-hour lead with hours are refused", "%s | %s | %s" % [str(miss), str(e_span), str(e_lead)])

	# ---- SH2 not at noon
	var e := StoryEngine.new()
	e.join(0)
	e.advance(_at(snap, d0, NOON))
	e.slots[0]["lead"] = ""
	_put(e, snap, "crown", "feast")
	var noon_offered := _offered(e, "crown")
	var refused := e.choose(0, "crown", "stop", {"purse": 9999})
	var fx: Dictionary = StoryEngine.line("crown").duplicate(true)
	fx["id"] = "fixture_nohours"
	(fx["stages"]["feast"] as Dictionary).erase("hours")
	StoryEngine.inject(fx)
	_put(e, snap, "fixture_nohours", "feast")
	var planted_caught := _offered(e, "fixture_nohours")     # the check "not offered at noon" would fail on it
	e.runs(0).erase("fixture_nohours")
	StoryEngine._lines.erase("fixture_nohours")                   # the fixture goes back out of the registry
	StoryEngine._line_order.erase("fixture_nohours")
	_gate("SH2", not noon_offered and not bool(refused.get("ok", true)) and String(refused.get("why", "")) == "not_ready" and planted_caught,
		"the feast at the mill is not offered at noon; planted: the same stage without hours is, and the check sees it", "%s %s" % [str(e.meetings(0)), str(refused)])

	# ---- SH3 at night; when; save and reload
	e.advance(_at(snap, d0, NIGHT))
	var night_offered := _offered(e, "crown")
	var jr := {}
	for j: Dictionary in e.journal(0):
		if String(j["line"]) == "crown":
			jr = j
	var where_ok := String(jr.get("where", "")) == "the mill, after dark"
	var host := HOST.new()
	host.session = s
	root.add_child(host)
	var vs := ValleyStories.new()
	var se := StoryEngine.of(s)
	se.load_shared_dict(e.save_shared_dict())
	se.from_dict(0, e.to_dict(0))
	vs._ctx = {"line": "crown"}
	var facts: Array = vs.card_spec(host).get("facts", [])
	var when_row := false
	for f: Dictionary in facts:
		when_row = when_row or (String(f.get("k", "")) == "When" and String(f.get("v", "")) == "after dark")
	vs._ctx = {}
	var e2 := StoryEngine.new()
	e2.load_shared_dict(e.save_shared_dict())
	e2.from_dict(0, e.to_dict(0))
	var same := e2.digest() == e.digest() and _offered(e2, "crown")
	e2.advance(_at(snap, d0 + 1, NOON))
	var gone_next_noon := not _offered(e2, "crown")
	var forged := e.save_shared_dict()
	forged["now_min"] = d0 * StoryEngine.TICKS_PER_DAY + NOON
	var e3 := StoryEngine.new()
	e3.load_shared_dict(forged)
	e3.from_dict(0, e.to_dict(0))
	var forged_caught := not _offered(e3, "crown")
	_gate("SH3", night_offered and where_ok and when_row and same and gone_next_noon and forged_caught,
		"offered at night; journal and card say when; a save and reload keeps it (gone at the next noon); planted: a clock forged to noon is caught",
		"offered=%s where=%s when_row=%s same=%s next_noon_gone=%s forged=%s facts=%s" % [night_offered, String(jr.get("where", "")), when_row, same, gone_next_noon, forged_caught, str(facts)])

	# ---- SH4 the first hour
	var start := d0 * StoryEngine.TICKS_PER_DAY + 18 * 60          # a new journey arrives at dusk (LivingClock)
	var f := StoryEngine.new()
	f.join(0)
	var snap0 := _at(snap, d0, 18 * 60)
	f.advance(snap0)
	var first := String(f.slots[0]["lead"])
	f.choose(0, "past", "listen", {"purse": 9999})              # the past line taken up; its gap cleared so only the quiet holds
	var others: Array[String] = []
	var loud := 0
	var t := start
	while t + 60 < start + StoryEngine.FIRST_HOUR_MIN:
		t += 60
		f.slots[0]["next_lead_day"] = -1
		f.advance(_at(snap, t / StoryEngine.TICKS_PER_DAY, t % StoryEngine.TICKS_PER_DAY))
		for l: String in _other_leads(f):
			if not (l in others):
				others.append(l)
		loud += _loud(f)
	var quiet_ok := first == "past" and others.is_empty() and loud == 0
	t = start + StoryEngine.FIRST_HOUR_MIN
	f.slots[0]["next_lead_day"] = -1
	f.advance(_at(snap, t / StoryEngine.TICKS_PER_DAY, t % StoryEngine.TICKS_PER_DAY))
	var after := _other_leads(f)
	var g := StoryEngine.new()
	g.join(0)
	g.from_dict(0, {"schema_version": StoryEngine.SCHEMA_VERSION, "runs": {}, "lead": "", "next_lead_day": -1, "renown": 0, "outbox": [], "you": ""})
	g.advance(snap0)                                             # a slot with no quiet hour (an old save): past first,
	g.choose(0, "past", "listen", {"purse": 9999})
	g.slots[0]["next_lead_day"] = -1
	g.advance(_at(snap, d0 + 1, 19 * 60))                 # and another lead the next day: the check catches it
	var g_caught := not _other_leads(g).is_empty()
	_gate("SH4", quiet_ok and not after.is_empty() and g_caught,
		"the first hour: only 'Your own past', nothing loud, hour by hour; a lead after it; planted: a slot without the quiet hour is caught",
		"first=%s others=%s loud=%d after=%s planted=%s" % [first, str(others), loud, str(after), g_caught])

	# ---- SH5 asking
	var talk := FakeTalk.new()
	var fh := FakeHost.new()
	var fai := FakeAi.new()
	var fres := FakeResidents.new()
	fres.role = "tavernkeep"
	fai.residents = fres
	fh.ai_director = fai
	talk.host = fh
	var menu_out := ValleyStories.talk_decorate(talk, {"menu": [{"id": "topic:rumours"}, {"id": "farewell"}]}, 1)
	var row_ok := str(menu_out.get("menu", [])).contains("stories:ask") and String(((menu_out["menu"] as Array)[1] as Dictionary).get("id", "")) == "stories:ask"
	fres.role = "farmer"
	var farmer_out := ValleyStories.talk_decorate(talk, {"menu": [{"id": "farewell"}]}, 1)
	var farmer_none := not str(farmer_out.get("menu", [])).contains("stories:ask")
	fai.free()
	fh.free()
	# the provider's ask on the stand-in valley, in the first hour of a fresh slot
	var a := StoryEngine.of(s)
	a.slots.clear()
	a.day = -1
	a.now_min = -1
	s.chronicle.call(&"run_to_tick", (int(s.chronicle.call(&"get_tick")) / StoryEngine.TICKS_PER_DAY + 1) * StoryEngine.TICKS_PER_DAY + 18 * 60)
	vs.sync(host)
	a.choose(0, "past", "listen", {"purse": 9999})
	a.slots[0]["next_lead_day"] = -1
	var quiet_before := a.quiet(0) and _other_leads(a).is_empty()
	var said := vs.ask(host)
	var lid := String(a.slots[0]["lead"])
	var run := a.run_of(0, lid)
	var who := String(((run.get("cast", {}) as Dictionary).get(String(a.stage_of(run).get("who", "")), {}) as Dictionary).get("name", "?")) if not run.is_empty() else "?"
	var ask_ok := quiet_before and lid != "" and lid != "past" and not a.quiet(0) and said.contains(who) and _offered(a, lid)
	var a2 := StoryEngine.new()
	a2.load_shared_dict(a.save_shared_dict())
	a2.from_dict(0, a.to_dict(0))
	var kept := bool(a2.slots[0].get("asked", false)) and not a2.quiet(0)
	var full := StoryEngine.new()
	full.join(0)
	full.advance(snap0)
	for l: String in ["war", "crown", "below"]:
		_put(full, snap, l, String(StoryEngine.line(l)["start"]))
	full.slots[0]["lead"] = ""
	var none := full.ask(0, snap0)
	_gate("SH5", row_ok and farmer_none and ask_ok and kept and none == "",
		"'Anyone need a hand?' at the innkeeper (not a farmer: planted) ends the quiet and names who and where; kept through a save; nothing at MAX_ACTIVE (planted)",
		"row=%s farmer_none=%s quiet_before=%s lead=%s said=%s kept=%s full=%s" % [row_ok, farmer_none, quiet_before, lid, said, kept, none])

	# ---- SH6 asked again
	var h := StoryEngine.new()
	h.join(0)
	var snap6 := _at(snap, d0 + 2, 19 * 60)
	h.advance(snap6)
	var named: Array[String] = []
	for i in 12:
		named.append(h.ask_again(0, snap6))
	var round_n := named.find(named[0], 1)
	var each := {}
	for l: String in named.slice(0, maxi(round_n, 0)):
		each[l] = true
	var untouched := true
	for l: String in h.runs(0).keys():
		untouched = untouched and String((h.runs(0)[l] as Dictionary)["state"]) == "lead"
	var taken := String(h.slots[0]["lead"])
	var yes := ""
	for c: Dictionary in h.stage_of(h.run_of(0, taken)).get("choices", []):
		if yes == "" and not (String(c["id"]) in ["later", "no", "refuse", "wait"]) and not bool(c.get("stay", false)):
			yes = String(c["id"])
	var took := bool(h.choose(0, taken, yes, {"purse": 9999}).get("ok", false))
	var after_yes: Array[String] = [h.ask_again(0, snap6), h.ask_again(0, snap6), h.ask_again(0, snap6)]
	var twice := StoryEngine.new()
	twice.join(0)
	twice.advance(snap6)
	var asked_for := h.runs(0).keys().filter(func(l: String) -> bool: return not StoryEngine.beside(l)).size()   # the town's own story hangs beside, whoever asks
	_gate("SH6", round_n >= 3 and each.size() == round_n and asked_for == 2 and untouched and took and not (taken in after_yes) and after_yes[0] != after_yes[1]
		and String(h.run_of(0, taken)["state"]) == "active" and twice.ask(0, snap6) == twice.ask(0, snap6),
		"asked again she names another, each once before the first comes round; nothing is refused, what he took up stays; planted: the plain question repeats itself",
		"%s round=%d taken=%s(%s) after=%s runs=%d" % [str(named), round_n, taken, yes, str(after_yes), asked_for])
	var rows := ValleyStories._with_ask([{"id": "topic:self"}, {"id": "farewell"}], true)
	var twice_row := ValleyStories._with_ask(rows, true)
	_gate("SH7", rows.size() == 3 and String((rows[1] as Dictionary)["id"]) == ValleyStories.ASK_ID and String((rows[1] as Dictionary)["label"]) == "Anyone else?" and twice_row.size() == 3,
		"her answer keeps the question on the talk, worded for another", rows)

	# ---- SH8 the lead's pin says when
	var pins: Array = []
	var silent: Array[String] = []
	for l: String in StoryEngine.line_ids():
		var def := StoryEngine.line(l)
		var hk := String(((def["stages"] as Dictionary)[String(def["start"])] as Dictionary).get("hours", ""))
		if hk == "" or StoryEngine.beside(l):
			continue
		var sp := StoryEngine.span(hk)
		a.runs(0).clear()
		a.slots[0]["lead"] = l
		_put(a, snap, l, String(def["start"]))["state"] = "lead"
		var says: Array[String] = []
		for hr: float in [float(sp["from"]) - 1.0, float(sp["from"]) + 0.5]:
			a.now_min = a.day * StoryEngine.TICKS_PER_DAY + int(hr * 60.0)
			vs._wayfind(host, a, 0)
			says.append(String(MapKnowledge.of(s).mark_of(0, "story:" + l).get("words", "")))
		var when := ", " + String(sp["when"])
		if not says[0].contains(when + " (") or says[1].contains(when) or not says[1].ends_with("(%s)" % String(def["title"])):
			silent.append(l)
		pins.append(says)
	var themes: Array[String] = []
	var dir := ProjectSettings.globalize_path("res://").path_join("../data")
	for file: String in [dir.path_join("stories/stories.json")] + Array(DirAccess.get_directories_at(dir.path_join("themes"))).map(func(t: String) -> String: return dir.path_join("themes/%s/stories/stories.json" % t)):
		if FileAccess.file_exists(file):
			var lead_words := String(((JSON.parse_string(FileAccess.get_file_as_string(file)) as Dictionary).get("pin", {}) as Dictionary).get("lead", "{when}"))
			themes.append("%s: %s" % [file.trim_prefix(dir), lead_words])
	_gate("SH8", pins.size() >= 3 and silent.is_empty() and themes.size() >= 2 and themes.all(func(w: String) -> bool: return w.contains("{when}")),
		"the pin of one who asks for him says at what hours, until they have come", "%s | silent %s | %s" % [pins, silent, themes])

	# ---- SH9 who stands at the Flagon
	a.runs(0).clear()
	_put(a, snap, "eleven_names", "offer").merge({"state": "done", "ending": "sold", "ended": a.day - 7, "after": "waiting"}, true)
	_put(a, snap, "crown", String(StoryEngine.line("crown")["start"]))["state"] = "lead"
	a.slots[0]["lead"] = "crown"
	a.now_min = a.day * StoryEngine.TICKS_PER_DAY + NIGHT
	var stands := func() -> String:
		for m: Dictionary in vs.spots(host):
			if String(m["at"]) == "flagon":
				return String(m["line"]) + (":after" if bool(m.get("after", false)) else "")
		return ""
	var at_first: String = stands.call()
	var agreed := _put(a, snap, "owed", "paid")
	a.now_min = a.day * StoryEngine.TICKS_PER_DAY + 18 * 60
	var due: String = stands.call()
	a.runs(0).erase(String(agreed["line"]))
	var heard := a.meet_after(0, "eleven_names")
	var then: String = stands.call()
	_gate("SH9", at_first == "eleven_names:after" and due == "owed" and heard == "after" and then == "crown",
		"who has a word for him is not hidden for good behind one who asks", [at_first, due, heard, then])

	# ---- SH10 ended on the first card
	var in_journal := func(l: String) -> String:
		return String(((s.quest_log.ensure_slot(0) as Dictionary).get("accepted", {}) as Dictionary).get("story:" + l, {}).get("status", ""))
	a.runs(0).clear()
	_put(a, snap, "eleven_names", "fire")["state"] = "lead"
	_put(a, snap, "one_street", "flour").merge({"state": "done", "ending": "thin", "ended": a.day, "history": [[a.day, "flour", "later"]]}, true)
	vs._tell(host, a, 0)
	var unheard: String = in_journal.call("eleven_names")
	var burnt := a.choose(0, "eleven_names", "burn", {})
	vs._tell(host, a, 0)
	_gate("SH10", unheard == "" and String(burnt.get("ending", "")) == "ash" and in_journal.call("eleven_names") == "completed" and in_journal.call("one_street") == "",
		"what he ended with his first answer is in his journal", [unheard, burnt, in_journal.call("eleven_names"), in_journal.call("one_street")])

	# ---- SH11 the same one again, two months on
	a.runs(0).clear()
	var pages := func() -> Dictionary: return (s.quest_log.ensure_slot(0) as Dictionary).get("accepted", {})
	_put(a, snap, "one_street", "flour")
	vs._tell(host, a, 0)
	var begun := String((pages.call() as Dictionary).get("story:one_street", {}).get("status", ""))
	a.runs(0).clear()
	_put(a, snap, "one_street", "flour").merge({"state": "done", "ending": "thin", "ended": a.day, "history": [[a.day, "flour", "later"]]}, true)
	vs._tell(host, a, 0)
	var closed := String((pages.call() as Dictionary).get("story:one_street", {}).get("status", ""))
	a.runs(0).clear()
	_put(a, snap, "one_street", "flour")
	vs._tell(host, a, 0)
	vs._tell(host, a, 0)
	var all: Dictionary = pages.call()
	var own: Array = all.keys().filter(func(k: String) -> bool: return k.begins_with("story:one_street"))
	var again: Dictionary = all.get("story:one_street", {})
	_gate("SH11", begun == "active" and closed == "completed" and own.size() == 2 and String(again.get("status", "")) == "active" and String(again.get("objective", "")) != ""
		and own.all(func(k: String) -> bool: return String(all[k]["quest_id"]) == k) and own.any(func(k: String) -> bool: return String(all[k]["status"]) == "completed"),
		"a story that comes again has its own page, and the settled one keeps its place", [begun, closed, own, again.get("status"), again.get("objective")])
	host.queue_free()
	_end(s)


func _end(s: ValleySession) -> void:
	if s != null:
		s.release()
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(fails)
