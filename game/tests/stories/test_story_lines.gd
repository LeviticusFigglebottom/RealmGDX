extends SceneTree
## Cloud MQ, SL: every great line in data/stories/lines is sound (StoryEngine.validate_line), and the validator
## catches what it is for (planted faults on a known-good line).
##   SL1  every line file parses, has the schema, and validates (8-12 stages, 3+ endings, every stage reachable and
##        able to end, every ending reachable, speakers are roles, anchors known, placeholders known, a refusal)
##   SL2  at least seven lines, the brief's seven: war, crown, below, faith, guilds, wild, past
##   SL3  every anchor a line uses is in stories.json with a position and a name
##   SL4  planted faults, each caught: a stage nobody reaches; a target that does not exist; a start with no way to
##        refuse; only two endings; a placeholder that is not a role; a speaker that is not a role; an unknown anchor;
##        an unknown effect; a dead-end stage
##   godot --headless --path game --script res://tests/stories/test_story_lines.gd   (exit = failures)

const WANT: Array[String] = ["war", "crown", "below", "faith", "guilds", "wild", "past"]

const MARK := {"at": "flagon", "off": [3, 0], "prop": "crate", "prompt": "Look", "title": "A", "look": "a"}

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	var d := str(detail)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + d.left(1600) + "]") if d != "" else ""])


## A small good line: nine stages, three endings, one clock, one check, one adapt.
static func good_line() -> Dictionary:
	var st := {}
	for i in range(1, 9):
		st["s%d" % i] = {"act": 1 + i / 4, "at": "green", "who": "a", "title": "T%d" % i, "body": "{a} at {home}", "task": "speak to {a}", "journal": "go to {a}",
			"choices": [{"id": "on", "text": "On", "next": "s%d" % (i + 1) if i < 8 else "end:one"}]}
	(st["s1"]["choices"] as Array).append({"id": "no", "text": "No", "next": "end:refused"})
	(st["s2"]["choices"] as Array).append({"id": "dice", "text": "Dice", "check": {"base": 0.5, "win": "s9", "lose": "s3", "won": "w", "lost": "l"}})
	st["s9"] = {"act": 2, "at": "yard", "who": "b", "title": "Nine", "body": "{b}", "task": "ask {b}", "journal": "j",
		"choices": [{"id": "two", "text": "Two", "next": "end:two"}, {"id": "three", "text": "Three", "next": "end:three"}],
		"clock": {"days": 3, "next": "s8", "text": "late"}}
	return {"schema": StoryEngine.LINE_SCHEMA, "id": "fixture_good", "title": "Fixture", "summary": "s", "start": "s1", "orphan": "one", "hook": {"call": "You there.", "town": ["a", "b"]},
		"roles": {"a": {"rule": "elder"}, "b": {"rule": "soldier"}},
		"stages": st, "endings": {"one": {"title": "One", "text": "1", "after": {"at": "flagon", "who": "a", "title": "A", "body": "a"}, "town": ["a"], "mark": MARK}, "two": {"title": "Two", "text": "2", "after": {"at": "flagon", "who": "a", "title": "A", "body": "a"}, "town": ["a"], "mark": MARK}, "three": {"title": "Three", "text": "3", "after": {"at": "flagon", "who": "a", "title": "A", "body": "a"}, "town": ["a"], "mark": MARK}},
		"adapt": [{"when": "dead:b", "goto": "s8"}]}


func _caught(id: String, what: String, mutate: Callable, needle: String) -> void:
	var def: Dictionary = good_line().duplicate(true)
	mutate.call(def)
	var errs := StoryEngine.validate_line(def)
	var hit := false
	for e: String in errs:
		hit = hit or e.contains(needle)
	_gate(id, hit, "planted: " + what, errs)


