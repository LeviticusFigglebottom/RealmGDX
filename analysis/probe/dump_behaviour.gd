extends SceneTree
## Behaviour dump for the claude_voxel API. Run the SAME script on the reference fork and on stock 4.8 +
## our GDExtension; diff the two output folders. Every case is deterministic (fixed inputs, fixed seeds).
## Run: godot --headless --path <any project> --script <this> -- <out_dir>

var out_dir := ""
var summary := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0] if args.size() > 0 else "user://dump"
	DirAccess.make_dir_recursive_absolute(out_dir)
	_noise()
	_fills()
	_mesh_cases()
	_height_image()
	_chunks_and_collision()
	_liquid()
	_conditions()
	var f := FileAccess.open(out_dir.path_join("summary.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(summary, "  ", true))
	f.close()
	print("DUMP done -> ", out_dir)
	quit()


func _save_bytes(name: String, b: PackedByteArray) -> void:
	var f := FileAccess.open(out_dir.path_join(name), FileAccess.WRITE)
	f.store_buffer(b)
	f.close()


func _palette(v: Object) -> void:
	# A spread of entries exercising colour, sway, glow and surface.
	for i in range(1, 32):
		var c := Color.from_hsv(float(i) / 32.0, 0.6, 0.4 + 0.5 * float(i % 3) / 2.0)
		v.set_palette_entry(i, c, float(i % 4) * 0.25, i % 7 == 0)
		v.set_palette_surface(i, i % 5)


func _noise() -> void:
	var v: Object = ClassDB.instantiate("VoxelVolume")
	v.create(Vector3i(8, 8, 8))
	var h := PackedFloat32Array()
	for x in range(-20, 21):
		for y in range(-3, 4):
			for z in range(-20, 21, 5):
				h.append(v.hash3(x * 7919, y, z * 104729))
	var vn := PackedFloat32Array()
	var fb := PackedFloat32Array()
	for i in 600:
		var x := -37.3 + i * 0.731
		var z := 11.9 - i * 0.377
		vn.append(v.value_noise(x, z, i % 5))
		fb.append(v.fbm(x, z, i % 5, 1 + i % 6))
	_save_bytes("noise_hash3.f32", h.to_byte_array())
	_save_bytes("noise_value.f32", vn.to_byte_array())
	_save_bytes("noise_fbm.f32", fb.to_byte_array())
	summary.noise = {hash3_n = h.size(), first_hash3 = h[0], first_value = vn[0], first_fbm = fb[0]}


func _fills() -> void:
	var v: Object = ClassDB.instantiate("VoxelVolume")
	v.create(Vector3i(48, 40, 44))
	summary.fills = {size = v.get_size(), empty_data_len = v.get_data().size()}
	_save_bytes("fill_00_empty.bin", v.get_data())
	v.set_voxel(1, 2, 3, 9)
	summary.fills.get_voxel_after_set = v.get_voxel(1, 2, 3)
	summary.fills.oob_get = v.get_voxel(-1, 500, 3)
	v.fill_box(Vector3i(2, 0, 2), Vector3i(20, 6, 18), 3)
	_save_bytes("fill_01_box.bin", v.get_data())
	v.fill_column(30, 30, 0, 25, 4)
	summary.fills.column_top = v.get_column_top(30, 30)
	summary.fills.column_top_empty = v.get_column_top(47, 0)
	_save_bytes("fill_02_column.bin", v.get_data())
	v.fill_blob(Vector3(24, 18, 22), Vector3(9, 6, 7), PackedInt32Array([5, 6, 7]), 0.3, 11, false)
	_save_bytes("fill_03_blob.bin", v.get_data())
	v.fill_blob(Vector3(10, 20, 30), Vector3(5, 5, 5), PackedInt32Array([8]), 0.25, 0, true)
	_save_bytes("fill_04_blob_air.bin", v.get_data())
	v.fill_taper(Vector3(5, 5, 5), Vector3(40, 30, 35), 4.0, 1.5, PackedInt32Array([10, 11]), 3, false)
	_save_bytes("fill_05_taper.bin", v.get_data())
	v.fill_cone(Vector3(36, 2, 10), 20.0, 6.0, 1.0, PackedInt32Array([12, 13, 14]), 0.2, 5, true)
	_save_bytes("fill_06_cone.bin", v.get_data())
	var copy: Object = ClassDB.instantiate("VoxelVolume")
	copy.create(Vector3i(48, 40, 44))
	copy.set_data(v.get_data())
	summary.fills.roundtrip_equal = copy.get_data() == v.get_data()
	_palette(v)
	_save_bytes("fill_07_after_palette.bin", v.get_data())
	v.bake_sky()
	_save_bytes("fill_08_after_bake_sky.bin", v.get_data())
	v.bake_sky(Vector3i(4, 0, 4), Vector3i(20, 40, 20))
	_save_bytes("fill_09_after_bake_sky_box.bin", v.get_data())


func _mesh_dump(tag: String, m: ArrayMesh) -> Dictionary:
	var d := {surfaces = m.get_surface_count() if m else -1}
	if m == null:
		return d
	d.list = []
	for s in m.get_surface_count():
		var arrs := m.surface_get_arrays(s)
		var sd := {format = m.surface_get_format(s), primitive = m.surface_get_primitive_type(s), material = str(m.surface_get_material(s)), arrays = {}}
		for i in arrs.size():
			var a = arrs[i]
			if a == null:
				continue
			var b: PackedByteArray
			match typeof(a):
				TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_COLOR_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_BYTE_ARRAY, TYPE_PACKED_FLOAT64_ARRAY:
					b = a.to_byte_array()
				_:
					sd.arrays[str(i)] = {type = type_string(typeof(a))}
					continue
			_save_bytes("%s_s%d_a%d.bin" % [tag, s, i], b)
			sd.arrays[str(i)] = {type = type_string(typeof(a)), len = a.size(), bytes = b.size(), md5 = b.hex_encode().md5_text()}
		d.list.append(sd)
	d.aabb = str(m.get_aabb())
	return d


func _mesh_volume() -> Object:
	var v: Object = ClassDB.instantiate("VoxelVolume")
	v.create(Vector3i(40, 32, 40))
	_palette(v)
	for x in 40:
		for z in 40:
			var hgt := 4 + int(8.0 * v.fbm(x * 0.09, z * 0.09, 2, 4))
			v.fill_column(x, z, 0, hgt, 1 + (x + z) % 6)
	v.fill_box(Vector3i(10, 10, 10), Vector3i(16, 18, 15), 7)   # glow (7 % 7 == 0)
	v.fill_blob(Vector3(28, 14, 26), Vector3(5, 4, 5), PackedInt32Array([2, 3]), 0.25, 4, true)
	v.set_voxel(20, 25, 20, 21)    # floating single voxel (glow)
	v.bake_sky()
	return v


func _mesh_cases() -> void:
	var v := _mesh_volume()
	summary.mesh_full = _mesh_dump("mesh_full", v.build_mesh(Vector2i(0, 0), Vector2i(40, 40), 1.0 / 16.0, Vector3(0, 0, 0)))
	summary.mesh_part = _mesh_dump("mesh_part", v.build_mesh(Vector2i(5, 7), Vector2i(23, 31), 0.5, Vector3(1, -2, 3)))
	var empty: Object = ClassDB.instantiate("VoxelVolume")
	empty.create(Vector3i(8, 8, 8))
	var em = empty.build_mesh(Vector2i(0, 0), Vector2i(8, 8), 1.0, Vector3())
	summary.mesh_empty = "null" if em == null else _mesh_dump("mesh_empty", em)


func _height_image() -> void:
	var v := _mesh_volume()
	var water := PackedFloat32Array()
	water.resize(10 * 10)
	for i in water.size():
		water[i] = -1.0 if i % 3 else 6.5
	var img: Image = v.build_height_image(Vector2i(0, 0), Vector2i(40, 40), water, Vector2i(10, 10))
	summary.height_image = {w = img.get_width(), h = img.get_height(), format = img.get_format(), mip = img.has_mipmaps()}
	_save_bytes("height_image.bin", img.get_data())


func _chunks_and_collision() -> void:
	var v := _mesh_volume()
	var chunks: Array = v.build_chunks(16, 1.0 / 16.0, Vector3(), true)
	var cs := []
	for i in chunks.size():
		var c = chunks[i]
		var e := {type = type_string(typeof(c))}
		if typeof(c) == TYPE_DICTIONARY:
			e.keys = c.keys()
			for k in c:
				var val = c[k]
				if val is ArrayMesh:
					e[str(k)] = _mesh_dump("chunk%d_%s" % [i, k], val)
				elif typeof(val) == TYPE_PACKED_VECTOR3_ARRAY:
					_save_bytes("chunk%d_%s.bin" % [i, k], val.to_byte_array())
					e[str(k)] = {len = val.size()}
				else:
					e[str(k)] = var_to_str(val).left(200)
		elif c is Object:
			e.cls = c.get_class()
		cs.append(e)
	summary.chunks = {count = chunks.size(), list = cs}
	var col: PackedVector3Array = v.build_collision(Vector2i(0, 0), Vector2i(20, 20), 1.0 / 16.0, Vector3())
	_save_bytes("collision.bin", col.to_byte_array())
	summary.collision = {len = col.size()}


func _liquid() -> void:
	var lv: Object = ClassDB.instantiate("VoxelLiquid")
	var levels := PackedFloat32Array()
	levels.resize(24 * 20)
	for i in levels.size():
		var x := i % 24
		var z := i / 24
		levels[i] = -1.0 if (x < 3 or z > 16) else 4.0 + 0.5 * float((x * 3 + z) % 4)
	summary.liquid = _mesh_dump("liquid", lv.build_mesh(levels, Vector2i(24, 20), 1.0 / 16.0, Vector3(0.5, 0, -1), 8))
	summary.liquid_run3 = _mesh_dump("liquid_run3", lv.build_mesh(levels, Vector2i(24, 20), 0.25, Vector3(), 3))


func _conditions() -> void:
	var v := _mesh_volume()
	var c: Object = ClassDB.instantiate("VoxelConditions")
	c.setup(v)
	summary.conditions = {size = c.get_size(), cell = c.get_cell()}
	c.set_rates(20.0, 120.0, 40.0)
	var levels := PackedFloat32Array()
	levels.resize(10 * 10)
	levels.fill(-1.0)
	levels[22] = 5.0
	c.set_water_levels(levels, Vector2i(10, 10))
	var samples := PackedFloat32Array()
	var pts := [Vector3(5, 12, 5), Vector3(20, 14, 20), Vector3(33, 9, 7), Vector3(12, 19, 12)]
	for step in 40:
		c.step(0.25, 1.0 if step < 20 else 0.0, 0.2 if step < 20 else 0.9, 0.5)
		if step == 10:
			c.add_wetness(Vector3(30, 10, 30), 6.0, 0.7)
		for p in pts:
			samples.append(c.get_wetness(p))
	_save_bytes("conditions_wetness.f32", samples.to_byte_array())
	var tex: ImageTexture3D = c.get_texture()
	if tex:
		var imgs := tex.get_data()
		summary.conditions.tex = {w = tex.get_width(), h = tex.get_height(), d = tex.get_depth(), format = tex.get_format(), layers = imgs.size()}
		var all := PackedByteArray()
		for im in imgs:
			all.append_array(im.get_data())
		_save_bytes("conditions_tex.bin", all)
