extends RefCounted
## Harrow's Stable, worked finer than a voxel: two stalls under one roof, open to the yard, and the loft above them where Maud sleeps.
## Only what one sees is drawn here. The place it takes, its stalls, rail, trough and bale are the model's (voxel_props.json "stable"),
## and so is the body below a man's height (ValleyMounts.stable_boxes): a journey keeps its stable where it stood. The loft has a body
## of its own, LOFT, and a ladder before the western gable, LADDER.
## Coordinates are the model's voxels (x 0..93 along the front, z to the yard); M moves them to the stable's frame.

const FineCraft := preload("res://world/grammar/fine_craft.gd")
const FlagonLook := preload("res://world/grammar/flagon_look.gd")
const Upper := preload("res://world/grammar/flagon_upper.gd")
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const S := 1.0 / 16.0
const M := Vector3(-45.0, 0.0, -51.0)

const W0 := 13.0                       # the walls' outer faces
const E0 := 79.0
const N0 := 3.0
const F0 := 52.0
const MID := 46.0                      # the partition
const PLATE := 42.0                    # the beams the loft lies on
const LOFT := 45.0                     # its boards
const RIDGE := Vector2(25.0, 81.0)     # (z, y)
const EAVE_N := Vector2(-1.0, 52.0)
const EAVE_F := Vector2(57.0, 51.5)
const HATCH := [18.0, 32.0, 68.0]      # in the western gable: from z, to z, its head
const LADDER := [Vector3(3.0, 1.0, 25.0), Vector3(12.0, 45.0, 25.0)]      # foot, top

const ROLES := {
	"shingle": ["#5b4c3f", "#66574a", "#4f4238", "#6e6052", "#5f5a50"],  # theme-lint: ok (house stuff)
	"weather": ["#6b5138", "#775b40", "#5f4731", "#80664a"],  # theme-lint: ok (house stuff)
	"earth": ["#5a4632", "#634e38", "#4f3d2b"],  # theme-lint: ok (house stuff)
	"hay": ["#a8934f", "#b5a05c", "#968244"],  # theme-lint: ok (house stuff)
	"pool": ["#3f5560"],  # theme-lint: ok (house stuff)
	"hide": ["#583a25", "#684630"],  # theme-lint: ok (house stuff)
	"patch": ["#7a4a3a"],  # theme-lint: ok (house stuff)
}
const KINDS := {"shingle": 3.0, "weather": 3.0, "earth": 2.0, "hay": 7.0, "pool": 5.0, "hide": 7.0, "patch": 7.0}

var k := FineCraft.new()
var h := Upper.new()


## {arrays, lit: what glows (empty arrays when nothing does), lights: [[place, energy, reach]]}, in metres of the stable's frame.
static func draw() -> Dictionary:
	var me := new()
	me._go()
	var out := {"arrays": me.k.fm.result()["arrays"], "lit": me.k.lit.result()["arrays"] if not me.k.lit.v.is_empty() else [], "lights": [[me._m(64.0, 53.5, 12.0) * S, 1.2, 3.4]]}
	return out


## What one walks on and against up there, in metres of the stable's frame.
static func loft_boxes() -> Array[AABB]:
	var out: Array[AABB] = []
	var add := func(x0: float, y0: float, z0: float, x1: float, y1: float, z1: float) -> void:
		out.append(AABB((Vector3(x0, y0, z0) + M) * S, Vector3(x1 - x0, y1 - y0, z1 - z0) * S))
	add.call(W0 - 1.0, LOFT - 2.0, N0, E0, LOFT, F0)
	add.call(E0 - 2.0, LOFT, N0, E0, 77.0, F0)                                            # the eastern gable
	add.call(W0, LOFT, N0, W0 + 2.0, 77.0, float(HATCH[0]))                                  # the western, both sides of the hatch
	add.call(W0, LOFT, float(HATCH[1]), W0 + 2.0, 77.0, F0)
	add.call(W0, float(HATCH[2]) + 6.0, float(HATCH[0]), W0 + 2.0, 81.0, float(HATCH[1]))
	add.call(W0, LOFT, F0 - 3.0, E0, LOFT + 15.0, F0)                                     # the rail over the yard
	for i in 6:                                                                           # the roof, in steps
		var f := (float(i) + 0.5) / 6.0
		for e: Vector2 in [EAVE_N, EAVE_F]:
			var z := lerpf(e.x, RIDGE.x, f)
			var y := lerpf(e.y, RIDGE.y, f)
			var half := absf(RIDGE.x - e.x) / 12.0
			add.call(W0 - 3.0, y - 1.0, z - half, E0 + 3.0, y + 3.0, z + half)
	return out


func _m(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z) + M


func _go() -> void:
	k.set_roles(FlagonLook.ROLES, FlagonLook.KINDS)
	k.add_roles(Upper.ROLES, Upper.KINDS)
	k.add_roles(ROLES, KINDS)
	k.uneven = 0.05
	k.open_sky = 1.0
	k.tint = _shaded
	h.k = k
	_ground()
	_frame()
	_walls()
	_roof()
	_loft_floor()
	_stall(W0 + 2.0, MID - 1.0, false)
	_stall(MID + 1.0, E0 - 2.0, true)
	_yard()
	_tack()
	_slate()
	_ladder()
	_loft()


