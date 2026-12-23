extends "res://tests/townlife/test_town_crisis_matters.gd"
## Cloud CT: CM8 of test_town_crisis_matters, a journey of its own: the fire's matter is taken up, the town is rebuilt before
## the second person is seen, and that person says it is over.
##   godot --headless --path game --script res://tests/townlife/test_town_crisis_over.gd   (full profile, about 8 min)


func _run() -> void:
	halfway = true
	await super._run()
