extends "res://tests/ui/test_world_key_receivers.gd"
## Every default key and pad route below ground (the barrow under the valley) reaches its own action. See test_world_key_receivers.gd for what is checked.
##   godot --headless --path game --script res://tests/ui/test_world_key_receivers_below.gd   (exit = failures; ~5 min)


func _init() -> void:
	where = "dungeon"
	ValleyHUD.planted_fight_again = true      # with foes about the same refusal is said once a fight; each press is looked at here
