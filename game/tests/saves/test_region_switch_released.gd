extends "res://tests/saves/test_region_switch.gd"
## The released journeys' half of test_region_switch.gd: each stays in its old valley, saved by today's game and opened again.
##   godot --headless --path game --script res://tests/saves/test_region_switch_released.gd [-- plant=all]


func _initialize() -> void:
	part_released = true
	super()
