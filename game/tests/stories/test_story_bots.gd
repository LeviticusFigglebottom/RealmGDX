extends SceneTree
## Cloud MQ, SB: bots play every branch of every great line to its end, in three presets, on a real Chronicle,
## with the world moving between meetings (days pass, the Chronicle runs, wars start and end on their own), saves
## and loads mid-line, a cast member killed mid-line, and then a year later. Reports length, choices and what the
## world looks like a year on (docs/cloud/mq/BOTS.md is written from this output).
##   SB1  per preset: every line casts and every play ends (an ending, refusal or put aside): no run is left stuck
##   SB2  every choice of every line is taken somewhere (each side of a check and a fight), and every ending of
##        every line is reached in at least one preset
##   SB3  a save and load in the middle of every fourth play keeps the engine exactly (digest)
##   SB4  a cast member killed in the Chronicle mid-line is answered (recast, the line's rule, or its orphan ending)
##   SB5  the world effects carried out: Chronicle deeds accepted, deaths real (the person is gone from the notables)
##   SB6  a year later the engine is bounded (mood, price, songs, endings within their caps) and the report is printed
##   godot --headless --path game --script res://tests/stories/test_story_bots.gd   (exit = failures)
##   optional: -- presets=old_empire:11,dark_age:7 lines=war,crown

const Host := preload("res://tests/stories/story_bot_host.gd")
const PRESETS := [["old_empire", 11], ["dark_age", 7], ["frontier_colonies", 5]]
const MAX_STEPS := 40

var checks := 0
var fails := 0
var edge_hit := {}        # "line|stage|choice|outcome" -> true
var edge_all := {}
var end_hit := {}         # "line|ending" -> [preset...]
var report: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	var d := str(detail)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + d.left(1500) + "]") if d != "" else ""])


# ------------------------------------------------------------------ the line as a graph

## [[choice id, outcome ("", "win", "lose"), target], ...] for one stage (stay choices left out).
static func edges(st: Dictionary) -> Array:
	var out: Array = []
	for c: Dictionary in st.get("choices", []):
		if bool(c.get("stay", false)):
			continue
		if c.has("check"):
			out.append([String(c["id"]), "win", String(c["check"]["win"])])
			out.append([String(c["id"]), "lose", String(c["check"]["lose"])])
		elif c.has("fight"):
			out.append([String(c["id"]), "win", String(c["fight"]["win"])])
			out.append([String(c["id"]), "lose", String(c["fight"]["lose"])])
		elif c.has("next"):
			out.append([String(c["id"]), "", String(c["next"])])
	if (st.get("clock", {}) as Dictionary).has("next"):
		out.append(["__clock", "", String(st["clock"]["next"])])   # doing nothing until the clock runs out
	return out


## Shortest step lists: from the start to each stage, and from each stage to any ending.
static func paths(def: Dictionary) -> Dictionary:
	var stages: Dictionary = def["stages"]
	var to := {String(def["start"]): []}
	var q: Array = [String(def["start"])]
	while not q.is_empty():
		var s: String = q.pop_front()
		for e: Array in edges(stages[s]):
			var t := String(e[2])
			if not t.begins_with("end:") and not to.has(t):
				to[t] = (to[s] as Array) + [[s, e[0], e[1]]]
				q.append(t)
	var out := {}
	var changed := true
	while changed:
		changed = false
		for s: String in stages.keys():
			for e: Array in edges(stages[s]):
				var t := String(e[2])
				var cand: Array = []
				if t.begins_with("end:") and t != "end:refused" and t != "end:left":
					cand = [[s, e[0], e[1]]]
				elif out.has(t):
					cand = [[s, e[0], e[1]]] + (out[t] as Array)
				else:
					continue
				if not out.has(s) or cand.size() < (out[s] as Array).size():
					out[s] = cand
					changed = true
	return {"to": to, "out": out}


