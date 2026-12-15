class_name AiProps
extends RefCounted
## Small hand props and seat furniture for the valley's people, built from boxes on the 1/16 m voxel grid. Every prop
## kind is ONE shared mesh with ONE shared material, so twelve tankards are one draw call (BASELINE.md section 5:
## identical mesh and material collapse to a single call). Benches, stools and tables are merged into one mesh.
## These are AI-owned stand-ins: the Gear track owns real held items and the World track owns real furniture
## (requests G-4 and W-1); the pose loops only need something in the hand and something to sit on.

const S := 1.0 / 16.0
const WOOD := Color(0.42, 0.29, 0.17)
const WOOD_DARK := Color(0.29, 0.20, 0.12)
const WOOD_PALE := Color(0.58, 0.45, 0.29)
const IRON := Color(0.23, 0.24, 0.26)
const STEEL := Color(0.52, 0.54, 0.57)
const CLOTH := Color(0.66, 0.58, 0.42)
const STRAW := Color(0.74, 0.63, 0.34)
const FOAM := Color(0.90, 0.87, 0.78)
const PAGE := Color(0.84, 0.79, 0.66)
const LEATHER := Color(0.36, 0.22, 0.14)
const GLOW := Color(1.0, 0.72, 0.30)

static var _meshes: Dictionary = {}
static var _mat: StandardMaterial3D = null
static var _glow_mat: StandardMaterial3D = null


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.roughness = 0.88
		_mat.metallic = 0.0
	return _mat


static func glow_material() -> StandardMaterial3D:
	if _glow_mat == null:
		_glow_mat = StandardMaterial3D.new()
		_glow_mat.albedo_color = GLOW
		_glow_mat.emission_enabled = true
		_glow_mat.emission = GLOW
		_glow_mat.emission_energy_multiplier = 2.4
	return _glow_mat


## Drop the shared resources (scene teardown, so nothing outlives the run).
static func clear_cache() -> void:
	_meshes.clear()
	_mat = null
	_glow_mat = null


## Adds an axis-aligned box given in voxels (centre, size) through `xf`.
static func add_box(st: SurfaceTool, centre_vox: Vector3, size_vox: Vector3, col: Color, xf: Transform3D = Transform3D.IDENTITY) -> void:
	var c := centre_vox * S
	var h := size_vox * S * 0.5
	var faces := [
		[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)], [Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
		[Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)], [Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
		[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)], [Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)],
	]
	for f: Array in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var o := c + n * h.abs().dot(n.abs())
		var du := u * h.abs().dot(u.abs())
		var dv := v * h.abs().dot(v.abs())
		# A little face shading so a one-colour box still reads as a solid.
		var shade := 1.0 if n.y > 0.5 else (0.72 if n.y < -0.5 else (0.90 if absf(n.x) > 0.5 else 0.82))
		var fc := Color(col.r * shade, col.g * shade, col.b * shade)
		var quad := [o - du - dv, o + du - dv, o + du + dv, o - du + dv]
		for tri: Array in [[0, 2, 1], [0, 3, 2]]:
			for k: int in tri:
				st.set_color(fc)
				st.set_normal(xf.basis * n)
				st.add_vertex(xf * (quad[k] as Vector3))


static func _boxes_for(kind: StringName) -> Array:
	# [centre (vox), size (vox), colour]. Held props: the hand is the origin, +z points out of the fist.
	match kind:
		&"hammer":
			return [[Vector3(0, 0, 2.5), Vector3(1, 1, 7), WOOD], [Vector3(0, 0, 6.0), Vector3(2, 4, 2), IRON]]
		&"poker":
			return [[Vector3(0, 0, 6.0), Vector3(1, 1, 14), IRON], [Vector3(0, -1, 12.5), Vector3(1, 2, 1), IRON]]
		&"broom":
			return [[Vector3(0, 0, 8.0), Vector3(1, 1, 20), WOOD_PALE], [Vector3(0, 0, 19.5), Vector3(5, 2, 5), STRAW]]
		&"tankard":
			return [[Vector3(0, 0.5, 1.5), Vector3(3, 4, 3), WOOD_DARK], [Vector3(0, 2.5, 1.5), Vector3(2, 1, 2), FOAM], [Vector3(0, 0.5, 3.5), Vector3(1, 2, 1), IRON]]
		&"sack":
			return [[Vector3(0, -1.0, 4.0), Vector3(7, 8, 6), CLOTH], [Vector3(0, 3.5, 4.0), Vector3(3, 2, 3), CLOTH]]
		&"hoe":
			return [[Vector3(0, 0, 9.0), Vector3(1, 1, 24), WOOD_PALE], [Vector3(0, -1.5, 20.5), Vector3(4, 3, 1), IRON]]
		&"waster":
			return [[Vector3(0, 0, 7.5), Vector3(1, 2, 15), WOOD_PALE], [Vector3(0, 0, 2.5), Vector3(5, 1, 1), WOOD], [Vector3(0, 0, 0.0), Vector3(1, 1, 3), LEATHER]]
		&"spear":
			return [[Vector3(0, 0, 6.0), Vector3(1, 1, 34), WOOD], [Vector3(0, 0, 24.5), Vector3(1, 2, 4), STEEL]]
		&"ledger":
			return [[Vector3(0, 1.0, 2.5), Vector3(5, 1, 6), LEATHER], [Vector3(0, 1.75, 2.5), Vector3(4, 0.5, 5), PAGE]]
		&"lantern":
			return [[Vector3(0, -1.0, 1.0), Vector3(1, 3, 1), IRON], [Vector3(0, -3.0, 1.0), Vector3(4, 1, 4), IRON],
				[Vector3(0, -8.0, 1.0), Vector3(4, 1, 4), IRON], [Vector3(-1.5, -5.5, -0.5), Vector3(1, 4, 1), IRON],
				[Vector3(1.5, -5.5, -0.5), Vector3(1, 4, 1), IRON], [Vector3(-1.5, -5.5, 2.5), Vector3(1, 4, 1), IRON],
				[Vector3(1.5, -5.5, 2.5), Vector3(1, 4, 1), IRON]]
		&"lantern_glow":
			return [[Vector3(0, -5.5, 1.0), Vector3(2, 4, 2), GLOW]]
	return []


