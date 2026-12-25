extends "res://tests/wild/test_wild_evenings_journey.gd"
## Cloud Y (EJ): two more worlds of test_wild_evenings_journey.gd, the same checks.
##
## Run: godot --headless --path game --script res://tests/wild/test_wild_evenings_journey_2.gd


func _worlds() -> Array:
	return ["free_cities", "shattered_provinces"]
