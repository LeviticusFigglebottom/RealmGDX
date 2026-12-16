extends "res://tests/ws9/ws9_census_case.gd"
## WS9 census of the inn scene (res://scenes/inn/inn_evening.tscn), headless: a PROXY for its draw calls that locks in the reduction
## (see ws9_census_case.gd). The windowed perf_budget is the gate (docs/slice/ws9/README.md, "Owed to the PC").
##   godot --headless --path game --script res://tests/ws9/test_ws9_census_inn.gd


func _case() -> void:
	scene_id = "inn"
	scene_path = "res://scenes/inn/inn_evening.tscn"
	waypost_scene_id = "inn"
	focus_path = "RealmTravelWaypost3D"
	budgets = {
		# before WS9 (799aa17): estimate 3007, surfaces 861, shadow surfaces 707, geometry 727, materials 81
		"estimate_start_view": 1360, "estimate_worst_heading": 1360, "mesh_surfaces": 520, "shadow_surfaces": 352,
		"geometry": 470, "materials": 15, "unmerged_box_leaves": 10, "min_baked_parts": 275,
		"RealmTravelWaypost3D.mesh_surfaces": 9, "RealmTravelWaypost3D.shadow_surfaces": 1, "min_RealmTravelWaypost3D.baked_parts": 70,
	}


## In play: the middle of the taproom floor (between the hearth wall and the bar), standing, facing the hearth.
func _in_play_eye(s: Node) -> Array:
	var mid := Vector3(float(DungeonInn.LO.x + DungeonInn.BAR_X0) * 0.5, float(DungeonInn.FY), float(DungeonInn.HEARTH_Z))
	var p: Vector3 = s.call(&"vpos", mid)
	return [p + Vector3(0, 1.6, 0), -PI * 0.5]
