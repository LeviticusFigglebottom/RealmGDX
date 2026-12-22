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
	extra_focus = ["WS9BarrowFactionTwin"]   # the Hollowbone Barrow's WS8 occupant faction, built with visuals
	budgets = {
		# before WS9 (799aa17, headless: no world visuals): estimate 22, waypost 10 surfaces / 2 shadow / 2 materials
		# (e3ff8a9's two-surface bake; ~80 boxes before that, ~395 windowed draw calls)
		# mesh_surfaces 29 -> 30, geometry 27 -> 28 (cloud T ci2): the barrow twin's skeletons come in two looks
		# (68cd5a9c, combat feel round nine), one crowd MultiMesh per look (Occupants_skeleton_mailed / _ragged), so
		# the twin draws 5 multimeshes / 6 surfaces, inside its own budget of 6 below. The twin stands 400 m under the
		# square, out of every view, and counts in these totals only; the square's estimates are unchanged (11 / 26).
		"estimate_start_view": 22, "estimate_worst_heading": 28, "mesh_surfaces": 30, "geometry": 28,
		"RealmTravelWaypost3D.mesh_surfaces": 9, "RealmTravelWaypost3D.shadow_surfaces": 1, "RealmTravelWaypost3D.materials": 1,
		"min_RealmTravelWaypost3D.baked_parts": 70,
		"WS9BarrowFactionTwin.mesh_surfaces": 6, "WS9BarrowFactionTwin.shadow_surfaces": 6, "min_WS9BarrowFactionTwin.multimesh_instances": 8,
	}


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
	_build_barrow_faction_twin(s, world)


## Headless boots the valley without visuals, so the barrow's occupants (WS8) draw nothing here. Build their visual
## twin as valley_world._build_embedded_dungeon does (same zone seed, grammar, reach and DungeonBestiary.setup, with
## visuals on) under a node of its own 400 m below the square, and census it as "WS9BarrowFactionTwin" (it also
## counts in the scene totals, out of every view).
func _build_barrow_faction_twin(s: Node, world: Variant) -> void:
	var dz: Dictionary = world.get("session").get("valley_map").call("dungeon_zone")
	var d_seed := int(dz.get("dungeon_seed", 4001))
	var d_theme: StringName = dz.get("dungeon_theme", &"reliquary")
	var plan := DungeonGrammar.generate(d_seed, &"lakeland", d_theme, &"low")
	var built: Dictionary = DungeonGrammar.build(plan, null, Vector3i.ZERO)
	var walk := DungeonWalkability.lint(built, {keep_reach = true})
	var dsz: Vector3i = (built["volume"] as VoxelVolume).get_size()
	var d_off := Vector3(-float(dsz.x) * 0.5, 0.0, -float(dsz.z) * 0.5)
	built["local_off"] = d_off
	var twin := Node3D.new()
	twin.name = "WS9BarrowFactionTwin"
	twin.position = Vector3(0.0, -400.0, 0.0)   # out of the square's view: only its own census counts it
	s.add_child(twin)
	var best := DungeonBestiary.new()
	twin.add_child(best)
	var sm: Dictionary = best.setup(built, walk.get("reach", {}), d_seed, twin.position, d_off, true)
	_ok("barrow_faction", int(sm.get("occupants", sm.get("count", 1))) > 0, "the barrow twin has its occupant faction: %s" % str(sm).left(160))
