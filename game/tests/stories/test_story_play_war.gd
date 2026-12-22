extends SceneTree
## Cloud MQ play, PW: the war line (data/stories/lines/war.json) played as a player plays it, from New Journey to an
## ending, by keys and clicks only. New Journey by its buttons ("A Land at War", seed typed), the opening card answered
## by a key; every target chosen from what is on screen (the goal line, the map's pins); walking by held keys with
## the camera turned (no teleport, no stepping); E through Input.parse_input_event; a card's buttons pressed; time
## passed by sleeping at the Flagon (E on its forecourt); one quick save and load (F5, F9) in the middle.
## Before New Journey he switches "Autosave After Resting" off in Settings (by clicks): the line takes dozens of
## nights, and each autosave after a rest holds about a gigabyte more in this build (PLAY.md Open).
## The player wants the war: other stories' leads are turned down on their cards; with nothing on screen to follow he
## sleeps at the Flagon until a new lead is told (the first hour's quiet passes by the game's own sleep; asking the
## innkeeper is in the lib, ask_innkeeper, but walking to her takes him through the Flagon's door into the inn); at the yard he signs the roll,
## drills, marches, holds the line, and at a siege (outside their wall, or behind our granary) he sells the hour
## or the gate: he changes sides.
##   PW0  New Journey by its buttons reaches the valley
##   PW1  the war's lead is found by its pin and the HUD prompt names its person; he enlists (the journal: Active)
##   PW2  a siege stage is met (wall or siege)
##   PW3  he changes sides: the line ends "turncoat"; the journal is Settled with it
##   PW4  every meeting was found from the screen: no moment without a goal line, a pin and a person's word
##   PW5  the save and load in the middle kept the line
##   PW6  0 SCRIPT ERROR
##   godot --headless --path game --script res://tests/stories/test_story_play_war.gd   (exit = failures)
##   --planted: the wayfinding is switched off (ValleyStories.planted_no_way): PW4 must fail

const SP := preload("res://tests/stories/story_play_lib.gd")
const WANT := ["sign", "drill", "strip", "hold", "obey", "sell", "carry", "gate"]
const AVOID := ["run", "no", "later", "wreck", "yield", "storm", "story:leave", "close", "kit", "pay", "hire", "letter", "sally", "talk", "terms"]

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + str(detail).left(900) + "]") if str(detail) != "" else ""])


func _run() -> void:
	var planted := "--planted" in OS.get_cmdline_user_args() or "--planted" in OS.get_cmdline_args()
	ValleyStories.planted_no_way = planted
	var wall := Time.get_ticks_msec()
	var p := SP.new(self, "war")
	var ok := await p.boot(11, "war", KEY_1, false)   # Settings first: "Autosave After Resting" Off (PLAY.md Open)
	_gate("PW0", ok, "New Journey by its buttons ('A Land at War') reaches the valley")
	if not ok:
		_end(p)
		return
	var e := StoryEngine.of(p.v.session)
	# The war first: other leads come first (lowest priority); he says no to each on its card.
	var r := await p.play_line("war", "The War", WANT, AVOID, 90, 3, 0)
	e = StoryEngine.of(p.v.session)
	var run: Dictionary = e.run_of(p.v.local_slot, "war")
	var hist: Array = run.get("history", [])
	var stages: Array = hist.map(func(h: Array) -> String: return "%s:%s" % [String(h[1]), String(h[2])])
	print("  war history: " + str(stages))
	_gate("PW1", stages.has("muster:sign"), "the war's lead found from the screen; he signs the roll", str(stages))
	var siege := stages.any(func(x: String) -> bool: return x.begins_with("wall:") or x.begins_with("siege:"))
	_gate("PW2", siege, "a siege stage is met (outside their wall, or behind our granary)", str(stages))
	_gate("PW3", String(run.get("ending", "")) == "turncoat" and p.journal_state("war") == "completed",
		"he changes sides: the line ends 'turncoat' and the journal settles it", "ending=%s journal=%s" % [String(run.get("ending", "")), p.journal_state("war")])
	var lost_war: Array = p.lost.filter(func(x: Dictionary) -> bool: return bool(x["due"]))
	_gate("PW4", lost_war.is_empty(), "every meeting found from the screen (goal line, pin, a person's word)", str(p.lost))
	_gate("PW5", bool(r.get("saved", false)), "a quick save and load (F5, F9) in the middle of the line, and the line went on", str(r))
	_gate("PW6", p.trap.count == 0, "0 SCRIPT ERROR", str(p.trap.lines))
	print("  PLAYED war: %s; steps %d; in-game days %d; keys %s; wall %.0f s" % [str(r), p.steps, p.day() - 1, str(p.keys_used), (Time.get_ticks_msec() - wall) / 1000.0])
	_end(p)


func _end(p: Variant) -> void:
	if p != null:
		await p.finish()
	print("STORY PLAY WAR: %d checks, %d failed" % [checks, fails])
	quit(fails)
