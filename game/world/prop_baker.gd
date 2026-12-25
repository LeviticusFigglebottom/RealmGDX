extends RefCounted
## Bakes static box-built props into one mesh per moving part (WS9, docs/slice/ws9/README.md).
##
## The hamlet's stations and fair events, the inn's and dungeon's dressing, and similar props are authored as
## dozens of small MeshInstance3Ds, each with its own StandardMaterial3D. The renderer draws each one once per pass
## plus once per shadow split or omni face it falls in (docs/visual-audit/BASELINE.md section 5), so a market stall
## cost ~200 draw calls. bake() merges, under every Node3D of a subtree, the plain mesh leaves that are its direct
## children into one MeshInstance3D whose vertices carry their old material exactly: albedo (sRGB, as authored),
## roughness, metallic, specular and emission (baked_prop.gdshader). Nothing is removed and no colour changes: the
## same boxes draw with the same materials, merged.
##
## A pivot Node3D that a script animates (an arm, a leg, a tail) keeps its own baked mesh and still moves; a leaf a
## script holds and moves by itself must be passed in `keep`. Left as they are: nodes with scripts (and everything
## under them), lights, labels and particles, meshes with children, a visibility range, a skin or an overlay, and
## any material that is not a plain opaque, per-pixel, back-culled StandardMaterial3D without textures or extra
## features (rim, clearcoat, ...).

const SHADER := preload("res://world/baked_prop.gdshader")
const BAKED_NAME := "Baked"

## BaseMaterial3D flags a bakeable material may have set: vertex colour as albedo (folded into the bake), and the
## texture-only flags (texture_repeat is on by default), which mean nothing without a texture.
const _ALLOWED_FLAGS: Array[int] = [BaseMaterial3D.FLAG_ALBEDO_FROM_VERTEX_COLOR, BaseMaterial3D.FLAG_SRGB_VERTEX_COLOR,
	BaseMaterial3D.FLAG_USE_TEXTURE_REPEAT, BaseMaterial3D.FLAG_ALBEDO_TEXTURE_FORCE_SRGB]

static var _material: ShaderMaterial = null
static var _material_lock := Mutex.new()


## One shared material for every baked prop: all of them draw as one surface with one material.
static func material() -> ShaderMaterial:
	_material_lock.lock()
	var m := _material
	_material_lock.unlock()
	if is_instance_valid(m):
		return m
	m = ShaderMaterial.new()          # made outside the lock, as RigBake.material does; the first one made is everybody's
	m.shader = SHADER
	_material_lock.lock()
	if is_instance_valid(_material):
		m = _material
	else:
		_material = m
	_material_lock.unlock()
	return m


## Bakes the subtree under `root` (root included). Returns {groups, merged, kept} counts.
## `keep`: nodes (pivots or leaves) to leave alone, with everything under them. `flatten`: the whole subtree is
## static, so every leaf (outside `keep`) merges into one mesh at `root`; otherwise each child Node3D keeps its own.
## `cast_shadow_min_radius`: a baked part smaller than this (bounding radius, m) casts no shadow (0 = as authored).
## `visibility_end`: if > 0, baked parts are not drawn beyond this distance from the camera (0 = always drawn).
static func bake(root: Node3D, keep: Array = [], flatten := false, cast_shadow_min_radius := 0.0, visibility_end := 0.0) -> Dictionary:
	var keep_set := {}
	for k in keep:
		if typeof(k) != TYPE_NIL:
			keep_set[k] = true
	return _bake(root, keep_set, {}, flatten, cast_shadow_min_radius, visibility_end)


