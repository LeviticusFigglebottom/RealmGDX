class_name ValleyCanvas
extends RefCounted
## Cloud W looks: the camp's cloth and hides as shaped meshes (INBOX_W 2026-12-21: "shaped or smoothed meshes" where the
## form conveys the feeling). Canvas sags between its poles and in every panel, a bell tent's cone bellies between
## its seams over a scalloped valance, a ram's roof is lapped courses of wet hides laced down, and the guy lines are
## thin taut ropes to pegs -- forms a one-voxel-thick shell drew as thousands of steps (a ridge tent was ~75 000
## vertices in voxels; here a few thousand). Faceted (flat normals per facet about a quarter metre across) and painted
## per panel in the voxels' palette (aip_stations / aip_siege colours), so it stays one family with the poles, the
## groundsheet and the bedding the voxel model keeps (tools/ai_props/aip_siege.py exports each model's `canvas` spec).
## Everything here is in the model's own frame in voxels (1/16 m), scaled to metres on output; one material for all
## canvas (vertex colour, both sides lit), so the whole camp's canvas is ONE mesh, one draw call.

const S := 1.0 / 16.0

const CANVAS := Color("#b7a784")
const CANVAS_D := Color("#9b8b69")
const CANVAS_S := Color("#847558")
const WINE := Color("#5c2a2c")
const GOLD := Color("#9a7d3c")
const HIDE := Color("#6e553c")
const HIDE_D := Color("#58432f")
const HIDE_L := Color("#86694a")
const ROPE := Color("#a8946a")
const PEG := Color("#523720")
const DARK := Color("#2a2219")

static var _material: StandardMaterial3D = null

var verts := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var xf := Transform3D.IDENTITY        # the placement (metres) applied as triangles are added


static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 0.95
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
		_material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_material.resource_name = "ValleyCanvas"
	return _material


## Adds the model's canvas (its `canvas` spec from voxel_props.json) through `p_xf`. False when it has none.
func add_model(model: String, p_xf: Transform3D) -> bool:
	var spec: Dictionary = AiVoxelModels.model(model).get("canvas", {})
	if spec.is_empty():
		return false
	xf = p_xf
	match String(spec.get("kind", "")):
		"ridge":
			_ridge(spec)
		"bell":
			_bell(spec)
		"lean":
			_lean(spec)
		"hide_roof":
			_hide_roof(spec)
		"stakes":
			for st: Variant in (spec.get("stakes", []) as Array):
				var a: Array = st
				stake(Vector3(float(a[0]), 1.0, float(a[1])), float(a[2]), float(a[3]), float(a[4]), int(a[0] * 7.0) + int(a[2]))
	for g: Variant in (spec.get("guys", []) as Array):
		var a: Array = g
		rope(Vector3(float(a[0]), float(a[1]), float(a[2])), Vector3(float(a[3]), 2.6, float(a[4])))
		peg(Vector3(float(a[3]), 0.0, float(a[4])))
	return true


func mesh() -> ArrayMesh:
	if verts.is_empty():
		return null
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	out.surface_set_material(0, material())
	return out


# ------------------------------------------------------------------ primitives (voxel units in, metres out)

## Darker near the ground and in the folds: the voxels' baked AO, painted.
static func _shade(c: Color, y: float) -> Color:
	return c * lerpf(0.68, 1.0, clampf(y / 9.0, 0.0, 1.0))


func tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var pa := xf * (a * S)
	var pb := xf * (b * S)
	var pc := xf * (c * S)
	var n := (pb - pa).cross(pc - pa)
	n = n.normalized() if n.length() > 1e-9 else Vector3.UP
	verts.append_array([pa, pb, pc])
	normals.append_array([n, n, n])
	colors.append_array([_shade(col, a.y), _shade(col, b.y), _shade(col, c.y)])


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	tri(a, b, c, col)
	tri(a, c, d, col)


## A taut rope from a to b: two crossed thin strips (about 1.5 cm).
func rope(a: Vector3, b: Vector3, col: Color = ROPE) -> void:
	var d := (b - a).normalized()
	var s1 := d.cross(Vector3.UP).normalized() * 0.13
	if s1.length() < 0.01:
		s1 = Vector3(0.13, 0.0, 0.0)
	var s2 := d.cross(s1).normalized() * 0.13
	quad(a - s1, b - s1, b + s1, a + s1, col)
	quad(a - s2, b - s2, b + s2, a + s2, col)


