extends SceneTree
## Cloud MQ: which endings of the great lines a player can reach by keys. One line played from New Journey to one ending he has
## set his mind on (story_play_lib.gd: walking by held keys, E, the cards' buttons), choosing at each meeting the way there that
## asks least of luck and purse; where the dice fall otherwise he finds the way on from there. A check of the lines' own words
## and gates is test_story_play_<line>; this one only asks whether the ending can be had, and what it takes.
##   SE1  every ending has a way by choices, or is the world's own (a death, a fallen town, a peace: `adapt`); needs no engine run
##   SE2  the ending wanted is reached (with `line=` and `end=`), the journal settles it, 0 SCRIPT ERROR
##   godot --headless --path game --script res://tests/stories/test_story_ends_by_keys.gd [-- line=crown end=council seed=11]
##   Without arguments only SE1 (seconds). The endings reached so far: docs/cloud/mq/ENDINGS.md.

const SP := preload("res://tests/stories/story_play_lib.gd")

var line_id := ""
var want_end := ""
var seed_val := 11
var fails := 0
var p: Object = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("line="):
			line_id = a.trim_prefix("line=")
		elif a.begins_with("end="):
			want_end = a.trim_prefix("end=")
		elif a.begins_with("seed="):
			seed_val = int(a.trim_prefix("seed="))
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + str(detail).left(1500) + "]") if str(detail) != "" else ""])


## The least costly way from `stage` with `vars` to ending `en`: [{stage, id, odds}], [] when there is none. The cost of a step:
## 1, more for luck (3 for a coin's toss), for money (1 for 20), 5 for a fight, 8 for sitting out a clock.
static func way(e: StoryEngine, lid: String, stage: String, vars: Dictionary, en: String) -> Array:
	var stages: Dictionary = StoryEngine.line(lid)["stages"]
	var open: Array = [[0.0, stage, vars, []]]
	var done := {}
	while not open.is_empty():
		var at := 0
		for i in open.size():
			if float(open[i][0]) < float(open[at][0]):
				at = i
		var n: Array = open.pop_at(at)
		if String(n[1]) == "end:" + en:
			return n[3]
		var key := String(n[1]) + JSON.stringify(n[2], "", true)
		if done.has(key) or String(n[1]).begins_with("end:"):
			continue
		done[key] = true
		var st: Dictionary = stages[n[1]]
		var run := {"line": lid, "stage": n[1], "vars": n[2], "cast": {}}
		for c: Dictionary in st.get("choices", []):
			if bool(c.get("stay", false)) or e.unmet(0, run, c, {"purse": 99999}) in ["var", "renown", "mark"]:
				continue
			var v: Dictionary = (n[2] as Dictionary).duplicate()
			v.merge(c.get("set", {}), true)
			for ef: Dictionary in c.get("effects", []):
				if String(ef.get("do", "")) == "var":
					v.merge(ef.get("set", {}), true)
					for k: String in (ef.get("add", {}) as Dictionary).keys():
						v[k] = int(v.get(k, 0)) + int(ef["add"][k])
			var pay := float(c.get("cost", 0)) / 20.0
			if c.has("next"):
				open.append([float(n[0]) + 1.0 + pay, String(c["next"]), v, (n[3] as Array) + [{"stage": n[1], "id": c["id"], "odds": 1.0}]])
			elif c.has("check"):
				var o := e.odds(run, c["check"])
				open.append([float(n[0]) + 1.0 + 6.0 * (1.0 - o) + pay, String(c["check"]["win"]), v, (n[3] as Array) + [{"stage": n[1], "id": c["id"], "odds": o}]])
				open.append([float(n[0]) + 1.0 + 6.0 * o + pay, String(c["check"]["lose"]), v, (n[3] as Array) + [{"stage": n[1], "id": c["id"], "odds": 1.0 - o}]])
			elif c.has("fight"):
				open.append([float(n[0]) + 6.0, String(c["fight"]["win"]), v, (n[3] as Array) + [{"stage": n[1], "id": c["id"], "odds": 0.5}]])
		var clock: Dictionary = st.get("clock", {})
		if not clock.is_empty():
			open.append([float(n[0]) + 8.0, String(clock["next"]), n[2], (n[3] as Array) + [{"stage": n[1], "id": "(waits)", "odds": 1.0}]])
	return []


