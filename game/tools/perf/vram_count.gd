extends RefCounted
## Video memory of a scene's vertex, index and instance buffers, calculated from the live tree (no GPU needed;
## docs/slice/b1/STREAM_COST.md). For each mesh surface: vertex count x the renderer's own strides for its format
## (RenderingServer.mesh_surface_get_format_*_stride: position, normal and tangent, attributes such as colour and
## UVs, skin) plus its indices at 2 bytes (up to 65,536 vertices) or 4; for each MultiMesh: instances x (12 floats of
## transform + 4 of colour + 4 of custom data, when used) x 4 bytes. A mesh shared by many nodes counts once, in the
## first category that draws it. Not counted: textures, shadow maps, render targets, the renderer's own buffers, and
## the copy of a MultiMesh's buffer Forward+ keeps for motion vectors when TAA or FSR is on (it doubles those bytes).
##
##   var r := VramCount.measure(root, pager)   # {total, by_cat {name: bytes}, by_block {name: bytes}, meshes, multimeshes}

const DC := preload("res://tools/perf/draw_call_count.gd")

## Categories: Belorgard's own nodes (not under the pager) are "belorgard"; the pager's by what they are.
const CATS: Array[String] = ["ground", "water", "cover", "near_trees", "far_trees", "undergrowth", "far_ground", "ring",
	"sites", "stand_ins", "site_smoke", "bridges", "other_region", "belorgard"]


static func surface_bytes(m: Mesh, s: int) -> int:
	if m is ArrayMesh:
		var am := m as ArrayMesh
		var fmt := am.surface_get_format(s)
		var n := am.surface_get_array_len(s)
		var idx := am.surface_get_array_index_len(s)
		var per := RenderingServer.mesh_surface_get_format_vertex_stride(fmt, n) + RenderingServer.mesh_surface_get_format_normal_tangent_stride(fmt, n) \
			+ RenderingServer.mesh_surface_get_format_attribute_stride(fmt, n) + RenderingServer.mesh_surface_get_format_skin_stride(fmt, n)
		return n * per + idx * (2 if n <= 65536 else 4)
	# A primitive mesh (BoxMesh, QuadMesh...): position, normal, tangent and UV, 16-bit indices.
	var a := m.surface_get_arrays(s)
	var nv := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() if a.size() > 0 and a[Mesh.ARRAY_VERTEX] != null else 0
	var ni := (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if a.size() > Mesh.ARRAY_INDEX and a[Mesh.ARRAY_INDEX] != null else 0
	return nv * (12 + 8 + 8) + ni * 2


static func mesh_bytes(m: Mesh) -> int:
	if m == null:
		return 0
	var t := 0
	for s in m.get_surface_count():
		t += surface_bytes(m, s)
	return t


static func multimesh_bytes(mm: MultiMesh) -> int:
	if mm == null:
		return 0
	var floats := 12 if mm.transform_format == MultiMesh.TRANSFORM_3D else 8
	if mm.use_colors:
		floats += 4
	if mm.use_custom_data:
		floats += 4
	return mm.instance_count * floats * 4


## The category of a node under the pager (or "belorgard").
static func category(n: Node, pager: Node) -> String:
	var p := n
	var under := false
	while p != null:
		if p == pager:
			under = true
			break
		p = p.get_parent()
	if not under:
		return "belorgard"
	var nm := String(n.name)
	var where := DC._where(n)
	var ss := DC.site_of(n, where)
	if ss == DC.SITE_LIVE:
		return "sites"
	if ss == DC.SITE_FAR:
		return "stand_ins"
	if ss == DC.SITE_SMOKE:
		return "site_smoke"
	if nm.begins_with("FarGround"):
		return "far_ground"
	var q := n.get_parent()
	while q != null and q != pager:
		if String(q.name).begins_with("Bridge_"):
			return "bridges"
		q = q.get_parent()
	match DC.category_of(n, where):
		0: return "ground"
		1: return "near_trees"
		2: return "far_trees"
		3: return "undergrowth"
		4: return "cover"
		5: return "water"
		6: return "far_ground"
	return "other_region"


## Every visible-in-tree or hidden GeometryInstance3D under `root` (a hidden one still holds its buffers).
static func measure(root: Node, pager: Node) -> Dictionary:
	var by_cat := {}
	for c in CATS:
		by_cat[c] = 0
	var by_block := {}
	var verts := {}
	var seen := {}
	var n_mesh := 0
	var n_mm := 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		if n.is_queued_for_deletion():
			continue
		var bytes := 0
		var nv := 0
		if n is MeshInstance3D:
			var m := (n as MeshInstance3D).mesh
			if m != null and not seen.has(m.get_rid()):
				seen[m.get_rid()] = true
				bytes = mesh_bytes(m)
				n_mesh += 1
				if m is ArrayMesh:
					for si in m.get_surface_count():
						nv += (m as ArrayMesh).surface_get_array_len(si)
		elif n is MultiMeshInstance3D:
			var mm := (n as MultiMeshInstance3D).multimesh
			if mm != null:
				bytes = multimesh_bytes(mm)
				n_mm += 1
				if mm.mesh != null and not seen.has(mm.mesh.get_rid()):
					seen[mm.mesh.get_rid()] = true
					bytes += mesh_bytes(mm.mesh)
		else:
			continue
		if bytes == 0:
			continue
		var c := category(n, pager)
		by_cat[c] = int(by_cat[c]) + bytes
		verts[c] = int(verts.get(c, 0)) + nv
		var blk := String(DC._where(n)["block"])
		if blk != "":
			by_block[blk] = int(by_block.get(blk, 0)) + bytes
	var total := 0
	for c2: String in by_cat:
		total += int(by_cat[c2])
	return {"total": total, "by_cat": by_cat, "by_block": by_block, "meshes": n_mesh, "multimeshes": n_mm, "verts": verts,
		"region": total - int(by_cat["belorgard"])}


static func mb(bytes: int) -> String:
	return "%.1f MB" % (float(bytes) / 1048576.0)
