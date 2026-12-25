extends SceneTree
## P1 perf (round eight): the same views of the Sunken Flagon and the dungeon, built with the merged voxel mesher
## (VoxelVolume.build_mesh_merged) or the old one, so the two pictures can be compared pixel for pixel.
##   godot --path game --script res://tools/perf/mesh_ab_frames.gd -- out=<dir> tag=<new|old>
## Run once as is (merged) and once with REALM_NO_MERGED_MESH=1 (the old mesher). Per scene it waits for the build,
## pauses the tree (no one moves), and from fixed cameras at the build's own anchors (the hearth, the trader, the
## prisoner, the priest: 3.5 m back, 1.7 m up, looking at it) saves <scene>_<anchor>_<tag>.png and prints the voxel
## tiles' vertex count and the frame's draw calls. Windowed only (a headless run has no picture).
## frozen=1 (round eight, the lead's check): one process, time stopped (tree paused, Engine.time_scale 0). Per anchor
## it saves _merged_a, _merged_b (the same meshes 20 frames later: what moves on its own) and _old (the tiles' meshes
## swapped in place for VoxelVolume.build_mesh's), so a pixel that differs between _merged_a and _old but not
## between _merged_a and _merged_b is the mesher's. only=<scene>:<anchor> limits it, e.g. only=dungeon:prisoner.
## vs=all (round nine): the swapped-in meshes are the merged mesher's with every border lattice point (round eight)
## instead of the old mesher's, saved as _all: the check that corner-only borders change no pixel.

var _out := "user://mesh_ab"
var _tag := "new"
var _frozen := false
var _only := ""
var _vs := "old"


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("tag="):
			_tag = a.substr(4)
		elif a == "frozen=1":
			_frozen = true
		elif a.begins_with("only="):
			_only = a.substr(5)
		elif a.begins_with("vs="):
			_vs = a.substr(3)
	AudioServer.set_bus_mute(0, true)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DirAccess.make_dir_recursive_absolute(_out)
	call_deferred(&"_run")


func _run() -> void:
	for sc: String in ["res://scenes/inn/inn_evening.tscn", "res://scenes/dungeon/dungeon.tscn"]:
		if _only != "" and not sc.get_file().get_basename().begins_with(_only.get_slice(":", 0)):
			continue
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
		if _only.contains(":") and key != _only.get_slice(":", 1):
			continue
		var at: Vector3 = w.global_transform * ((cell + cfg.voxel_offset) * cfg.voxel_scale)
		var back := Vector3(0.0, 0.0, 3.5).rotated(Vector3.UP, 0.6)
		cam.global_position = at + back + Vector3(0.0, 1.7, 0.0)
		cam.look_at(at + Vector3(0.0, 0.9, 0.0))
		cam.make_current()
		for _f in 20:
			await process_frame
		if _frozen:
			await _frozen_set(w, "%s/%s_%s" % [_out, kind, key])
			continue
		var img := root.get_texture().get_image()
		img.save_png("%s/%s_%s_%s.png" % [_out, kind, key, _tag])
		print("MESH_AB %s %s %s calls %d" % [kind, key, _tag,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	paused = false
	cam.queue_free()
	w.queue_free()
	for _f in 10:
		await process_frame


func _frozen_set(w: Node, stem: String) -> void:
	Engine.time_scale = 0.0
	for _f in 5:
		await process_frame
	root.get_texture().get_image().save_png(stem + "_merged_a.png")
	for _f in 20:
		await process_frame
	root.get_texture().get_image().save_png(stem + "_merged_b.png")
	# The tiles' meshes rebuilt with the old mesher and swapped in place (the same instances, materials by name).
	var cfg: DungeonSceneConfig = w.call("_ensure_scene_config")
	var vol: VoxelVolume = (w.get("builder") as Object).get("volume")
	var tiles: Array = w.call("_xz_tiles", vol.get_size(), int(w.get("visual_chunk_voxels")))
	# Each tile's instance is the one drawing the merged mesh of the same tile: rebuild it merged too and match the
	# surfaces' AABBs (sway twins and shadow soups have other materials or no index array; they are left alone).
	var mis: Array = []
	var kept: Array = []
	var cands: Array = []
	for c: Node in w.find_child("Voxels", true, false).get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is ArrayMesh:
			cands.append(c)
	for t: Rect2i in tiles:
		var neu := vol.build_mesh_merged(t.position, t.end, cfg.voxel_scale, cfg.voxel_offset)
		if neu == null or neu.get_surface_count() == 0:
			continue
		var hit: MeshInstance3D = null
		for c: MeshInstance3D in cands:
			if c.mesh != null and c.mesh.get_surface_count() == neu.get_surface_count() and c.mesh.get_aabb().is_equal_approx(neu.get_aabb()) \
					and (c.mesh as ArrayMesh).surface_get_array_len(0) == neu.surface_get_array_len(0):
				hit = c
				break
		if hit == null:
			print("MESH_AB frozen: no instance for tile %s" % str(t))
			continue
		cands.erase(hit)
		mis.append(hit)
		kept.append(hit.mesh)
		if _vs == "all":
			VoxelVolume.set_merged_all_borders(true)
			_swap(hit, vol.build_mesh_merged(t.position, t.end, cfg.voxel_scale, cfg.voxel_offset), w)
			VoxelVolume.set_merged_all_borders(false)
		else:
			_swap(hit, vol.build_mesh(t.position, t.end, cfg.voxel_scale, cfg.voxel_offset), w)
	print("MESH_AB frozen %s: %d tile instances swapped" % [stem.get_file(), kept.size()])
	for _f in 5:
		await process_frame
	root.get_texture().get_image().save_png(stem + "_" + _vs + ".png")
	for i in kept.size():
		_swap(mis[i], kept[i], w)
	Engine.time_scale = 1.0


static func _swap(mi: MeshInstance3D, m: ArrayMesh, w: Node) -> void:
	mi.mesh = m
	for i in m.get_surface_count():
		mi.set_surface_override_material(i, w.get("_mat_glow") if m.surface_get_name(i) == "glow" else w.get("_mat_voxel"))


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
