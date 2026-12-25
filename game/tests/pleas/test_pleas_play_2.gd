extends "res://tests/pleas/test_pleas_play.gd"
## Cloud MQ: the second play of what people ask of him, another seed, the harder ways (test_pleas_play.gd).
##   godot --headless --path game --script res://tests/pleas/test_pleas_play_2.gd   (exit = failures)


func _which() -> int:
	return 1


## Before he has spoken with anybody: this one may end with the first of them.
func _save_from() -> int:
	return 0
