extends "res://tests/ws9/ws9_census_case.gd"
## WS9 census of the inn scene (res://scenes/inn/inn_evening.tscn), headless: a PROXY for its draw calls that locks in the reduction
## (see ws9_census_case.gd). The windowed perf_budget is the gate (docs/slice/ws9/README.md, "Owed to the PC").
##   godot --headless --path game --script res://tests/ws9/test_ws9_census_inn.gd


func _case() -> void:
	scene_id = "inn"
	scene_path = "res://scenes/inn/inn_evening.tscn"
	# P1 declutter (owner playtest 12-16): the launcher mounts no waypost in the inn (travel from it is by its door).
	waypost_scene_id = ""
	budgets = {
		# before WS9 (799aa17): estimate 3007, surfaces 861, shadow surfaces 707, geometry 727, materials 81
		"estimate_start_view": 1360, "estimate_worst_heading": 1360, "mesh_surfaces": 520, "shadow_surfaces": 352,
		"geometry": 470, "materials": 15, "unmerged_box_leaves": 10, "min_baked_parts": 200,
	}
