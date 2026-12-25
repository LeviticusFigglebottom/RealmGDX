extends "res://tests/stories/story_play_line.gd"
## Cloud MQ play: "The Faith", two ways through (checks P0 to P11: story_play_line.gd).
##   truth: he watches the basket, sits up with the doubter, and tells the hungry the truth about the cart (or, with nothing seen on the path, lets the old priest take the saint in)
##   doors: he carries the saint's bread, stands at the front, and breaks the granary's door
##   godot --headless --path game --script res://tests/stories/test_story_play_faith.gd [-- path=<name>]   (exit = failures)


func _init() -> void:
	line_id = "faith"
	paths = {
		"truth": {"want": ["go", "watch", "soup", "write", "trick", "count", "cart", "stand", "truth", "absorb"],
			"avoid": ["no", "later", "wait", "leave", "chains", "story:leave", "close"], "endings": ["fraud", "absorbed"]},
		"doors": {"want": ["go", "carry", "side", "boy", "watch", "believe", "keep", "count", "stand", "doors"],
			"avoid": ["no", "later", "wait", "leave", "chains", "story:leave", "close"], "endings": ["opened"]},
	}
