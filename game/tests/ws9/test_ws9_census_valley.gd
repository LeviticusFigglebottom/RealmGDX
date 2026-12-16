extends "res://tests/ws9/ws9_census_case.gd"
## WS9 census of the valley at the Belorgard square (res://scenes/valley/living_valley.tscn), headless: a PROXY for
## its draw calls that locks in the reduction (see ws9_census_case.gd), with the realm-travel waypost (395 draw calls
## before its bake, docs/visual-audit/world/README.md) and the Hollowbone Barrow (WS8's occupant faction) counted on their own. The hero stands where route_perf's square
## path starts ((0, 4), facing north). Headless boots the valley without the AI's resident bodies, so this counts the
## world, the hero, the waypost, the barrow and the dressing only; the windowed perf_budget (route_perf.gd) is the gate.
##   godot --headless --path game --script res://tests/ws9/test_ws9_census_valley.gd


func _case() -> void:
	scene_id = "valley"
	scene_path = "res://scenes/valley/living_valley.tscn"
	settle_frames = 12
	waypost_scene_id = "valley"
	focus_path = "RealmTravelWaypost3D"
	extra_focus = ["ValleySmallDungeon"]   # the Hollowbone Barrow with its WS8 occupant faction
	budgets = {}


func _prepare(s: Node) -> void:
	var tmp := OS.get_user_data_dir().path_join("ws9_census_valley")
	DirAccess.make_dir_recursive_absolute(tmp)
	s.set("valley_seed", 42)
	s.set("autosave_root", tmp)
	s.set("prefs_dir", tmp)
	s.set("enable_autosave", false)


func _focus(s: Node) -> void:
	var world: Variant = s.get("world")
	var actor := s.get("player_actor") as Node3D
	_ok("hero", world != null and actor != null, "the valley has its world and the hero")
	if world == null or actor == null:
		return
	var y := float(world.call("ground_y_at", 0.0, 4.0)) + 0.3
	world.call("teleport_player", actor, Vector3(0.0, y, 4.0))
	actor.set("face_yaw", atan2(0.0, -1.0))
	for _i in 10:
		await process_frame
