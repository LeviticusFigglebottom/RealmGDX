extends SceneTree
## The goal line alone is enough (SPEC_LEDGER S32: the gauge's player took 21 errands and did none). New Journey in the Dark Age,
## seed 11, by its buttons. The driver knows nothing but the words under the sky: he takes from them the deed, the place and the hour,
## waits for that hour by the wait key, walks to that place by keys, and presses E when the prompt names somebody of the line.
##   GD1  "One Short", taken from the board: the line names a deed, a place and an hour; he goes, finds them, and the errand moves on
##   GD2  "In Answer to Yours" the same (this world does not post it: begun by hand, and said so), and on to its second meeting
##   GD3  a village's matter from the board: the same, on foot by the road, in the village the line names
##   GD4  the hour is true: at night the village's line says from when, and nobody is out of doors before
##   GD5  planted: the old words ("One Short: Old Fennick, by the watch fire.") name no deed and no hour, and are found out; so is a line
##        that says "before six" at nine in the evening
##   GD6  0 SCRIPT ERROR
## godot --headless --path game --script res://tests/stories/test_goal_deeds.gd [-- seed=11 preset=dark_age]      (about 10 min)

const HL := preload("res://tests/hamlets/hamlet_play_lib.gd")

var p: Object = null
var seed_val := 11
var preset := "dark_age"
var fails := 0
var checks := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_val = int(a.trim_prefix("seed="))
		elif a.begins_with("preset="):
			preset = a.trim_prefix("preset=")
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, more := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["ok  " if ok else "FAIL", id, what, "" if more == "" else "  [" + more.left(700) + "]"])


func _run() -> void:
	p = HL.new(self, "goaldeeds%d" % seed_val)
	if not await p.boot(seed_val, "", KEY_1, true, preset):
		_gate("GD1", false, "New Journey boots")
	else:
		await _all()
	var errs: Array = (p.trap.lines as Array).filter(func(l: String) -> bool: return l.contains(".gd"))
	_gate("GD6", errs.is_empty(), "no SCRIPT ERROR", str(errs))
	print("GOAL DEEDS seed %d: %s" % [seed_val, "PASS" if fails == 0 else "%d FAILED" % fails])
	print("SUMMARY %d/%d" % [checks - fails, checks])
	await p.finish()
	quit(0 if fails == 0 else 1)


# ------------------------------------------------------------------ what a reader takes from a goal line

## {deed, place (words), at, village, from, to (hours, 0 to 24: any), days} of a goal line; what it does not say is "" or missing.
func read(g: String) -> Dictionary:
	var out := {"deed": "", "place": "", "from": -1.0, "to": -1.0, "days": 0}
	var first := ValleyFirstHour.whole(g, 1)                      # one sentence: more than that the plate need not hold
	var says := first.substr(first.find(": ") + 2) if first.contains(": ") else ""
	for id: String in StoryEngine.anchors():
		var w := StoryEngine.word("anchors.%s.spot" % id, {"village": StoryEngine.village_name()})
		if first.contains(", " + w) and w.length() > String(out["place"]).length():
			out["place"] = w
			out["at"] = ValleyStories.anchor_pos(id)
	for rec: Dictionary in p.recs():
		if first.begins_with(String(rec["name"]) + ", ") or first.begins_with(String(rec["name"]) + ": "):
			out["place"] = String(rec["name"])
			out["at"] = Vector3(rec["pos"].x, 0.0, rec["pos"].y)
			out["village"] = String(rec["id"])
	var deed := says.get_slice(", " + String(out["place"]), 0) if not out.has("village") else says
	for sp: Variant in StoryEngine.hours_spans().values():
		if sp is Dictionary and first.contains(", " + String((sp as Dictionary)["when"])):
			out["from"] = float(sp["from"])
			out["to"] = float(sp["to"])
	if first.contains("day or night"):
		out["from"] = 0.0
		out["to"] = 24.0
	for h: int in [7, 8, 12, 18, 19]:
		var w := HamletBook.word("clock_%d" % h)
		var till := HamletBook.word("goal_till", {"to": w})
		var since := HamletBook.word("goal_from", {"from": w})
		if h >= 12 and first.contains(till):
			out["from"] = 0.0
			out["to"] = float(h)
			deed = deed.replace(till, "")
		elif h < 12 and first.contains(since):
			out["from"] = float(h)
			out["to"] = 17.0
			deed = deed.replace(since, "")
	deed = deed.trim_suffix(".")
	# a deed is something to do: it begins with a verb of the data, and not with somebody's name
	if deed.length() > 0 and deed[0] == deed[0].to_lower() and deed.get_slice_count(" ") >= 3:
		out["deed"] = deed
	var re := RegEx.create_from_string(", in (\\d+) days")
	var m := re.search(first)
	out["days"] = 1 if first.contains(", tomorrow") else (int(m.get_string(1)) if m != null else 0)
	return out