## Endings only the world brings: an `adapt` rule's, or the line's orphan ending.
static func the_worlds(lid: String) -> Dictionary:
	var out := {}
	var def := StoryEngine.line(lid)
	for a: Dictionary in def.get("adapt", []):
		if a.has("end"):
			out[String(a["end"])] = String(a["when"])
	if not out.has(String(def.get("orphan", ""))):
		out[String(def.get("orphan", ""))] = "the death of one nobody can stand in for"
	return out


static func steps_of(w: Array) -> String:
	return " > ".join(w.map(func(s: Dictionary) -> String: return "%s:%s%s" % [s["stage"], s["id"], "" if float(s["odds"]) >= 1.0 else " (%d%%)" % roundi(float(s["odds"]) * 100.0)]))


func _run() -> void:
	var none: Array = []
	var e0 := StoryEngine.new()
	e0.join(0)
	for lid: String in StoryEngine.line_ids():
		for en: String in (StoryEngine.line(lid)["endings"] as Dictionary).keys():
			var best: Array = []
			var life := ""
			for past: String in ["", "pilgrim", "sellsword", "hedge_witch", "smuggler"]:
				best = way(e0, lid, String(StoryEngine.line(lid)["start"]), {"past": past}, en)
				if not best.is_empty():
					life = past
					break
			if best.is_empty() and not the_worlds(lid).has(en):
				none.append("%s.%s" % [lid, en])
			if line_id == "":
				print("  WAY %s.%s: %s%s" % [lid, en, steps_of(best) if not best.is_empty() else "the world's: " + String(the_worlds(lid).get(en, "NONE")), "" if life == "" else " [as a %s]" % life])
	_gate("SE1", none.is_empty(), "every ending has a way, by choices or by the world", none)
	if line_id != "":
		await _play()
	print("STORY ENDS %s %s: %d failed" % [line_id, want_end, fails])
	quit(fails)


func _pick(ids: Array) -> String:
	if "story:along" in ids:                              # he goes with them, as they ask him to, and does not walk the levy's road alone
		return "story:along"
	var e := StoryEngine.of(p.v.session)
	var run := e.run_of(p.v.local_slot, line_id)
	if run.is_empty() or not (String(run["state"]) in ["lead", "active"]):
		return "close" if "close" in ids else String(ids[0])
	var w := way(e, line_id, String(run["stage"]), run["vars"], want_end)
	var id := "" if w.is_empty() else String(w[0]["id"])
	print("  MIND %s at %s: %s" % [want_end, run["stage"], steps_of(w) if not w.is_empty() else "no way there from here"])
	p.sit_out = id == "(waits)"
	if id in ids:
		return id
	if id == "" and String(run["state"]) == "active":     # it cannot be had any more: to any ending, so that the run says where it went
		for c: Variant in ids:
			if not (String(c) in ["close", "story:leave", "later", "wait"]):
				return String(c)
	return "close" if "close" in ids else String(ids[-1])


func _play() -> void:
	p = SP.new(self, "ends_%s_%s" % [line_id, want_end])
	var ok: bool = await p.boot(seed_val, "war" if line_id == "war" else "")
	if not ok:
		_gate("SE2", false, "New Journey by its buttons reaches the valley")
		await p.finish()
		return
	p.chooser = _pick
	var title := String(StoryEngine.line(line_id).get("title", ""))
	var r: Dictionary = await p.play_line(line_id, title, [], [], 110, -1, 0 if line_id == "past" else 8)
	var e := StoryEngine.of(p.v.session)
	var run := e.run_of(p.v.local_slot, line_id)
	var h: Array = (run.get("history", []) as Array).map(func(x: Array) -> String: return "d%d %s:%s" % [int(x[0]), String(x[1]), String(x[2])])
	_gate("SE2", String(run.get("ending", "")) == want_end and p.journal_state(line_id) in ["completed", "moot"] and p.trap.count == 0, "%s ends in %s by keys" % [line_id, want_end],
		{"ending": run.get("ending", ""), "stage": run.get("stage", ""), "journal": p.journal_state(line_id), "way": h, "played": r, "errors": p.trap.lines})
	await p.finish()
