extends SceneTree
## Cloud PR gate: The Old Empire, Frontier Colonies, Dark Age and Shattered Provinces each have a story of their own in the first three days, as Free Cities has
## its quarrel (data/stories/lines/petition.json, beams.json, count.json, drum.json). New Journey by its buttons, the world's first seed, by held keys, E
## and clicks from the notice board to the end.
##   OS01 the story hangs first on the notice board; the button takes it up and the journal has it
##   OS02 played by keys to a public end by the fourth day, one quick save and load on the way; the board proclaims it
##   OS03 what it leaves stands in the town and is looked at by E; the square's own thing says how it ended
##   OS04 the town speaks of it, and every other place of the country has one word about it, once, also after a save
##   OS10 the day after it is not empty: the map names who is looking for him, he goes there by keys and hears the morning's word, once
##   OS05 left alone it ends without him on the third day; refused it is not offered again
##   OS06 PLANTED: the same world under another rule does not have it; no world has two of them
##   OS07 0 SCRIPT ERROR
##   OS09 who is waited for after dark by a story may say so to the watch, where there is a curfew
##   OS08 a last meeting he let go by: its end is told to him once on a card, also after a save
##   godot --headless --path game --script res://tests/pr/test_own_story.gd [-- --preset=frontier_colonies] [--want=why,stand,bed,front,strike]   (exit = failures)
##   --want=: another way through, by these choices where they are offered

const U := preload("res://people/tests/t_util.gd")
const SP := preload("res://tests/stories/story_play_lib.gd")
const OF := {
	"old_empire": {"line": "petition", "last": "a8", "title": "In Answer to Yours", "want": ["clerk", "stone", "rub", "ask", "count"],
		"avoid": ["home", "later", "no", "say", "sheet", "hide", "carts", "leave", "purse", "carry", "go", "give", "silent"], "thing": "column"},
	"frontier_colonies": {"line": "beams", "last": "b9", "title": "Twelve Beams", "want": ["wall", "hear", "more", "crooked", "both", "supper", "lift_both", "bent", "stand"],
		"avoid": ["later", "no", "side", "cut", "pay", "leave", "roof", "house", "stop", "bed", "wake", "lie", "show"], "thing": "post"},
	"dark_age": {"line": "count", "last": "c8", "title": "One Short", "want": ["lane", "gate", "two", "answer", "both", "number", "tell", "lay", "mine"],
		"avoid": ["later", "no", "find", "go", "in", "back", "leave", "throw", "wait", "goat", "silent", "nail", "high", "out", "people"], "thing": "boards"},
	"shattered_provinces": {"line": "drum", "last": "d8", "title": "Nine to a File", "want": ["why", "sacks", "round", "front", "ring", "days", "nine"],
		"avoid": ["later", "no", "take", "stand", "stone", "strike", "run", "won", "name", "me", "bed", "learn", "down", "sing", "help", "leave", "talk", "back", "drum"], "thing": "poles"}}

var u: Object
var p: Variant


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	var preset := _world()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--preset="):
			preset = a.trim_prefix("--preset=")
	var row: Dictionary = (OF[preset] as Dictionary).duplicate(true)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--want="):
			row["want"] = Array(a.trim_prefix("--want=").split(","))
			row["avoid"] = (row["avoid"] as Array).filter(func(x: String) -> bool: return not (x in (row["want"] as Array)))
	var line := String(row["line"])
	u = U.new("own_story " + preset)
	p = SP.new(self, "own_" + preset)
	if not await p.boot(maxi(1, FirstSeeds.seed_for(preset)), "", KEY_1, true, preset):
		u.check(false, "OS00 New Journey by its buttons", preset)
		quit(u.finish())
		return
	await p.idle(2.0)
	_alone(line)
	await _board(line)
	var r: Dictionary = await p.play_line(line, String(row["title"]), row["want"], row["avoid"], 40, 2)
	var v: LivingValley = p.v
	var e := StoryEngine.of(v.session)
	var run := e.run_of(v.local_slot, line)
	var end := String(run.get("ending", ""))
	var hist: Array = (run.get("history", []) as Array).map(func(h: Array) -> String: return "%s:%s" % [h[1], h[2]])
	print("  %s: %s ends in %s %s" % [line, hist, end, r])
	var procs: Array = v.session.quest_board.proclamations
	u.check(String(run.get("state", "")) == "done" and not end in ["", "alone", "refused", "left"] and int(r["days"]) <= 4 and bool(r["saved"])
		and procs.any(func(x: Dictionary) -> bool: return String(x["title"]) in ["In answer to yours", "Said at the first post", "Said at the watch fire", "Cried under the poles"]),
		"OS02 played by keys to a public end", [hist, end, r["days"], r["saved"], p.lost])
	await _left(line, end, String(row["thing"]))
	_spoken(line, run)
	await _morning(line, String(row["title"]), end)
	await _slept(e.run_of(v.local_slot, line), String(row["last"]))      # (a load has laid the run anew)
	u.check(p.trap.count == 0, "OS07 0 SCRIPT ERROR", p.trap.lines)
	await p.finish()
	quit(u.finish())


