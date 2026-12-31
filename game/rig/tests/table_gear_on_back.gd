extends "res://rig/tests/test_gear_on_back.gd"
## test_gear_on_back over every man and every state (about an hour).
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/table_gear_on_back.gd


func _initialize() -> void:
	_run.call_deferred()
