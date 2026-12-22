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
		# WS9 (b28b0e7): estimate 881 / worst 933; WS9b: 251 / 293, in play 205 / 270 (docs/slice/ws9b/README.md)
		"estimate_start_view": 276, "estimate_worst_heading": 322, "estimate_in_play": 226, "estimate_in_play_worst": 297,
		# min_baked_parts 450 -> 420 (cloud T ci2): measured 455 -> 428 since bfed5e86 (stations keep 4 m from the
		# travel post). The stations moved, so the fair's bunting poles stand closer and its garlands are shorter:
		# 30 segments of rope + two pennant boxes instead of 39 (27 parts), all still baked into the one bunting mesh.
		# Nothing escaped the baker (unmerged_box_leaves 3, surfaces and geometry unchanged); with the post rule
		# switched off the count is 455 again.
		"mesh_surfaces": 154, "shadow_surfaces": 48, "geometry": 149, "materials": 9, "unmerged_box_leaves": 5, "min_baked_parts": 420,
		"RealmTravelWaypost3D.mesh_surfaces": 9, "RealmTravelWaypost3D.shadow_surfaces": 1, "min_RealmTravelWaypost3D.baked_parts": 70,
	}


## In play: standing on the green (the hamlet's middle, where the fair, the crier and most residents are), at eye
## height on the ground, looking back toward the road the player came in on.
func _in_play_eye(s: Node) -> Array:
	var w: HamletWorld = s.get("world")
	var gc: Vector3i = w.hamlet.anchors.green_centre
	var sp: Vector3i = w.hamlet.anchors.spawn_road
	var p := w.world_pos(Vector3(float(gc.x) + 0.5, float(w.gh(gc.x, gc.z) + 1), float(gc.z) + 0.5))
	return [p + Vector3(0, 1.6, 0), atan2(float(sp.x - gc.x), float(sp.z - gc.z))]