## How much of the sky comes to a place: all of it in the yard, little under the roof, less in the loft.
func _shaded(p: Vector3, c: Color) -> Color:
	var q := p - M
	if q.x < W0 + 0.6 or q.x > E0 - 0.6 or q.z < N0 + 0.6 or q.z > F0 + 0.6 or q.y > _roof_at(q.z) - 0.8:
		return c
	var sky := 0.16
	if q.y < PLATE:
		sky = lerpf(0.16, 0.85, smoothstep(N0, F0, q.z))
		var low := lerpf(0.72, 1.0, smoothstep(0.0, 9.0, q.y))          # trodden and splashed at the foot
		c = Color(c.r * low, c.g * low, c.b * low, c.a)
	else:
		sky = 0.14 + 0.5 * smoothstep(34.0, F0, q.z) + 0.4 * (1.0 - smoothstep(W0, W0 + 16.0, q.x)) * (1.0 - smoothstep(6.0, 14.0, absf(q.z - 25.0)))
	return Color(c.r, c.g, c.b, minf(sky, 1.0))


func _roof_at(z: float) -> float:
	var e := EAVE_N if z < RIDGE.x else EAVE_F
	return lerpf(e.y, RIDGE.y, clampf((z - e.x) / (RIDGE.x - e.x), 0.0, 1.0))


# ------------------------------------------------------------------ the house

func _ground() -> void:
	# beaten earth in the yard and under the eaves, in uneven flats
	for i in 23:
		for j in 17:
			var x := 1.0 + float(i) * 4.0
			var z := float(j) * 4.0 + 0.5
			var y := 0.7 + 0.35 * VoxelVolume.hash3(i, 2, j)
			var c := k.col("earth", k.rnd(), k.between(0.9, 1.06))
			k.quad(_m(x, y, z), _m(x + 4.0, y, z), _m(x + 4.0, y, z + 4.0), _m(x, y, z + 4.0), U, c, c, c, c, 2.0)
	# the stalls are cobbled, to the drip of the eaves
	for r in 12:
		var z0 := N0 + 2.0 + float(r) * 4.2
		var x0 := W0 + 2.0 + (1.6 if r % 2 == 1 else 0.0)
		while x0 < E0 - 3.0:
			var wide := k.between(3.4, 5.4)
			k.block("stone", _m(0, 0.9, 0), X, Z, U, x0, z0, minf(x0 + wide, E0 - 2.0) - 0.25, z0 + 3.9, k.between(0.15, 0.45), 0.4, k.rnd(), k.between(0.72, 0.9))
			x0 += wide


func _frame() -> void:
	for x: float in [14.0, 30.0, MID, 62.0, 78.0]:                 # the front posts on their stones, with braces under the plate
		k.turned("stone", _m(x, 0.0, 51.0), U, [Vector2(2.4, 0.0), Vector2(2.2, 1.6), Vector2(0.0, 1.8)], 7)
		k.bar("beam", _m(x, 1.5, 51.0), _m(x, PLATE, 51.0), Z, 1.15, 1.15, {"segs": 4, "wob": 0.16})
		for s: float in [-1.0, 1.0]:
			if x + s * 7.0 > W0 and x + s * 7.0 < E0:
				k.bar("beam", _m(x + s * 0.8, PLATE - 8.0, 51.0), _m(x + s * 7.2, PLATE - 0.4, 51.0), Z, 0.75, 0.6, {"segs": 2})
	for z: float in [4.0, 51.0]:
		k.bar("beam", _m(W0 - 2.0, PLATE + 0.6, z), _m(E0 + 2.0, PLATE + 0.6, z), U, 1.3, 1.1, {"segs": 6, "wob": 0.14})
	for x2: float in [14.0, 78.0]:
		for z2: float in [4.0, 27.0]:
			k.bar("beam", _m(x2, 0.5, z2), _m(x2, _roof_at(z2) - 1.5, z2), X, 1.1, 1.1, {"segs": 4, "wob": 0.12})
	# the partition: boards between posts, gnawed along the top where a horse has stood bored
	var z3 := 5.0
	var n := 0
	while z3 < 45.0:
		var w := k.between(3.2, 4.4)
		var tall := 20.0 - (1.6 * VoxelVolume.hash3(n, 5, 3) if z3 > 22.0 else 0.0)
		k.bar("weather", _m(MID, 0.8, z3 + w * 0.5), _m(MID, tall, z3 + w * 0.5), X, w * 0.5 - 0.06, 0.55, {"segs": 2, "strips": 2})
		z3 += w
		n += 1
	k.bar("beam", _m(MID, 20.3, 5.0), _m(MID, 19.6, 46.0), U, 0.95, 0.6, {"segs": 4, "wob": 0.2})
	k.bar("beam", _m(MID, 0.5, 45.5), _m(MID, PLATE, 45.5), X, 1.0, 1.0, {"segs": 3, "wob": 0.1})


