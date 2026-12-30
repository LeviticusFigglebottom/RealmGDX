extends "res://tests/stories/test_story_play_guilds.gd"
## Cloud MQ play: the second way through "The Guilds and the Knife" (knife), for the CI's list, which passes no arguments.
##   godot --headless --path game --script res://tests/stories/test_story_play_guilds_2.gd   (exit = failures)


func _init() -> void:
	super()
	path = "knife"
