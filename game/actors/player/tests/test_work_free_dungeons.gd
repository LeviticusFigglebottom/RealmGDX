extends "res://actors/player/tests/test_work_free.gd"
## The rows WF3 of test_work_free.gd (read its head) in three dungeons at the size the game builds them.
## godot --headless --fixed-fps 60 --path game --script res://actors/player/tests/test_work_free_dungeons.gd


func _rows() -> void:
	await _dungeons()
