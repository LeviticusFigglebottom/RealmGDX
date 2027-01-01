extends "res://actors/player/tests/test_work_free.gd"
## The rows WF3 of test_work_free.gd (read its head) in one dungeon, a barrow, at the size the game builds it: all three in one run
## (test_work_free_dungeons.gd) take longer than a test may.
## godot --headless --fixed-fps 60 --path game --script res://actors/player/tests/test_work_free_barrow.gd


func _rows() -> void:
	await _dungeons([["barrow", 2]])
