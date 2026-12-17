extends SceneTree
## Digest of everything a valley load builds (b-load's proof that threading and caches leave results unchanged):
##   godot [--headless] --path game --script res://tools/perf/load_digest_probe.gd
## Prints one `load_digest: <part> <sha256 prefix>` line per part and `load_digest: ALL <sha>`. Run it on the old
## and new code, cold (empty user://cache or REALM_NO_FIELD_CACHE=1) and warm; every line must match.
## Parts: the field (heights, materials, road grade flags, design grids), the landscape's 2 m grids, the world's
## digests and hashes, the terrain collision heights, every collision shape, every mesh and multimesh (windowed
## runs only build them), the scene tree (names, classes, transforms) and the embedded dungeon's volume.

var _parts := {}
var _tree_dump: FileAccess = null   # LOAD_DIGEST_TREE=<file> writes the tree lines there (to diff two runs)


func _initialize() -> void:
	call_deferred(&"_run")


func _ctx() -> HashingContext:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_SHA256)
	return c


func _put(part: String, bytes: PackedByteArray) -> void:
	if not _parts.has(part):
		_parts[part] = _ctx()
	(_parts[part] as HashingContext).update(bytes)


func _puts(part: String, s: String) -> void:
	_put(part, s.to_utf8_buffer())


func _xf(t: Transform3D) -> String:
	return "%s" % [t]


func _walk(n: Node, depth: int) -> void:
	var line := "%d|%s|%s" % [depth, n.name, n.get_class()]
	if n is Node3D:
		line += "|" + _xf((n as Node3D).transform)
		if n is GeometryInstance3D:
			var gi := n as GeometryInstance3D
			line += "|vis=%s|%s|%s|%s" % [gi.visible, gi.cast_shadow, gi.visibility_range_begin, gi.visibility_range_end]
	_puts("tree", line + "\n")
	if _tree_dump != null:
		_tree_dump.store_line(line)
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		_mesh((n as MeshInstance3D).mesh)
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
		var mm := (n as MultiMeshInstance3D).multimesh
		_puts("multimesh", "%d|%d\n" % [mm.instance_count, mm.visible_instance_count])
		_put("multimesh", mm.buffer.to_byte_array())
		if mm.mesh != null:
			_mesh(mm.mesh)
	elif n is CollisionShape3D and (n as CollisionShape3D).shape != null:
		var sh := (n as CollisionShape3D).shape
		_puts("collision", "%s|%s\n" % [sh.get_class(), _xf((n as CollisionShape3D).transform)])
		if sh is ConcavePolygonShape3D:
			_put("collision", (sh as ConcavePolygonShape3D).get_faces().to_byte_array())
		elif sh is HeightMapShape3D:
			_put("collision_heightmap", (sh as HeightMapShape3D).map_data.to_byte_array())
		elif sh is BoxShape3D:
			_puts("collision", "%s\n" % [(sh as BoxShape3D).size])
		elif sh is ConvexPolygonShape3D:
			_put("collision", (sh as ConvexPolygonShape3D).points.to_byte_array())
		else:
			_puts("collision", var_to_str(sh.get_property_list().size()))
	for c in n.get_children():
		_walk(c, depth + 1)


## Text of plain data; objects (nodes, meshes, materials) print as their class only, so instance ids never count.
func _plain(v: Variant) -> String:
	if v is Object:
		return "<%s>" % (v as Object).get_class() if v != null else "null"
	if v is Array:
		var parts: PackedStringArray = []
		for e: Variant in v:
			parts.append(_plain(e))
		return "[" + ",".join(parts) + "]"
	if v is Dictionary:
		var ks: Array = (v as Dictionary).keys()
		ks.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a) < str(b))   # StringNames sort by address
		var parts2: PackedStringArray = []
		for k2: Variant in ks:
			parts2.append("%s:%s" % [k2, _plain((v as Dictionary)[k2])])
		return "{" + ",".join(parts2) + "}"
	return var_to_str(v)


var _mesh_seen := {}


