extends RefCounted
## Living rock and old wood of a place, grown and not stacked: the voxels of the roles a kind's row names (`crag`: broken rock, in facets like the
## country's own boulders; `crag_soft`: bark, in one round skin) are taken out of what is drawn and walked on, and a skin of triangles at
## twice their pitch lies where they stood. The canvas itself is not touched. Whatever is built of other roles stays as it is cut.
## PoiBody.make lays it (any thread), after the earth's skin (PoiSod).

const LEVEL := 0.42                      # a hair out of the voxels, so that moss and ribbons still lie on it
const WALLS := 9000                      # triangles of a skin one walks on, at three voxels a facet
const SLENDER := 6000                    # so few triangles are single stones: they are walked against as finely as they are seen
const LEAST := 5                         # so many samples' worth of rock make a skin; a lone pebble stays a voxel


## `vol_d`: the voxels as they are drawn so far. Returns {} where there is none, or {"data": them without the rock, "near", "far": surfaces, "faces"}.
static func lay(c: PoiCanvas, vol_d: PackedByteArray, rough: Array, soft: Array, visuals: bool) -> Dictionary:
	var is_of := PackedByteArray()
	is_of.resize(256)
	for role: String in rough:
		if c.roles.has(role):
			for id_v: int in c.ids(role):
				is_of[id_v] = 1
	for role: String in soft:
		if c.roles.has(role):
			for id_v: int in c.ids(role):
				is_of[id_v] = 2
	var near := _grow(c, vol_d, is_of, 2)
	if near.is_empty():
		return {}
	var many := float((near["faces"] as PackedVector3Array).size()) / 3.0
	var pitch := 2 if many < float(SLENDER) else 3                                 # what he climbs on is plainer than what he sees, and no narrower than it was cut
	while pitch > 2 and pitch < 5 and many * 4.0 > float(WALLS * pitch * pitch):   # a whole canyon: plainer still (its triangles go with the square of the pitch)
		pitch += 1
	var walked := _grow(c, vol_d, is_of, pitch, 0.55, 0.0)
	var out := {"data": _without(c, vol_d, is_of, near), "faces": walked.get("faces", near["faces"])}
	if visuals:
		out["near"] = near["surface"]
		var far := _grow(c, vol_d, is_of, 4)
		out["far"] = far.get("surface", [])
	return out


## The rock's skin at a pitch of `p` voxels.
static func _grow(c: PoiCanvas, data: PackedByteArray, is_of: PackedByteArray, p: int, level := LEVEL, rough := 0.34) -> Dictionary:
	var lay_n := c.sx * c.sz
	var nx := int(c.sx / float(p)) + 2
	var nz := int(c.sz / float(p)) + 2
	var ny := int(c.sy / float(p)) + 2
	var np := nx * nz
	var part := PackedFloat32Array()                             # how much of each block of p by p by p is rock
	part.resize(np * ny)
	var shade := PackedByteArray()                               # and one shade of it
	shade.resize(np * ny)
	var some := PackedInt32Array()
	var half := p - 1                                            # a block is asked at its eight corners
	for b in range(1, nz - 1):
		for a in range(1, nx - 1):
			var i := (a - 1) * p
			var k := (b - 1) * p
			if i + p > c.sx or k + p > c.sz:
				continue
			var top := maxi(maxi(c.vol.get_column_top(i, k), c.vol.get_column_top(i + half, k)), maxi(c.vol.get_column_top(i, k + half), c.vol.get_column_top(i + half, k + half)))
			if top < 0:
				continue
			for y in range(1, mini(int(top / float(p)) + 2, ny - 1)):
				var at := (y - 1) * p * lay_n + k * c.sx + i
				var n := 0
				var id_v := 0
				for d: int in [0, half, half * c.sx, half * c.sx + half]:
					for up: int in [0, half * lay_n]:
						var v := data[at + d + up] if at + d + up < data.size() else 0
						if is_of[v] != 0:
							n += 1
							id_v = v
				if n > 0:
					var q := a + b * nx + y * np
					part[q] = float(n) * 0.125
					shade[q] = id_v
					some.append(q)
	if some.size() < LEAST:
		return {}
	# A little of its neighbours in each: the steps of the voxels become slopes.
	var six: Array[int] = [1, -1, nx, -nx, np, -np]
	var even := PackedFloat32Array()
	even.resize(part.size())
	var done := PackedByteArray()
	done.resize(part.size())
	var rim := PackedInt32Array()
	for q in some:
		for d: int in [0, 1, -1, nx, -nx, np, -np]:
			var e := q + d
			if e < 0 or e >= part.size() or done[e] == 1:
				continue
			done[e] = 1
			var sum := part[e] * 3.0
			for d2 in six:
				if e + d2 >= 0 and e + d2 < part.size():
					sum += part[e + d2]
			even[e] = sum / 9.0
			rim.append(e)
	var pts := PackedVector3Array()
	var norm := PackedVector3Array()
	var num := {}                                                # a cube of eight samples -> its point
	var quads := PackedInt32Array()
	var of := PackedByteArray()
	for q in rim:
		if even[q] < level:
			continue
		for f in 6:
			var e := q + six[f]
			if e >= 0 and e < even.size() and even[e] >= level:
				continue
			var axis := f >> 1
			var u: int = [nx, np, 1][axis]
			var w: int = [np, 1, nx][axis]
			var base := q if f & 1 == 0 else e
			var four: Array[int] = [base - u - w, base - w, base, base - u]
			if f & 1 == 0:
				four.reverse()
			var ok := true
			for s in four:
				ok = ok and s >= 0 and s + 1 + nx + np < even.size()
			if not ok:
				continue
			for s in four:
				if not num.has(s):
					num[s] = pts.size()
					pts.append(_point(c, s, even, nx, np, p, level, rough))
					norm.append(Vector3.ZERO)
				quads.append(int(num[s]))
			of.append(shade[q] if shade[q] != 0 else _near_shade(shade, q, six))
	if quads.is_empty():
		return {}
	var faces := PackedVector3Array()
	var v := PackedVector3Array()
	var n_out := PackedVector3Array()
	var cl := PackedColorArray()
	var uv := PackedVector2Array()
	for g in of.size():
		var i0 := quads[g * 4]
		var i1 := quads[g * 4 + 1]
		var i2 := quads[g * 4 + 2]
		var i3 := quads[g * 4 + 3]
		var tri: Array[int] = [i0, i1, i2, i0, i2, i3]
		if pts[i1].distance_squared_to(pts[i3]) < pts[i0].distance_squared_to(pts[i2]):
			tri = [i0, i1, i3, i1, i2, i3]
		for t: int in [0, 3]:
			var pa := pts[tri[t]]
			var pb := pts[tri[t + 2]]
			var pd := pts[tri[t + 1]]
			var cross := (pd - pa).cross(pb - pa)
			if cross.length_squared() < 1e-10:
				continue
			for r in 3:
				norm[tri[t + r]] += cross
			faces.append_array([pa, pb, pd])
			var nn := cross.normalized()
			for z: Vector3 in [pa, pb, pd]:
				v.append(z)
				n_out.append(nn)
			var id_v := of[g]
			var col := c.pal.color_of(id_v).srgb_to_linear()
			var mid := (pa + pb + pd) * (PoiCanvas.INV / 3.0)
			var ci := clampi(int(mid.x + nn.x) + c.cx, 0, c.sx - 1)
			var ck := clampi(int(mid.z + nn.z) + c.cz, 0, c.sz - 1)
			col.a = 1.0 if c.vol.get_column_top(ci, ck) - c.gy <= int(mid.y) + 2 else 0.5
			for _r in 3:
				cl.append(col)
				uv.append(Vector2(0.0, float(c.pal.surface_of(id_v))))
			if is_of[id_v] == 2:                                  # round: its corners' own normals, set when all are known
				var first := n_out.size() - 3
				n_out[first] = Vector3(-7.0, float(tri[t]), 0.0)
				n_out[first + 1] = Vector3(-7.0, float(tri[t + 2]), 0.0)
				n_out[first + 2] = Vector3(-7.0, float(tri[t + 1]), 0.0)
	for j in n_out.size():
		if n_out[j].x < -6.0:
			n_out[j] = norm[int(n_out[j].y)].normalized()
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n_out
	arr[Mesh.ARRAY_COLOR] = cl
	arr[Mesh.ARRAY_TEX_UV] = uv
	return {"surface": arr, "faces": faces, "even": even, "nx": nx, "np": np}


