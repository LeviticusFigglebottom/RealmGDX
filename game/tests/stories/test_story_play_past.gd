extends SceneTree
## Cloud MQ play, PP: "What You Left Behind" (data/stories/lines/past.json) played as a first-timer plays it, from
## New Journey to an ending, by keys and clicks only. New Journey by its buttons with every default ("A Guided
## Beginning", seed typed), the opening card answered by a key; every target chosen from what is on screen (the goal
## line, the map's pins); walking by held keys with the camera turned (no teleport, no stepping); E through
## Input.parse_input_event; a card's buttons pressed; time passed by sleeping at the Flagon (E on its forecourt); one
## quick save and load (F5, F9) in the middle. The guided road stays on: the story is walked beside it.
## The player hears his old life out: listens, asks for time, tells the reeve the truth, thanks the elder, forgives,
## talks the collector down (or stands with the elder), and names or buries the past.
##   PP0  New Journey by its buttons reaches the valley
##   PP1  the first lead is found by its pin and the HUD prompt names its person; he listens (the journal: Active)
##   PP2  he goes through the meetings in town and out to the bridge (green, hall, cottage, Flagon, bridge)
##   PP3  the line ends in one of its endings; the journal is Settled with it
##   PP4  every meeting was found from the screen: no moment without a pin and a person's word
##   PP5  the save and load in the middle kept the line
##   PP6  0 SCRIPT ERROR
##   godot --headless --path game --script res://tests/stories/test_story_play_past.gd   (exit = failures)
##   --planted: the wayfinding is switched off (ValleyStories.planted_no_way): PP1 and PP4 must fail

const SP := preload("res://tests/stories/story_play_lib.gd")
const WANT := ["listen", "time", "truth", "pilgrim", "thank", "forgive", "talk", "say", "stand", "back", "gone", "follow"]
const AVOID := ["refuse", "wait", "pay", "pay_full", "fight", "again", "hand_over", "cast_out", "bribe", "lie", "story:leave", "close", "cost", "through", "go"]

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
	var p := SP.new(self, "past")
	var ok := await p.boot(11, "")
	_gate("PP0", ok, "New Journey by its buttons (every default) reaches the valley")
	if not ok:
		_end(p)
		return
	var r := await p.play_line("past", "What You Left Behind", WANT, AVOID, 60, 2)
	var e := StoryEngine.of(p.v.session)
	var run: Dictionary = e.run_of(p.v.local_slot, "past")
	var hist: Array = run.get("history", [])
	var stages: Array = hist.map(func(h: Array) -> String: return "%s:%s" % [String(h[1]), String(h[2])])
	print("  past history: " + str(stages))
	_gate("PP1", stages.has("s1:listen"), "the first lead found from the screen; he listens", str(stages))
	var met := {}
	for h: Array in hist:
		met[String(((StoryEngine.line("past").get("stages", {}) as Dictionary).get(String(h[1]), {}) as Dictionary).get("at", ""))] = true
	_gate("PP2", met.has("green") and met.has("hall") and met.has("cottage") and met.has("bridge"), "the meetings in town and out at the bridge", str(met.keys()))
	_gate("PP3", String(run.get("state", "")) == "done" and p.journal_state("past") == "completed",
		"the line ends in one of its endings and the journal settles it", "ending=%s journal=%s" % [String(run.get("ending", "")), p.journal_state("past")])
	var lost_due: Array = p.lost.filter(func(x: Dictionary) -> bool: return bool(x["due"]) and not String(x["missing"]).contains("goal line does not name"))
	_gate("PP4", lost_due.is_empty(), "every meeting found from the screen (a pin and a person's word)", str(p.lost))
	_gate("PP5", bool(r.get("saved", false)), "a quick save and load (F5, F9) in the middle of the line, and the line went on", str(r))
	_gate("PP6", p.trap.count == 0, "0 SCRIPT ERROR", str(p.trap.lines))
	print("  PLAYED past: ending %s; %s; steps %d; in-game days %d; keys %s; wall %.0f s" % [String(run.get("ending", "")), str(r), p.steps, p.day() - 1,
		str(p.keys_used), (Time.get_ticks_msec() - wall) / 1000.0])
	_end(p)


func _end(p: Variant) -> void:
	if p != null:
		await p.finish()
	print("STORY PLAY PAST: %d checks, %d failed" % [checks, fails])
	quit(fails)
