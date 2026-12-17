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
		# WS9 (b28b0e7): estimate 859 / worst 877; WS9b: 272 / 272, in play 246 / 246 (docs/slice/ws9b/README.md)
		"estimate_start_view": 299, "estimate_worst_heading": 299, "estimate_in_play": 271, "estimate_in_play_worst": 271,
		"mesh_surfaces": 265, "shadow_surfaces": 151, "geometry": 273, "materials": 65, "unmerged_box_leaves": 55, "min_baked_parts": 400,
		"RealmTravelWaypost3D.mesh_surfaces": 9, "RealmTravelWaypost3D.shadow_surfaces": 1, "min_RealmTravelWaypost3D.baked_parts": 70,
	}


## In play: the great hall under the daylight shaft (where its fights happen), standing, looking along the hall.
func _in_play_eye(s: Node) -> Array:
	var cfg: Object = s.call(&"_ensure_scene_config")
	var b: Object = s.get("builder")
	var sh: Vector3i = (b.get("anchors") as Dictionary).get("shaft", Vector3i(cfg.get("shaft_target").x, cfg.get("floor_y"), cfg.get("shaft_target").y))
	var p: Vector3 = s.call(&"vpos", Vector3(float(sh.x) + 0.5, float(cfg.get("floor_y")), float(sh.z) + 0.5))
	return [p + Vector3(0, 1.6, 0), 0.0]
