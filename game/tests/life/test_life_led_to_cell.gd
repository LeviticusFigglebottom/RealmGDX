extends "res://tests/life/test_life_sentence.gd"
## The way to the lock-up alone (LS1a, LS1, LS7, LS1b, LS1c of test_life_sentence): one part, cheap enough to repeat. In one of six
## runs the held thief vanished at the door and was at home in the same second. Not in the CI list: the whole suite is.
##   godot --headless --path game --script res://tests/life/test_life_led_to_cell.gd


func _init() -> void:
	only_the_way = true
