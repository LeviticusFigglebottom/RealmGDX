extends RefCounted
## Bakes static box-built props into one mesh per moving part (WS9, docs/visual-audit/perf-scenes/README.md).
##
## The hamlet's stations and fair events, and props elsewhere, are authored as dozens of small MeshInstance3Ds, each
## with its own StandardMaterial3D. The renderer draws each one once per pass plus once per shadow split it falls in
## (docs/visual-audit/BASELINE.md section 5), so a market stall cost ~200 draw calls. bake() merges, under every
## Node3D of a subtree, the plain mesh leaves that are its direct children into one MeshInstance3D whose vertices
## carry their old material (albedo, roughness, metallic, emission: baked_prop.gdshader). A pivot Node3D that a
## script animates (an arm, a leg, a tail) keeps its own baked mesh and still moves; a leaf a script holds and moves
## by itself must be passed in `keep` (or not be a plain leaf). Transparent, textured, unshaded or double-sided
## materials, and nodes with scripts or children, are left as they are.

const SHADER := preload("res://world/hamlet/baked_prop.gdshader")
const BAKED_NAME := "Baked"

static var _material: ShaderMaterial = null


## One shared material for every baked prop: all of them draw as one surface.
static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	return _material


## Bakes the subtree under `root` (root included). Returns {groups, merged, kept} counts.
## `keep`: nodes (pivots or leaves) to leave alone, with everything under them. `flatten`: the whole subtree is
## static, so every leaf (outside `keep`) merges into one mesh at `root`; otherwise each pivot Node3D keeps its own.
## `cast_shadow_min_radius`: a baked part smaller than this (bounding radius, m) casts no shadow (0 = as authored).
## `visibility_end`: if > 0, baked parts are not drawn beyond this distance from the camera.
static func bake(root: Node3D, keep: Array = [], flatten := false, cast_shadow_min_radius := 0.0, visibility_end := 0.0) -> Dictionary:
	var stats := {"groups": 0, "merged": 0, "kept": 0}
	var keep_set := {}
	for k in keep:
		if k != null:
			keep_set[k] = true
	# pivot -> Array of [leaf, transform relative to the pivot]
	var groups := {}
	var stack: Array = [[root, root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var e: Array = stack.pop_back()
		var n: Node3D = e[0]
		var pivot: Node3D = e[1]
		var xf: Transform3D = e[2]
		for c in n.get_children():
			if keep_set.has(c) or not (c is Node3D):
				continue
			if c is MeshInstance3D:
				if _bakeable(c as MeshInstance3D):
					if not groups.has(pivot):
						groups[pivot] = []
					(groups[pivot] as Array).append([c, xf * (c as Node3D).transform])
				continue
			if flatten and c.get_script() == null and (c as Node3D).visible:
				stack.append([c, pivot, xf * (c as Node3D).transform])
			else:
				stack.append([c, c, Transform3D.IDENTITY])
	for p: Node3D in groups:
		var leaves: Array = groups[p]
		if leaves.size() < 2:
			stats["kept"] = int(stats["kept"]) + leaves.size()
			continue
		var by_shadow := {}
		for l: Array in leaves:
			var k := int((l[0] as MeshInstance3D).cast_shadow)
			if not by_shadow.has(k):
				by_shadow[k] = []
			(by_shadow[k] as Array).append(l)
		for k: int in by_shadow:
			var group: Array = by_shadow[k]
			var mi := _merge(p, group)
			if mi == null:
				continue
			mi.cast_shadow = k as GeometryInstance3D.ShadowCastingSetting
			if cast_shadow_min_radius > 0.0 and mi.get_aabb().size.length() * 0.5 < cast_shadow_min_radius:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if visibility_end > 0.0:
				mi.visibility_range_end = visibility_end
				mi.visibility_range_end_margin = visibility_end * 0.1
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			stats["groups"] = int(stats["groups"]) + 1
			stats["merged"] = int(stats["merged"]) + group.size()
	return stats


static func _mat_of(mi: MeshInstance3D, surface: int) -> Material:
	if mi.material_override != null:
		return mi.material_override
	var m := mi.get_surface_override_material(surface)
	if m != null:
		return m
	return mi.mesh.surface_get_material(surface) if mi.mesh != null else null


static func _bakeable(mi: MeshInstance3D) -> bool:
	if mi.get_child_count() > 0 or mi.get_script() != null or mi.mesh == null or not mi.visible:
		return false
	if mi.material_overlay != null or mi.transparency > 0.0:
		return false
	if not (mi.mesh is PrimitiveMesh or mi.mesh is ArrayMesh):
		return false
	for s in mi.mesh.get_surface_count():
		if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			return false
		var m := _mat_of(mi, s)
		if m == null:
			continue
		if not (m is StandardMaterial3D):
			return false
		var sm := m as StandardMaterial3D
		if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or sm.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL:
			return false
		if sm.cull_mode != BaseMaterial3D.CULL_BACK or sm.albedo_texture != null or sm.emission_texture != null:
			return false
		if sm.normal_enabled or sm.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or sm.next_pass != null:
			return false
		if sm.emission_enabled and sm.emission_operator != BaseMaterial3D.EMISSION_OP_ADD:
			return false
	return true


## Merges `group` ([MeshInstance3D, transform relative to `p`] pairs) into one new child of `p`; frees the
## originals. The new node's meta "baked_parts" is how many meshes it replaced.
static func _merge(p: Node3D, group: Array) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var cust := PackedFloat32Array()
	var idx := PackedInt32Array()
	for l: Array in group:
		var mi: MeshInstance3D = l[0]
		var xf: Transform3D = l[1]
		var nb := xf.basis.inverse().transposed()
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nrm: Variant = arr[Mesh.ARRAY_NORMAL]
			var vc: Variant = arr[Mesh.ARRAY_COLOR]
			var ix: Variant = arr[Mesh.ARRAY_INDEX]
			var m := _mat_of(mi, s) as StandardMaterial3D
			var alb := Color.WHITE
			var rough := 1.0
			var metal := 0.0
			var emit := Color(0, 0, 0)
			var use_vc := false
			if m != null:
				alb = m.albedo_color.srgb_to_linear()
				rough = m.roughness
				metal = m.metallic
				use_vc = m.vertex_color_use_as_albedo
				if m.emission_enabled:
					var e := m.emission.srgb_to_linear()
					emit = Color(e.r * m.emission_energy_multiplier, e.g * m.emission_energy_multiplier, e.b * m.emission_energy_multiplier)
			var base := verts.size()
			for i in v.size():
				verts.append(xf * v[i])
				norms.append((nb * (nrm as PackedVector3Array)[i]).normalized() if nrm is PackedVector3Array else Vector3.UP)
				var c := alb
				if use_vc and vc is PackedColorArray:
					var cv: Color = (vc as PackedColorArray)[i]
					if m.vertex_color_is_srgb:
						cv = cv.srgb_to_linear()
					c = Color(c.r * cv.r, c.g * cv.g, c.b * cv.b)
				cols.append(c)
				uvs.append(Vector2(rough, metal))
				cust.append(emit.r)
				cust.append(emit.g)
				cust.append(emit.b)
				cust.append(1.0)
			if ix is PackedInt32Array and not (ix as PackedInt32Array).is_empty():
				for j: int in ix:
					idx.append(base + j)
			else:
				for j in v.size():
					idx.append(base + j)
	if verts.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_CUSTOM0] = cust
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
			Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh.surface_set_material(0, material())
	var out := MeshInstance3D.new()
	out.name = BAKED_NAME
	out.mesh = mesh
	var first: MeshInstance3D = group[0][0]
	out.layers = first.layers
	out.set_meta(&"baked_parts", group.size())
	p.add_child(out)
	for l: Array in group:
		var mi: MeshInstance3D = l[0]
		mi.get_parent().remove_child(mi)
		mi.free()
	return out
