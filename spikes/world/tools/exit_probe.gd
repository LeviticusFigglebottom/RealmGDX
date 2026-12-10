extends SceneTree
## Exit-crash probe: argument selects what is created before quit().
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var m: String = a[0] if a.size() > 0 else "none"
	if m == "volume":
		var v := VoxelVolume.new()
		v.create(Vector3i(8, 8, 8))
	elif m == "world":
		var w := VoxelWorld.new()
	elif m == "world_import":
		var v := VoxelVolume.new()
		v.create(Vector3i(64, 64, 64))
		v.fill_box(Vector3i(0, 0, 0), Vector3i(63, 9, 63), 1)
		var w := VoxelWorld.new()
		w.import_volume(v, Vector3i.ZERO, w.register_volume_palette(v, false))
		w.bake_all_sky()
		w.build_section_collision(Vector3i(0, 0, 0))
	elif m == "world_mesh":
		var v := VoxelVolume.new()
		v.create(Vector3i(64, 64, 64))
		v.fill_box(Vector3i(0, 0, 0), Vector3i(63, 9, 63), 1)
		var w := VoxelWorld.new()
		w.import_volume(v, Vector3i.ZERO, w.register_volume_palette(v, false))
		w.bake_all_sky()
		w.build_all_meshes(4)
	elif m == "physics":
		pass
	print("probe ", m)
	quit()
