extends "res://tests/stories/story_play_line.gd"
## Cloud MQ play: "What You Left Behind", two ways through (checks P0 to P11: story_play_line.gd).
##   named: he listens, asks for time, tells the reeve the truth, forgives, talks the collector down, and says both names (or answers for them)
##   handover: he lies to the reeve, and walks his old friend over the bridge to the collector
##   godot --headless --path game --script res://tests/stories/test_story_play_past.gd [-- path=<name>]   (exit = failures)


func _init() -> void:
	line_id = "past"
	asked = false
	save_after = 2
	paths = {
		"named": {"want": ["listen", "time", "leave", "truth", "pilgrim", "thank", "forgive", "talk", "say", "both", "stand", "back", "gone", "follow"],
			"avoid": ["refuse", "wait", "pay", "pay_full", "fight", "again", "hand_over", "cast_out", "down", "bribe", "lie", "story:leave", "close", "cost", "through", "go"], "endings": ["named", "answered", "gone"]},
		"handover": {"want": ["listen", "time", "scrub", "lie", "thank", "hand_over", "through"],
			"avoid": ["refuse", "wait", "pay", "pay_full", "fight", "again", "relent", "bribe", "story:leave", "close"], "endings": ["betrayed"]},
	}


func path_checks(_stages: Array) -> Array:
	var met := {}
	for x: String in _stages:
		met[String(((StoryEngine.line("past").get("stages", {}) as Dictionary).get(x.get_slice(":", 0), {}) as Dictionary).get("at", ""))] = true
	var days: Array = (last_run.get("history", []) as Array).map(func(h: Array) -> int: return int(h[0]))
	var span := int(days.max()) - int(days.min()) if not days.is_empty() else 0
	# The days its own meetings let pass on this way; handing the friend over is the shortest (three, without the two at the bridge).
	var want := 0
	for x: String in _stages:
		want += int(((StoryEngine.line("past").get("stages", {}) as Dictionary).get(x.get_slice(":", 0), {}) as Dictionary).get("wait_days", 0))
	return [["PP3", want >= 3 and span >= want, "it takes days, and he is left in peace on the first evening", "over %d days of %d: %s" % [span, want, str(days)]], ["PP2", met.has("green") and met.has("hall") and met.has("cottage") and met.has("bridge"), "the meetings in town and out at the bridge", met.keys()]]