## A tent peg driven in at p (ground): a small square stake, its head showing.
func peg(p: Vector3) -> void:
	var h := 3.0
	var r := 0.35
	var c := [Vector3(-r, 0, -r), Vector3(r, 0, -r), Vector3(r, 0, r), Vector3(-r, 0, r)]
	for i in 4:
		var a: Vector3 = p + c[i]
		var b: Vector3 = p + c[(i + 1) % 4]
		quad(a, b, b + Vector3(0, h, 0), a + Vector3(0, h, 0), PEG)
	quad(p + c[0] + Vector3(0, h, 0), p + c[1] + Vector3(0, h, 0), p + c[2] + Vector3(0, h, 0), p + c[3] + Vector3(0, h, 0), PEG)


## A split stake rammed in at `foot`: a six-sided trunk `h` high (bark, each face its own tone), leaning `lean`
## voxels along x at the top, cut to a point over its last six voxels with the fresh wood showing.
func stake(foot: Vector3, h_: float, lean: float, r: float, seed: int) -> void:
	const SIDES := 6
	var tip_at := h_ - 6.0
	var top := foot + Vector3(lean, tip_at, 0.0)
	var point := foot + Vector3(lean * 1.15, h_, 0.0)
	var bark := [Color("#4a3825"), Color("#523720"), Color("#5a4630")]
	for i in SIDES:
		var a0 := TAU * float(i) / SIDES + float(seed % 7) * 0.3
		var a1 := TAU * float(i + 1) / SIDES + float(seed % 7) * 0.3
		var o0 := Vector3(cos(a0) * r, 0.0, sin(a0) * r)
		var o1 := Vector3(cos(a1) * r, 0.0, sin(a1) * r)
		quad(foot + o0, foot + o1, top + o1, top + o0, bark[(i + seed) % 3] as Color)
		tri(top + o0, top + o1, point, Color("#a88a5e") if (i + seed) % 4 else Color("#8f7650"))


# ------------------------------------------------------------------ the shapes

## A ridge tent: two sagging slopes from the ridge to the ground, the end walls, the doorway at the front (z1 + 1)
## with its flap rolled and tied back. Spec in voxels: w, h, z0, z1, sag, door, tied, salt.
func _ridge(sp: Dictionary) -> void:
	var w := float(sp["w"])
	var h := float(sp["h"])
	var z0 := float(sp["z0"])
	var z1 := float(sp["z1"]) + 1.0
	var sag := float(sp["sag"])
	var door := float(sp["door"])
	var salt := int(sp.get("salt", 0))
	var roof := func(x: float, z: float) -> float:
		var t := (z - z0) / (z1 - z0)
		var ridge := h - sag * sin(PI * t)
		var fx := absf(x) / w
		return maxf(0.0, ridge * (1.0 - fx) - 1.3 * sin(PI * t) * sin(PI * minf(1.0, fx)))
	const NX := 8
	const NZ := 12
	for side: float in [-1.0, 1.0]:
		for i in NX:
			for k in NZ:
				var xa := side * w * float(i) / NX
				var xb := side * w * float(i + 1) / NX
				var za := lerpf(z0, z1, float(k) / NZ)
				var zb := lerpf(z0, z1, float(k + 1) / NZ)
				var panel := int(float(k) / NZ * 4.0) + (1 if side < 0.0 else 0) + salt
				var col := CANVAS if panel % 3 else CANVAS_D
				if (i * 7 + k * 3 + salt) % 11 == 0:
					col = CANVAS_S                                      # a weathered cloth
				quad(Vector3(xa, roof.call(xa, za), za), Vector3(xb, roof.call(xb, za), za),
					Vector3(xb, roof.call(xb, zb), zb), Vector3(xa, roof.call(xa, zb), zb), col)
	# The end walls: columns from the ground (or the door's head) up to the roof line.
	for front: bool in [false, true]:
		var z := z1 if front else z0
		var n := 2 * NX
		for i in n:
			var xa := -w + 2.0 * w * float(i) / n
			var xb := -w + 2.0 * w * float(i + 1) / n
			var base := 0.0
			if front and absf((xa + xb) * 0.5) < door:
				base = minf(22.0, roof.call((xa + xb) * 0.5, z) - 0.5)
			var ya: float = roof.call(xa, z)
			var yb: float = roof.call(xb, z)
			if ya <= base and yb <= base:
				continue
			quad(Vector3(xa, base, z), Vector3(xb, base, z), Vector3(xb, maxf(base, yb), z), Vector3(xa, maxf(base, ya), z), CANVAS_D if front else CANVAS_S)
		if front:
			# The dark inside seen through the doorway (a hanging inner curtain at the back of the porch).
			quad(Vector3(-door, 0.0, z - 10.0), Vector3(door, 0.0, z - 10.0), Vector3(door, 20.0, z - 10.0), Vector3(-door, 20.0, z - 10.0), DARK)
	# The flap rolled and tied back to one side of the door.
	var tx := float(sp.get("tied", 1)) * (door + 1.0)
	var fz := z1 + 0.6
	quad(Vector3(tx, 1.0, fz), Vector3(tx + signf(tx) * 2.2, 1.0, fz + 0.6), Vector3(tx + signf(tx) * 2.6, 21.0, fz + 0.6), Vector3(tx, 21.0, fz), CANVAS_S)
	quad(Vector3(-tx, 2.0, fz), Vector3(-tx * 0.15, 2.0, fz + 0.3), Vector3(-tx * 0.05, 21.0, fz + 0.2), Vector3(-tx, 21.0, fz), CANVAS_D)   # the other half let down
	rope(Vector3(tx, 13.0, fz + 0.8), Vector3(tx + signf(tx) * 2.6, 13.0, fz + 0.8))