## Upright boards, each of its own width and shade, one or two patched with newer wood.
func _walls() -> void:
	var boards := func(o: Vector3, u: Vector3, n: Vector3, to: float, top: Callable, hole: Callable) -> void:
		var a := 0.0
		var i := 0
		while a < to - 0.5:
			var w := minf(k.between(3.0, 4.6), to - a)
			var mid := a + w * 0.5
			var role := "board" if VoxelVolume.hash3(i, 9, int(to)) > 0.9 else "weather"
			var spans: Array = hole.call(mid, float(top.call(mid)))
			for s: Vector2 in spans:
				k.bar(role, o + u * mid + U * s.x, o + u * mid + U * s.y, n, w * 0.5 - 0.07, 0.5, {"segs": maxi(2, int((s.y - s.x) / 14.0)), "strips": 3, "wob": 0.06})
			a += w
			i += 1
	var whole := func(_at: float, t: float) -> Array: return [Vector2(0.9, t)]
	boards.call(_m(W0, 0.0, 3.6), X, Vector3.FORWARD, E0 - W0, func(_a: float) -> float: return _roof_at(4.0) - 0.8, whole)
	boards.call(_m(E0 - 1.0, 0.0, N0), Z, X, F0 - N0, func(a: float) -> float: return _roof_at(N0 + a) - 0.8, whole)
	boards.call(_m(W0 + 1.0, 0.0, N0), Z, Vector3.LEFT, F0 - N0, func(a: float) -> float: return _roof_at(N0 + a) - 0.8, func(a: float, t: float) -> Array:
		var z := N0 + a
		if z > float(HATCH[0]) and z < float(HATCH[1]):
			return [Vector2(0.9, LOFT - 1.0), Vector2(float(HATCH[2]), t)]
		return [Vector2(0.9, t)])
	# the hatch: frame, its two leaves hooked back, and the hay hoist over it
	for z2: float in [HATCH[0], HATCH[1]]:
		k.bar("beam", _m(W0 + 0.6, LOFT, z2), _m(W0 + 0.6, float(HATCH[2]), z2), Vector3.LEFT, 0.8, 0.9, {"segs": 2})
	k.bar("beam", _m(W0 + 0.6, float(HATCH[2]), float(HATCH[0]) - 1.0), _m(W0 + 0.6, float(HATCH[2]), float(HATCH[1]) + 1.0), U, 0.9, 0.8)
	for s2: Array in [[HATCH[0], -1.0], [HATCH[1], 1.0]]:
		for b in 2:
			var at := float(s2[0]) + float(s2[1]) * (1.9 + 3.2 * float(b))
			k.bar("board", _m(W0 - 0.5, LOFT + 1.0, at), _m(W0 - 0.5, minf(float(HATCH[2]) - 1.0, _roof_at(at) - 2.5), at), Vector3.LEFT, 1.5, 0.35, {"segs": 2, "strips": 2})
		for y: float in [LOFT + 3.5, LOFT + 13.0]:
			k.bar("wrought", _m(W0 - 0.95, y, float(s2[0])), _m(W0 - 0.95, y, float(s2[0]) + float(s2[1]) * 6.2), Vector3.LEFT, 0.5, 0.14)  # theme-lint: ok (a stuff to draw in)
	k.bar("beam", _m(W0 + 9.0, 74.0, 25.0), _m(W0 - 10.0, 74.0, 25.0), U, 1.0, 1.1, {"segs": 2})
	k.hoop("board", _m(W0 - 7.5, 70.6, 25.0), Z, 1.7, 0.55, 12)
	k.rod("wrought", [_m(W0 - 7.5, 73.0, 25.0), _m(W0 - 7.5, 70.6, 25.0)], 0.3, 5)  # theme-lint: ok (a stuff to draw in)
	k.rod("cord", [_m(W0 - 9.2, 70.6, 25.0), _m(W0 - 9.3, 30.0, 25.4), _m(W0 - 2.6, 16.0, 33.0)], 0.22, 5)
	k.rod("cord", [_m(W0 - 5.8, 70.6, 25.0), _m(W0 - 5.8, 57.0, 25.0)], 0.22, 5)
	k.rod("wrought", [_m(W0 - 5.8, 57.0, 25.0), _m(W0 - 5.8, 55.6, 25.0), _m(W0 - 4.9, 54.8, 25.0), _m(W0 - 4.3, 55.6, 25.0)], 0.25, 5)  # theme-lint: ok (a stuff to draw in)