func _says_all(r: Dictionary) -> bool:
	return String(r["deed"]) != "" and r.has("at") and float(r["from"]) >= 0.0


func _hour() -> float:
	return WildEncounters.hour_of(p.v)


static func _within(r: Dictionary, h: float) -> bool:
	return (h >= float(r["from"]) and h < float(r["to"])) if float(r["from"]) <= float(r["to"]) else (h >= float(r["from"]) or h < float(r["to"]))


## The words under the sky, once the valley has said them.
func _line(has := "") -> String:
	await p.close_all()
	for _i in 12:
		await p.idle(1.0)
		if String(p.goal()).contains(has):
			break
	return p.goal()


## Waits by the key until the line's hour has come.
func _wait_for(has: String) -> Dictionary:
	var r := read(await _line(has))
	for _i in 30:
		if int(r["days"]) == 0 and (float(r["from"]) < 0.0 or _within(r, _hour())):
			break
		await p.wait_for(["wait_hour"])
		r = read(await _line(has))
	return r


## Does the prompt name somebody the line names?
static func _named(prompt: String, line: String) -> bool:
	for w: String in prompt.get_slice("]", 1).replace(",", " ").split(" ", false):
		if w.length() > 2 and w[0] != w[0].to_lower() and not (w in ["Speak", "Old", "Talk", "Ask", "The"]) and line.contains(w):
			return true
	return false


# ------------------------------------------------------------------ the three errands

func _all() -> void:
	ValleyOrientation.of(p.v).choose("skip")
	await p.close_all()
	await p.idle(3.0)
	var e := StoryEngine.of(p.v.session)
	print("  %s; on the board: %s" % [p.clock_str(), (p.v.session.quest_board as ValleyQuestBoard).notices(0).map(func(n: Dictionary) -> String: return String(n["title"]))])
	await _story("GD1", e, "count")
	await _story("GD2", e, "petition")
	_planted(e)
	await _village()


func _story(gid: String, e: StoryEngine, lid: String) -> void:
	var title := String(StoryEngine.line(lid)["title"])
	var by_hand := e.run_of(0, lid).is_empty()
	if by_hand:
		e._begin_run(ValleyStories.snapshot(p.v.session), 0, lid, e.day)
	var took: Dictionary = (p.v.session.quest_board as ValleyQuestBoard).accept(0, "story:" + lid)
	for meeting in 2:
		var stage := String(e.run_of(0, lid).get("stage", ""))
		var r := await _wait_for(title)
		var g: String = p.goal()
		print("  %s %s %s: %s" % [p.clock_str(), lid, stage, g])
		var names := g.begins_with(title + ": ") and _says_all(r)
		var pr := ""
		if names:
			await p.go(r["at"], 2.0)
			for away: float in [0.0, 1.4, 1.4, 1.4, 1.4]:
				p.look_at(r["at"])
				await p.frames(20)
				pr = p.prompt()
				if _named(pr, g):
					break
				await p.walk_keys((r["at"] as Vector3) + Vector3(randf_range(-away, away), 0.0, randf_range(-away, away)), 0.5, 4.0)
		var card := ""
		if _named(pr, g):
			await p.key(KEY_E)
			await p.frames(12)
			card = p.card_line()
			for c: Dictionary in e.choices_of(0, e.run_of(0, lid), {"purse": p.purse()}):
				if bool(c["enabled"]) and not (String(c["id"]) in ["later", "no", "hide", "leave"]):
					await p.press_card(String(c["id"]))
					break
			await p.idle(1.0)
		var now := e.run_of(0, lid)
		_gate(gid, bool(took.get("ok", false)) and names and card != "" and String(now["stage"]) != stage,
			"%s%s, from the line alone: \"%s\"" % [title, " (begun by hand)" if by_hand else "", g], "deed '%s', place '%s', hours %s to %s; prompt '%s'; %s -> %s" % [r["deed"], r["place"], r["from"], r["to"], pr, stage, now["stage"]])
		await p.close_all()
	e.leave(0, lid)                                # out of the way of the next (its road goes on elsewhere)
	await p.idle(2.0)


