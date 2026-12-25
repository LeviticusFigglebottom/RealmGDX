extends "res://tests/stories/test_story_play_past.gd"
## Cloud MQ play: the second way through "What You Left Behind" (handover), for the CI's list, which passes no arguments.
##   godot --headless --path game --script res://tests/stories/test_story_play_past_2.gd   (exit = failures)


func _init() -> void:
	super()
	path = "handover"