## Split shingles in courses over rafters; from under it one sees their backs, the laths and the rafters.
func _roof() -> void:
	for e: Vector2 in [EAVE_N, EAVE_F]:
		var down := Vector3(0.0, e.y - RIDGE.y, e.x - RIDGE.x)
		var long := down.length()
		var v := down / long
		var n := Vector3(0.0, absf(v.z), -v.y * signf(v.z)).normalized()
		var top := _m(0.0, RIDGE.y, RIDGE.x)
		var courses := int(long / 4.4)
		for c in courses:
			var a := float(c) * long / float(courses)
			var x := W0 - 4.0 + (1.2 if c % 2 == 1 else 0.0)
			var i := 0
			while x < E0 + 4.0:
				var w := minf(k.between(2.6, 4.6), E0 + 4.0 - x)
				if w < 0.8:
					break
				var t := k.rnd()
				var o := top + X * (x + w * 0.5) + v * (a - 0.5)
				var far := o + v * (long / float(courses) + 1.0 + k.between(-0.3, 0.35)) + n * 0.9
				k.bar("shingle", o + n * 0.2, far, n, w * 0.5 - 0.06, 0.28, {"strips": 2, "t": t, "gain": k.between(0.86, 1.1)})
				x += w
				i += 1
		var under := top - n * 0.5
		k.plain("weather", under + X * (W0 - 3.5), under + X * (E0 + 3.5), under + X * (E0 + 3.5) + v * long, under + X * (W0 - 3.5) + v * long, -n, 0.4, 0.62)
		for r in 8:
			var rx := W0 + 1.0 + float(r) * (E0 - W0 - 2.0) / 7.0
			k.bar("beam", top + X * rx - n * 1.6, top + X * rx + v * (long - 0.8) - n * 1.6, -n, 0.8, 0.95, {"segs": 3, "wob": 0.1})
		k.bar("beam", top + X * (W0 - 3.6) + v * (long - 0.5) - n * 0.4, top + X * (E0 + 3.6) + v * (long - 0.5) - n * 0.4, n, 0.7, 0.6, {"segs": 5})
		for gx: float in [W0 - 3.6, E0 + 3.6]:
			k.bar("weather", top + X * gx - n * 0.6, top + X * gx + v * long - n * 0.6, X, 1.5, 0.4, {"segs": 3, "strips": 2})
	for r2 in 12:                                                  # ridge boards, and a saddle of moss on them
		var x0 := W0 - 4.0 + float(r2) * (E0 - W0 + 8.0) / 12.0
		for s: float in [-1.0, 1.0]:
			k.bar("shingle", _m(x0, RIDGE.y + 0.7, RIDGE.x + s * 1.1), _m(x0 + (E0 - W0 + 8.0) / 12.0 - 0.1, RIDGE.y + 0.7, RIDGE.x + s * 1.1), Vector3(0, 1, s * 0.9).normalized(), 1.7, 0.35, {"strips": 2})
	for m in 7:
		var mz := k.between(4.0, 18.0)
		h._lump("moss", _m(k.between(W0, E0), _roof_at(mz) + 0.9, mz), Vector3(k.between(1.2, 2.6), 0.5, k.between(1.0, 1.8)), 0.9, 0.0, 1.0, 3, 8)


func _loft_floor() -> void:
	for j in 5:
		var z := 11.0 + float(j) * 9.0
		k.bar("beam", _m(W0 + 1.0, PLATE - 0.2, z), _m(E0 - 1.0, PLATE - 0.2, z), U, 1.0, 1.3, {"segs": 5, "wob": 0.12})
	var x := W0 + 1.0
	while x < E0 - 1.5:
		var w := minf(k.between(4.2, 5.8), E0 - 1.0 - x)
		k.bar("floor", _m(x + w * 0.5, LOFT - 0.7, N0 + 1.0), _m(x + w * 0.5, LOFT - 0.7, F0 + 0.6), U, w * 0.5 - 0.08, 0.7, {"segs": 4, "strips": 4})
		x += w


# ------------------------------------------------------------------ below

