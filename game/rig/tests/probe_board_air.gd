extends "res://rig/tests/test_board_air.gd"
## The numbers of test_board_air, all of them (FAIL lines, or they do not come back from the runners).
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/probe_board_air.gd


func _told(what: String) -> void:
	print("  [FAIL] " + what)