## Where the skin runs through a cube: the middle of its crossings, a little off, for no two stones break alike.
static func _point(c: PoiCanvas, s: int, even: PackedFloat32Array, nx: int, np: int, p: int, level: float, rough: float) -> Vector3:
	var sum := Vector3.ZERO
	var n := 0
	for k in 12:
		var a: int = EDGES[k * 2]
		var b: int = EDGES[k * 2 + 1]
		var va := even[s + (a & 1) + ((a >> 1) & 1) * nx + (a >> 2) * np]
		var vb := even[s + (b & 1) + ((b >> 1) & 1) * nx + (b >> 2) * np]
		if (va >= level) == (vb >= level):
			continue
		var t := (level - va) / (vb - va)
		sum += Vector3(a & 1, a >> 2, (a >> 1) & 1).lerp(Vector3(b & 1, b >> 2, (b >> 1) & 1), t)
		n += 1
	var at := sum / float(maxi(n, 1))
	var x := posmod(s, nx)
	var y := floori(float(s) / float(np))
	var z := floori(float(posmod(s, np)) / float(nx))
	at += Vector3(c.h(x, z, y + 5) - 0.5, c.h(x, z, y + 505) - 0.5, c.h(x, z, y + 905) - 0.5) * rough
	return ((Vector3(x, y, z) + at) * float(p) - Vector3.ONE * float(p) * 0.5 - Vector3(c.cx, c.gy, c.cz)) * PoiCanvas.S


const EDGES: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7, 0, 2, 1, 3, 4, 6, 5, 7, 0, 4, 1, 5, 2, 6, 3, 7]      # corners: 1 x, 2 z, 4 up


static func _near_shade(shade: PackedByteArray, q: int, six: Array[int]) -> int:
	for d in six:
		if q + d >= 0 and q + d < shade.size() and shade[q + d] != 0:
			return shade[q + d]
	return 0


## The voxels without what the skin stands for. A voxel of rock too thin to have made any skin stays one.
static func _without(c: PoiCanvas, data: PackedByteArray, is_of: PackedByteArray, near: Dictionary) -> PackedByteArray:
	var out := data.duplicate()
	var even: PackedFloat32Array = near["even"]
	var nx: int = near["nx"]
	var np: int = near["np"]
	var lay_n := c.sx * c.sz
	for k in c.sz:
		for i in c.sx:
			for y in range(0, c.vol.get_column_top(i, k) + 1):
				var at := y * lay_n + k * c.sx + i
				if is_of[data[at]] == 0:
					continue
				var q := (i >> 1) + 1 + ((k >> 1) + 1) * nx + ((y >> 1) + 1) * np
				if even[q] >= LEVEL or even[q - 1] >= LEVEL or even[q + 1] >= LEVEL or even[q - nx] >= LEVEL or even[q + nx] >= LEVEL or even[q - np] >= LEVEL or even[q + np] >= LEVEL:
					out[at] = 0
	return out