func _planted(e: StoryEngine) -> void:
	var old := "One Short: Old Fennick, by the watch fire. At last night's count one was missing."
	var r := read(old)
	var new := read(StoryEngine.goal_words("One Short", "ask Old Fennick who is missing", StoryEngine.spot_of(StoryEngine.line("count")["stages"]["c1"]), "At last night's count one was missing."))
	_gate("GD5", not _says_all(r) and String(r["deed"]) == "" and float(r["from"]) < 0.0 and _says_all(new), "planted: the old words tell neither the deed nor the hour, and are found out", "%s | %s" % [r, new])
	var dumb: Array = []
	for lid: String in StoryEngine.line_ids():
		var def := StoryEngine.line(lid)
		for sid: String in def["stages"]:
			var g := StoryEngine.goal_words(String(def["title"]), String(def["stages"][sid].get("task", "")), StoryEngine.spot_of(def["stages"][sid]), "x")
			if not _says_all(read(g)):
				dumb.append(g)
	_gate("GD5", dumb.is_empty() and e != null, "every meeting of every story tells deed, place and hour", str(dumb))


func _village() -> void:
	var b := ValleyHamlets.book(p.v)
	var rows: Array = b.board_rows(0).filter(func(n: Dictionary) -> bool: return not b.run_by_quest(0, String(n["quest_id"])).is_empty())
	if rows.is_empty():
		_gate("GD3", false, "a village's matter hangs on the board", str(b.board_rows(0)))
		return
	var qid := String(rows[0]["quest_id"])
	var took: Dictionary = (p.v.session.quest_board as ValleyQuestBoard).accept(0, qid)
	var run := b.run_by_quest(0, qid)
	var village := String(run["v"]["village"])
	await p.to_daytime(8.5, 11.0)
	var g := await _line(village)
	var r := read(g)
	print("  %s %s: %s" % [p.clock_str(), run["matter"], g])
	var far := g.contains(" of here")
	var marks: Array = (run["marks"] as Array).duplicate()
	var left := 999.0
	if _says_all(r):
		left = await p.travel(r["at"], 14.0, 600.0)
	await _wait_for(village)
	g = await _line(village)
	r = read(g)
	print("  %s there: %s" % [p.clock_str(), g])
	# in the village: whoever of its people the line names, out of doors at the hour it names
	var met := false
	var pr := ""
	for a: SettlementCrowd.Agent in SettlementTalk.crowd_of(p.v).drawn_agents():
		if not met and String(a.town.rec["id"]) == String(r.get("village", "")) and String(r["deed"]).contains(a.name.get_slice(" ", 0)) and HamletBook.role_of(run, a.key) != "":
			await p.travel(ValleyHamlets.person_pos(p.v, run, HamletBook.role_of(run, a.key)), 3.0, 120.0)
			for _i in 5:                                   # they may take a step: up to them until the words come
				await p.walk_keys(a.pos, 1.6, 6.0)
				p.look_at(a.pos)
				await p.frames(20)
				pr = p.prompt()
				if _named(pr, g):
					break
			met = await p.talk_with(a.key)
	var tk := SettlementTalk.of(p.v)
	if tk.is_open():
		tk.close()
	var after := await _line()
	_gate("GD3", bool(took["ok"]) and far and _says_all(r) and left < 40.0 and met and _named(pr, g) and run["marks"] != marks and after != g, "%s, from the line alone: \"%s\"" % [run["matter"], g],
		"%.0f m left; met %s by '%s'; marks %s -> %s; then: %s" % [left, met, pr, marks, run["marks"], after])
	# the same evening
	for _i in 14:
		if _hour() >= 20.0 or _hour() < 5.0:
			break
		await p.wait_for(["wait_hour"])
	g = await _line("")
	r = read(g)
	var who := String(HamletBook.goal(run).get("who", ""))
	var x: Dictionary = (run["people"] as Dictionary).get(who, {})
	var ag := ValleyHamlets.agent(p.v, String(x.get("key", "")))
	var indoors := ag != null and ag.phase == SettlementCrowd.PH_INDOORS
	if x.is_empty():
		print("  (what is next is not a person: day or night) %s" % g)
	_gate("GD4", g.contains("day or night") if x.is_empty() else (_says_all(r) and not _within(r, _hour()) and indoors), "at %.0f h the line says from when: \"%s\"" % [_hour(), g], "%s indoors %s: %s" % [who, indoors, "nobody" if ag == null else "%s at %s %s, %s" % [ag.key, ag.place_kind, ag.phase, ag.pos]])
	if not x.is_empty():
		var lie := read(HamletBook.objective(run, "", 12.0))
		_gate("GD5", _within(lie, 15.0) and not _within(lie, 21.0) and indoors, "planted: the day's words at night send him to a shut door, and are found out", str(lie))
