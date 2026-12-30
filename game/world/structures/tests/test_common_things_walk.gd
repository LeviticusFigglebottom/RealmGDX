extends "res://world/structures/tests/test_quarter_things_walk.gd"
## The player's own body at the things of the common ground, as test_quarter_things_walk has it at the quarters' things.
## godot --headless --fixed-fps 60 --path game --script res://world/structures/tests/test_common_things_walk.gd [-- only=old_steps] [seeds=101,202]

const Commons := preload("res://world/structures/tests/test_common_things.gd")


func _measure() -> Object:
	return Commons.new()
