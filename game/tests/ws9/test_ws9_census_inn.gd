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
		# WS9 (b28b0e7): estimate 1233 / worst 1233; WS9b: 256 / 259, in play 154 / 286 (docs/slice/ws9b/README.md)
		# P1 declutter: no waypost in the inn, so its 70 baked parts and its focus keys are gone.
		"estimate_start_view": 282, "estimate_worst_heading": 285, "estimate_in_play": 170, "estimate_in_play_worst": 315,
		"mesh_surfaces": 153, "shadow_surfaces": 96, "geometry": 161, "materials": 15, "unmerged_box_leaves": 5, "min_baked_parts": 200,
	}


## In play: the middle of the taproom floor (between the hearth wall and the bar), standing, facing the hearth.
func _in_play_eye(s: Node) -> Array:
	var mid := Vector3(float(DungeonInn.LO.x + DungeonInn.BAR_X0) * 0.5, float(DungeonInn.FY), float(DungeonInn.HEARTH_Z))
	var p: Vector3 = s.call(&"vpos", mid)
	return [p + Vector3(0, 1.6, 0), -PI * 0.5]
