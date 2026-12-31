extends "res://tests/playtest3/test_first_evening_hall.gd"
## The first evening with the pointer alone on every page: the arrival's card, Marta's talk, the journal's card, the bar's card, the key, goodbye.
## He walks by W and says E, which no pointer can. Each click must find its own button under it (rows MOUSE).
##   godot --headless --path game --script res://tests/playtest3/test_evening_by_mouse.gd [-- shots=<dir>]


func _go() -> void:
	mouse = true
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(1600, 900)             # (a window without a screen is two by two, and nothing in it can be hit)
	await super()