## bake() for a prop built by a script that keeps references to some of its parts: everything `holder` holds in a
## script variable (directly, or inside Arrays and Dictionaries) is safe. A held mesh, and any mesh drawn with a held
## material or mesh resource (the script may recolour, light or resize it), is left as it is; a held Node3D stays its own pivot (the script
## may turn or hide it) and the boxes under it bake into its own mesh. Everything else under `root` is merged as
## bake() does.
## `merge_shared` (WS9b): also merge the parts drawn with a held material, per material (see _bake_shared).
## `small_shadow_radius` (WS9b): afterwards, a visible mesh under `root` smaller than this (bounding radius, m) casts
## no shadow: gems, phials, glyphs, dart tips, coals; each was a draw call in every shadow face its light has.
static func bake_owned(root: Node3D, holder: Object, flatten := true, merge_shared := false, small_shadow_radius := 0.0) -> Dictionary:
	var keep_set := {}
	var pivot_set := {}
	var mats := {}
	for o: Object in held_objects(holder):
		if o is Material or o is Mesh:
			mats[o] = true
		elif o is MeshInstance3D or not (o is Node3D):
			keep_set[o] = true
		else:
			pivot_set[o] = true
	var st := _bake(root, keep_set, pivot_set, flatten, 0.0, 0.0, mats)
	if merge_shared:
		var sh := _bake_shared(root, keep_set, pivot_set, flatten, mats)
		st["shared_groups"] = sh["groups"]
		st["shared_merged"] = sh["merged"]
	if small_shadow_radius > 0.0:
		st["small_shadows_off"] = small_shadows_off(root, small_shadow_radius)
	return st


## Turns the shadow off for every visible mesh under `root` whose bounding radius (in its own scale) is below
## `radius` metres. Returns how many.
static func small_shadows_off(root: Node3D, radius: float) -> int:
	var n := 0
	for c: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var sc := mi.global_basis.get_scale() if mi.is_inside_tree() else mi.basis.get_scale()
		var box := mi.get_aabb()
		if (box.size * sc).length() * 0.5 < radius:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n += 1
	return n


## WS9b: the leaves bake() leaves alone only because they draw with a material the script holds (it lights or
## recolours them: a brazier's coals, a lamp's glass) are merged too, per pivot and per material: one mesh with
## the parts' own geometry (normals, UVs, vertex colours as built) drawn with that SAME material object, so what the
## script does to the material still shows on every part. Only opaque StandardMaterial3Ds that do not depend on the
## object's own space (no billboard, triplanar, normal map, ...); a held mesh or node is still left as it is.
static func _bake_shared(root: Node3D, keep_set: Dictionary, pivot_set: Dictionary, flatten: bool, held_mats: Dictionary) -> Dictionary:
	var stats := {"groups": 0, "merged": 0}
	if root == null or held_mats.is_empty():
		return stats
	var groups := {}       # key -> [pivot, material, Array of [leaf, xf]]
	var order: Array[String] = []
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
				var mi := c as MeshInstance3D
				var m := _shared_material(mi, held_mats)
				if m != null:
					var k := "%d:%d:%d:%d:%d:%s" % [pivot.get_instance_id(), m.get_instance_id(), int(mi.cast_shadow), mi.layers,
							int(mi.gi_mode), _format_key(mi.mesh)]
					if not groups.has(k):
						groups[k] = [pivot, m, []]
						order.append(k)
					(groups[k][2] as Array).append([mi, xf * mi.transform])
				continue
			if c is VisualInstance3D or c.get_script() != null:
				continue
			if flatten and (c as Node3D).visible and not (c as Node3D).top_level and not pivot_set.has(c):
				stack.append([c, pivot, xf * (c as Node3D).transform])
			else:
				stack.append([c, c, Transform3D.IDENTITY])
	for k: String in order:
		var g: Array = groups[k]
		var leaves: Array = g[2]
		if leaves.size() < 2:
			continue
		var first: MeshInstance3D = leaves[0][0]
		var shadow := first.cast_shadow
		var layers := first.layers
		var gi := first.gi_mode
		var mi := _merge_shared(g[0], leaves, g[1])
		if mi == null:
			continue
		mi.cast_shadow = shadow
		mi.layers = layers
		mi.gi_mode = gi
		stats["groups"] = int(stats["groups"]) + 1
		stats["merged"] = int(stats["merged"]) + leaves.size()
	return stats