## A bell tent: a cone from the crown over the eave, bellied between its seams, a short wall, a scalloped valance, the
## door slit tied open at +z. Spec: r, wall, top, seams, lord, salt.
func _bell(sp: Dictionary) -> void:
	var r := float(sp["r"])
	var wall := float(sp["wall"])
	var top := float(sp["top"])
	var seams := int(sp["seams"])
	var lord := bool(sp.get("lord", false))
	var cone := func(d: float, ang: float) -> float:
		var t := d / r
		return top - (top - wall) * t - 1.6 * absf(sin(ang * float(seams) * 0.5)) * sin(PI * t)
	const NA := 48
	const NR := 6
	var door_half := 0.22                               # radians either side of +z
	for j in NA:
		var a0 := TAU * float(j) / NA
		var a1 := TAU * float(j + 1) / NA
		var stripe := int(float(j) / NA * float(seams)) % 2
		var col := (WINE if stripe else CANVAS) if lord else (CANVAS if stripe else CANVAS_D)
		for i in NR:
			var d0 := r * float(i) / NR
			var d1 := r * float(i + 1) / NR
			quad(Vector3(cos(a0) * d0, cone.call(d0, a0), sin(a0) * d0), Vector3(cos(a1) * d0, cone.call(d0, a1), sin(a1) * d0),
				Vector3(cos(a1) * d1, cone.call(d1, a1), sin(a1) * d1), Vector3(cos(a0) * d1, cone.call(d1, a0), sin(a0) * d1), col)
		# The wall, open at the door.
		var mid := (a0 + a1) * 0.5
		var at_door := absf(wrapf(mid - PI * 0.5, -PI, PI)) < door_half
		var wall_top := wall + 0.0
		if not at_door:
			quad(Vector3(cos(a0) * r, 0.0, sin(a0) * r), Vector3(cos(a1) * r, 0.0, sin(a1) * r),
				Vector3(cos(a1) * r, wall_top, sin(a1) * r), Vector3(cos(a0) * r, wall_top, sin(a0) * r), CANVAS_D)
		else:
			quad(Vector3(cos(a0) * (r - 8.0), 0.0, sin(a0) * (r - 8.0)), Vector3(cos(a1) * (r - 8.0), 0.0, sin(a1) * (r - 8.0)),
				Vector3(cos(a1) * (r - 8.0), 18.0, sin(a1) * (r - 8.0)), Vector3(cos(a0) * (r - 8.0), 18.0, sin(a0) * (r - 8.0)), DARK)
		# The valance: a scallop hanging from the eave.
		var vr := r + 0.4
		tri(Vector3(cos(a0) * vr, wall, sin(a0) * vr), Vector3(cos(a1) * vr, wall, sin(a1) * vr), Vector3(cos(mid) * vr, wall - 2.2, sin(mid) * vr), GOLD if lord else WINE)
	# The door's flaps tied back either side.
	for s: float in [-1.0, 1.0]:
		var a := PI * 0.5 + s * door_half
		var p := Vector3(cos(a) * r, 0.0, sin(a) * r)
		var q := Vector3(cos(a + s * 0.12) * (r + 1.5), 0.0, sin(a + s * 0.12) * (r + 1.5))
		quad(p, q, q + Vector3(0, wall + 6.0, 0), p + Vector3(0, wall + 7.0, 0), CANVAS_S)