## A stall from `x0` to `x1`: rack and manger on the back wall, straw; the lived in one is deep and has water, the other is swept.
func _stall(x0: float, x1: float, lived: bool) -> void:
	var c := (x0 + x1) * 0.5
	var a := c - 8.5
	var b := c + 8.5
	# the manger
	k.bar("weather", _m(a, 9.0, 5.2), _m(b, 9.0, 5.2), U, 0.5, 0.5)
	k.bar("weather", _m(a, 12.4, 9.4), _m(b, 12.4, 9.4), Z, 2.9, 0.5, {"strips": 3, "segs": 2})
	k.bar("beam", _m(a - 0.6, 15.5, 9.4), _m(b + 0.6, 15.5, 9.4), U, 0.9, 0.5, {"segs": 3, "wob": 0.16})
	for e: float in [a, b]:
		k.bar("weather", _m(e, 9.6, 7.0), _m(e, 15.4, 7.0), X, 2.6, 0.45, {"strips": 2})
		k.bar("beam", _m(e, 0.5, 8.6), _m(e, 9.8, 8.6), Z, 0.8, 0.8)
	k.plain("weather", _m(a, 9.8, 5.0), _m(b, 9.8, 5.0), _m(b, 9.8, 9.4), _m(a, 9.8, 9.4), U, 0.2, 0.7)
	# the rack over it, hay drawn through its bars
	for y: Array in [[22.0, 5.6], [32.6, 9.4]]:
		k.bar("beam", _m(a, float(y[0]), float(y[1])), _m(b, float(y[0]), float(y[1])), U, 0.65, 0.65, {"segs": 2})
	for s in 9:
		var x := lerpf(a + 0.8, b - 0.8, float(s) / 8.0)
		k.rod("weather", [_m(x, 22.0, 5.6), _m(x, 32.6, 9.4)], 0.36, 5)
	_hay(_m(c, 27.5 if lived else 24.4, 5.9), 7.6, 4.4 if lived else 1.6, 1.8, 60 if lived else 18)
	if lived:
		_hay(_m(c, 12.6, 7.4), 7.0, 2.0, 1.7, 34)
	# straw: deep and turned under a horse, raked to the wall in the empty one
	var beds := 150 if lived else 44
	for i in beds:
		var x2 := k.between(x0 + 1.0, x1 - 1.0)
		var z2 := k.between(10.0, 42.0) if lived else k.between(7.0, 15.0)
		var an := k.between(0.0, TAU)
		var d := Vector3(cos(an), 0.0, sin(an)) * k.between(1.6, 3.4)
		var y2 := 1.5 + k.between(0.0, 1.0)
		k.rod("straw", [_m(x2, y2, z2) - d, _m(x2, y2 + k.between(-0.2, 0.3), z2) + d], 0.17, 3, k.between(0.75, 1.1))
	for l in 9 if lived else 3:
		h._lump("straw", _m(k.between(x0 + 4.0, x1 - 4.0), 1.1, k.between(12.0, 36.0) if lived else 9.0), Vector3(k.between(3.0, 5.0), 0.8, k.between(2.4, 4.0)), 0.8, 0.0, k.between(0.7, 0.9), 3, 10)
	# a ring with its rope
	k.hoop("wrought", _m(c + 6.0, 17.4, 9.8), Z, 0.9, 0.18, 9)  # theme-lint: ok (a stuff to draw in)
	if lived:
		k.rod("cord", [_m(c + 6.0, 16.6, 10.0), _m(c + 6.6, 9.0, 10.6), _m(c + 7.4, 1.7, 13.0), _m(c + 3.0, 1.6, 15.0)], 0.28, 5)
		h._basin(_m(x1 - 4.0, 1.2, 12.0), "stave", 2.7)
	else:
		_halters(x0)
	# the half-doors of its front, folded back against the posts
	for s2: Array in [[x0 + 0.6, 1.0], [x1 - 0.6, -1.0]]:
		_half_door(_m(float(s2[0]), 0.0, 49.0), Vector3.FORWARD, X * float(s2[1]))


## Hay heaped round `c`: a soft body with stalks out of it.
func _hay(c: Vector3, rx: float, ry: float, rz: float, stalks: int) -> void:
	h._lump("hay", c, Vector3(rx, ry, rz), 0.8, 0.0, 0.86, 5, 14)
	for i in stalks:
		var an := k.between(0.0, TAU)
		var up := k.between(-0.9, 0.9)
		var out := Vector3(cos(an) * rx * sqrt(1.0 - up * up), up * ry, sin(an) * rz * sqrt(1.0 - up * up))
		var way := (out.normalized() + Vector3(k.between(-1, 1), k.between(-1, 0.4), k.between(-0.6, 1.0))).normalized()
		k.rod("hay", [c + out * 0.92, c + out + way * k.between(1.2, 2.8)], 0.13, 3, k.between(0.9, 1.25))


func _half_door(o: Vector3, along: Vector3, n: Vector3) -> void:
	for i in 4:
		var mid := o + along * (1.6 + 3.1 * float(i))
		k.bar("weather", mid + U * 2.6, mid + U * 17.8, n, 1.5, 0.4, {"segs": 2, "strips": 2})
	for y: float in [5.0, 15.4]:
		k.bar("beam", o + along * 0.2 + U * y + n * 0.5, o + along * 12.4 + U * y + n * 0.5, n, 0.9, 0.35)
	k.bar("beam", o + along * 0.8 + U * 5.4 + n * 0.5, o + along * 11.8 + U * 15.0 + n * 0.5, n, 0.8, 0.3)
	k.rod("wrought", [o + along * 11.6 + U * 12.0 + n * 0.9, o + along * 9.0 + U * 12.0 + n * 0.9], 0.25, 5)  # theme-lint: ok (a stuff to draw in)


## The empty stall: two small halters on one peg, a colt's size each, and nobody has taken them down.
func _halters(x0: float) -> void:
	for i in 2:
		var p := _m(x0 + 5.0 + 4.6 * float(i), 19.0, 5.4)
		k.turned("table", p, Z, [Vector2(0.4, 0.0), Vector2(0.35, 1.6), Vector2(0.6, 1.8), Vector2(0.0, 2.2)], 7)
		var role := "madder" if i == 0 else "woad"
		k.rod(role, [p + Z * 1.0, p + X * 1.5 - U * 3.4 + Z * 0.9, p - U * 5.0 + Z * 0.9, p - X * 1.5 - U * 3.4 + Z * 0.9, p + Z * 1.0], 0.3, 5)
		k.rod(role, [p + X * 1.5 - U * 3.4 + Z * 0.9, p + X * 0.9 - U * 7.0 + Z * 0.9, p - X * 0.9 - U * 7.0 + Z * 0.9, p - X * 1.5 - U * 3.4 + Z * 0.9], 0.3, 5)
		k.hoop("plate", p - U * 7.0 + Z * 1.0, Z, 0.55, 0.14, 8)