## A last meeting he let go by: its end is told to him once, on a card, and never again.
func _slept(run: Dictionary, last: String) -> void:
	var v: LivingValley = p.v
	var e := StoryEngine.of(v.session)
	await p.close_all()
	run["state"] = "active"
	run["stage"] = last
	run["stage_day"] = e.day
	if String(e.stage_of(run).get("hours", "")) == "night":
		var law := RealmLawLife.of(v)
		var card: Dictionary = law.stop_card(v, v.local_slot, "Wat", false)
		var may: bool = (card["choices"] as Array).any(func(c: Dictionary) -> bool: return String(c["id"]) == "called" and bool(c["enabled"]) and not String(c["text"]).contains("{"))
		var let: Dictionary = law.answer(v, v.local_slot, "called")
		u.check(may and bool(let["ok"]) and String(let["line"]) != "" and not String(let["line"]).contains("{"), "OS09 who is waited for after dark has a reason for the curfew", [card["choices"], let])
	run["clock_due"] = e.day
	e._tick_clock(v.local_slot, run, e.day)
	var clock := e.fmt(v.local_slot, run, String(e.stage_of(run)["clock"]["text"]))
	var kept := int(((JSON.parse_string(JSON.stringify(e.to_dict(v.local_slot))) as Dictionary)["runs"][String(run["line"])] as Dictionary).get("untold", 0))
	await p.idle(3.0)
	var up: bool = not p.card_ids().is_empty()
	var words: String = p.card_line()
	await p.close_all()
	await p.idle(3.0)
	u.check(kept == 1 and words.contains(clock.left(30)) and up and p.card_ids().is_empty(), "OS08 what ended without him is told to him once", [clock, words.left(300), up, p.card_ids()])


func _board(line: String) -> void:
	await p.close_all()
	await p.go(ValleyDeeds.NOTICE_BOARD_POS, 1.8)
	for _n in 6:
		if p.prompt().to_lower().contains("notice"):
			break
		await p.idle(0.5)
	await p.key(KEY_E)
	await p.frames(8)
	var ids: PackedStringArray = p.card_ids()
	p.step("E at the notice board", "%s %s" % [p.card_line(), str(ids)])
	var top := String(ids[0]) if not ids.is_empty() else ""
	if top == "accept:story:" + line:
		await p.press_card(top)
	await p.idle(1.5)
	await p.close_all()
	u.check(top == "accept:story:" + line and p.journal_state(line) == "active", "OS01 the first notice is this world's own story", [ids, p.journal_state(line)])


func _left(line: String, end: String, thing: String) -> void:
	var v: LivingValley = p.v
	var mk: Dictionary = ((StoryEngine.line(line)["endings"] as Dictionary).get(end, {}) as Dictionary).get("mark", {})
	var at := ValleyStories.anchor_pos(String(mk.get("at", "green"))) + Vector3(float(mk["off"][0]), 0.0, float(mk["off"][1])) if not mk.is_empty() else Vector3.ZERO
	var saw: String = await p._look_at(at, String(mk.get("prompt", "?")))
	var words := ""
	for t: Dictionary in ValleyTownSights.things(v):
		if String(t["id"]) == thing:
			words = await p._look_at(t["pos"], TownSights.say(String(t["row"]["prompt"]), TownSights.args_of(v.session, v.local_slot)).trim_prefix("[@interact] "))
	var gone := not ValleyTownSights.things(v).any(func(t: Dictionary) -> bool: return String(t["id"]) == "timber")
	var kit := TownSights.kit_row(String(TownSights.record(v.session, v.local_slot)["kit"]))
	var said := ""
	for t: Dictionary in kit["things"]:
		if String(t["id"]) == thing:
			said = TownSights.say(((t["story"] as Dictionary)["said"] as Dictionary).get(end, []), TownSights.args_of(v.session, v.local_slot))
	u.check(saw != "" and said != "" and words.contains(said.left(30)) and gone, "OS03 it is to be seen in the town, and the square says how it ended", [saw.left(160), words.left(200), gone])