## The one held material every surface of `mi` draws with, if `mi` may merge with others drawn with it; else null.
static func _shared_material(mi: MeshInstance3D, held_mats: Dictionary) -> Material:
	if mi.get_child_count() > 0 or mi.get_script() != null or mi.mesh == null or not mi.visible or mi.top_level:
		return null
	if mi.material_overlay != null or mi.transparency > 0.0 or mi.skin != null or not mi.skeleton.is_empty():
		return null
	if mi.visibility_range_begin > 0.0 or mi.visibility_range_end > 0.0 or held_mats.has(mi.mesh):
		return null
	if not (mi.mesh is PrimitiveMesh or mi.mesh is ArrayMesh) or mi.mesh.get_surface_count() != 1:
		return null
	if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).get_blend_shape_count() > 0:
		return null
	var m: Material = null
	for s in mi.mesh.get_surface_count():
		if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			return null
		var ms := _mat_of(mi, s)
		if ms == null or (m != null and ms != m):
			return null
		m = ms
	if not held_mats.has(m) or not (m is StandardMaterial3D) or m.next_pass != null:
		return null
	var sm := m as StandardMaterial3D
	if sm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or sm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS:
		return null   # sorted per object: merging would change their order
	if sm.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or sm.uv1_triplanar or sm.uv2_triplanar or sm.grow:
		return null
	if sm.get_feature(BaseMaterial3D.FEATURE_NORMAL_MAPPING) or sm.get_feature(BaseMaterial3D.FEATURE_HEIGHT_MAPPING) \
			or sm.get_feature(BaseMaterial3D.FEATURE_DETAIL) or sm.proximity_fade_enabled \
			or sm.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED:
		return null
	if sm.get_flag(BaseMaterial3D.FLAG_USE_POINT_SIZE) or sm.get_flag(BaseMaterial3D.FLAG_FIXED_SIZE) \
			or sm.get_flag(BaseMaterial3D.FLAG_PARTICLE_TRAILS_MODE):
		return null
	return m


## Which attributes a mesh's surfaces carry (parts merge only with parts that carry the same).
static func _format_key(mesh: Mesh) -> String:
	var a := (preload("res://core/stamp.gd")).read(mesh, 0)
	var k := ""
	for i in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		k += "1" if a[i] != null and a[i].size() > 0 else "0"
	return k


