extends "res://tests/ws9/ws9_census_case.gd"
## WS9 census of the hamlet scene (res://scenes/hamlet/hamlet_demo.tscn), headless: a PROXY for its draw calls that locks in the reduction
## (see ws9_census_case.gd). The windowed perf_budget is the gate (docs/slice/ws9/README.md, "Owed to the PC").
##   godot --headless --path game --script res://tests/ws9/test_ws9_census_hamlet.gd


func _case() -> void:
	scene_id = "hamlet"
	scene_path = "res://scenes/hamlet/hamlet_demo.tscn"
	waypost_scene_id = "hamlet"
	focus_path = "RealmTravelWaypost3D"
	extra_focus = ["Event_festival_bunting"]
	budgets = {
		# before WS9 (799aa17): estimate 6998, surfaces 1723, shadow surfaces 1715, geometry 1039, materials 111
		# WS9 (b28b0e7): estimate 881 / worst 933; WS9b: 251 / 293, in play 205 / 270 (docs/slice/ws9b/README.md)
		"estimate_start_view": 276, "estimate_worst_heading": 322, "estimate_in_play": 226, "estimate_in_play_worst": 297,
		"mesh_surfaces": 154, "shadow_surfaces": 48, "geometry": 149, "materials": 9, "unmerged_box_leaves": 5,
		# 2026-12-21: 450 -> 409. Every baked prop still has the parts it had on 2026-12-17 (329 in all) but the bunting,
		# whose flags follow the length of its lines: 126 parts then, 99 now that the stations keep 4 m from the travel post
		# (bfed5e86) and the fair stands otherwise. So the floor is the 329 and at least 80 of bunting: with the bunting as it
		# is, losing any one station's bake (22 parts or more) still fails.
		"min_baked_parts": 409, "min_Event_festival_bunting.baked_parts": 80,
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
