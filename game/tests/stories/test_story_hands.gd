extends SceneTree
## Cloud PR: the work he does with his own hands in a story (a choice's `hands`; ValleyStories.works, lend_a_hand), in the running
## valley, with a line of the test's own: the work of a loaf at the Flagon, a wall on the terraces, a basket on the back lane.
##   SH1  he says he will: they answer, the work waits, and the journal and the map send him to it, not back to the one who asked
##   SH2  every piece lies where he can stand and reach it; the HUD names it, E does it, each once, and says its word
##   SH3  with the last the choice comes to pass on a card, with its effect once, and the story goes on
##   SH4  no script error
##   godot --headless --path game --script res://tests/stories/test_story_hands.gd   (exit = failures)

const SP := preload("res://tests/stories/story_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const WORK := {"flagon": {"n": 1, "model": "basket"}, "terraces": {"n": 4, "model": "rubble"}, "cottage": {"n": 4, "model": "basket", "one": true}}

var checks := 0
var fails := 0
var p: SP


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(1500)])


func _line(at: String) -> Dictionary:
	var n := int(WORK[at]["n"])
	var steps: Array = range(n).map(func(i: int) -> String: return "Piece %d is done." % (i + 1))
	var end := {"title": "Over", "text": "Over.", "after": {"at": "green", "who": "a", "title": "A", "body": "a"}, "town": ["a"],
		"mark": {"at": "green", "off": [1.0, 1.0], "prop": "crate", "prompt": "p", "title": "t", "look": "l"}}
	var st := {}
	for i in range(1, 4):
		st["s%d" % i] = {"act": i, "at": "green", "who": "a", "title": "T%d" % i, "body": "{a} speaks of it.", "journal": "go to {a}", "task": "speak with {a}",
			"choices": [{"id": "on", "text": "On", "next": "s%d" % (i + 1) if i < 3 else "end:one"}]}
	(st["s1"]["choices"] as Array).append({"id": "no", "text": "No", "next": "end:refused"})
	(st["s3"]["choices"] as Array).append({"id": "two", "text": "Two", "next": "end:two"})
	(st["s1"]["choices"][0] as Dictionary).merge({"result": "The work is through.", "effects": [{"do": "renown", "by": 1}],
		"hands": {"prompt": "[@interact] Do the next piece", "why": "do the work for {a}", "begin": "Good, says {a}.", "at": at, "steps": steps}.merged(WORK[at])}, true)
	return {"schema": StoryEngine.LINE_SCHEMA, "id": "t_" + at, "title": "Work at " + at, "summary": "s", "start": "s1", "orphan": "one", "hook": {"call": "You there.", "town": ["a", "b"]},
		"season": {"family": "town", "causes": ["grown"]}, "lead": {"priority": 70}, "requires": [],
		"roles": {"a": {"rule": "figure:elder", "fallback": "figure:elder"}}, "stages": st, "endings": {"one": end, "two": end}, "adapt": []}


func _run() -> void:
	p = SP.new(self, "hands")
	if not await p.boot(11):
		_gate("SH0", false, "New Journey reaches the valley")
		quit(1)
		return
	await p.idle(2.0)
	var e := StoryEngine.of(p.v.session)
	var vs: ValleyStories = ValleyLife.of(p.v).provider(ValleyStories.NAME)
	var snap := ValleyStories.snapshot(p.v.session)
	for at: String in WORK:
		var lid := "t_" + at
		var def := _line(at)
		StoryEngine.inject(def)
		var errs := StoryEngine.validate_line(def)
		e._begin_run(snap, 0, lid, e.day)
		vs.sync(p.v)
		vs._ctx = {"line": lid}
		vs._present(p.v)
		await p.frames(4)
		await p.press_card("on")
		var said := p.card_line()
		await p.press_card("close")
		await p.close_all()
		vs.sync(p.v)
		var row: Dictionary = e.journal(0).filter(func(j: Dictionary) -> bool: return String(j["line"]) == lid)[0]
		var ways: Array = vs.works(p.v).filter(func(w: Dictionary) -> bool: return String(w["line"]) == lid)
		var pin := MapKnowledge.of(p.v.session).mark_of(0, "story:" + lid)
		var a := ValleyStories.anchor_pos(at)
		_gate("SH1", errs.is_empty() and said.contains("Good, says") and ways.size() == 1 and String(row["where"]) == StoryEngine.where_name(at) and String(row["task"]).contains("0 of %d" % int(WORK[at]["n"]))
			and (pin.get("pos", []) as Array) == [roundi(a.x), roundi(a.z)], "%s: said, and the way leads to the work" % at, [errs, said.left(80), row["where"], StoryEngine.goal_words(row["title"], row["task"], row["spot"], row["why"]), pin.get("pos", [])])
		if ways.is_empty():
			continue
		var renown := int(e._slot(0)["renown"])
		var want := 1 if bool((WORK[at] as Dictionary).get("one", false)) else int(WORK[at]["n"])
		var first: Array = ways[0]["pos"]
		var apart := first.size() == want
		for i in first.size():
			for k in i:
				apart = apart and SP._flat(first[i], first[k]) > 0.9
		var bad: Array = []
		var over := ""
		for i in int(WORK[at]["n"]):
			var now: Array = vs.works(p.v).filter(func(w: Dictionary) -> bool: return String(w["line"]) == lid)
			if now.is_empty():
				bad.append("no work left at piece %d" % (i + 1))
				break
			var q: Vector3 = now[0]["pos"][0]
			var pr := ""
			for turn: float in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI]:
				var side := q + (Vector3(a.x, 0.0, a.z) - Vector3(q.x, 0.0, q.z)).normalized().rotated(Vector3.UP, turn) * 1.3
				LJ.stand(p.v, Vector3(side.x, p.v.world.landscape.ground_y_at(side.x, side.z), side.z))
				p.look_at(q)
				await p.frames(6)
				await LJ.answer_official(self, p.v)
				p.look_at(q)
				await p.frames(4)
				pr = p.prompt()
				if pr.contains("Do the next piece"):
					break
			if not pr.contains("Do the next piece"):
				bad.append("piece %d at %s: HUD '%s'" % [i + 1, q, pr])
				break
			await p.key(KEY_E)
			await p.frames(6)
			var h := StoryEngine.hands_of(e.run_of(0, lid))
			if i + 1 < int(WORK[at]["n"]):
				if int(h.get("done", -1)) != i + 1:
					bad.append("piece %d not counted: %s" % [i + 1, h])
			else:
				over = p.card_line()
		_gate("SH2", bad.is_empty() and apart, "%s: %d pieces, named, reached and done by the key" % [at, int(WORK[at]["n"])], [bad, first])
		_gate("SH3", over.contains("Piece %d is done." % int(WORK[at]["n"])) and over.contains("The work is through.") and String(e.run_of(0, lid)["stage"]) == "s2" and int(e._slot(0)["renown"]) == renown + 1
			and vs.works(p.v).is_empty(), "%s: with the last it comes to pass, once" % at, [over.left(160), e.run_of(0, lid)["stage"], int(e._slot(0)["renown"]) - renown])
		await p.press_card("close")
		await p.close_all()
		e.runs(0).erase(lid)
		vs.sync(p.v)
	_gate("SH4", p.trap.count == 0, "0 SCRIPT ERROR", p.trap.lines)
	print("STORY HANDS: %d checks, %d failed" % [checks, fails])
	await p.finish()
	quit(fails)
