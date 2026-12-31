class_name PoiRound
extends RefCounted
## Towers, wells, barrels, domes and round tents without their ribs: the corners of the voxels on a round wall are set on the true circle (or the
## true octagon, or the true slope of a cone), wherever they stand in the mesh. Doors, courses and what leans against the wall go along with it, so
## nothing opens: a point is moved by where it is, and by nothing else.
## PoiCanvas.ring, disc and cone tell of themselves (`told`); PoiBody._shape asks for the points. Any thread.

const META := &"poi_rounds"
const EDGE := 0.25                      # a column whose middle is at r reaches so far beyond it, in the mean (voxels)
const BAND := 1.05                      # so far from the true wall its corners lie at the most
const LEAST := 1.9                      # voxels of radius below which a thing is a post
const MOST := 90.0
const CHORD := 2                        # no straight piece of a round wall is wider than so many cells: the course over it stood proud of a wide one, and threw a lens of shadow on it


## Layers y0..y1 of a round body about column (ci, ck): radius `r0` at the first and `r1` at the last. `r_in`: of its hollow, 0 for none.
static func told(c: PoiCanvas, ci: int, ck: int, r0: float, r1: float, r_in: float, y0: int, y1: int, sides: int) -> void:
	if not c.has_meta(PoiGem.META) or maxf(r0, r1) < LEAST or maxf(r0, r1) > MOST or sides == 4 or c.has_meta(&"poi_round_one"):
		return
	if not c.has_meta(META):
		c.set_meta(META, [])
	var all: Array = c.get_meta(META)
	if not all.is_empty():                                         # course upon course of one wall
		var last: PackedFloat32Array = all[-1]
		if last[0] == float(ci) and last[1] == float(ck) and last[2] == r0 and last[3] == r1 and r0 == r1 and last[4] == r_in and int(last[7]) == sides and last[6] == float(y0 - 1):
			last[6] = float(y1)
			all[-1] = last
			return
	all.append(PackedFloat32Array([ci, ck, r0, r1, r_in, y0, y1, sides]))


## What is drawn in `strokes` as many rings is one battered wall from r0 to r1.
static func one(c: PoiCanvas, ci: int, ck: int, r0: float, r1: float, r_in: float, y0: int, y1: int, sides: int, strokes: Callable) -> void:
	told(c, ci, ck, r0, r1, r_in, y0, y1, sides)
	c.set_meta(&"poi_round_one", true)
	strokes.call()
	c.remove_meta(&"poi_round_one")


## The place is turned over (K.finish): column i goes to 2 cx - i.
static func turned(c: PoiCanvas) -> void:
	if c.has_meta(META):
		var all: Array = c.get_meta(META)
		for q in all.size():
			var r: PackedFloat32Array = all[q]
			r[0] = 2.0 * float(c.cx) - r[0]
			all[q] = r


## By the corner of a column (x + z * (sx + 1)): the walls it may lie on, in `out` as [centre x, centre z, radius at y 0, rise of it a voxel, y from,
## y to, sides, +1 outer or -1 inner, reach]. `cell`: 1 for the voxels, more for coarse cells.
static func field(c: PoiCanvas, cell: int, out: Array) -> Dictionary:
	var by := {}
	if not c.has_meta(META):
		return by
	var w := c.sx + 1
	for r: PackedFloat32Array in c.get_meta(META):
		var h := maxf(r[6] - r[5], 1.0)
		var rise := (r[3] - r[2]) / h
		var reach := BAND * float(cell) + minf(absf(rise), 3.0) * 0.5 * float(cell)
		var walls: Array = [[r[2], rise, 1.0]]
		if r[4] >= LEAST:
			walls.append([r[4], 0.0, -1.0])
		for wall: Array in walls:
			var rad := float(wall[0])
			var up := float(wall[1])
			if rad < LEAST * float(cell) and up == 0.0:
				continue
			var at := out.size()
			out.append(PackedFloat32Array([r[0] + 0.5, r[1] + 0.5, rad + EDGE - up * (r[5] + 0.5), up, r[5], r[6] + 1.0, r[7], wall[2], reach]))
			var big := maxf(rad, rad + up * h) + reach + 1.0
			var small := maxf(minf(rad, rad + up * h) - reach - 1.0, 0.0)
			var n := ceili(big)
			for dz in range(-n, n + 2):
				var z := int(r[1]) + dz
				if z < 0 or z > c.sz:
					continue
				for dx in range(-n, n + 2):
					var x := int(r[0]) + dx
					if x < 0 or x > c.sx:
						continue
					var d := _dist(float(dx) - 0.5, float(dz) - 0.5, r[7])
					if d > big or d < small:
						continue
					var key := x + z * w
					var had: PackedInt32Array = by.get(key, PackedInt32Array())
					had.append(at)
					by[key] = had
	return by


