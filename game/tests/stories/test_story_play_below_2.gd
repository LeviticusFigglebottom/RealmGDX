extends "res://tests/stories/test_story_play_below.gd"
## Cloud MQ play: the second way through "The Thing Below" (seam), for the CI's list, which passes no arguments.
##   godot --headless --path game --script res://tests/stories/test_story_play_below_2.gd   (exit = failures)


func _init() -> void:
	super()
	path = "seam"
