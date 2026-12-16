extends "res://tests/ws9/ws9_census_case.gd"
## WS9 census of the dungeon scene (res://scenes/dungeon/dungeon.tscn), headless: a PROXY for its draw calls that locks in the reduction
## (see ws9_census_case.gd). The windowed perf_budget is the gate (docs/slice/ws9/README.md, "Owed to the PC").
##   godot --headless --path game --script res://tests/ws9/test_ws9_census_dungeon.gd


func _case() -> void:
	scene_id = "dungeon"
	scene_path = "res://scenes/dungeon/dungeon.tscn"
	waypost_scene_id = "dungeon"
	focus_path = "RealmTravelWaypost3D"
	budgets = {
		# before WS9 (799aa17): estimate 3172, surfaces 1025, shadow surfaces 841, geometry 913, materials 128
		"estimate_start_view": 950, "estimate_worst_heading": 970, "mesh_surfaces": 640, "shadow_surfaces": 435,
		"geometry": 620, "materials": 65, "unmerged_box_leaves": 112, "min_baked_parts": 340,
		"RealmTravelWaypost3D.mesh_surfaces": 9, "RealmTravelWaypost3D.shadow_surfaces": 1, "min_RealmTravelWaypost3D.baked_parts": 70,
	}
