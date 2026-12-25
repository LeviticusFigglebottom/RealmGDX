extends "res://tests/townlife/test_town_crisis_matters.gd"
## Cloud CT: CM4 and CM8 of test_town_crisis_matters, a journey of its own: the fire's matter is taken up, saved and loaded, the
## town is rebuilt before the second person is seen, and that person says it is over.
##   godot --headless --path game --script res://tests/townlife/test_town_crisis_over.gd   (full profile)


func _run() -> void:
	part = "over"
	await super._run()
