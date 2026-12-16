extends "res://tests/ws9/ws9_census_case.gd"
## WS9 census of the dungeon scene (res://scenes/dungeon/dungeon.tscn), headless: a PROXY for its draw calls that locks in the reduction
## (see ws9_census_case.gd). The windowed perf_budget is the gate (docs/slice/ws9/README.md, "Owed to the PC").
##   godot --headless --path game --script res://tests/ws9/test_ws9_census_dungeon.gd


func _case() -> void:
	scene_id = "dungeon"
	scene_path = "res://scenes/dungeon/dungeon.tscn"
	waypost_scene_id = "dungeon"
	focus_path = "RealmTravelWaypost3D"
	budgets = {}