static func _dist(x: float, z: float, sides: float) -> float:
	x = absf(x)
	z = absf(z)
	return maxf(maxf(x, z), (x + z) * 0.7071) if sides > 7.0 else sqrt(x * x + z * z)


## The wall point (x, y, z) in voxels lies on, the nearest of several; -1 for none.
static func wall_at(by: Dictionary, walls: Array, w: int, p: Vector3) -> int:
	var key := roundi(p.x) + roundi(p.z) * w
	if not by.has(key):
		return -1
	var best := -1
	var least := 1.0e9
	for q: int in by[key]:
		var r: PackedFloat32Array = walls[q]
		if p.y < r[4] - 0.01 or p.y > r[5] + 0.01:
			continue
		var off := absf(_dist(p.x - r[0], p.z - r[1], r[6]) - r[2] - r[3] * p.y)
		if off <= r[8] and off < least:
			least = off
			best = q
	return best


static func onto(r: PackedFloat32Array, p: Vector3) -> Vector3:
	var x := p.x - r[0]
	var z := p.z - r[1]
	var k := maxf(r[2] + r[3] * p.y, 0.0) / maxf(_dist(x, z, r[6]), 0.01)
	return Vector3(r[0] + x * k, p.y, r[1] + z * k)


## How the wall looks away from itself there.
static func outward(r: PackedFloat32Array, p: Vector3) -> Vector3:
	var x := p.x - r[0]
	var z := p.z - r[1]
	if r[6] > 7.0:
		var a := roundf(atan2(z, x) / (PI * 0.25)) * PI * 0.25
		return Vector3(cos(a) * r[7], -r[3], sin(a) * r[7]).normalized()
	var l := maxf(sqrt(x * x + z * z), 0.01)
	return Vector3(x / l * r[7], -r[3], z / l * r[7]).normalized()


## The faces he walks against.
static func faces(c: PoiCanvas, f: PackedVector3Array, off: Vector3) -> PackedVector3Array:
	var walls: Array = []
	var by := field(c, 1, walls)
	if by.is_empty():
		return f
	var w := c.sx + 1
	var out := f.duplicate()
	for q in f.size():
		var p := f[q] / PoiCanvas.S - off
		var at := wall_at(by, walls, w, p)
		if at >= 0:
			out[q] = (onto(walls[at], p) + off) * PoiCanvas.S
	return out


