extends RefCounted
## The earth of a place is earth, not cubes: where the top of a canvas's column is turf, soil, sand or trodden path, one smooth skin lies
## over the columns, at half their pitch, in their own colours; the steps under it are taken out of what is drawn and walked on.
## What is built (stone, timber) stays as it is cut, and stands in it. PoiBody.make lays it (any thread); the canvas itself is not touched, so
## digests and the walks of the tests read the voxels as before. The country's grass grows over it (`lift`, GroundCarpet).

const TURF: Array[String] = ["ground", "rank"]
const BARE: Array[String] = ["path", "soil", "sand", "ash", "chalk"]
const BUILT: Array[String] = ["stone", "rubble", "timber", "plank", "roof", "bark", "deadwood", "bone", "cloth", "canvas", "dark", "door"]
const P := 2                             # voxels between two of its points
const PASSES := 9
const STEEP := 2.6                       # voxels from point to point: what is steeper is a cut edge and keeps its own height
const OFF := 1.25                        # voxels it may lie over or under the column it covers
const CLIFF := 10.0                      # a cell with more between its corners is no ground, unless it is a bank of earth from its lip to its foot
const LARGE := 5000                      # cells: a whole hill of earth; what is flat in it is drawn and walked on in wider pieces
const FAR_BLOCKS := 1600                 # so many pieces of ground in the far mesh are enough
const UNDER := 24                        # so far over the floor something may hang and the earth under it is still looked for


## What a role is here: 0 no earth, 1 turf, 2 bare, 3 bare in a land whose walls are of the same stuff (the chalk): earth where turf or soil is under it.
static func kinds_of(c: PoiCanvas, too: Array) -> PackedByteArray:
	var kind := PackedByteArray()
	kind.resize(256)
	for role: String in TURF:
		if c.roles.has(role):
			for id_v: int in c.ids(role):
				kind[id_v] = 1
	for role: String in BARE:
		if c.roles.has(role):
			for id_v: int in c.ids(role):
				kind[id_v] = 2
	for role: String in BUILT:
		if c.roles.has(role):
			for id_v: int in c.ids(role):
				kind[id_v] = 3 if kind[id_v] == 2 else 0
	for role: String in too:
		if c.roles.has(role):
			for id_v: int in c.ids(role):
				kind[id_v] = 2
	return kind


## Is the voxel `at` the top of earth?
static func _earth(data: PackedByteArray, kind: PackedByteArray, at: int, lay_n: int) -> bool:
	var what := kind[data[at]]
	if what != 3:
		return what != 0
	for d in 3:
		at -= lay_n
		if at < 0:
			return false
		what = kind[data[at]]
		if what != 3:
			return what != 0
	return false