## A lean-to's hide: from the cross pole (y = top, z = 0) down to the ground at z = -depth, sagging. Spec: L, top, depth, salt.
func _lean(sp: Dictionary) -> void:
	var half := float(sp["L"]) * 0.5
	var top := float(sp["top"])
	var depth := float(sp["depth"])
	var salt := int(sp.get("salt", 0))
	const NX := 6
	const NZ := 6
	for i in NX:
		for k in NZ:
			var xa := lerpf(-half - 0.5, half + 0.5, float(i) / NX)
			var xb := lerpf(-half - 0.5, half + 0.5, float(i + 1) / NX)
			var ta := float(k) / NZ
			var tb := float(k + 1) / NZ
			var ya := top * (1.0 - ta) - 1.4 * sin(PI * ta) * (1.0 - absf(xa) / (half + 1.0))
			var yb := top * (1.0 - tb) - 1.4 * sin(PI * tb) * (1.0 - absf(xa) / (half + 1.0))
			var yc := top * (1.0 - tb) - 1.4 * sin(PI * tb) * (1.0 - absf(xb) / (half + 1.0))
			var yd := top * (1.0 - ta) - 1.4 * sin(PI * ta) * (1.0 - absf(xb) / (half + 1.0))
			var col := [HIDE, HIDE_D, HIDE_L][(i + k * 2 + salt) % 3] as Color
			quad(Vector3(xa, ya, -depth * ta), Vector3(xa, yb, -depth * tb), Vector3(xb, yc, -depth * tb), Vector3(xb, yd, -depth * ta), col)


## The ram's roof: two steep slopes of hides laid in overlapping courses (each course stands proud of the one under
## it), laced down every half metre. Spec: w, L, h.
func _hide_roof(sp: Dictionary) -> void:
	var w := float(sp["w"]) + 2.0
	var L := float(sp["L"])
	var h := float(sp["h"])
	var low := 14.0
	const COURSES := 5
	const NZ := 10
	for side: float in [-1.0, 1.0]:
		for c in COURSES:
			var t0 := float(c) / COURSES
			var t1 := float(c + 1) / COURSES
			var x0 := side * w * (1.0 - t0)               # course c runs from the eave (c = 0) up toward the ridge
			var x1 := side * w * (1.0 - t1) - side * 0.6  # ... and laps under the next one
			var y0 := low + (h - low) * t0
			var y1 := low + (h - low) * t1 + 0.3
			for k in NZ:
				var za := lerpf(-L, L, float(k) / NZ)
				var zb := lerpf(-L, L, float(k + 1) / NZ)
				var col := [HIDE, HIDE_D, HIDE_L][(c + k + (1 if side > 0.0 else 0)) % 3] as Color
				var lip := 0.5                         # the course's lower edge stands proud of the one under it
				quad(Vector3(x0 + side * lip, y0 - lip, za), Vector3(x0 + side * lip, y0 - lip, zb), Vector3(x1, y1, zb), Vector3(x1, y1, za), col)
				quad(Vector3(x0, y0, za), Vector3(x0, y0, zb), Vector3(x0 + side * lip, y0 - lip, zb), Vector3(x0 + side * lip, y0 - lip, za), HIDE_D)
		# The ends: a gable of hides on the back (+ the front left open for the log's head).
	for z in range(int(-L), int(L) + 1, 8):
		rope(Vector3(-w - 0.6, low - 0.4, float(z)), Vector3(0.0, h + 0.6, float(z)), ROPE)
		rope(Vector3(0.0, h + 0.6, float(z)), Vector3(w + 0.6, low - 0.4, float(z)), ROPE)
	var zb2 := -L
	tri(Vector3(-w, low, zb2), Vector3(w, low, zb2), Vector3(0.0, h, zb2), HIDE_D)