func _mesh(m: Mesh) -> void:
	var id := m.get_instance_id()
	if _mesh_seen.has(id):
		_puts("mesh", "ref\n")
		return
	_mesh_seen[id] = true
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		for k in arr.size():
			var a: Variant = arr[k]
			if a == null:
				continue
			if a is PackedVector3Array:
				_put("mesh", (a as PackedVector3Array).to_byte_array())
			elif a is PackedVector2Array:
				_put("mesh", (a as PackedVector2Array).to_byte_array())
			elif a is PackedColorArray:
				_put("mesh", (a as PackedColorArray).to_byte_array())
			elif a is PackedInt32Array:
				_put("mesh", (a as PackedInt32Array).to_byte_array())
			elif a is PackedFloat32Array:
				_put("mesh", (a as PackedFloat32Array).to_byte_array())
			elif a is PackedByteArray:
				_put("mesh", a as PackedByteArray)


func _run() -> void:
	var packed := load("res://scenes/valley/living_valley.tscn") as PackedScene
	var lv := packed.instantiate()
	root.add_child(lv)
	for _i in 2:
		await process_frame
	var w: Variant = lv.get("world")
	if w == null:
		push_error("load_digest: the valley did not build")
		quit(1)
		return
	_puts("world", "%s|%s|%s|%s|%s\n" % [w.landscape_digest, w.granary_voxel_hash, w.hamlet_voxel_hash, JSON.stringify(w.foliage_stats), JSON.stringify(w.structures.keys())])
	var lb: ValleyLandscapeBuilder = w.landscape
	var f = lb.voxel_field
	_puts("field", f.digest())
	for t in f.TILES * f.TILES:
		_put("field", (f.tiles_h[t] as PackedInt32Array).to_byte_array())
		_put("field", f.tiles_m[t] as PackedByteArray)
		_put("field", f.tiles_r[t] as PackedByteArray)
	for a: PackedFloat32Array in [f.d_h, f.d_road, f.d_bed, f.d_river, f.d_slope, f.d_hw]:
		_put("field_design", a.to_byte_array())
	_put("field_design", f.d_kind)
	_put("field_design", f.d_dir)
	_put("landscape_grid", lb.height_grid.to_byte_array())
	_put("landscape_grid", lb.normal_grid.to_byte_array())
	_put("landscape_grid", lb.river_dist_grid.to_byte_array())
	_put("landscape_grid", lb.road_dist_grid.to_byte_array())
	_puts("landscape_grid", var_to_str(lb.road_kind_grid))
	_puts("landscape_grid", "%s|%s" % [lb.min_height, lb.max_height])
	_puts("landscape_records", var_to_str(lb.landmarks) + var_to_str(lb.building_records) + var_to_str(lb.doors) + var_to_str(lb.npc_spawns) + var_to_str(lb.light_specs))
	var db: Dictionary = w.dungeon_built
	if db.has("volume"):
		var vol: VoxelVolume = db["volume"]
		_puts("dungeon", "%s" % [vol.get_size()])
		_put("dungeon", vol.get_data())
		var keys := db.keys()
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a) < str(b))
		for k in keys:
			if k != "volume":
				var pv := _plain(db[k])
				_puts("dungeon", "%s=%s\n" % [k, pv])
				if OS.get_environment("LOAD_DIGEST_VERBOSE") != "":
					print("load_digest_key: dungeon.%s %s" % [k, pv.sha256_text().substr(0, 12)])
					var df := FileAccess.open("user://digest_dungeon_%s_%s.txt" % [OS.get_environment("LOAD_DIGEST_VERBOSE"), k], FileAccess.WRITE)
					if df:
						df.store_string(pv.replace("},", "},\n"))
	if OS.get_environment("LOAD_DIGEST_TREE") != "":
		_tree_dump = FileAccess.open(OS.get_environment("LOAD_DIGEST_TREE"), FileAccess.WRITE)
	_walk(w as Node, 0)
	if _tree_dump != null:
		_tree_dump.close()
	var all := _ctx()
	var names := _parts.keys()
	names.sort()
	for p: String in names:
		var hx := (_parts[p] as HashingContext).finish().hex_encode()
		print("load_digest: %s %s" % [p, hx.substr(0, 16)])
		all.update(hx.to_utf8_buffer())
	print("load_digest: ALL %s" % all.finish().hex_encode().substr(0, 16))
	lv.queue_free()
	for _i in 3:
		await process_frame
	quit()