static func mesh_for(kind: StringName) -> ArrayMesh:
	if _meshes.has(kind):
		return _meshes[kind] as ArrayMesh
	var boxes := _boxes_for(kind)
	if boxes.is_empty():
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b: Array in boxes:
		add_box(st, b[0] as Vector3, b[1] as Vector3, b[2] as Color)
	var m := st.commit()
	_meshes[kind] = m
	return m


## A node to hang on a hand socket. Props cast no shadow: at this size the shadow is noise and each would cost up to
## four more draw calls.
static func make_prop(kind: StringName) -> Node3D:
	var m := mesh_for(kind)
	if m == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = "Prop_" + String(kind)
	mi.mesh = m
	mi.material_override = material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind == &"lantern":
		var g := MeshInstance3D.new()
		g.name = "Glow"
		g.mesh = mesh_for(&"lantern_glow")
		g.material_override = glow_material()
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(g)
	return mi


## One merged mesh for every seat and table of the town. `seats`: [{pos: Vector3, yaw, kind}], `tables`:
## [{pos: Vector3, yaw, size: Vector2}]. Seat tops are 7 voxels high (SCALE.md bench, NpcAssembler.apply_posture).
static func build_furniture(seats: Array, tables: Array) -> ArrayMesh:
	if seats.is_empty() and tables.is_empty():
		return null
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s_v: Variant in seats:
		var s := s_v as Dictionary
		# The sitter's hips rest 3 voxels behind where they stand (the rig's sit pose), so the plank sits there.
		var xf := Transform3D(Basis(Vector3.UP, float(s["yaw"])), s["pos"] as Vector3)
		if String(s.get("kind", "bench")) == "stool":
			add_box(st, Vector3(0, 6.5, -3), Vector3(6, 1, 6), WOOD, xf)
			for lx: float in [-2.0, 2.0]:
				for lz: float in [-5.0, -1.0]:
					add_box(st, Vector3(lx, 3.0, lz), Vector3(1, 6, 1), WOOD_DARK, xf)
		else:
			add_box(st, Vector3(0, 6.5, -3), Vector3(16, 1, 6), WOOD, xf)
			add_box(st, Vector3(-6, 3.0, -3), Vector3(1, 6, 5), WOOD_DARK, xf)
			add_box(st, Vector3(6, 3.0, -3), Vector3(1, 6, 5), WOOD_DARK, xf)
			add_box(st, Vector3(0, 4.0, -3), Vector3(11, 1, 1), WOOD_DARK, xf)
	for t_v: Variant in tables:
		var t := t_v as Dictionary
		var xf := Transform3D(Basis(Vector3.UP, float(t["yaw"])), t["pos"] as Vector3)
		var sz := t["size"] as Vector2
		var wx := roundf(sz.x / S)
		var wz := roundf(sz.y / S)
		add_box(st, Vector3(0, 11.5, 0), Vector3(wx, 1, wz), WOOD_PALE, xf)
		for lx: float in [-(wx * 0.5 - 4.0), wx * 0.5 - 4.0]:
			add_box(st, Vector3(lx, 5.5, 0), Vector3(1, 11, wz - 2.0), WOOD_DARK, xf)
			add_box(st, Vector3(lx, 0.5, 0), Vector3(2, 1, wz), WOOD_DARK, xf)
		add_box(st, Vector3(0, 6.0, 0), Vector3(wx - 8.0, 1, 1), WOOD_DARK, xf)
	return st.commit()