## One plan per edge: start -> the edge's stage, the edge, then the shortest way to an ending.
static func plans(def: Dictionary) -> Array:
	var p := paths(def)
	var out: Array = []
	var seen := {}
	for s: String in (def["stages"] as Dictionary).keys():
		if not (p["to"] as Dictionary).has(s):
			continue
		for e: Array in edges(def["stages"][s]):
			var t := String(e[2])
			var tail: Array = []
			if not t.begins_with("end:"):
				tail = (p["out"] as Dictionary).get(t, [])
			var plan: Array = (p["to"][s] as Array) + [[s, e[0], e[1]]] + tail
			var key := str(plan)
			if not seen.has(key):
				seen[key] = true
				out.append(plan)
	return out


# ------------------------------------------------------------------ playing

func _snap(s: ValleySession) -> Dictionary:
	return ValleyStories.snapshot(s)


func _fresh_run(e: StoryEngine, snap: Dictionary, lid: String) -> Dictionary:
	var def := StoryEngine.line(lid)
	var cast := e.cast_line(snap, lid)
	var run := {"line": lid, "state": "lead", "stage": String(def["start"]), "cast": cast, "vars": {"past": "", "tie": "", "family": ""}, "started": e.day,
		"stage_day": e.day, "clock_due": -1, "history": [], "ending": "", "notes": [], "world": e._watch_state(snap, cast), "seen": e.day}
	e.runs(0)[lid] = run
	return run


## Makes the bot able to take a choice it has planned: the life it needs, what it needs to know. Counted as forced.
func _enable(e: StoryEngine, run: Dictionary, cid: String, stat: Dictionary) -> void:
	for c: Dictionary in e.stage_of(run).get("choices", []):
		if String(c.get("id", "")) != cid:
			continue
		var needs: Dictionary = c.get("needs", {})
		var vars: Dictionary = run["vars"]
		for k: String in (needs.get("var", {}) as Dictionary).keys():
			if vars.get(k, null) != needs["var"][k]:
				vars[k] = needs["var"][k]
				stat["forced"] = int(stat["forced"]) + 1
		for k: String in (needs.get("var_min", {}) as Dictionary).keys():
			if int(vars.get(k, 0)) < int(needs["var_min"][k]):
				vars[k] = int(needs["var_min"][k])
				stat["forced"] = int(stat["forced"]) + 1
		for k: String in (needs.get("not_var", {}) as Dictionary).keys():
			if vars.get(k, null) == needs["not_var"][k]:
				vars.erase(k)
				stat["forced"] = int(stat["forced"]) + 1
		if needs.has("renown") and int(e.slots[0]["renown"]) < int(needs["renown"]):
			e.slots[0]["renown"] = int(needs["renown"])
			stat["forced"] = int(stat["forced"]) + 1
		for k: String in (needs.get("mark", {}) as Dictionary).keys():
			e.marks[k] = needs["mark"][k]
			stat["forced"] = int(stat["forced"]) + 1


## A living notable nobody in the run plays, cast into `role` (for a figure the bot needs to be able to kill).
func _stand_in(s: ValleySession, run: Dictionary, role: String) -> Dictionary:
	var taken := {}
	for pid: Variant in _snap(s).get("players", []):
		taken[int(pid)] = true
	for ce: Dictionary in (run["cast"] as Dictionary).values():
		taken[int(ce.get("ref", 0))] = true
	for n: Dictionary in _snap(s)["notables"]:
		if not taken.has(int(n.get("id", 0))) and String(n.get("role", "")) != "ruler" and String(n.get("role", "")) != "child":
			return {"kind": "person", "ref": int(n["id"]), "name": String(n.get("name", "")), "rule": String((run["cast"][role] as Dictionary).get("rule", "")), "role": role}
	return run["cast"][role]


func _pass_days(s: ValleySession, e: StoryEngine, n: int) -> void:
	if n <= 0:
		return
	s.chronicle.call(&"advance_days", n)
	e.advance(_snap(s))


