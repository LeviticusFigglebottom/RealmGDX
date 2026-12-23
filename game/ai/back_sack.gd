extends Node3D
## A sack carried over the shoulder: the fist before the right shoulder has it by its gathered throat, the sack hangs down
## the back whatever the body does, and the face is free. Held as any prop is, in the hand's socket; the sack itself is put
## from there onto the back of the torso, in the rig's own bones, so it costs nothing in the world.
## One soft body for everybody (`_belly`: a round bag drawn in at the neck, its folds running from the string, settled and
## widest low down) and the twisted throat (`_throat`), laid over the shoulder in two pieces.

const V := 1.0 / 16.0
const LONG := 8.6                  # from the string to the foot, body voxels
const WIDE := 3.35                 # half its greatest width; it is flatter against the back
const DEEP := 2.55
const CLOTH: Array[Color] = [Color("#a5926f"), Color("#978464"), Color("#887658"), Color("#75644a")]
const STRING := Color("#6d5535")

static var _meshes := {}
static var _mat: StandardMaterial3D = null

var sack: MeshInstance3D = null    # hangs from its neck: the origin is where the string goes round
var neck: MeshInstance3D = null    # the throat from the string over the shoulder ...
var neck2: MeshInstance3D = null   # ... and down to the fist, its end hanging out of it
var _torso: Node3D = null
var _chain: Array[Node3D] = []     # from the torso down to this node's parent
var _top := Vector3.ZERO           # the string
var _shoulder := Vector3.ZERO
var _sway := Vector2.ZERO          # to the side, away from the back (radians)
var _sway_v := Vector2.ZERO
var _last := Vector3.ZERO


func _init() -> void:
	sack = _part("Belly", _belly())
	neck = _part("Neck", _throat(1.0, 0.72))
	neck2 = _part("Neck2", _throat(0.72, 0.62))