## The morning after: slept through, told, found by its pin, heard on a card, and then nobody asks again.
func _morning(line: String, title: String, end: String) -> void:
	var v: LivingValley = p.v
	await p.close_all()
	var e := StoryEngine.of(v.session)
	for _n in 2:
		if p.day() <= int(e.run_of(v.local_slot, line)["ended"]):
			await p.sleep_flagon("(to the morning after)")
			await p.close_all()
	e = StoryEngine.of(v.session)
	var run := e.run_of(v.local_slot, line)
	await p.idle(3.0)
	var waits := String(run.get("morning", ""))
	var want := e.fmt(v.local_slot, run, String(StoryEngine.after_of(run, "morning").get("body", "?")))
	var said: String = await p._hear_after_now(title)
	await p.close_all()
	await p.idle(2.0)
	var again: String = await p._hear_after_now(title)
	u.check(waits == "waiting" and p.day() == int(run["ended"]) + 1 and said.replace("\n", " ").contains(want.left(60)) and String(run.get("morning", "")) == "met" and again == "",
		"OS10 the day after somebody comes because of it", [end, waits, p.day(), run["ended"], want.left(120), said.left(300), again.left(80)])


func _spoken(line: String, run: Dictionary) -> void:
	var v: LivingValley = p.v
	var e := StoryEngine.of(v.session)
	var today := e.day
	e.day = int(run["ended"]) + 1
	var town := e.town_line(v.local_slot, ValleyStories.snapshot(v.session))
	var a := e.abroad_line(v.local_slot, "216172782113783901")
	var b := e.abroad_line(v.local_slot, "216172782113783902")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(e.to_dict(v.local_slot)))
	e.from_dict(v.local_slot, kept)
	var again := e.abroad_line(v.local_slot, "216172782113783901")
	var third := e.abroad_line(v.local_slot, "216172782113783903")
	e.day = today
	u.check(String(town.get("line", "")) == line and a != "" and b != "" and a != b and again == "" and third != "" and not (a + b + third).contains("{"),
		"OS04 the town speaks of it, and each other place once", [town.get("text", ""), a, b, again])


## OS05, OS06 on engines of their own: nothing of the played world is touched.
func _alone(line: String) -> void:
	var v: LivingValley = p.v
	var snap := ValleyStories.snapshot(v.session)
	var at := func(e: StoryEngine, d: int) -> void:
		var s := snap.duplicate()
		s["day"] = int(snap["day"]) + d
		s["tick"] = int(snap["tick"]) + d * 1440
		e.advance(s)
	var a := StoryEngine.new()
	a.join(0)
	at.call(a, 0)
	var first := String(a.run_of(0, line).get("state", ""))
	for d in range(1, 5):
		at.call(a, d)
	var b := StoryEngine.new()
	b.join(0)
	at.call(b, 0)
	b.choose(0, line, "no", {})
	at.call(b, 4)
	u.check(first == "lead" and String(a.run_of(0, line).get("ending", "")) == "alone" and String(b.run_of(0, line).get("state", "")) == "refused",
		"OS05 left alone it ends without him, refused it is over", [first, a.run_of(0, line).get("ending", ""), b.run_of(0, line).get("state", "")])
	var other := snap.duplicate(true)
	for r: Dictionary in other["realms"]:
		if int(r["id"]) == int(snap["realm"]):
			r["government"] = "free_city"
	other["hungry"] = false
	var def := StoryEngine.line(line)
	var own := StoryEngine.line_ids().filter(func(l: String) -> bool: return StoryEngine.beside(l) and StoryEngine.requires_met(snap, StoryEngine.line(l)))
	u.check(own == [line] and not StoryEngine.requires_met(other, def) and not StoryEngine.requires_met(snap, StoryEngine.line("halls")),
		"OS06 PLANTED: under another rule it is not there, and this world has this one alone", [own, StoryEngine._rule_of(other, int(snap["realm"]))])


## The world this run is of (test_own_story_frontier.gd says another).
func _world() -> String:
	return "old_empire"
