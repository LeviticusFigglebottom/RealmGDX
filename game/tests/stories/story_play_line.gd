extends SceneTree
## Cloud MQ play, PL: one great line played as a player plays it, from New Journey to an ending and to its echo a week
## later, by keys and clicks only (story_play_lib.gd: every target is read off the screen, walking by held keys, E, the
## cards' buttons pressed). Asked for at the Flagon: he walks in, asks Marta "Anyone need a hand?", and says no to the
## other stories' leads on their cards until this line's lead is told. Autosaves stay on, as they are by default.
## Not run by itself: test_story_play_<line>.gd extends it and says what he wants.
##   P0  New Journey by its buttons reaches the valley
##   P1  the line's lead is asked for at the Flagon, found by its pin; he takes it up
##   P2  the line ends in the ending wanted (or one of those the dice may give); the journal settles it
##   P3  every meeting was found from the screen: no moment without a pin and a person's word
##   P4  the save and load in the middle kept the line
##   P5  a week later what the ending did to the world is there (world_check)
##   P6  a week later one of the cast is found by the pin and has a word about it
##   P7  0 SCRIPT ERROR

const SP := preload("res://tests/stories/story_play_lib.gd")

var line_id := ""
var experience := ""
var seed_val := 11
var want: Array = []
var avoid: Array = []
var endings: Array = []
var checks := 0
var fails := 0


## [ok, words]: what the ending should have left in the world.
func world_check(_p: Object, _run_v: Dictionary) -> Array:
	return [true, ""]


## Before the first meeting (what the world is now, for world_check).
func world_before(_p: Object) -> void:
	pass


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_play.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + str(detail).left(900) + "]") if str(detail) != "" else ""])


func _play() -> void:
	var wall := Time.get_ticks_msec()
	var p := SP.new(self, line_id)
	var ok := await p.boot(seed_val, experience)
	_gate("P0", ok, "New Journey by its buttons reaches the valley")
	if not ok:
		await _end(p)
		return
	world_before(p)
	var title := String(StoryEngine.line(line_id).get("title", ""))
	var r := await p.play_line(line_id, title, want, avoid, 90, 3, 8)
	var e := StoryEngine.of(p.v.session)
	var run: Dictionary = e.run_of(p.v.local_slot, line_id)
	var stages: Array = (run.get("history", []) as Array).map(func(h: Array) -> String: return "%s:%s" % [String(h[1]), String(h[2])])
	print("  %s history: %s" % [line_id, str(stages)])
	_gate("P1", not stages.is_empty() and int(r.get("asks", 0)) >= 1, "asked for at the Flagon, the lead found by its pin and taken up", "asks %d; %s" % [int(r.get("asks", 0)), str(stages)])
	_gate("P2", String(run.get("ending", "")) in endings and p.journal_state(line_id) == "completed", "the line ends as it was played, and the journal settles it",
		"ending=%s (of %s) journal=%s" % [String(run.get("ending", "")), str(endings), p.journal_state(line_id)])
	var lost_due: Array = p.lost.filter(func(x: Dictionary) -> bool: return bool(x["due"]) and not String(x["missing"]).contains("goal line does not name"))
	_gate("P3", lost_due.is_empty(), "every meeting found from the screen", str(lost_due))
	_gate("P4", bool(r.get("saved", false)), "a quick save and load (F5, F9) in the middle, and the line went on", str(r))
	var vs: ValleyStories = ValleyLife.of(p.v).provider(ValleyStories.NAME)
	print("  effects: %s; seat %s" % [str(vs.applied.slice(-14).map(func(x: Dictionary) -> String: return "%s%s" % [x["do"], "" if bool(x["ok"]) else "(refused)"])), str(vs.last_seat)])
	var said := await p.hear_after(title)
	e = StoryEngine.of(p.v.session)
	run = e.run_of(p.v.local_slot, line_id)
	var w := world_check(p, run)
	_gate("P5", bool(w[0]), "a week later the ending is in the world", w[1])
	_gate("P6", said != "", "a week later somebody has a word about it", said)
	_gate("P7", p.trap.count == 0, "0 SCRIPT ERROR", str(p.trap.lines))
	print("  PLAYED %s: ending %s; %s; steps %d; in-game days %d; keys %s; wall %.0f s; static %.0f MB" % [line_id, String(run.get("ending", "")), str(r), p.steps, p.day() - 1,
		str(p.keys_used), (Time.get_ticks_msec() - wall) / 1000.0, OS.get_static_memory_usage() / 1048576.0])
	await _end(p)


func _end(p: Variant) -> void:
	if p != null:
		await p.finish()
	print("STORY PLAY %s: %d checks, %d failed" % [line_id.to_upper(), checks, fails])
	quit(fails)
