extends "res://tests/ui/test_world_key_receivers.gd"
## Every default key and pad route in the saddle reaches its own action. See test_world_key_receivers.gd for what is checked.
##   godot --headless --path game --script res://tests/ui/test_world_key_receivers_saddle.gd   (exit = failures; ~5 min)


func _init() -> void:
	where = "saddle"
