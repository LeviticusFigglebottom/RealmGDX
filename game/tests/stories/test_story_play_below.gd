extends "res://tests/stories/story_play_line.gd"
## Cloud MQ play: "The Thing Below", two ways through (checks P0 to P11: story_play_line.gd).
##   sealed: he hears all four tellers, goes down by night, and shuts it in again with the elder inside
##   seam: he hears them out for the silver's sake, follows the breathing, and breaks the seam open for the miner
##   godot --headless --path game --script res://tests/stories/test_story_play_below.gd [-- path=<name>]   (exit = failures)


func _init() -> void:
	line_id = "below"
	paths = {
		"sealed": {"want": ["listen", "dig", "who", "deal", "down", "read", "follow", "toll", "back", "go", "seal"],
			"avoid": ["no", "later", "wait", "skip", "board", "story:leave", "close", "leave"], "endings": ["sealed"]},
		"seam": {"want": ["listen", "drink", "who", "deal", "down", "breath", "toll", "seam"],
			"avoid": ["no", "later", "wait", "skip", "board", "story:leave", "close", "leave"], "endings": ["opened"]},
	}


func world_check(p: Object, run: Dictionary) -> Array:
	var elder: Dictionary = (run.get("cast", {}) as Dictionary).get("elder", {})
	var alive := StoryCast.alive(ValleyStories.snapshot(p.v.session), int(elder.get("ref", 0)))
	return [String(elder.get("kind", "")) != "person" or alive == (path != "sealed"), "%s (%s) alive %s" % [elder.get("name", ""), elder.get("kind", ""), str(alive)]]
