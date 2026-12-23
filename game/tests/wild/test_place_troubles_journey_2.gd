extends "res://tests/wild/test_place_troubles_journey.gd"
## Cloud Y (G128): the trouble found on coming into a town, lived to its end: CM2 to CM7, ET6, ET7 of test_place_troubles_journey.
## Run: godot --headless --path game --script res://tests/wild/test_place_troubles_journey_2.gd   (full profile; keep 5 GB free)


func _run() -> void:
	whole = true
	await super._run()
