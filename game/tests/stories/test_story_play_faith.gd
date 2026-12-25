extends "res://tests/stories/story_play_line.gd"
## Cloud MQ play: "The Faith": he watches the basket, sits up with the doubter, and tells the hungry the truth about the cart (or, with nothing
## seen on the path, lets the old priest take the saint in).
##   godot --headless --path game --script res://tests/stories/test_story_play_faith.gd   (exit = failures; checks P0 to P7: story_play_line.gd)


func _init() -> void:
	line_id = "faith"
	want = ["go", "watch", "soup", "write", "trick", "count", "cart", "stand", "truth", "absorb"]
	avoid = ["no", "later", "wait", "leave", "chains", "story:leave", "close"]
	endings = ["fraud", "absorbed"]
