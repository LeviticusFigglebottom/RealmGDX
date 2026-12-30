extends "res://tests/stories/test_story_play_wild.gd"
## Cloud MQ play: the second way through "The Wild" (axe), for the CI's list, which passes no arguments.
##   godot --headless --path game --script res://tests/stories/test_story_play_wild_2.gd   (exit = failures)


func _init() -> void:
	super()
	path = "axe"
