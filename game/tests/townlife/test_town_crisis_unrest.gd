extends "res://tests/townlife/test_town_crisis_matters.gd"
## Cloud CT: test_town_crisis_matters with the crisis nobody writes in: what the Chronicle of the Shattered Provinces has
## in one of the towns on the day the journey begins (war on CRISIS_SEED; it was unrest in Elorven before that realm opened on a war). By player commands from the telling to the end.
##   godot --headless --path game --script res://tests/townlife/test_town_crisis_unrest.gd   (full profile)


func _run() -> void:
	part = "unrest"
	await super._run()