func _yard() -> void:
	# the rail he ties to, rubbed bright in the middle
	for x: float in [10.0, 33.0, 57.0, 81.0]:
		k.bar("beam", _m(x, 0.0, 66.0), _m(x, 16.2, 66.0), Z, 1.0, 1.0, {"segs": 2, "wob": 0.1})
	k.bar("table", _m(8.6, 17.0, 66.0), _m(82.0, 17.0, 66.0), U, 0.95, 0.95, {"segs": 9, "wob": 0.22})
	for r: float in [25.0, 49.0, 70.0]:
		k.hoop("wrought", _m(r, 15.2, 67.0), Z, 0.9, 0.17, 9)  # theme-lint: ok (a stuff to draw in)
	# the trough: thick boards, pegged, green at the water's edge
	for s: float in [54.6, 60.4]:
		k.bar("weather", _m(1.0, 4.6, s), _m(12.0, 4.6, s), Z, 3.9, 0.55, {"segs": 2, "strips": 3})
		k.bar("moss", _m(1.6, 7.0, s + (0.6 if s < 57.0 else -0.6)), _m(11.4, 7.0, s + (0.6 if s < 57.0 else -0.6)), Z if s < 57.0 else Vector3.FORWARD, 0.4, 0.1)
	for e: float in [1.4, 11.6]:
		k.bar("weather", _m(e, 0.8, 57.5), _m(e, 8.4, 57.5), X, 2.7, 0.55, {"strips": 2})
	k.plain("pool", _m(1.8, 7.1, 55.0), _m(11.2, 7.1, 55.0), _m(11.2, 7.1, 60.0), _m(1.8, 7.1, 60.0), U)
	# the bale, roped
	for l in 3:
		k.bar("hay", _m(84.0, 1.7 + 3.0 * float(l), 46.0), _m(92.0, 1.7 + 3.0 * float(l), 46.0), U, 4.4, 1.55, {"segs": 3, "strips": 6, "wob": 0.14, "edge": 0.6})
	for bx: float in [86.2, 89.8]:
		k.rod("cord", [_m(bx, 0.6, 50.7), _m(bx, 9.5, 50.6), _m(bx, 9.6, 41.4), _m(bx, 0.6, 41.3)], 0.25, 5)
	for i in 26:
		var a := k.between(0.0, TAU)
		var p := _m(k.between(83.0, 92.5), 1.2, k.between(38.0, 53.0))
		k.rod("hay", [p, p + Vector3(cos(a), 0.05, sin(a)) * k.between(1.5, 3.0)], 0.13, 3)
	# what she works with, on the eastern wall's end
	k.rod("table", [_m(E0 + 1.0, 1.2, 44.0), _m(E0 + 0.6, 24.0, 43.0)], 0.4, 6)
	for t in 3:
		k.rod("wrought", [_m(E0 + 1.1, 24.0, 43.0 + 0.9 * float(t - 1)), _m(E0 + 1.5, 29.0, 43.0 + 1.5 * float(t - 1)), _m(E0 + 1.0, 31.5, 43.0 + 1.3 * float(t - 1))], 0.18, 4)  # theme-lint: ok (a stuff to draw in)


## The tack wall, under a little roof of its own: bridles by size, a collar, the riding saddle and the war saddle on their trees.
func _tack() -> void:
	var e := E0 + 0.1
	for i in 7:
		k.bar("shingle", _m(e, 33.6, 9.4 + 4.4 * float(i)), _m(e + 8.0, 30.6, 9.4 + 4.4 * float(i)), Vector3(0.35, 1, 0).normalized(), 2.15, 0.3, {"strips": 2})
	for z: float in [9.0, 36.0]:
		k.bar("beam", _m(e, 24.0, z), _m(e + 6.6, 30.4, z), Z, 0.6, 0.6)
	k.bar("beam", _m(e + 0.3, 27.4, 8.0), _m(e + 0.3, 27.4, 37.0), X, 0.9, 0.4, {"segs": 3})
	for b in 3:
		var p := _m(e + 0.6, 27.2, 28.4 + 3.4 * float(b))
		k.turned("table", p, X, [Vector2(0.4, 0.0), Vector2(0.35, 1.7), Vector2(0.6, 1.9), Vector2(0.0, 2.3)], 7)
		var long := 9.0 + 1.4 * float(b)
		k.rod("hide", [p + X * 1.2, p + X * 1.3 + Z * 1.3 - U * long * 0.5, p + X * 1.2 + Z * 0.9 - U * long, p + X * 1.2 - Z * 0.9 - U * long, p + X * 1.3 - Z * 1.3 - U * long * 0.5, p + X * 1.2], 0.26, 5)
		k.rod("hide", [p + X * 1.3 + Z * 1.2 - U * 2.6, p + X * 1.3 - Z * 1.2 - U * 2.6], 0.24, 5)
		k.hoop("plate", p + X * 1.3 + Z * 0.9 - U * long, X, 0.6, 0.15, 8)
		k.hoop("plate", p + X * 1.3 - Z * 0.9 - U * long, X, 0.6, 0.15, 8)
	# two saddles on their trees; the far one has the high cantle one can fight from
	for s: Array in [[17.0, false], [23.4, true]]:
		var z2 := float(s[0])
		k.bar("beam", _m(e, 17.6, z2), _m(e + 7.0, 18.2, z2), U, 0.9, 1.0)
		k.bar("beam", _m(e, 11.0, z2), _m(e + 5.0, 17.4, z2), Z, 0.6, 0.6)
		_saddle(_m(e + 3.8, 19.4, z2), bool(s[1]))