## `too`: roles that are earth in this kind whatever else is built of the same stuff (the row's `earth`).
## {"vol": the canvas's voxels without the steps, "near", "far": surfaces for a mesh, "faces": triangles, "grid": {...} for `lift`}; {} where there is no earth.
static func lay(c: PoiCanvas, land: PackedInt32Array, visuals: bool, too: Array = []) -> Dictionary:
	var kind := kinds_of(c, too)
	var data := c.vol.get_data()
	var sx := c.sx
	var sz := c.sz
	var lay_n := sx * sz
	var on := PackedInt32Array()                                  # a column's earth: the first free layer over it, -1 none
	var top := PackedInt32Array()                                 # and the first free layer over whatever stands there
	var of := PackedByteArray()                                   # its colour
	on.resize(lay_n)
	on.fill(-1)
	top.resize(lay_n)
	of.resize(lay_n)
	var some := 0
	for k in range(PoiCanvas.BORDER, sz - PoiCanvas.BORDER):
		for i in range(PoiCanvas.BORDER, sx - PoiCanvas.BORDER):
			var t := c.vol.get_column_top(i, k)
			var q := i + k * sx
			top[q] = t + 1
			if t < 0:
				continue
			var id_t := data[t * lay_n + q]
			if not _earth(data, kind, t * lay_n + q, lay_n):
				var base := land[q] if not land.is_empty() else c.gy
				t = mini(t, base + UNDER)
				var least := maxi(base - 8, 0)
				while t >= least and not (data[(t + 1) * lay_n + q] == 0 and _earth(data, kind, t * lay_n + q, lay_n)):
					t -= 1
				if t < least:
					continue
				id_t = data[t * lay_n + q]
			on[q] = t + 1
			of[q] = id_t
			some += 1
	if some < 24:
		return {}
	# Its points, each between four columns.
	var nx := (sx >> 1) + 1
	var nz := (sz >> 1) + 1
	var raw := PackedFloat32Array()
	raw.resize(nx * nz)
	raw.fill(-1.0)
	var live := PackedInt32Array()
	for b in range(2, nz - 2):
		for a in range(2, nx - 2):
			var q := a * P + b * P * sx
			var sum := 0
			var n := 0
			var low := 1 << 20
			var high := -1
			for d: int in [-1 - sx, -sx, -1, 0]:
				if on[q + d] >= 0:
					low = mini(low, on[q + d])
					high = maxi(high, on[q + d])
			if high - low > int(CLIFF) and not _bank(data, kind, on, q - 1 - sx, sx, low, true):
				high = low + 3                                     # what lies on a roof or an arch over it is another ground
			for d: int in [-1 - sx, -sx, -1, 0]:
				if on[q + d] >= 0 and on[q + d] <= high:
					sum += on[q + d]
					n += 1
			if n > 0:
				raw[a + b * nx] = float(sum) / float(n)
				live.append(a + b * nx)
	var h := raw.duplicate()
	for _t in PASSES:
		var was := h.duplicate()
		for q in live:
			var y := was[q]
			var sum := y
			var n := 1.0
			for d: int in [-1, 1, -nx, nx]:
				var o := was[q + d]
				if o >= 0.0 and absf(o - y) <= STEEP:
					sum += o
					n += 1.0
			h[q] = clampf(sum / n, raw[q] - OFF, raw[q] + OFF)
	# Where the body ends and the country goes on, it runs out into it and does not stop with a step.
	var ends := {}
	for q in live:
		for d: int in [-1, 1, -nx, nx]:
			var e := q + d
			var a := posmod(e, nx)
			var col := clampi(a * P, 1, sx - 1) + clampi(int(float(e - a) / float(nx)) * P, 1, sz - 1) * sx
			if raw[e] < 0.0 and top[col] == 0 and top[col - 1 - sx] == 0:
				var foot := float(land[col] if not land.is_empty() else c.gy)
				if h[q] > foot + 0.5 and h[q] < foot + 8.0:
					ends[q] = lerpf(h[q], foot, 0.7)
	for q: int in ends:
		h[q] = ends[q]
	for q: int in ends:
		for d: int in [-1, 1, -nx, nx]:
			if raw[q + d] >= 0.0 and not ends.has(q + d) and h[q + d] - h[q] > 1.0 and h[q + d] - h[q] < 8.0:
				h[q + d] = lerpf(h[q + d], h[q], 0.35)
	# Its rim: into the wall that stands there, or down to what lies lower, and into the land itself.
	var rim := {}
	for q in live:
		for d: int in [-1, 1, -nx, nx, -nx - 1, -nx + 1, nx - 1, nx + 1]:
			var e := q + d
			if raw[e] >= 0.0 or rim.has(e):
				continue
			var a := posmod(e, nx)
			var b := (e - a) / float(nx)
			var col := clampi(a * P, 0, sx - 1) + clampi(int(b) * P, 0, sz - 1) * sx
			var under := float(land[col] if not land.is_empty() else c.gy) - 1.0
			var there := float(top[col])
			rim[e] = h[q] if there >= h[q] - 1.0 else maxf(there - 0.5, under)
	for e: int in rim:
		h[e] = rim[e]
	# Its cells, and the steps under them.
	var cells := PackedInt32Array()
	var vol_d := data.duplicate()
	for b in range(1, nz - 2):
		for a in range(1, nx - 2):
			var q := a + b * nx
			var h0 := h[q]
			var h1 := h[q + 1]
			var h2 := h[q + nx]
			var h3 := h[q + nx + 1]
			var lo := minf(minf(h0, h1), minf(h2, h3))
			if lo < 0.0 or raw[q] < 0.0 and raw[q + 1] < 0.0 and raw[q + nx] < 0.0 and raw[q + nx + 1] < 0.0 or maxf(maxf(h0, h1), maxf(h2, h3)) - lo > CLIFF and not _bank(data, kind, on, a * P + b * P * sx, sx, int(lo)):
				continue
			cells.append(q)
			var stop := ((int(lo) - 1) >> 2) << 2                  # down to an even layer: few faces are left to hide
			for d: int in [0, 1, sx, sx + 1]:
				var col := a * P + b * P * sx + d
				var y := on[col] - 1
				while y >= maxi(stop, 1):
					var at := y * lay_n + col
					if kind[data[at]] == 0 or _hollow(data, on, at, col, y, sx):
						break
					vol_d[at] = 0
					y -= 1
	if cells.is_empty():
		return {}
	var vol := VoxelVolume.new()
	vol.create(Vector3i(c.sx, c.sy, c.sz))
	c.pal.apply_to(vol)
	vol.set_data(vol_d)
	var out := {"vol": vol}
	var o := Vector3(-c.cx, -c.gy, -c.cz)
	var pts := PackedVector3Array()
	pts.resize(nx * nz)
	for b in nz:
		for a in nx:
			var q := a + b * nx
			pts[q] = (Vector3(a * P, h[q], b * P) + o) * PoiCanvas.S
	var faces := PackedVector3Array()
	for one: Vector2i in _blocks(cells, h, nx, nz, 1, 0.5):
		var q := one.x
		var n := one.y
		faces.append_array([pts[q], pts[q + n], pts[q + n * nx], pts[q + n], pts[q + n * nx + n], pts[q + n * nx]])
	out["faces"] = faces
	var green := PackedByteArray()                                # what grows there: 0 no ground, 1 turf, 2 bare
	green.resize(nx * nz)
	for q in live:
		var a := posmod(q, nx)
		var col := a * P + int(float(q - a) / float(nx)) * P * sx
		green[q] = mini(kind[of[col]], 2) if on[col] >= 0 else 2
	out["grid"] = {"nx": nx, "nz": nz, "at": Vector2(o.x, o.z) * PoiCanvas.S, "step": float(P) * PoiCanvas.S, "h": h, "y0": o.y, "green": green}
	if visuals:
		out["near"] = _surface(c, _blocks(cells, h, nx, nz, 1, -1.0 if cells.size() < LARGE else 0.02), nx, nz, pts, h, raw, on, of, top)
		var wide := _blocks(cells, h, nx, nz, 2, 2.4)
		if wide.size() > FAR_BLOCKS:                              # a whole hill: seen from 80 m and more it may be plainer
			wide = _blocks(cells, h, nx, nz, 2, 5.0)
		out["far"] = _surface(c, wide, nx, nz, pts, h, raw, on, of, top)
	return out


