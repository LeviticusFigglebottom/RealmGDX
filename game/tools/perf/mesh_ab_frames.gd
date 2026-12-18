extends SceneTree
## P1 perf (round eight): the same views of the Sunken Flagon and the dungeon, built with the merged voxel mesher
## (VoxelVolume.build_mesh_merged) or the old one, so the two pictures can be compared pixel for pixel.
##   godot --path game --script res://tools/perf/mesh_ab_frames.gd -- out=<dir> tag=<new|old>
## Run once as is (merged) and once with REALM_NO_MERGED_MESH=1 (the old mesher). Per scene it waits for the build,
## pauses the tree (no one moves), and from fixed cameras at the build's own anchors (the hearth, the trader, the
## prisoner, the priest: 3.5 m back, 1.7 m up, looking at it) saves <scene>_<anchor>_<tag>.png and prints the voxel
## tiles' vertex count and the frame's draw calls. Windowed only (a headless run has no picture).

var _out := "user://mesh_ab"
var _tag := "new"


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("tag="):
			_tag = a.substr(4)
	AudioServer.set_bus_mute(0, true)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DirAccess.make_dir_recursive_absolute(_out)
	call_deferred(&"_run")


func _run() -> void:
	for sc: String in ["res://scenes/inn/inn_evening.tscn", "res://scenes/dungeon/dungeon.tscn"]:
		await _scene(sc)
	quit(0)


func _scene(path: String) -> void:
	var w: Node3D = (load(path) as PackedScene).instantiate()
	if "auto_local_player" in w:
		w.set("auto_local_player", false)
	root.add_child(w)
	for _f in 600:
		await process_frame
		if w.find_child("Voxels", true, false) != null and w.find_child("Voxels", true, false).get_child_count() > 0:
			break
	for _f in 120:
		await process_frame
	var kind := path.get_file().get_basename()
	var verts := 0
	var vox := w.find_child("Voxels", true, false)
	if vox != null:
		var seen := {}
		for mi: Node in vox.find_children("*", "MeshInstance3D", true, false):
			var m := (mi as MeshInstance3D).mesh
			if m == null or seen.has(m.get_rid()):
				continue
			seen[m.get_rid()] = true
			for s in m.get_surface_count():
				verts += m.surface_get_array_len(s)
	print("MESH_AB %s %s voxel tile vertices %d" % [kind, _tag, verts])
	var cfg: DungeonSceneConfig = w.call("_ensure_scene_config")
	var anchors: Dictionary = (w.get("builder") as Object).get("anchors")
	var cam := Camera3D.new()
	cam.fov = 70.0
	root.add_child(cam)
	paused = true
	for key: String in ["hearth", "trader", "prisoner", "priest"]:
		var v: Variant = anchors.get(key, null)
		var cell := _cell_of(v)
		if cell == Vector3.INF:
			continue
		var at: Vector3 = w.global_transform * ((cell + cfg.voxel_offset) * cfg.voxel_scale)
		var back := Vector3(0.0, 0.0, 3.5).rotated(Vector3.UP, 0.6)
		cam.global_position = at + back + Vector3(0.0, 1.7, 0.0)
		cam.look_at(at + Vector3(0.0, 0.9, 0.0))
		cam.make_current()
		for _f in 20:
			await process_frame
		var img := root.get_texture().get_image()
		img.save_png("%s/%s_%s_%s.png" % [_out, kind, key, _tag])
		print("MESH_AB %s %s %s calls %d" % [kind, key, _tag,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	paused = false
	cam.queue_free()
	w.queue_free()
	for _f in 10:
		await process_frame


static func _cell_of(v: Variant) -> Vector3:
	if v is Vector3i:
		return Vector3(v as Vector3i)
	if v is Vector3:
		return v as Vector3
	if v is Dictionary:
		for k: String in ["cell", "pos", "at", "stand", "seat"]:
			if (v as Dictionary).has(k):
				return _cell_of((v as Dictionary)[k])
	if v is Array and not (v as Array).is_empty():
		return _cell_of((v as Array)[0])
	return Vector3.INF
