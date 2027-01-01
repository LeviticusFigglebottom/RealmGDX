extends RefCounted
## Half a metre of a drystone field wall (VoxelCraft.boundary_piece "wall", "dry_wall"): courses of rough stones, no two of a size, each
## a little proud of or behind its neighbour, dark between them; on top a row of cope stones set on edge. Mesh arrays, its foot at the
## origin, the middle of its cell. Its stones reach a little past the cell, so a run reads as one wall. Any thread.

const CELL := 0.5
const HIGH := 0.86                    # the courses; the cope stands on them

var v := PackedVector3Array()
var nr := PackedVector3Array()
var cl := PackedColorArray()
var uv := PackedVector2Array()
var ix := PackedInt32Array()
var sd := 0
var _n := 0


static func arrays(variant: int, tones: Array, joint: Color, moss: Array, stone_uv: Vector2, moss_uv: Vector2, cap: bool) -> Array:
	var w: RefCounted = (load("res://world/grammar/field_wall.gd") as GDScript).new()
	return w.call(&"_lay", variant, tones, joint, moss, stone_uv, moss_uv, cap)


func _r(lo := 0.0, hi := 1.0) -> float:
	_n += 1
	return lerpf(lo, hi, VoxelVolume.hash3(sd, _n, 71))


## Field stone is brown with weather and lichen. Cold grey, its shaded side took the blue of the sky and stood there black.
static func _warm(c: Color) -> Color:
	var l := c.get_luminance()
	return c.lerp(Color(l * 1.20, l * 1.03, l * 0.80), 0.65) * 1.12


func _lay(variant: int, tones: Array, joint: Color, moss: Array, stone_uv: Vector2, moss_uv: Vector2, cap: bool) -> Array:
	sd = 4100 + variant * 53 + int(cap) * 7
	tones = tones.map(_warm)
	var mid := Vector3(CELL * 0.5, 0.0, CELL * 0.5)
	_stone(mid + Vector3(0, HIGH * 0.5 - 0.12, 0), Vector3(0.215, HIGH * 0.5 + 0.10, 0.215), 0.0, joint, stone_uv, 0.0)      # what one sees between the stones
	var y := -0.10                                   # its foot is in the ground
	var c := 0
	while y < HIGH - 0.03:
		var high := minf(_r(0.13, 0.22) if y < 0.3 else _r(0.10, 0.17), HIGH - y)
		if HIGH - y - high < 0.07:
			high = HIGH - y
		var along_x := (c + variant) % 2 == 0          # its longer side turns from course to course: the wall may run either way
		var cut := _r(0.17, 0.33)
		for k in 2:
			var a := -0.012 if k == 0 else cut
			var b := cut if k == 0 else CELL + 0.012
			var half_l := (b - a) * 0.5 - 0.007
			var deep := _r(0.235, 0.268) - 0.022 * y / HIGH      # drawn in a little towards the top
			var off := _r(-0.010, 0.010)
			var at := Vector3((a + b) * 0.5, y + high * 0.5, CELL * 0.5 + off)
			var half := Vector3(half_l, high * 0.5 - 0.005, deep)
			if not along_x:
				at = Vector3(CELL * 0.5 + off, at.y, (a + b) * 0.5)
				half = Vector3(deep, half.y, half_l)
			var tone: Color = tones[int(_r() * 97.0) % tones.size()]
			_stone(at, half, _r(-0.05, 0.05), tone * _r(0.90, 1.10), stone_uv, 0.017)
		y += high
		c += 1
	# the cope: rough slabs on edge, leaning on one another
	for k in 3:
		var tall := _r(0.065, 0.10) + (0.07 if cap and k == 1 else 0.0)
		var at := Vector3((float(k) + 0.5) * CELL / 3.0, HIGH + tall, CELL * 0.5)
		_stone(at, Vector3(0.076, tall, _r(0.17, 0.225)), _r(-0.12, 0.12), (tones[int(_r() * 97.0) % tones.size()] as Color) * _r(0.92, 1.12), stone_uv, 0.02)
	if not moss.is_empty() and variant % 3 == 0:
		for k in 5:                                  # low cushions in the lee of the cope and on a ledge
			var side := -1.0 if _r() < 0.5 else 1.0
			_stone(Vector3(_r(0.06, 0.44), HIGH + _r(0.0, 0.05), CELL * 0.5 + side * _r(0.15, 0.22)), Vector3(_r(0.03, 0.07), _r(0.015, 0.03), _r(0.03, 0.06)), _r(-0.6, 0.6),
				(moss[int(_r() * 97.0) % moss.size()] as Color) * _r(0.9, 1.1), moss_uv, 0.012)
	for i in v.size():                                # laid from the cell's corner, it stands round the cell's middle, as its collision does
		v[i] -= mid
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = nr
	out[Mesh.ARRAY_COLOR] = cl
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_TEX_UV2] = _spots()
	out[Mesh.ARRAY_INDEX] = ix
	return out


## The shader's UV2 is where a point lies on the ground (x, z), as the voxel pieces tell it.
func _spots() -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(v.size())
	for i in v.size():
		out[i] = Vector2(v[i].x, v[i].z)
	return out


## A rough stone: a box whose corners are each out of true by up to `rough`, its upper end a little less than its lower. No underside.
func _stone(at: Vector3, half: Vector3, turn: float, tone: Color, tell: Vector2, rough: float) -> void:
	var q: Array[Vector3] = []
	for k in 8:
		var s := Vector3(1.0 if k & 1 else -1.0, 1.0 if k & 2 else -1.0, 1.0 if k & 4 else -1.0)
		var p := half * s
		if s.y > 0.0 and rough > 0.0:
			p.x *= 0.94
			p.z *= 0.94
		p += Vector3(_r(-rough, rough), _r(-rough, rough) * 0.5, _r(-rough, rough)) if rough > 0.0 else Vector3.ZERO
		q.append(at + Basis(Vector3.UP, turn) * p)
	for f: Array in [[0, 1, 3, 2, 0.94], [5, 4, 6, 7, 0.94], [4, 0, 2, 6, 0.88], [1, 5, 7, 3, 0.88], [2, 3, 7, 6, 1.0]]:
		var n := (q[f[2]] - q[f[0]]).cross(q[f[3]] - q[f[1]]).normalized()
		var face := (q[f[0]] + q[f[1]] + q[f[2]] + q[f[3]]) * 0.25
		var turned := n.dot(face - at) < 0.0
		if turned:
			n = -n
		var base := v.size()
		for k in 4:
			v.append(q[f[k]])
			nr.append(n)
			var shade := float(f[4]) * (0.80 if q[f[k]].y < at.y else 1.0)      # darker where it lies on the next
			cl.append(Color(tone.r * shade, tone.g * shade, tone.b * shade, 1.0))
			uv.append(tell)
		ix.append_array([base, base + 1, base + 2, base, base + 2, base + 3] if turned else [base, base + 2, base + 1, base, base + 3, base + 2])
