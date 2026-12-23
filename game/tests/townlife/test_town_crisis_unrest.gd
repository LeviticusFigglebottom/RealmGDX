extends "res://tests/townlife/test_town_crisis_matters.gd"
## Cloud CT: test_town_crisis_matters with the crisis nobody writes in: unrest, which the Chronicle of the Shattered Provinces has
## in Elorven on the day the journey begins. By player commands from the telling to the end.
##   godot --headless --path game --script res://tests/townlife/test_town_crisis_unrest.gd   (full profile)


func _run() -> void:
	part = "unrest"
	await super._run()