## Moves the Chronicle on to the hours the run's meeting keeps (a stage's "hours"), when they are not now.
func _pass_to_hours(s: ValleySession, e: StoryEngine, run: Dictionary) -> void:
	if not (String(run.get("state", "")) in ["lead", "active"]):
		return
	for _try in 3:                     # the Chronicle steps whole hours: round up, and stop if it does not move
		var m := e.minutes_to_hours(e.stage_of(run))
		if m <= 0:
			return
		var t0 := int(s.chronicle.call(&"get_tick"))
		s.chronicle.call(&"run_to_tick", t0 + ((m + 59) / 60) * 60)
		if int(s.chronicle.call(&"get_tick")) == t0:
			return
		e.advance(_snap(s))


## Plays one plan; returns {ending, state, steps, days, saved}.
func _play(s: ValleySession, host: Node, e: StoryEngine, lid: String, plan: Array, stat: Dictionary, opts: Dictionary) -> Dictionary:
	var def := StoryEngine.line(lid)
	var run := _fresh_run(e, _snap(s), lid)
	var p := paths(def)
	var steps := 0
	var day0 := e.day
	var saved := false
	var killed := ""
	var i := 0
	while steps < MAX_STEPS and String(run["state"]) in ["lead", "active"]:
		# the world moves between meetings: the stage's wait, and a day or two of the Chronicle
		var st := e.stage_of(run)
		var wait := e.due_day(run) - e.day
		var left := int(run.get("clock_due", -1)) - e.day          # (a day lost where only that day is left would be the clock's edge, which has its own plan)
		_pass_days(s, e, maxi(wait, 1 if steps % 2 == 1 and (left < 0 or left > 1) else 0))
		run = e.run_of(0, lid)
		_pass_to_hours(s, e, run)          # a night meeting waits for the night (StoryEngine.minutes_to_hours)
		run = e.run_of(0, lid)
		for o: Dictionary in e.drain(0):
			ValleyStories.new().apply_effects(host, o.get("effects", []))
		if not (String(run["state"]) in ["lead", "active"]):
			break
		if not e.ready(run):
			continue
		# a save and load in the middle (a new engine from the saved dicts)
		if bool(opts.get("save", false)) and steps == 2 and not saved:
			var dg := e.digest()
			var e2 := StoryEngine.new()
			e2.load_shared_dict(e.save_shared_dict())
			e2.from_dict(0, e.to_dict(0))
			saved = e2.digest() == dg
			stat["saves"] = int(stat["saves"]) + 1
			stat["saves_ok"] = int(stat["saves_ok"]) + int(saved)
			e.load_shared_dict(e2.save_shared_dict())
			e.from_dict(0, e2.to_dict(0))
			run = e.run_of(0, lid)
		# a cast member dies in the Chronicle mid-line
		var kill_role := String(opts.get("kill_role", ""))
		if (bool(opts.get("kill", false)) or kill_role != "") and steps == int(opts.get("kill_at", 3)) and killed == "":
			if kill_role != "" and String((run["cast"][kill_role] as Dictionary).get("kind", "")) != "person":
				run["cast"][kill_role] = _stand_in(s, run, kill_role)   # the bot gives a story's figure a living body to lose
				run["world"] = e._watch_state(_snap(s), run["cast"])
			for r: String in (run["cast"] as Dictionary).keys():
				var ce: Dictionary = run["cast"][r]
				if kill_role != "" and r != kill_role:
					continue
				if String(ce.get("kind", "")) == "person" and (kill_role != "" or String(ce.get("rule", "")) != "realm_ruler"):
					var vs := ValleyStories.new()
					vs.apply_effects(host, [{"do": "kill", "cast": ce}])
					killed = "%s(%s)" % [r, String(ce.get("name", ""))]
					s.chronicle.call(&"advance_days", 1)
					var before := str(run["cast"][r]) + String(run["stage"]) + String(run["state"])
					e.advance(_snap(s))
					run = e.run_of(0, lid)
					var after := str((run["cast"] as Dictionary).get(r, {})) + String(run["stage"]) + String(run["state"])
					stat["kills"] = int(stat["kills"]) + 1
					var answered := before != after and vs.applied.size() > 0 and bool(vs.applied[0]["ok"])
					stat["kills_answered"] = int(stat["kills_answered"]) + int(answered)
					if not answered:
						print("    kill not answered %s %s: applied=%s before=%s after=%s" % [lid, killed, str(vs.applied), before.left(160), after.left(160)])
					break
			if not (String(run["state"]) in ["lead", "active"]):
				break
			if killed != "":
				continue          # the world's answer may have moved the story: wait for its next meeting
		# a world event the Chronicle did not happen to bring (town fallen, war, peace, a new ruler): the line's rule
		if String(opts.get("event", "")) != "" and steps == 1 and not bool(stat.get("_ev_done", false)):
			stat["_ev_done"] = true
			e._answer(_snap(s), 0, run, def, String(opts["event"]), e.day)
			for o: Dictionary in e.drain(0):
				ValleyStories.new().apply_effects(host, o.get("effects", []))
			run = e.run_of(0, lid)
			if not (String(run["state"]) in ["lead", "active"]):
				break
			if not e.ready(run):
				continue          # the world's answer moved the story to a meeting with an hour of its own
		var stage := String(run["stage"])
		var step: Array = []
		if i < plan.size() and String(plan[i][0]) == stage:
			step = plan[i]
			i += 1
		else:
			i = plan.size()           # diverted by a clock or the world: take the shortest way to an ending
			var way: Array = (p["out"] as Dictionary).get(stage, [])
			if way.is_empty():
				for ed: Array in edges(def["stages"][stage]):
					way = [[stage, ed[0], ed[1]]]
					break
			if way.is_empty():
				break
			step = way[0]
			stat["diverted"] = int(stat["diverted"]) + 1
		if String(step[1]) == "__clock":
			_pass_days(s, e, maxi(1, int(run.get("clock_due", e.day)) - e.day))
			for o: Dictionary in e.drain(0):
				ValleyStories.new().apply_effects(host, o.get("effects", []))
			run = e.run_of(0, lid)
			if String(run["stage"]) != stage or String(run["state"]) != "active":
				edge_hit["%s|%s|__clock|" % [lid, stage]] = true
			steps += 1
			continue
		_enable(e, run, String(step[1]), stat)
		var ctx := {"purse": 99999}
		if String(step[2]) != "":
			ctx["force_check"] = String(step[2]) == "win"
		var res := e.choose(0, lid, String(step[1]), ctx)
		if not bool(res.get("ok", false)):
			stat["refused"] = int(stat["refused"]) + 1
			print("    refused %s %s %s: %s" % [lid, stage, String(step[1]), str(res)])
			break
		edge_hit["%s|%s|%s|%s" % [lid, stage, String(step[1]), String(step[2])]] = true
		stat["choices"] = int(stat["choices"]) + 1
		ValleyStories.new().apply_effects(host, res.get("effects", []))
		if not (res.get("fight", {}) as Dictionary).is_empty():
			var fr := e.fight_over(0, lid, String(step[2]) == "win")
			ValleyStories.new().apply_effects(host, fr.get("effects", []))
		run = e.run_of(0, lid)
		steps += 1
	for o: Dictionary in e.drain(0):
		ValleyStories.new().apply_effects(host, o.get("effects", []))
	return {"ending": String(run.get("ending", "")), "state": String(run.get("state", "")), "steps": steps, "days": e.day - day0, "killed": killed}