## Is every column of this cell that stands over `foot` earth all the way down to it?
static func _bank(data: PackedByteArray, kind: PackedByteArray, on: PackedInt32Array, col: int, sx: int, foot: int, some := false) -> bool:
	for d: int in [0, 1, sx, sx + 1]:
		if on[col + d] < 0:                                       # its rim: beside it something else begins, or nothing
			if some:
				continue
			return false
		for y in range(maxi(foot, 1), on[col + d]):
			if kind[data[y * on.size() + col + d]] == 0:
				return false
	return true


## Is there a room beside or under this voxel, so that it is a wall or a roof and no fill?
static func _hollow(data: PackedByteArray, on: PackedInt32Array, at: int, col: int, y: int, sx: int) -> bool:
	for d: int in [-1, 1, -sx, sx]:
		if data[at + d] == 0 and y < on[col + d]:
			return true
	return data[at - on.size()] == 0


## The cells taken together, (corner, how many a side): four by four or two by two of `step` where the ground between their corners lies within `off` voxels of
## flat, `step` by `step` elsewhere (and one by one where even that leaves the skin).
static func _blocks(cells: PackedInt32Array, h: PackedFloat32Array, nx: int, nz: int, step: int, off: float) -> Array[Vector2i]:
	var is_cell := PackedByteArray()
	is_cell.resize(nx * nz)
	for q in cells:
		is_cell[q] = 1
	var out: Array[Vector2i] = []
	for q in cells:
		if is_cell[q] == 0:                                       # taken already
			continue
		var a := posmod(q, nx)
		var b := int(float(q - a) / float(nx))
		var side := 1
		for n: int in ([step * 4, step * 2, step] if off > 0.0 else [step]):
			if n == 1 or posmod(a, n) != 0 or posmod(b, n) != 0 or a + n >= nx or b + n >= nz:
				continue
			var ok := true
			var gaps := 2 if step > 1 and n == step and h[q + n] >= 0.0 and h[q + n * nx] >= 0.0 and h[q + n * nx + n] >= 0.0 else 0      # far off its rim need not be cut out cell by cell
			for y in range(0, n + 1):
				for x in range(0, n + 1):
					var e := q + x + y * nx
					if x < n and y < n and is_cell[e] == 0:
						gaps -= 1
						ok = gaps >= 0
						if not ok:
							break
					var u := float(x) / float(n)
					var w := float(y) / float(n)
					var plain := lerpf(lerpf(h[q], h[q + n], u), lerpf(h[q + n * nx], h[q + n * nx + n], u), w)
					if n > step and absf(plain - h[e]) > off:
						ok = false
						break
				if not ok:
					break
			if ok:
				side = n
				break
		for y in side:
			for x in side:
				is_cell[q + x + y * nx] = 0
		out.append(Vector2i(q, side))
	return out