func _saddle(c: Vector3, war: bool) -> void:
	h._lump("hide", c, Vector3(3.2, 1.3, 2.3), 0.7, 0.0, 0.95, 5, 12)
	h._lump("hide", c - X * 2.8 + U * (1.6 if war else 0.9), Vector3(0.6, 2.4 if war else 1.3, 2.1), 0.8, 0.0, 1.05, 5, 10)
	h._lump("hide", c + X * 2.9 + U * (1.3 if war else 1.0), Vector3(0.55, 1.9 if war else 1.3, 1.1), 0.9, 0.0, 1.05, 5, 8)
	for s: float in [-1.0, 1.0]:
		k.bar("hide", c + Z * s * 2.1 + U * 0.2, c + Z * s * 3.0 - U * 5.6, Z * s, 1.9, 0.2, {"segs": 2, "strips": 2})
		k.rod("hide", [c + Z * s * 3.1 - U * 1.0, c + Z * s * 3.4 - U * 7.4], 0.2, 4)
		k.hoop("plate" if war else "wrought", c + Z * s * 3.4 - U * 8.3, X, 0.95, 0.16, 9)  # theme-lint: ok (a stuff to draw in)
	if war:
		for n in 5:
			k.turned("bell", c + Vector3(-3.3, 1.0 + 1.2 * sin(PI * float(n) / 4.0) + 0.9, lerpf(-1.5, 1.5, float(n) / 4.0)), Vector3.LEFT, [Vector2(0.24, 0.0), Vector2(0.0, 0.22)], 6)


## The slate by the rail: who stands here and who has not paid, in strokes. What it says in words is the card's.
func _slate() -> void:
	var o := _m(78.0, 24.5, 52.3)
	k.block("slate", o, X, U, Z, -5.4, -5.0, 5.4, 5.0, 0.3, 0.1, 0.0)
	for s: float in [-1.0, 1.0]:
		k.bar("beam", o + U * 5.3 * s - X * 6.0 + Z * 0.3, o + U * 5.3 * s + X * 6.0 + Z * 0.3, U, 0.45, 0.5)
		k.bar("beam", o + X * 5.7 * s - U * 5.2 + Z * 0.3, o + X * 5.7 * s + U * 5.2 + Z * 0.3, X, 0.45, 0.5)
	for row in 4:
		var y := 3.3 - 2.1 * float(row)
		k.rod("chalk", [o + X * -4.7 + U * y + Z * 0.36, o + X * (-2.9 + 0.4 * float(row % 2)) + U * (y + 0.2) + Z * 0.36, o + X * (-1.0 - 0.5 * float(row % 3)) + U * (y - 0.1) + Z * 0.36], 0.12, 3)
		for n in [4, 2, 0, 5][row]:
			var x := 0.9 + 0.7 * float(n)
			if n < 4:
				k.rod("chalk", [o + X * x + U * (y - 0.6) + Z * 0.36, o + X * (x + 0.1) + U * (y + 0.6) + Z * 0.36], 0.09, 3)
			else:
				k.rod("chalk", [o + X * 0.6 + U * (y - 0.5) + Z * 0.38, o + X * 3.3 + U * (y + 0.5) + Z * 0.38], 0.09, 3)
	k.rod("cord", [o + X * 5.0 - U * 5.2 + Z * 0.8, o + X * 5.2 - U * 9.0 + Z * 0.9], 0.09, 4)
	k.rod("chalk", [o + X * 5.2 - U * 9.0 + Z * 0.9, o + X * 5.2 - U * 10.2 + Z * 0.9], 0.25, 5)


func _ladder() -> void:
	var a := _m(0, 0, 0) + (LADDER[0] as Vector3)
	var b := _m(0, 0, 0) + (LADDER[1] as Vector3)
	var v := (b - a).normalized()
	for s: float in [-1.0, 1.0]:
		k.bar("table", a + Z * s * 4.4 - v * 0.6, b + Z * s * 4.0 + v * 9.0, Vector3.LEFT, 0.7, 0.8, {"segs": 5, "wob": 0.1})
	var at := 4.0
	while at < a.distance_to(b) + 6.0:
		k.rod("table", [a + v * at - Z * 4.4, a + v * at + Z * 4.4], 0.5, 6, k.between(0.95, 1.15))
		at += 4.0


# ------------------------------------------------------------------ the loft