func _run() -> void:
	var all := StoryEngine.validate_all()
	_gate("SL1", bool(all["ok"]) and int(all["lines"]) > 0, "%d line files validate" % int(all["lines"]), all["errors"])
	var ids := StoryEngine.line_ids()
	var missing: Array[String] = []
	for w: String in WANT:
		if not (w in ids):
			missing.append(w)
	_gate("SL2", ids.size() >= 7 and missing.is_empty(), "the seven lines are there", "have %s missing %s" % [str(ids), str(missing)])
	var bad_anchor: Array[String] = []
	var report: Array[String] = []
	for lid: String in ids:
		var def := StoryEngine.line(lid)
		var ends := 0
		for en: String in (def.get("endings", {}) as Dictionary).keys():
			if not (en in StoryEngine.BUILTIN_ENDS):
				ends += 1
		var n_choices := 0
		for st: Dictionary in (def.get("stages", {}) as Dictionary).values():
			n_choices += (st.get("choices", []) as Array).size()
			var a: Dictionary = StoryEngine.anchors().get(String(st.get("at", "")), {})
			if a.is_empty() or (a.get("at", []) as Array).size() != 2 or String(a.get("name", "")) == "":
				bad_anchor.append("%s:%s" % [lid, String(st.get("at", ""))])
		report.append("%s %d stages %d endings %d choices" % [lid, (def["stages"] as Dictionary).size(), ends, n_choices])
	print("  lines: " + "; ".join(report))
	_gate("SL3", bad_anchor.is_empty(), "every anchor a line uses has a place and a name", bad_anchor)
	_gate("SL4a", StoryEngine.validate_line(good_line()).is_empty(), "the fixture is sound before it is broken", StoryEngine.validate_line(good_line()))
	_caught("SL4b", "a stage nobody reaches", func(d: Dictionary) -> void:
		(d["stages"] as Dictionary)["lonely"] = (d["stages"]["s3"] as Dictionary).duplicate(true), "cannot be reached")
	_caught("SL4c", "a target that does not exist", func(d: Dictionary) -> void:
		d["stages"]["s4"]["choices"][0]["next"] = "s99", "unknown stage s99")
	_caught("SL4d", "a start with no way to refuse", func(d: Dictionary) -> void:
		(d["stages"]["s1"]["choices"] as Array).remove_at(1), "no way to refuse")
	_caught("SL4e", "only two endings", func(d: Dictionary) -> void:
		(d["endings"] as Dictionary).erase("three")
		d["stages"]["s9"]["choices"][1]["next"] = "end:two", "endings (want")
	_caught("SL4f", "a placeholder that is not a role", func(d: Dictionary) -> void:
		d["stages"]["s5"]["body"] = "{nobody} waits", "{nobody}")
	_caught("SL4l", "an article before a realm's name", func(d: Dictionary) -> void:
		d["stages"]["s5"]["body"] = "They say the {enemy} lot eat worse.", "brings its own")
	_caught("SL4g", "a speaker that is not a role", func(d: Dictionary) -> void:
		d["stages"]["s6"]["who"] = "ghost", "speaker ghost")
	_caught("SL4h", "an unknown anchor", func(d: Dictionary) -> void:
		d["stages"]["s7"]["at"] = "moon", "unknown anchor moon")
	_caught("SL4i", "an unknown effect", func(d: Dictionary) -> void:
		d["stages"]["s7"]["choices"][0]["effects"] = [{"do": "teleport"}], "unknown effect teleport")
	_caught("SL4k", "an ending nobody speaks of a week later", func(d: Dictionary) -> void:
		(d["endings"]["two"] as Dictionary).erase("after"), "after")
	_caught("SL4o", "a world's own story with an empty third day", func(d: Dictionary) -> void:
		d["lead"] = {"settles": {"days": 3, "end": "one"}}, "has no morning")
	_caught("SL4p", "a world's own story that one person alone speaks of", func(d: Dictionary) -> void:
		d["lead"] = {"settles": {"days": 3, "end": "one"}}, "one alone")
	_caught("SL4m", "dice that do not say which way they fell", func(d: Dictionary) -> void:
		((d["stages"]["s2"]["choices"][1] as Dictionary)["check"] as Dictionary).erase("lost"), "the dice say nothing")
	_caught("SL4n", "a way to go along where there is nothing to wait for", func(d: Dictionary) -> void:
		d["stages"]["s4"]["along"] = {"text": "Go", "note": "n"}, "nothing to wait for")
	_caught("SL4q", "a meeting whose goal line says no deed", func(d: Dictionary) -> void:
		(d["stages"]["s3"] as Dictionary).erase("task"), "has no task")
	_caught("SL4r", "a deed that does not say with whom", func(d: Dictionary) -> void:
		d["stages"]["s3"]["task"] = "go and see", "does not name whom he meets")
	_caught("SL4o", "three days gone behind one card", func(d: Dictionary) -> void:
		d["stages"]["s4"]["along"] = {"text": "Go", "note": "n"}
		d["stages"]["s4"]["wait_days"] = 3, "put a halt between")
	_caught("SL4p", "an evening on the way that waits for him for ever", func(d: Dictionary) -> void:
		d["stages"]["s4"]["halt"] = true
		d["stages"]["s4"]["along"] = {"text": "Go", "note": "n"}
		d["stages"]["s4"]["wait_days"] = 1
		(d["stages"]["s4"] as Dictionary).erase("clock"), "wants an along and a clock")
	_caught("SL4j", "a dead-end stage", func(d: Dictionary) -> void:
		d["stages"]["s9"]["choices"] = [{"id": "loop", "text": "Loop", "next": "s9"}]
		(d["stages"]["s9"] as Dictionary).erase("clock")
		(d["endings"] as Dictionary).erase("two")
		(d["endings"] as Dictionary).erase("three")
		d["endings"]["two"] = {"title": "x", "text": "y"}, "can never reach an ending")
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(fails)
