extends RefCounted
## The roofs of a place without stairs: over what a kind has drawn of its `roof`, a skin that runs from the edge of one step to the edge of the
## next, laid in courses, with a cut edge all round. The voxels stay under it, for walls, rooms and rain. PoiBody.make lays it (any thread).

const P := 2                             # voxels a cell
const PASSES := 8                        # a tread of up to about six voxels becomes one slope
const STEEP := 11.0                       # voxels between two points: more is another roof
const OVER := 0.16                       # it lies so far (voxels) over the edges of the steps
const LEAST := 24                        # cells: less is no roof but a board
const HIGH_M := 0.9                      # and nothing so low
const TENT_M := 0.3                      # tent cloth comes down to the grass
const COURSE := 5.0                      # voxels of height a course of straw or shingles takes


## `of`: the roles the skin is laid over; `plain`: tent cloth, which has no courses.
static func lay(c: PoiCanvas, vol: VoxelVolume, of: PackedStringArray = ["roof"], plain := false) -> Array:
	var is_roof := PackedByteArray()
	is_roof.resize(256)
	for role: String in of:
		for id_v: int in c.ids(role):
			is_roof[id_v] = 1
	var nx := (c.sx >> 1) + 1
	var nz := (c.sz >> 1) + 1
	var low := c.gy + int((TENT_M if plain else HIGH_M) * PoiCanvas.INV)
	var top := PackedInt32Array()                                # a cell's height where all four of its columns end in roof, else -1
	top.resize(nx * nz)
	top.fill(-1)
	var least := PackedInt32Array()
	least.resize(nx * nz)
	var cells := PackedInt32Array()
	for b in range(2, nz - 3):
		for a in range(2, nx - 3):
			var hi := -1
			var lo := 1 << 20
			for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var t := vol.get_column_top(a * P + d.x, b * P + d.y)
				if t < low or is_roof[vol.get_voxel(a * P + d.x, t, b * P + d.y)] == 0:
					hi = -1
					break
				hi = maxi(hi, t + 1)
				lo = mini(lo, t + 1)
			if hi > 0 and hi - lo <= int(STEEP):
				top[a + b * nx] = hi
				least[a + b * nx] = lo
				cells.append(a + b * nx)
	if cells.size() < LEAST:
		return []
	# The points: each as high as the highest cell about it, then every point between two higher ones lifted to the line between them.
	var h := PackedFloat32Array()
	h.resize(nx * nz)
	h.fill(-1.0)
	var pts := PackedInt32Array()
	for q in cells:
		for e: int in [q, q + 1, q + nx, q + nx + 1]:
			if h[e] < 0.0:
				pts.append(e)
			h[e] = maxf(h[e], float(top[q]))
	for _t in PASSES:
		var was := h.duplicate()
		for e in pts:
			for d: int in [1, nx]:
				var u := was[e - d]
				var w := was[e + d]
				if u >= 0.0 and w >= 0.0 and absf(u - was[e]) <= STEEP and absf(w - was[e]) <= STEEP:
					h[e] = maxf(h[e], (u + w) * 0.5)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var cl := PackedColorArray()
	var uv := PackedVector2Array()
	var o := Vector3(-c.cx, -c.gy, -c.cz)
	var laid := 0
	for q in cells:
		var h4: Array[float] = []
		for e: int in [q, q + 1, q + nx, q + nx + 1]:
			var y := h[e]
			if y - float(top[q]) > STEEP:                        # the foot of a taller roof beside it
				y = float(top[q])
			h4.append(y)
		var flat := h4.count(float(top[q])) == 4
		if least[q] == top[q] and flat:
			continue                                              # level: it is as it was cut
		laid += 1
		var a := posmod(q, nx)
		var b := floori(float(q) / float(nx))
		var id_v := vol.get_voxel(a * P, top[q] - 1, b * P)
		if is_roof[id_v] == 0:
			id_v = c.ids(of[0])[0]
		var col := c.pal.color_of(id_v).srgb_to_linear()
		var mid := (h4[0] + h4[1] + h4[2] + h4[3]) * 0.25
		var into := fposmod(mid, COURSE)
		col = col.darkened((0.20 if into < 1.0 and not plain else 0.0) + (0.04 if plain else 0.10) * c.h(a, b, 41))      # each course throws a little shade on the one under it
		col.a = 1.0
		var p4: Array[Vector3] = []
		for r in 4:
			p4.append((Vector3(float((a + (r & 1)) * P), h4[r] + OVER, float((b + (r >> 1)) * P)) + o) * PoiCanvas.S)
		var surf := Vector2(0.0, float(c.pal.surface_of(id_v)))
		_quad(v, n, cl, uv, p4[0], p4[1], p4[3], p4[2], col, surf)
		# Where the roof ends, its cut edge: down past the steps it covers.
		var down := float(least[q]) - 2.0
		for side: Array in [[-1, 0, 2], [1, 3, 1], [-nx, 1, 0], [nx, 2, 3]]:
			if top[q + int(side[0])] >= 0 and absi(top[q + int(side[0])] - top[q]) <= int(STEEP):
				continue
			var s := p4[int(side[1])]
			var t := p4[int(side[2])]
			var y2 := minf((down - float(c.gy)) * PoiCanvas.S, minf(s.y, t.y) - 0.1)
			_quad(v, n, cl, uv, s, t, Vector3(t.x, y2, t.z), Vector3(s.x, y2, s.z), col.darkened(0.25), surf)
	if laid < LEAST:
		return []
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = cl
	arr[Mesh.ARRAY_TEX_UV] = uv
	return arr


## Four corners, clockwise as one looks at it.
static func _quad(v: PackedVector3Array, n: PackedVector3Array, cl: PackedColorArray, uv: PackedVector2Array, a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color, surf: Vector2) -> void:
	var no := (d - a).cross(b - a).normalized()
	if no.length_squared() < 0.5:
		no = (e - a).cross(d - a).normalized()
	for p: Vector3 in [a, b, d, a, d, e]:
		v.append(p)
		n.append(no)
		cl.append(col)
		uv.append(surf)
