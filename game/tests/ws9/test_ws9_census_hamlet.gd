extends "res://tests/ws9/ws9_census_case.gd"
## WS9 census of the hamlet scene (res://scenes/hamlet/hamlet_demo.tscn), headless: a PROXY for its draw calls that locks in the reduction
## (see ws9_census_case.gd). The windowed perf_budget is the gate (docs/slice/ws9/README.md, "Owed to the PC").
##   godot --headless --path game --script res://tests/ws9/test_ws9_census_hamlet.gd


func _case() -> void:
	scene_id = "hamlet"
	scene_path = "res://scenes/hamlet/hamlet_demo.tscn"
	waypost_scene_id = "hamlet"
	focus_path = "RealmTravelWaypost3D"
	budgets = {
		# before WS9 (799aa17): estimate 6998, surfaces 1723, shadow surfaces 1715, geometry 1039, materials 111
		"estimate_start_view": 970, "estimate_worst_heading": 1030, "mesh_surfaces": 240, "shadow_surfaces": 230,
		"geometry": 165, "materials": 10, "unmerged_box_leaves": 25, "min_baked_parts": 450,
		"RealmTravelWaypost3D.mesh_surfaces": 9, "RealmTravelWaypost3D.shadow_surfaces": 1, "min_RealmTravelWaypost3D.baked_parts": 70,
	}
