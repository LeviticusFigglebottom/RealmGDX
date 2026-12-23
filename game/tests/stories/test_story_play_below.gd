extends "res://tests/stories/story_play_line.gd"
## Cloud MQ play: "The Thing Below": he hears all four tellers, goes down by night, and shuts it in again with the elder inside.
##   godot --headless --path game --script res://tests/stories/test_story_play_below.gd   (exit = failures; checks P0 to P7: story_play_line.gd)


func _init() -> void:
	line_id = "below"
	want = ["listen", "dig", "who", "deal", "down", "read", "follow", "toll", "back", "go", "seal"]
	avoid = ["no", "later", "wait", "skip", "board", "story:leave", "close", "leave"]
	endings = ["sealed"]


func world_check(p: Object, run: Dictionary) -> Array:
	var elder: Dictionary = (run.get("cast", {}) as Dictionary).get("elder", {})
	var alive := StoryCast.alive(ValleyStories.snapshot(p.v.session), int(elder.get("ref", 0)))
	return [String(elder.get("kind", "")) != "person" or not alive, "%s (%s) alive %s" % [elder.get("name", ""), elder.get("kind", ""), str(alive)]]
