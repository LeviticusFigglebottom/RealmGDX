extends "res://tests/ws9/ws9_census_case.gd"
## WS9 census of the hamlet scene (res://scenes/hamlet/hamlet_demo.tscn), headless: a PROXY for its draw calls that locks in the reduction
## (see ws9_census_case.gd). The windowed perf_budget is the gate (docs/slice/ws9/README.md, "Owed to the PC").
##   godot --headless --path game --script res://tests/ws9/test_ws9_census_hamlet.gd


func _case() -> void:
	scene_id = "hamlet"
	scene_path = "res://scenes/hamlet/hamlet_demo.tscn"
	waypost_scene_id = "hamlet"
	focus_path = "RealmTravelWaypost3D"
	budgets = {}
