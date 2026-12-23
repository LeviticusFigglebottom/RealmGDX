extends "res://tests/stories/story_play_line.gd"
## Cloud MQ play: "The Wild": he follows the stag, spares the wolves, and brings the woodfolk's rules to the green.
##   godot --headless --path game --script res://tests/stories/test_story_play_wild.gd   (exit = failures; checks P0 to P7: story_play_line.gd)


func _init() -> void:
	line_id = "wild"
	want = ["talk", "show", "follow", "spare", "pay", "make", "dig", "terms", "covenant", "rules"]
	avoid = ["no", "later", "story:leave", "close", "go"]
	endings = ["covenant"]
