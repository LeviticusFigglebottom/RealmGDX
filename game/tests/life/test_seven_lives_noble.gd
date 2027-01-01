extends "res://tests/life/test_seven_lives_by_keys.gd"
## The noble's first hour by keys alone; what is asked stands in test_seven_lives_by_keys.gd.
##   godot --headless --fixed-fps 60 --path game --script res://tests/life/test_seven_lives_noble.gd


func _initialize() -> void:
	life = "noble"
	super()