## Merges parts drawn with one shared material: positions, normals and tangents into `p`'s space, everything else as
## built; the material is the parts' own. Frees the originals; meta "baked_parts" counts them.
static func _merge_shared(p: Node3D, group: Array, mat: Material) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var tans := PackedFloat32Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var idx := PackedInt32Array()
	var fk := _format_key((group[0][0] as MeshInstance3D).mesh)
	for l: Array in group:
		var mi: MeshInstance3D = l[0]
		var xf: Transform3D = l[1]
		var nb := xf.basis.inverse().transposed()
		var flip := xf.basis.determinant() < 0.0
		for s in mi.mesh.get_surface_count():
			var arr := (preload("res://core/stamp.gd")).read(mi.mesh, s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var base := verts.size()
			for i in v.size():
				verts.append(xf * v[i])
			if fk[0] == "1":
				for nv: Vector3 in (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array):
					norms.append((nb * nv).normalized())
			if fk[1] == "1":
				var t: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT]
				for i in t.size() / 4:
					var tv := (xf.basis * Vector3(t[i * 4], t[i * 4 + 1], t[i * 4 + 2])).normalized()
					tans.append_array([tv.x, tv.y, tv.z, t[i * 4 + 3] * (-1.0 if flip else 1.0)])
			if fk[2] == "1":
				cols.append_array(arr[Mesh.ARRAY_COLOR])
			if fk[3] == "1":
				uvs.append_array(arr[Mesh.ARRAY_TEX_UV])
			if fk[4] == "1":
				uv2s.append_array(arr[Mesh.ARRAY_TEX_UV2])
			var n_idx := PackedInt32Array()
			var ix: Variant = arr[Mesh.ARRAY_INDEX]
			if ix is PackedInt32Array and not (ix as PackedInt32Array).is_empty():
				n_idx = ix
			else:
				n_idx.resize(v.size())
				for j in v.size():
					n_idx[j] = j
			for t in range(0, n_idx.size() - 2, 3):
				idx.append(base + n_idx[t])
				if flip:
					idx.append(base + n_idx[t + 2])
					idx.append(base + n_idx[t + 1])
				else:
					idx.append(base + n_idx[t + 1])
					idx.append(base + n_idx[t + 2])
	if verts.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	if fk[0] == "1":
		arrays[Mesh.ARRAY_NORMAL] = norms
	if fk[1] == "1":
		arrays[Mesh.ARRAY_TANGENT] = tans
	if fk[2] == "1":
		arrays[Mesh.ARRAY_COLOR] = cols
	if fk[3] == "1":
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	if fk[4] == "1":
		arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var out := MeshInstance3D.new()
	out.name = BAKED_NAME + "Shared"
	out.mesh = mesh
	out.material_override = mat
	out.set_meta(&"baked_parts", group.size())
	p.add_child(out)
	for l: Array in group:
		var mi: MeshInstance3D = l[0]
		mi.get_parent().remove_child(mi)
		mi.free()
	return out