## Hay for the winter at the western end, and behind it, under the back slope, all that Maud has: a cot with a quilt of many cloths, her
## husband's roofer's hammer on two nails, her girl's letters on the chest.
func _loft() -> void:
	# the rail over the yard, and the hay that hangs through it
	for x: float in [15.0, 30.0, MID, 62.0, 77.0]:
		k.bar("beam", _m(x, LOFT, 50.6), _m(x, _roof_at(50.6) - 1.0, 50.6), Z, 0.9, 0.9)
	for y: float in [LOFT + 4.0, LOFT + 8.0]:
		if y < _roof_at(50.6) - 1.0:
			k.bar("weather", _m(W0 + 1.0, y, 50.6), _m(E0 - 1.0, y, 50.6), Z, 0.9, 0.4, {"segs": 6, "wob": 0.1})
	_hay(_m(28.0, LOFT + 4.0, 43.0), 12.0, 4.6, 7.0, 120)
	_hay(_m(20.5, LOFT + 2.4, 38.0), 5.0, 2.8, 4.0, 44)
	k.rod("table", [_m(36.0, LOFT + 3.0, 42.0), _m(41.0, LOFT + 17.0, 35.0)], 0.4, 6)
	# the cot under the back slope, its head to the east
	h._bed(_m(74.0, LOFT, 7.4), Vector3.LEFT, Z, 26.0, 13.0, 6.0, "weather", "russet", "woad", 4.5, true)
	for i in 7:                                                    # the quilt's patches
		for j in 3:
			var c := k.col(["madder", "woad", "moss", "weld", "linen", "patch", "russet"][posmod(i * 3 + j * 5, 7)], k.rnd(), 0.9)
			var p := _m(65.0 - 2.5 * float(i), LOFT + 7.75, 9.6 + 3.2 * float(j))
			k.quad(p, p + X * 2.3, p + X * 2.3 + Z * 3.0, p + Z * 3.0, U, c, c, c, c, 7.0)
	h._boots(_m(70.0, LOFT + 0.1, 23.0), Vector3(0.3, 0, 1).normalized(), "hide")
	# the chest: a candle, a cup, letters tied with a thread, one lying open
	h._chest(_m(70.0, LOFT, 31.0), Z, Vector3.LEFT, 6.4, 4.2, 9.0, "table")
	k.candle(_m(70.0, LOFT + 9.4, 27.0), 2.6)
	h._jug(_m(71.6, LOFT + 9.4, 30.0), "jar", 0.55)
	for l in 4:
		k.bar("page", _m(69.0, LOFT + 9.7 + 0.28 * float(l), 33.6), _m(72.2, LOFT + 9.7 + 0.28 * float(l), 33.6 + 0.3 * float(l % 2)), U, 1.1, 0.12)
	k.rod("madder", [_m(70.5, LOFT + 9.5, 32.4), _m(70.5, LOFT + 11.0, 33.6), _m(70.5, LOFT + 9.5, 34.9)], 0.1, 4)
	k.bar("page", _m(66.4, LOFT + 9.6, 31.0), _m(68.6, LOFT + 9.6, 31.8), U, 1.5, 0.05)
	# on the eastern gable: his hammer on two nails, her good shawl, a shelf
	var g := E0 - 1.9
	k.bar("table", _m(g - 0.5, LOFT + 20.0, 16.0), _m(g - 0.5, LOFT + 20.3, 24.0), Vector3.LEFT, 0.45, 0.45)
	k.bar("wrought", _m(g - 0.6, LOFT + 17.8, 23.6), _m(g - 0.6, LOFT + 22.6, 23.8), Vector3.LEFT, 0.8, 0.5)  # theme-lint: ok (a stuff to draw in)
	for nz: float in [17.0, 22.0]:
		k.rod("wrought", [_m(g, LOFT + 19.5, nz), _m(g - 1.2, LOFT + 19.7, nz)], 0.15, 4)  # theme-lint: ok (a stuff to draw in)
	k.hung("madder", _m(g, LOFT + 15.0, 40.0), Vector3.LEFT, 11.0, 3.0, 0.3, 2.0)
	k.bar("table", _m(g - 1.6, LOFT + 13.0, 26.0), _m(g - 1.6, LOFT + 13.0, 35.0), U, 1.6, 0.35)
	k.bottle(_m(g - 1.6, LOFT + 13.4, 28.0), "green", 1, 0.7)
	h._jug(_m(g - 1.7, LOFT + 13.4, 32.0), "jar", 0.6)
	# oats under the front slope, and the spare wheel-rope of bridles being mended
	for s: float in [0.0, 6.2]:
		h._lump("ticking", _m(52.0 + s, LOFT + 4.4, 44.0 + 0.6 * s), Vector3(3.2, 4.6, 3.0), 0.6, 0.3 * s, 0.9, 7, 12)
	h._stool(_m(54.0, LOFT, 27.0), 7.0)
	k.rod("hide", [_m(51.0, LOFT + 7.3, 27.0), _m(54.0, LOFT + 7.6, 28.0), _m(57.0, LOFT + 4.0, 27.5), _m(56.4, LOFT + 0.4, 25.0), _m(52.0, LOFT + 0.4, 23.0)], 0.3, 5)
	h._hang_lamp(_m(60.0, LOFT + 20.0, 25.0), RIDGE.y - 2.0)