## One surface of the mesh (VoxelVolume.mesh_surfaces). `cell`: voxels a cell of it; `off` in voxels.
static func surface(c: PoiCanvas, arr: Array, off: Vector3, cell: int, by: Dictionary, walls: Array) -> void:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var w := c.sx + 1
	if _strips(arr, off, cell, by, walls, w):
		v = arr[Mesh.ARRAY_VERTEX]
		n = arr[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var on := PackedInt32Array()
	on.resize(v.size())
	var to := v.duplicate()
	var any := false
	for q in v.size():
		var p := v[q] / PoiCanvas.S - off
		on[q] = wall_at(by, walls, w, p)
		if on[q] >= 0:
			to[q] = (onto(walls[on[q]], p) + off) * PoiCanvas.S
			any = true
	if not any:
		return
	var kept := PackedInt32Array()
	var least := 1.0e-7 * float(cell * cell)
	for t in range(0, ix.size(), 3):
		var a := ix[t]
		var b := ix[t + 1]
		var d := ix[t + 2]
		if on[a] < 0 and on[b] < 0 and on[d] < 0:
			kept.append_array(ix.slice(t, t + 3))
			continue
		var no := (to[d] - to[a]).cross(to[b] - to[a])
		if no.length_squared() < least * least:                 # a step's tread, gone into the slope
			continue
		kept.append_array(ix.slice(t, t + 3))
		no = no.normalized()
		var flat := absf(n[a].y) > 0.7
		var one_wall := on[a] >= 0 and on[a] == on[b] and on[a] == on[d]
		for q: int in [a, b, d]:
			if one_wall and not (flat and absf((walls[on[a]] as PackedFloat32Array)[3]) < 0.01):
				n[q] = outward(walls[on[a]], to[q] / PoiCanvas.S - off)
			elif not flat:
				n[q] = no
	arr[Mesh.ARRAY_VERTEX] = to
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = kept
	if cell == 1 and c.has_meta(PoiWorked.META):
		_worked(arr, off, walls, on)


## Its stones and staves run round it (PoiWorked.ROUND): along the wall and up it, in metres; and no step's shade is left on it, for there is none.
static func _worked(arr: Array, off: Vector3, walls: Array, on: PackedInt32Array) -> void:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	for t in range(0, ix.size(), 3):
		var a := ix[t]
		var b := ix[t + 1]
		var d := ix[t + 2]
		if on[a] < 0 or on[a] != on[b] or on[a] != on[d] or absf(n[a].y) > 0.9:
			continue
		var r: PackedFloat32Array = walls[on[a]]
		var girth := maxf(r[2] + r[3] * r[4], r[2] + r[3] * r[5]) * PoiCanvas.S      # its greatest: upright joints draw together as it narrows
		var first := 0.0
		for q: int in [a, b, d]:
			var p := v[q] / PoiCanvas.S - off
			var turn := atan2(p.z - r[1], p.x - r[0])
			if q == a:
				first = turn
			turn = first + wrapf(turn - first, -PI, PI)
			uv2[q] = Vector2(turn * girth, v[q].y)
			if uv[q].x <= 0.0 and PoiWorked.takes(uv[q].y):
				uv[q].x = PoiWorked.ROUND
		var light := maxf(col[a].get_luminance(), maxf(col[b].get_luminance(), col[d].get_luminance()))
		var best := a if col[a].get_luminance() >= light else (b if col[b].get_luminance() >= light else d)
		var c0 := col[best]
		for q: int in [a, b, d]:
			col[q] = Color(c0.r, c0.g, c0.b, maxf(col[q].a, c0.a * 0.9))
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = col


## What is wide on a round wall is cut at every CHORD-th column of the canvas, so that each piece ends on the circle where its neighbours do.
static func _strips(arr: Array, off: Vector3, cell: int, by: Dictionary, walls: Array, w: int) -> bool:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var wide := float(CHORD * cell)
	var cut := PackedInt32Array()                                 # triangle, axis
	for t in range(0, ix.size(), 3):
		var a := v[ix[t]] / PoiCanvas.S - off
		var b := v[ix[t + 1]] / PoiCanvas.S - off
		var d := v[ix[t + 2]] / PoiCanvas.S - off
		var broad := a.max(b).max(d) - a.min(b).min(d)
		if maxf(broad.x, broad.z) <= wide + 0.01:
			continue
		for e: Array in [[a, b], [b, d], [d, a]]:
			var p: Vector3 = e[0]
			var q: Vector3 = e[1]
			var axis := 0 if absf(q.x - p.x) > absf(q.z - p.z) else 2
			if absf(q[axis] - p[axis]) <= wide + 0.01 or absf(q[2 - axis] - p[2 - axis]) > 0.01:
				continue
			var m := (p + q) * 0.5
			if wall_at(by, walls, w, m) >= 0 and wall_at(by, walls, w, p) >= 0:
				cut.append(t)
				cut.append(axis)
				break
	if cut.is_empty():
		return false
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var kept := PackedInt32Array()
	var from := 0
	for one in range(0, cut.size(), 2):
		var t := cut[one]
		var axis := cut[one + 1]
		kept.append_array(ix.slice(from, t))
		from = t + 3
		var tri := [ix[t], ix[t + 1], ix[t + 2]]
		var at := Vector3.ZERO
		for q in 3:
			at[q] = v[tri[q]][axis] / PoiCanvas.S - off[axis]
		var lo := minf(at.x, minf(at.y, at.z))
		var hi := maxf(at.x, maxf(at.y, at.z))
		var x := lo
		while x < hi - 0.001:
			var to := minf((floorf(x / wide + 0.001) + 1.0) * wide, hi)
			var poly := _clip(_clip([Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)], at, x, 1.0), at, to, -1.0)
			for q in range(poly.size() - 1, -1, -1):               # a corner that lies on the cut comes twice
				if poly.size() > 1 and (poly[q] as Vector3).distance_squared_to(poly[q - 1]) < 1.0e-7:
					poly.remove_at(q)
			if poly.size() < 3:
				x = to
				continue
			var base := v.size()
			for p: Vector3 in poly:
				v.append(v[tri[0]] * p.x + v[tri[1]] * p.y + v[tri[2]] * p.z)
				n.append(n[tri[0]])
				col.append(col[tri[0]] * p.x + col[tri[1]] * p.y + col[tri[2]] * p.z)
				uv.append(Vector2(maxf(uv[tri[0]].x, 0.0), uv[tri[0]].y))
				uv2.append(Vector2.ZERO)
			for q in range(1, poly.size() - 1):
				kept.append_array([base, base + q, base + q + 1])
			x = to
	kept.append_array(ix.slice(from))
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = kept
	return true


## The part of `poly` (shares of the triangle's three corners) that lies past `x` on the side `s`; `at`: where the corners lie.
static func _clip(poly: Array, at: Vector3, x: float, s: float) -> Array:
	var out: Array = []
	for q in poly.size():
		var a: Vector3 = poly[q]
		var b: Vector3 = poly[(q + 1) % poly.size()]
		var da := (a.dot(at) - x) * s
		var db := (b.dot(at) - x) * s
		if da >= -0.0001:
			out.append(a)
		if (da > 0.0001 and db < -0.0001) or (da < -0.0001 and db > 0.0001):
			out.append(a.lerp(b, da / (da - db)))
	return out