## Every Node, Material and Mesh held in `holder`'s script variables, directly or up to three levels inside Arrays and
## Dictionaries.
static func held_objects(holder: Object) -> Array[Object]:
	var out: Array[Object] = []
	if holder == null:
		return out
	for prop: Dictionary in holder.get_property_list():
		if (int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0:
			continue
		_collect(holder.get(StringName(prop["name"])), out, 3)
	return out


static func _collect(v: Variant, out: Array[Object], depth: int) -> void:
	if typeof(v) == TYPE_OBJECT:
		if is_instance_valid(v) and (v is Node or v is Material or v is Mesh):
			out.append(v as Object)
	elif depth > 0 and v is Array:
		for e: Variant in v:
			_collect(e, out, depth - 1)
	elif depth > 0 and v is Dictionary:
		for e: Variant in (v as Dictionary).values():
			_collect(e, out, depth - 1)


## True when `mi` draws a mesh or a material in `mats` (resources a script holds and may change).
static func _uses_material(mi: MeshInstance3D, mats: Dictionary) -> bool:
	if mats.is_empty():
		return false
	if mats.has(mi.mesh):
		return true
	for s in mi.mesh.get_surface_count():
		if mats.has(_mat_of(mi, s)):
			return true
	return false


static func _bake(root: Node3D, keep_set: Dictionary, pivot_set: Dictionary, flatten: bool, cast_shadow_min_radius: float,
		visibility_end: float, held_mats: Dictionary = {}) -> Dictionary:
	var stats := {"groups": 0, "merged": 0, "kept": 0}
	if not is_instance_valid(root):
		return stats
	# pivot -> Array of [leaf, transform relative to the pivot]
	var groups := {}
	var order: Array[Node3D] = []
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
				if _bakeable(c as MeshInstance3D) and not _uses_material(c as MeshInstance3D, held_mats):
					if not groups.has(pivot):
						groups[pivot] = []
						order.append(pivot)
					(groups[pivot] as Array).append([c, xf * (c as Node3D).transform])
				continue
			if c is VisualInstance3D or is_instance_valid(c.get_script()):
				continue   # lights, labels, particles; a scripted node owns its children
			if flatten and (c as Node3D).visible and not (c as Node3D).top_level and not pivot_set.has(c):
				stack.append([c, pivot, xf * (c as Node3D).transform])
			else:
				stack.append([c, c, Transform3D.IDENTITY])
	for p: Node3D in order:
		var leaves: Array = groups[p]
		# One mesh per (shadow setting, render layers, GI mode): those are per instance, not per vertex.
		var by_key := {}
		var keys: Array[String] = []
		for l: Array in leaves:
			var lm: MeshInstance3D = l[0]
			var k := "%d:%d:%d" % [int(lm.cast_shadow), lm.layers, int(lm.gi_mode)]
			if not by_key.has(k):
				by_key[k] = []
				keys.append(k)
			(by_key[k] as Array).append(l)
		for k: String in keys:
			var group: Array = by_key[k]
			if group.size() < 2:
				stats["kept"] = int(stats["kept"]) + group.size()
				continue
			var first: MeshInstance3D = group[0][0]
			var shadow := first.cast_shadow
			var layers := first.layers
			var gi := first.gi_mode
			var mi := _merge(p, group)
			if not is_instance_valid(mi):
				continue
			mi.cast_shadow = shadow
			mi.layers = layers
			mi.gi_mode = gi
			if cast_shadow_min_radius > 0.0 and mi.get_aabb().size.length() * 0.5 < cast_shadow_min_radius:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if visibility_end > 0.0:
				mi.visibility_range_end = visibility_end
				mi.visibility_range_end_margin = visibility_end * 0.1
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			stats["groups"] = int(stats["groups"]) + 1
			stats["merged"] = int(stats["merged"]) + group.size()
	return stats


## How many MeshInstance3Ds under `root` (root's descendants) are plain enough to bake.
static func count_bakeable(root: Node) -> int:
	var n := 0
	for c: Node in root.find_children("*", "MeshInstance3D", true, false):
		if _bakeable(c as MeshInstance3D):
			n += 1
	return n


static func _mat_of(mi: MeshInstance3D, surface: int) -> Material:
	if is_instance_valid(mi.material_override):
		return mi.material_override
	var m := mi.get_surface_override_material(surface)
	if is_instance_valid(m):
		return m
	return mi.mesh.surface_get_material(surface) if is_instance_valid(mi.mesh) else null


static func _bakeable(mi: MeshInstance3D) -> bool:
	if float(mi.get_child_count()) > 0 or is_instance_valid(mi.get_script()) or not is_instance_valid(mi.mesh) or not mi.visible or mi.top_level:
		return false
	if is_instance_valid(mi.material_overlay) or mi.transparency > 0.0 or is_instance_valid(mi.skin) or not mi.skeleton.is_empty():
		return false
	if mi.visibility_range_begin > 0.0 or mi.visibility_range_end > 0.0:
		return false
	if not (mi.mesh is PrimitiveMesh or mi.mesh is ArrayMesh):
		return false
	if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).get_blend_shape_count() > 0:
		return false
	if mi.mesh.get_surface_count() == 0:
		return false
	for s in mi.mesh.get_surface_count():
		if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			return false
		if not _material_bakeable(_mat_of(mi, s)):
			return false
	return true


static func _material_bakeable(m: Material) -> bool:
	if not is_instance_valid(m):
		return true   # the engine default: white, roughness 1
	if not (m is StandardMaterial3D) or is_instance_valid(m.next_pass):
		return false
	var sm := m as StandardMaterial3D
	if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or sm.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL:
		return false
	if sm.blend_mode != BaseMaterial3D.BLEND_MODE_MIX or sm.cull_mode != BaseMaterial3D.CULL_BACK:
		return false
	if sm.depth_draw_mode != BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY or sm.diffuse_mode != BaseMaterial3D.DIFFUSE_BURLEY:
		return false
	if sm.specular_mode != BaseMaterial3D.SPECULAR_SCHLICK_GGX or sm.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED:
		return false
	if is_instance_valid(sm.albedo_texture) or is_instance_valid(sm.emission_texture) or sm.grow or sm.proximity_fade_enabled:
		return false
	if sm.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED:
		return false
	for f in BaseMaterial3D.FEATURE_MAX:
		if f != BaseMaterial3D.FEATURE_EMISSION and sm.get_feature(f):
			return false
	for f in BaseMaterial3D.FLAG_MAX:
		if sm.get_flag(f) and not (f in _ALLOWED_FLAGS):
			return false
	if sm.emission_enabled and sm.emission_operator != BaseMaterial3D.EMISSION_OP_ADD:
		return false
	return true


