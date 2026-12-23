extends "res://tests/stories/test_story_play_faith.gd"
## Cloud MQ play: the second way through "The Faith" (doors), for the CI's list, which passes no arguments.
##   godot --headless --path game --script res://tests/stories/test_story_play_faith_2.gd   (exit = failures)


func _init() -> void:
	super()
	path = "doors"
