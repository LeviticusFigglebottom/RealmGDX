extends RefCounted
## What holds the card's buffers: every mesh and multimesh under `root` (each counted once) by the kind of node that draws it, and the
## prefab meshes RegionSites keeps. "CENSUS:" lines, largest first; the rest of the engine's own figure is meshes no node in the tree draws.


static func _mesh_bytes(m: Mesh) -> int:
	var am := m as ArrayMesh
	if am == null:
		return 0
	var n := 0
	for s in am.get_surface_count():
		var fmt := am.surface_get_format(s)
		var vc := am.surface_get_array_len(s)
		n += vc * (RenderingServer.mesh_surface_get_format_vertex_stride(fmt, vc) + RenderingServer.mesh_surface_get_format_normal_tangent_stride(fmt, vc)
			+ RenderingServer.mesh_surface_get_format_attribute_stride(fmt, vc) + RenderingServer.mesh_surface_get_format_skin_stride(fmt, vc))
		n += am.surface_get_array_index_len(s) * (2 if vc <= 65536 else 4)
	return n


## The kind of a node: the names of its nearest two named owners without their numbers.
static func _kind(n: Node, root: Node) -> String:
	var parts: Array = []
	var p := n
	while p != null and p != root and parts.size() < 3:
		var s := String(p.name)
		var rx := RegEx.create_from_string("[-_@0-9]+")
		s = rx.sub(s, "", true)
		if s != "" and not s in parts:
			parts.push_front(s.left(22))
		p = p.get_parent()
	return "/".join(parts)


static func take(root: Node, label: String, sites: Object = null) -> void:
	var by := {}
	var seen := {}
	var total := 0
	var todo: Array = [root]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children(true))
		var b := 0
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var m := (n as MeshInstance3D).mesh
			if not seen.has(m):
				seen[m] = true
				b = _mesh_bytes(m)
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			var mm := (n as MultiMeshInstance3D).multimesh
			if not seen.has(mm):
				seen[mm] = true
				b = mm.instance_count * (48 + (16 if mm.use_colors else 0) + (16 if mm.use_custom_data else 0))
				if mm.mesh != null and not seen.has(mm.mesh):
					seen[mm.mesh] = true
					b += _mesh_bytes(mm.mesh)
		if b > 0:
			total += b
			var k := _kind(n, root)
			var r: Array = by.get_or_add(k, [0, 0])
			r[0] += b
			r[1] += 1
	var kept := 0
	var kept_n := 0
	if sites != null and sites.get("_prefabs") is Dictionary:
		for pf: Dictionary in (sites.get("_prefabs") as Dictionary).values():
			var pm: Variant = pf.get("mesh")
			if pm is Mesh and not seen.has(pm):
				seen[pm] = true
				kept += _mesh_bytes(pm)
				kept_n += 1
	print("CENSUS: %s: %.0f MB drawn by nodes, %.0f MB in %d prefab meshes nothing draws, the engine counts %.0f MB of buffers, %.0f MB of textures" % [label, total / 1048576.0, kept / 1048576.0, kept_n,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	var ks := by.keys()
	ks.sort_custom(func(a: String, c: String) -> bool: return by[a][0] > by[c][0])
	for k: String in ks.slice(0, 28):
		print("CENSUS:   %7.1f MB  %5d  %s" % [by[k][0] / 1048576.0, by[k][1], k])