## Merges `group` ([MeshInstance3D, transform relative to `p`] pairs) into one new child of `p`; frees the
## originals. The new node's meta "baked_parts" is how many meshes it replaced.
## Per vertex: COLOR = albedo in sRGB (the 8-bit vertex colour keeps authored colours exact; the shader converts),
## UV = (roughness, metallic), CUSTOM0 = (linear emission * energy, specular).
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
		var flip := xf.basis.determinant() < 0.0
		for s in mi.mesh.get_surface_count():
			var arr := (preload("res://core/stamp.gd")).read(mi.mesh, s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nrm: Variant = arr[Mesh.ARRAY_NORMAL]
			var vc: Variant = arr[Mesh.ARRAY_COLOR]
			var ix: Variant = arr[Mesh.ARRAY_INDEX]
			var m := _mat_of(mi, s) as StandardMaterial3D
			var alb := Color.WHITE
			var rough := 1.0
			var metal := 0.0
			var spec := 0.5
			var emit := Color(0, 0, 0)
			var use_vc := false
			var vc_srgb := false
			if is_instance_valid(m):
				alb = m.albedo_color
				rough = m.roughness
				metal = m.metallic
				spec = m.metallic_specular
				use_vc = m.vertex_color_use_as_albedo
				vc_srgb = m.vertex_color_is_srgb
				if m.emission_enabled:
					var e := m.emission.srgb_to_linear()
					var en := m.emission_energy_multiplier
					emit = Color(e.r * en, e.g * en, e.b * en)
			var has_vc := use_vc and vc is PackedColorArray and (vc as PackedColorArray).size() == v.size()
			var has_n := nrm is PackedVector3Array and (nrm as PackedVector3Array).size() == v.size()
			var base := verts.size()
			for i in v.size():
				verts.append(xf * v[i])
				norms.append((nb * (nrm as PackedVector3Array)[i]).normalized() if has_n else Vector3.UP)
				var c := Color(alb.r, alb.g, alb.b, 1.0)
				if has_vc:
					# The material multiplies albedo by the vertex colour in linear space; do the same, store sRGB.
					var cv: Color = (vc as PackedColorArray)[i]
					if vc_srgb:
						cv = cv.srgb_to_linear()
					var la := alb.srgb_to_linear()
					c = Color(la.r * cv.r, la.g * cv.g, la.b * cv.b, 1.0).linear_to_srgb()
				cols.append(c)
				uvs.append(Vector2(rough, metal))
				cust.append(emit.r)
				cust.append(emit.g)
				cust.append(emit.b)
				cust.append(spec)
			var n_idx := PackedInt32Array()
			if ix is PackedInt32Array and not (ix as PackedInt32Array).is_empty():
				n_idx = ix
			else:
				n_idx.resize(v.size())
				for j in v.size():
					n_idx[j] = j
			# A mirrored transform flips the winding; swap two corners so front faces stay front faces.
			for t in range(0, n_idx.size() - 2, 3):
				idx.append(base + n_idx[t])
				if flip:
					idx.append(base + n_idx[t + 2])
					idx.append(base + n_idx[t + 1])
				else:
					idx.append(base + n_idx[t + 1])
					idx.append(base + n_idx[t + 2])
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
	out.set_meta(&"baked_parts", group.size())
	p.add_child(out)
	for l: Array in group:
		var mi: MeshInstance3D = l[0]
		mi.get_parent().remove_child(mi)
		mi.free()
	return out
