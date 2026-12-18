extends SceneTree
## Digest of what the overworld DRAWS, headless (load_digest_probe.gd hashes meshes and MultiMeshes only in a
## windowed run): the far ring's arrays byte for byte, and for every mesh and MultiMesh under the VoxelOverworld
## its name, class, place, surfaces, vertex counts, box, instance count and visibility range.
##   godot --headless --path game --script res://tools/perf/visual_digest_probe.gd [-- region=1]
## Prints `visual_digest: <part> <sha256 prefix>`. With the region off every line must equal the base's.
## VISUAL_DIGEST_DUMP=<file> writes the node lines there (to diff two runs).


func _initialize() -> void:
	_run.call_deferred()


static func _sha(bytes: PackedByteArray) -> String:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_SHA256)
	c.update(bytes)
	return c.finish().hex_encode().substr(0, 16)


func _run() -> void:
	var region := false
	for a: String in OS.get_cmdline_user_args():
		if a == "region=1":
			region = true
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": region, "build_visuals": true, "build_dungeon": false, "build_nav": false})
	var ring := vw.overworld.get_node_or_null(^"MountainHorizonVista2km") as MeshInstance3D
	var rb := PackedByteArray()
	if ring != null:
		var arr := (ring.mesh as ArrayMesh).surface_get_arrays(0)
		for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
			rb.append_array(var_to_bytes(arr[k]))
		print("visual_digest: ring_vertices %d" % (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	print("visual_digest: ring %s" % _sha(rb))
	var lines: Array[String] = []
	var by_part := {}
	var stack: Array[Node] = [vw.overworld]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if not (n is GeometryInstance3D):
			continue
		var gi := n as GeometryInstance3D
		var line := "%s|%s|%s|%.2f,%.2f,%.2f,%.2f|%d|%s" % [vw.overworld.get_path_to(gi), gi.get_class(), gi.global_transform,
			gi.visibility_range_begin, gi.visibility_range_end, gi.visibility_range_begin_margin, gi.visibility_range_end_margin, int(gi.cast_shadow), gi.visible]
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh is ArrayMesh:
			var m := (gi as MeshInstance3D).mesh as ArrayMesh
			line += "|%s" % m.get_aabb()
			for s in m.get_surface_count():
				line += "|%d/%d" % [m.surface_get_array_len(s), m.surface_get_array_index_len(s)]
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
			var mm := (gi as MultiMeshInstance3D).multimesh
			line += "|%d|%d|%s" % [mm.instance_count, mm.visible_instance_count, mm.mesh.get_aabb() if mm.mesh != null else AABB()]
		lines.append(line)
		var part := String(vw.overworld.get_path_to(gi)).get_slice("/", 0)
		if not by_part.has(part) or String(vw.overworld.get_path_to(gi)).get_slice_count("/") == 1:
			part = part if String(vw.overworld.get_path_to(gi)).get_slice_count("/") > 1 else "(top)"
		if not by_part.has(part):
			by_part[part] = []
		(by_part[part] as Array).append(line)
	var parts := by_part.keys()
	parts.sort()
	for p: String in parts:
		var l: Array = by_part[p]
		l.sort()
		print("visual_digest: %s %s (%d nodes)" % [p, _sha("\n".join(PackedStringArray(l)).to_utf8_buffer()), l.size()])
	lines.sort()
	print("visual_digest: ALL %s (%d nodes)" % [_sha("\n".join(PackedStringArray(lines)).to_utf8_buffer()), lines.size()])
	var dump := OS.get_environment("VISUAL_DIGEST_DUMP")
	if dump != "":
		var f := FileAccess.open(dump, FileAccess.WRITE)
		if f != null:
			f.store_string("\n".join(PackedStringArray(lines)))
			f.close()
	vw.queue_free()
	await process_frame
	quit()
