extends "res://tests/ui/test_keys_come_back.gd"
## test_keys_come_back in the open valley (its rows are told there).
##   godot --headless --path game --script res://tests/ui/test_keys_come_back_valley.gd


func _initialize() -> void:
	where = "valley"
	super()