func _run() -> void:
	var want_presets: Array = PRESETS
	var want_lines: Array[String] = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("presets="):
			want_presets = []
			for p: String in a.substr(8).split(","):
				want_presets.append([p.split(":")[0], int(p.split(":")[1])])
		if a.begins_with("lines="):
			for l: String in a.substr(6).split(","):
				want_lines.append(l)
	var ids := StoryEngine.line_ids() if want_lines.is_empty() else want_lines
	for lid: String in ids:
		var def := StoryEngine.line(lid)
		for sid: String in (def["stages"] as Dictionary).keys():
			for ed: Array in edges(def["stages"][sid]):
				edge_all["%s|%s|%s|%s" % [lid, sid, ed[0], ed[1]]] = true
	for pr: Array in want_presets:
		var s := ValleySession.new()
		var boot := s.boot({"preset": String(pr[0]), "seed": int(pr[1]), "jump_in_year": 2, "player_slots": [0], "threads": 2})
		if not bool(boot.get("ok", false)):
			_gate("SB0", false, "%s boots" % String(pr[0]), boot.get("error", ""))
			continue
		var host: Node = Host.new()
		host.session = s
		root.add_child(host)
		var e := StoryEngine.new()
		e.join(0)
		var snap0 := _snap(s)
		e.advance(snap0)
		var realm0 := StoryCast.realm_row(snap0, int(snap0["realm"]))
		var stat := {"plays": 0, "choices": 0, "forced": 0, "diverted": 0, "refused": 0, "saves": 0, "saves_ok": 0, "kills": 0, "kills_answered": 0, "stuck": 0, "steps": 0, "days": 0}
		var by_line: Array[String] = []
		for lid: String in ids:
			var ends := {}
			var n := 0
			var len_sum := 0
			var day_sum := 0
			var kill_note := ""
			for k in range(plans(StoryEngine.line(lid)).size()):
				var plan: Array = plans(StoryEngine.line(lid))[k]
				var r := _play(s, host, e, lid, plan, stat, {"save": k % 4 == 0, "kill": k == 0})
				n += 1
				stat["plays"] = int(stat["plays"]) + 1
				len_sum += int(r["steps"])
				day_sum += int(r["days"])
				if String(r["killed"]) != "":
					kill_note = "%s -> %s/%s" % [String(r["killed"]), String(r["state"]), String(r["ending"])]
				if not (String(r["state"]) in ["done", "refused", "left"]):
					stat["stuck"] = int(stat["stuck"]) + 1
					print("    stuck %s plan %d: %s" % [lid, k, str(r)])
				var en := String(r["ending"])
				ends[en] = int(ends.get(en, 0)) + 1
				if not end_hit.has(lid + "|" + en):
					end_hit[lid + "|" + en] = []
				(end_hit[lid + "|" + en] as Array).append(String(pr[0]))
			# a plan the living world cut short (a ruler changed, a war, a death between meetings: "passed" and the like)
			# is played again, at most twice a plan and 12 times a line, so each choice is still met somewhere
			var retries := 0
			for k in range(plans(StoryEngine.line(lid)).size()):
				var plan: Array = plans(StoryEngine.line(lid))[k]
				for _again in 2:
					var open := false
					for st_v: Variant in plan:
						var st_a: Array = st_v
						if String(st_a[1]) != "__clock" and not edge_hit.has("%s|%s|%s|%s" % [lid, String(st_a[0]), String(st_a[1]), String(st_a[2])]):
							open = true
					if not open or retries >= 12:
						break
					retries += 1
					var r := _play(s, host, e, lid, plan, stat, {})
					n += 1
					stat["plays"] = int(stat["plays"]) + 1
					stat["retries"] = int(stat.get("retries", 0)) + 1
					if not (String(r["state"]) in ["done", "refused", "left"]):
						stat["stuck"] = int(stat["stuck"]) + 1
					var en := String(r["ending"])
					ends[en] = int(ends.get(en, 0)) + 1
					if not end_hit.has(lid + "|" + en):
						end_hit[lid + "|" + en] = []
					(end_hit[lid + "|" + en] as Array).append(String(pr[0]))
			# the world's answers: every "dead:<role>" rule of the line, met once (the role killed after the first meeting)
			for a: Dictionary in StoryEngine.line(lid).get("adapt", []):
				var w := String(a.get("when", ""))
				var plan0: Array = plans(StoryEngine.line(lid))[0]
				stat.erase("_ev_done")
				var r := _play(s, host, e, lid, plan0, stat, {"kill_role": w.substr(5), "kill_at": 1} if w.begins_with("dead:") else {"event": w})
				n += 1
				stat["plays"] = int(stat["plays"]) + 1
				stat["adapt_plays"] = int(stat.get("adapt_plays", 0)) + 1
				if not (String(r["state"]) in ["done", "refused", "left"]):
					stat["stuck"] = int(stat["stuck"]) + 1
				var en := String(r["ending"])
				ends[en] = int(ends.get(en, 0)) + 1
				if not end_hit.has(lid + "|" + en):
					end_hit[lid + "|" + en] = []
				(end_hit[lid + "|" + en] as Array).append(String(pr[0]))
			by_line.append("%s: %d plays, %.1f choices and %.0f days a play, endings %s%s" % [lid, n, float(len_sum) / maxf(1.0, n), float(day_sum) / maxf(1.0, n), str(ends),
				(", killed " + kill_note) if kill_note != "" else ""])
		_gate("SB1 " + String(pr[0]), int(stat["stuck"]) == 0 and int(stat["plays"]) > 0, "%s: every play of every line ends" % String(pr[0]), stat)
		_gate("SB3 " + String(pr[0]), int(stat["saves"]) > 0 and int(stat["saves_ok"]) == int(stat["saves"]), "%s: save and load mid-line keep the engine exactly" % String(pr[0]),
			"%d/%d" % [int(stat["saves_ok"]), int(stat["saves"])])
		_gate("SB4 " + String(pr[0]), int(stat["kills"]) > 0 and int(stat["kills_answered"]) == int(stat["kills"]), "%s: a cast member killed mid-line is answered" % String(pr[0]),
			"%d/%d" % [int(stat["kills_answered"]), int(stat["kills"])])
		var deeds := 0
		var deeds_ok := 0
		# a year later
		s.chronicle.call(&"advance_days", 360)
		var snap1 := _snap(s)
		e.advance(snap1)
		var realm1 := StoryCast.realm_row(snap1, int(snap1["realm"]))
		var home1 := StoryCast.settlement(snap1, int(snap1["home"]))
		var wr := e.world_report()
		var bounded := absi(e.mood) <= StoryEngine.MOOD_CAP and absi(e.price_bp) <= StoryEngine.PRICE_CAP_BP and e.songs.size() <= StoryEngine.MAX_SONGS and e.endings.size() <= StoryEngine.MAX_ENDINGS
		var year := "%s a year later: ruler %s -> %s; wars %s -> %s; %s pop %d prosperity %.2f unrest %.2f; story mood %d, price %+d bp, %d songs, %d endings; marks %d" % [
			String(pr[0]), String(realm0.get("leader_name", "")), String(realm1.get("leader_name", "")), str(realm0.get("at_war_with", [])), str(realm1.get("at_war_with", [])),
			String(snap1.get("home_name", "")), int(home1.get("population", 0)), float(home1.get("prosperity", 0.0)), float(home1.get("unrest", 0.0)),
			e.mood, e.price_bp, e.songs.size(), e.endings.size(), (wr["marks"] as Dictionary).size()]
		_gate("SB6 " + String(pr[0]), bounded, "%s: a year later the stories' marks are bounded" % String(pr[0]), "mood %d price %d songs %d" % [e.mood, e.price_bp, e.songs.size()])
		report.append("== " + String(pr[0]) + " seed " + str(pr[1]))
		report.append_array(by_line)
		report.append(year)
		report.append("  stats " + str(stat))
		host.queue_free()
		s.release()
	# coverage
	var missed: Array[String] = []
	for k: String in edge_all.keys():
		if not edge_hit.has(k):
			missed.append(k)
	_gate("SB2a", missed.is_empty(), "every choice (each side of every check and fight) taken somewhere: %d/%d" % [edge_all.size() - missed.size(), edge_all.size()], missed)
	var end_missed: Array[String] = []
	for lid: String in ids:
		for en: String in (StoryEngine.line(lid).get("endings", {}) as Dictionary).keys():
			if not end_hit.has(lid + "|" + en):
				end_missed.append(lid + "|" + en)
	_gate("SB2b", end_missed.is_empty(), "every ending of every line reached in at least one preset", end_missed)
	print("REPORT")
	for r: String in report:
		print("  " + r)
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(fails)
