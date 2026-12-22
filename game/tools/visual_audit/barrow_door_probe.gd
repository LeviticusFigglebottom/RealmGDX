extends SceneTree
## The Hollowbone Barrow by its own door, as a player goes in (region on): what is mounted there, and frames of it.
## Written for a barrow that was photographed with no walls (12-22). godot --path game --script <this> -- out=<dir> tag=<name>

var _args := {}
var _out := ""
var _lv: LivingValley


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var p := a.split("=", true, 1)
		_args[p[0]] = p[1] if p.size() > 1 else "1"
	_out = String(_args.get("out", "user://dungeon_kinds"))
	DirAccess.make_dir_recursive_absolute(_out)
	OS.set_environment("REALM_REGION", "1")
	AudioServer.set_bus_mute(0, true)
	create_timer(float(_args.get("watchdog", "1500"))).timeout.connect(func() -> void:
		print("dungeon_frames: watchdog")
		OS.kill(OS.get_process_id()))
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	root.size = Vector2i(int(_args.get("w", "1920")), int(_args.get("h", "1080")))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	_lv.valley_seed = 1
	_lv.enable_autosave = false
	var tmp := OS.get_user_data_dir().path_join("dungeon_frames")
	DirAccess.make_dir_recursive_absolute(tmp)
	_lv.autosave_root = tmp
	_lv.prefs_dir = tmp
	_lv.quick_save_base = tmp.path_join("quick.rlmsav")
	root.add_child(_lv)
	current_scene = _lv
	await _frames(10)
	var t0 := Time.get_ticks_msec()
	while _lv.world.is_held(_lv.player_actor) and Time.get_ticks_msec() - t0 < 240000:
		await process_frame
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", _lv, root)
	await _frames(5)
	var vw := _lv.world
	print("PROBE interpolation: tree %s, root mode %d" % [physics_interpolation, root.physics_interpolation_mode])
	var e0: Dictionary = {}
	for e: Dictionary in SettlementEntrances.entrances_of(_lv):
		if int(e.get("slot", -1)) == 0:
			e0 = e
	if not e0.is_empty():
		var m: Vector2 = e0["mouth"]
		vw.teleport_player(_lv.player_actor, Vector3(m.x, float(e0["y"]) + 0.3, m.y))
		await _frames(60)
		_lv.action_context_interact()
	else:
		print("PROBE no mouth for slot 0: the portal's own action")
		_lv.action_toggle_dungeon()
	await _frames(90)
	print("PROBE in dungeon %s at %s" % [_lv._in_dungeon, _lv.player_actor.global_position])
	var dr := vw.get("_dungeon_root") as Node3D
	var parts := dr.find_children("BatchedStaticMesh*", "MeshInstance3D", true, false)
	for m: MeshInstance3D in parts.slice(0, 4):
		var ar := m.mesh.surface_get_arrays(0)
		print("PROBE %s shown %s layers %d box %s custom %s range %.0f..%.0f verts %d indices %d interpolated %s" % [m.name, m.is_visible_in_tree(), m.layers, m.global_transform * m.get_aabb(),
			m.custom_aabb, m.visibility_range_begin, m.visibility_range_end, (ar[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), 0 if ar[Mesh.ARRAY_INDEX] == null else (ar[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), m.is_physics_interpolated_and_enabled()])
	print("PROBE %d pieces; cam cull %d far %.0f" % [parts.size(), _lv.player_ctrl.cam.cull_mask, _lv.player_ctrl.cam.far])
	_lv.player_ctrl.set_view(&"tp")
	await _frames(30)
	await _shot("a_as_entered")
	for m: MeshInstance3D in parts:
		m.reset_physics_interpolation()
	await _frames(10)
	await _shot("b_after_reset")
	for m: MeshInstance3D in parts:                       # let go and taken in again: what a level mounted later gets
		var p := m.get_parent()
		p.remove_child(m)
		p.add_child(m)
	await _frames(10)
	await _shot("c_mounted_again")
	vw.dungeon_view.material().set_shader_parameter(&"cut", 0.0)
	await process_frame
	await _shot("d_no_cut")
	print("PROBE done")
	OS.kill(OS.get_process_id())


func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.save_jpg(_out.path_join("%s_%s.jpg" % [String(_args.get("tag", "x")), nm]), 0.88)