static func _surface(c: PoiCanvas, blocks: Array[Vector2i], nx: int, nz: int, pts: PackedVector3Array, h: PackedFloat32Array, raw: PackedFloat32Array,
		on: PackedInt32Array, of: PackedByteArray, top: PackedInt32Array) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var cl := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var num := PackedInt32Array()
	num.resize(nx * nz)
	num.fill(-1)
	var turf := c.ids("ground")
	for one in blocks:
		var q := one.x
		var step := one.y
		var four: Array[int] = [q, q + step, q + step * nx, q + step * nx + step]
		for e in four:
			if num[e] >= 0:
				continue
			num[e] = v.size()
			v.append(pts[e])
			var xl := h[e - 1] if h[e - 1] >= 0.0 else h[e]
			var xr := h[e + 1] if h[e + 1] >= 0.0 else h[e]
			var zl := h[e - nx] if h[e - nx] >= 0.0 else h[e]
			var zr := h[e + nx] if h[e + nx] >= 0.0 else h[e]
			n.append(Vector3(xl - xr, 2.0 * P, zl - zr).normalized())
			var ea := posmod(e, nx)
			var col := ea * P + int(float(e - ea) / float(nx)) * P * c.sx
			var sum := Color(0, 0, 0, 0)
			var got := 0.0
			var walls := 0.0
			var face := -1
			for d: int in [-1 - c.sx, -c.sx, -1, 0]:
				if on[col + d] >= 0:
					sum += c.pal.color_of(of[col + d])
					got += 1.0
					face = maxi(face, c.pal.surface_of(of[col + d]))
				if float(top[col + d]) > h[e] + 3.0:
					walls += 1.0
			if got == 0.0:                                    # its rim: the shade of the turf
				sum = c.pal.color_of(turf[0])
				got = 1.0
				face = c.pal.surface_of(turf[0])
				for d: int in [-1, 1, -nx, nx, -nx - 1, nx + 1, nx - 1, -nx + 1]:
					var nq := e + d
					if raw[nq] >= 0.0:
						var na := posmod(nq, nx)
						var nc := na * P + int(float(nq - na) / float(nx)) * P * c.sx
						if on[nc] >= 0:
							sum = c.pal.color_of(of[nc])
							face = c.pal.surface_of(of[nc])
							break
			var col_e := (sum * (1.0 / got)).srgb_to_linear()             # the mesher's vertex colours are linear
			col_e.a = 1.0 - 0.14 * walls
			cl.append(col_e)
			uv.append(Vector2(0.0, float(maxi(face, 0))))
			uv2.append(Vector2.ZERO)
		ix.append_array([num[four[0]], num[four[1]], num[four[2]], num[four[1]], num[four[3]], num[four[2]]])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = cl
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = ix
	return arr if not ix.is_empty() else []


## Adds a surface of `_surface` to a body's mesh, for the ground's own material.
static func onto(mesh: ArrayMesh, arr: Array) -> ArrayMesh:
	if arr.is_empty():
		return mesh
	var m := mesh if is_instance_valid(mesh) else ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_name(m.get_surface_count() - 1, "sod")
	return m


## The skin's height (metres over the floor) and what it is, at a local point: Vector2(height, 1 turf | 2 bare), or (NAN, 0) beside it.
static func height_at(grid: Dictionary, x: float, z: float) -> Vector2:
	var nx: int = grid["nx"]
	var p := (Vector2(x, z) - (grid["at"] as Vector2)) / float(grid["step"])
	var a := int(p.x)
	var b := int(p.y)
	if p.x < 0.0 or p.y < 0.0 or a >= nx - 1 or b >= int(grid["nz"]) - 1:
		return Vector2(NAN, 0.0)
	var h: PackedFloat32Array = grid["h"]
	var q := a + b * nx
	if h[q] < 0.0 or h[q + 1] < 0.0 or h[q + nx] < 0.0 or h[q + nx + 1] < 0.0:
		return Vector2(NAN, 0.0)
	var u := p.x - float(a)
	var w := p.y - float(b)
	var near := (a + int(u > 0.5)) + (b + int(w > 0.5)) * nx
	return Vector2((lerpf(lerpf(h[q], h[q + 1], u), lerpf(h[q + nx], h[q + nx + 1], u), w) + float(grid["y0"])) * PoiCanvas.S, float((grid["green"] as PackedByteArray)[near]))
