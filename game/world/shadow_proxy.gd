extends RefCounted
## WS9b: shadow casters for voxel worlds that draw what the visual meshes cast, in far fewer draw calls.
##
## A voxel world's visual tiles have up to three surfaces (VoxelVolume.build_mesh: solid / sway / glow), and every
## surface is drawn again in every shadow pass a tile falls in (each sun split, each omni cube face, each spot), so
## shadows were most of the hamlet's, inn's and dungeon's draw calls (BASELINE.md:140-145). Here the visual tiles
## stop casting and two kinds of shadow-only casters take over:
##   - the SOLID voxels cast through the greedy face soup VoxelVolume.build_collision makes for the same cells
##     (solid = every non-air, non-sway voxel, glow included; the same faces bound the same solid, merged into
##     rectangles: ~20x fewer triangles and position-only). It is drawn double-sided (cull_disabled), so the depth
##     the light keeps is the nearest face of each solid, exactly as with the visual faces, whatever the winding
##     (the soup winds CCW about the outward normal) and whatever the renderer does with cull modes in a shadow pass;
##   - the SWAY voxels (grass, leaves, hanging strands) cast through a twin of the visual tile that shares its mesh,
##     is SHADOWS_ONLY, and has its solid and glow surfaces overridden with an alpha-blended material: an alpha
##     surface never enters a shadow pass and a shadows-only instance never enters a camera pass, so the twin casts
##     only the sway surface, with the voxel material, so the shadows still move with the wind. No mesh is copied.
## The visual tiles draw exactly as before (cast_shadow off only). Nothing the player sees is removed.

const PROXY_GROUP := &"ws9b_shadow_proxy"

static var _caster_mat: StandardMaterial3D
static var _skip_mat: StandardMaterial3D


## The material of the solid soup: double-sided, nothing else matters in a depth-only pass.
static func caster_material() -> StandardMaterial3D:
	if _caster_mat == null:
		_caster_mat = StandardMaterial3D.new()
		_caster_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_caster_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_caster_mat.resource_name = "ws9b_shadow_caster"
	return _caster_mat


## For the surfaces of a shadow-only twin that must not cast (alpha-blended: never in a shadow pass).
static func skip_material() -> StandardMaterial3D:
	if _skip_mat == null:
		_skip_mat = StandardMaterial3D.new()
		_skip_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_skip_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_skip_mat.albedo_color = Color(0, 0, 0, 0)
		_skip_mat.resource_name = "ws9b_shadow_skip"
	return _skip_mat


## Concatenates face soups (non-indexed triangle lists, so no index offsets): one caster for several chunks.
static func merge_faces(soups: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for f: PackedVector3Array in soups:
		out.append_array(f)
	return out


## A position-only mesh of a face soup (null when empty). Safe on a worker thread.
static func soup_mesh(faces: PackedVector3Array) -> ArrayMesh:
	if faces.is_empty():
		return null
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = faces
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_name(0, "shadow_soup")
	return m


## The solid caster for a soup mesh: shadows only, double-sided.
static func soup_instance(m: ArrayMesh, node_name := "ShadowSoup") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = m
	mi.material_override = caster_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	mi.add_to_group(PROXY_GROUP)
	return mi


## True when a build_mesh tile has a sway surface (so it needs a sway twin to keep its moving shadows).
static func has_sway(m: ArrayMesh) -> bool:
	if m == null:
		return false
	for i in m.get_surface_count():
		if m.surface_get_name(i) == "sway":
			return true
	return false


## The sway twin of a visual tile (same mesh, shadows only, only the sway surface casts), or null if it has none.
static func sway_twin(m: ArrayMesh, sway_mat: Material, node_name := "SwayShadow") -> MeshInstance3D:
	if not has_sway(m):
		return null
	var mi := MeshInstance3D.new()
	mi.name = node_name
	set_sway_twin_mesh(mi, m, sway_mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	mi.add_to_group(PROXY_GROUP)
	return mi


## (Re)points a sway twin at a rebuilt tile mesh.
static func set_sway_twin_mesh(mi: MeshInstance3D, m: ArrayMesh, sway_mat: Material) -> void:
	mi.mesh = m
	for i in m.get_surface_count():
		mi.set_surface_override_material(i, sway_mat if m.surface_get_name(i) == "sway" else skip_material())


## Puts a visual tile's own shadow off (its casters are the soup and the sway twin).
static func visual_only(mi: GeometryInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