func _part(n: String, m: ArrayMesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if n == "Belly" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _enter_tree() -> void:
	_torso = null


func _find() -> bool:
	var n := get_parent() as Node3D
	_chain.clear()
	while n != null:
		var rig := n.get_parent()
		if n.name == &"torso" or (rig != null and rig.get_parent() is VoxelRig and (rig.get_parent() as VoxelRig).bones.get(&"torso") == n):
			break
		_chain.push_front(n)
		if n is VoxelRig:
			return false
		n = n.get_parent() as Node3D
	if n == null:
		return false
	_torso = n
	_shoulder = Vector3(-3.0, 5.95, -0.2) * V
	_top = Vector3(-2.0, 4.9, -3.1) * V
	return true


func _process(dt: float) -> void:
	if (_torso == null or not is_instance_valid(_torso)) and not _find():
		return
	var hand := Transform3D.IDENTITY              # this node in the torso's frame
	for n: Node3D in _chain:
		hand = hand * n.transform
	hand = hand * transform
	# it swings after the body's turns and leans, slowly: it is heavy; the back is in its way
	var turn := _torso.transform.basis.get_euler()
	var fast := (turn - _last) / maxf(dt, 0.004)
	_last = turn
	var step := minf(dt, 0.03)
	_sway_v += (Vector2(-clampf(fast.y, -3.0, 3.0) * 1.5, clampf(fast.x, -3.0, 3.0) * 1.2) - _sway * 55.0 - _sway_v * 6.5) * step
	_sway += _sway_v * step
	_sway = Vector2(clampf(_sway.x, -0.2, 0.2), clampf(_sway.y, -0.02, 0.2))
	# plumb under its neck, though the trunk leans forward
	var hang := Basis(Vector3.RIGHT, clampf(-turn.x * 0.7, -0.5, 0.0) + _sway.y) * Basis(Vector3.BACK, _sway.x - 0.10)
	var inv := hand.affine_inverse()
	sack.transform = inv * Transform3D(hang, _top)
	neck.transform = inv * _between(_top + hang.y * -0.25 * V, _shoulder)
	neck2.transform = inv * _between(_shoulder, hand.origin + Vector3(0.0, -0.5, 0.15) * V)


static func _between(a: Vector3, b: Vector3) -> Transform3D:
	var d := b - a
	var len := maxf(d.length(), 0.01)
	var y := d / len
	var x := y.cross(Vector3.BACK).normalized() if absf(y.dot(Vector3.BACK)) < 0.95 else Vector3.RIGHT
	return Transform3D(Basis(x, y, x.cross(y)) * Basis.from_scale(Vector3(1.0, len, 1.0)), a)


# ---------- the cloth ----------

static func cloth() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 1.0
		_mat.metallic_specular = 0.1
	return _mat


## Rings of points about the y axis, the last one closed, every quad in one tone of the weave.
static func _lathe(rings: int, round: int, at: Callable, tone: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(cloth())
	for i in rings:
		for k in round:
			var c: Color = tone.call(i, k)
			var q: Array[Vector3] = [at.call(i, k), at.call(i, k + 1), at.call(i + 1, k + 1), at.call(i + 1, k)]
			for j: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(c)
				st.set_smooth_group(0)
				st.add_vertex(q[j] * V)
	st.generate_normals()
	return st.commit()


static func _belly() -> ArrayMesh:
	if _meshes.has("belly"):
		return _meshes.belly
	const RINGS := 26
	const ROUND := 36
	var at := func(i: int, k: int) -> Vector3:
		var u := float(i) / RINGS
		var a := TAU * float(k % ROUND) / ROUND
		# the string at the top, then out over the shoulders of the bag, widest at two thirds, and round under
		var r: float = lerpf(0.26, 1.0, pow(smoothstep(0.04, 0.62, u), 0.8)) * (1.0 if u < 0.68 else sqrt(maxf(0.0, 1.0 - pow((u - 0.68) / 0.32, 2.6))))
		if u < 0.05:
			r = 0.24 + 0.10 * absf(u - 0.025) / 0.025
		var fold := (sin(a * 9.0 + 0.7) * 0.5 + sin(a * 5.0 + 2.0) * 0.5) * (0.13 * (1.0 - smoothstep(0.1, 0.62, u)) + 0.02)
		var dent := 0.05 * sin(a * 3.0 + u * 7.0) * smoothstep(0.3, 0.7, u) * (1.0 - smoothstep(0.9, 1.0, u))
		r *= 1.0 + fold + dent
		var p := Vector3(sin(a) * r * WIDE, -u * LONG, cos(a) * r * DEEP)
		# it lies against the back: what would go into it is spread flat, and it hangs from the shoulder toward the middle
		p.z = minf(p.z, 0.75 + 0.25 * r) - 0.55 * sin(PI * minf(u * 1.1, 1.0))
		p.x += 0.9 * smoothstep(0.0, 0.8, u)
		return p
	_meshes["belly"] = _lathe(RINGS, ROUND, at, func(i: int, k: int) -> Color:
		if i == 0:
			return STRING
		var a := TAU * float(k) / ROUND
		var deep := 0.5 - 0.5 * sin(a * 9.0 + 0.7)
		var t := int(FigureFaces.roll(i * 53 + k * 7, 641) * 1.7) + int(deep > 0.75 and i < 13) + int(i > 22)
		return CLOTH[mini(t, 3)])
	return _meshes.belly


## The twisted throat, one long: `a` thick (half, voxels) where it begins, `b` where it ends.
static func _throat(a: float, b: float) -> ArrayMesh:
	var key := "%s %s" % [a, b]
	if _meshes.has(key):
		return _meshes[key]
	const RINGS := 8
	const ROUND := 12
	var at := func(i: int, k: int) -> Vector3:
		var u := float(i) / RINGS
		var w := -TAU * float(k % ROUND) / ROUND      # its rings go up, the bag's down
		var r := lerpf(a, b, u) * (1.0 + 0.16 * sin(w * 4.0 + u * 5.0)) * (sqrt(1.0 - pow(absf(u * 2.0 - 1.0), 6.0)) * 0.75 + 0.25)
		return Vector3(sin(w) * r, lerpf(-0.08, 1.08, u) / V, cos(w) * r * 0.8)
	_meshes[key] = _lathe(RINGS, ROUND, at, func(i: int, k: int) -> Color:
		return CLOTH[int(FigureFaces.roll(i * 31 + k, 643) * 1.8) + int(sin(TAU * k / ROUND * 4.0 + float(i) / RINGS * 5.0) < -0.5)])
	return _meshes[key]
