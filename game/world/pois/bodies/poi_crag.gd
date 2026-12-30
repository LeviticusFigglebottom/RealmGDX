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
	var whole := data.size()
	var corner := PackedInt32Array([0, half * lay_n, half, half + half * lay_n, half * c.sx, half * c.sx + half * lay_n, half * c.sx + half, half * c.sx + half + half * lay_n])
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
				if at + corner[7] >= whole:
					continue
				for d in corner:
					var v := data[at + d]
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
	var seven := PackedInt32Array([0, 1, -1, nx, -nx, np, -np])
	for q in some:
		for d in seven:
			var e := q + d
			if e < 0 or e >= part.size() or done[e] == 1:
				continue
			done[e] = 1
			var sum := part[e] * 3.0
			if e >= np and e + np < part.size():
				sum += part[e + 1] + part[e - 1] + part[e + nx] + part[e - nx] + part[e + np] + part[e - np]
			else:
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
	var us := PackedInt32Array([nx, np, 1])
	var ws := PackedInt32Array([np, 1, nx])
	for q in rim:
		if even[q] < level:
			continue
		for f in 6:
			var e := q + six[f]
			if e >= 0 and e < even.size() and even[e] >= level:
				continue
			var axis := f >> 1
			var u := us[axis]
			var w := ws[axis]
			var base := q if f & 1 == 0 else e
			var four: Array[int] = [base - u - w, base - w, base, base - u]
			if f & 1 == 0:
				four.reverse()
			if base - u - w < 0 or base + 1 + nx + np >= even.size():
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
	var most := of.size() * 6
	var v := PackedVector3Array()
	v.resize(most)
	var n_out := PackedVector3Array()
	n_out.resize(most)
	var cl := PackedColorArray()
	cl.resize(most)
	var uv := PackedVector2Array()
	uv.resize(most)
	var whose := PackedInt32Array()                              # the point of a round thing's corner: its normal is known when all are done
	whose.resize(most)
	whose.fill(-1)
	var lin := PackedColorArray()                                # a shade is asked for once, and not once a triangle
	lin.resize(256)
	var surf := PackedFloat32Array()
	surf.resize(256)
	for q in 256:
		if is_of[q] != 0:
			lin[q] = c.pal.color_of(q).srgb_to_linear()
			surf[q] = float(c.pal.surface_of(q))
	var w := 0
	for g in of.size():
		var i0 := quads[g * 4]
		var i1 := quads[g * 4 + 1]
		var i2 := quads[g * 4 + 2]
		var i3 := quads[g * 4 + 3]
		var id_v := of[g]
		var col := lin[id_v]
		var at := Vector2(0.0, surf[id_v])
		var other := pts[i1].distance_squared_to(pts[i3]) < pts[i0].distance_squared_to(pts[i2])
		for t in 2:
			var a := i1 if t == 1 and other else i0
			var b := i1 if t == 0 else i2
			var d := i2 if t == 0 and not other else i3
			var pa := pts[a]
			var pb := pts[d]
			var pd := pts[b]
			var cross := (pd - pa).cross(pb - pa)
			if cross.length_squared() < 1e-10:
				continue
			norm[a] += cross
			norm[b] += cross
			norm[d] += cross
			v[w] = pa
			v[w + 1] = pb
			v[w + 2] = pd
			if is_of[id_v] == 2:
				whose[w] = a
				whose[w + 1] = d
				whose[w + 2] = b
			var nn := cross.normalized()
			var mid := (pa + pb + pd) * (PoiCanvas.INV / 3.0)
			var ci := clampi(int(mid.x + nn.x) + c.cx, 0, c.sx - 1)
			var ck := clampi(int(mid.z + nn.z) + c.cz, 0, c.sz - 1)
			col.a = 1.0 if c.vol.get_column_top(ci, ck) - c.gy <= int(mid.y) + 2 else 0.5
			for r in 3:
				n_out[w + r] = nn
				cl[w + r] = col
				uv[w + r] = at
			w += 3
	v.resize(w)
	n_out.resize(w)
	cl.resize(w)
	uv.resize(w)
	for q in w:
		if whose[q] >= 0:
			n_out[q] = norm[whose[q]].normalized()
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n_out
	arr[Mesh.ARRAY_COLOR] = cl
	arr[Mesh.ARRAY_TEX_UV] = uv
	return {"surface": arr, "faces": v, "even": even, "nx": nx, "np": np}


## Where the skin runs through a cube: the middle of its crossings, a little off, for no two stones break alike.
static func _point(c: PoiCanvas, s: int, even: PackedFloat32Array, nx: int, np: int, p: int, level: float, rough: float) -> Vector3:
	var e0 := even[s]                                            # its corners: 1 x, 2 z, 4 up
	var e1 := even[s + 1]
	var e2 := even[s + nx]
	var e3 := even[s + nx + 1]
	var e4 := even[s + np]
	var e5 := even[s + np + 1]
	var e6 := even[s + np + nx]
	var e7 := even[s + np + nx + 1]
	var sum := Vector3.ZERO
	var n := 0
	if (e0 >= level) != (e1 >= level):
		sum += Vector3((level - e0) / (e1 - e0), 0.0, 0.0)
		n += 1
	if (e2 >= level) != (e3 >= level):
		sum += Vector3((level - e2) / (e3 - e2), 0.0, 1.0)
		n += 1
	if (e4 >= level) != (e5 >= level):
		sum += Vector3((level - e4) / (e5 - e4), 1.0, 0.0)
		n += 1
	if (e6 >= level) != (e7 >= level):
		sum += Vector3((level - e6) / (e7 - e6), 1.0, 1.0)
		n += 1
	if (e0 >= level) != (e2 >= level):
		sum += Vector3(0.0, 0.0, (level - e0) / (e2 - e0))
		n += 1
	if (e1 >= level) != (e3 >= level):
		sum += Vector3(1.0, 0.0, (level - e1) / (e3 - e1))
		n += 1
	if (e4 >= level) != (e6 >= level):
		sum += Vector3(0.0, 1.0, (level - e4) / (e6 - e4))
		n += 1
	if (e5 >= level) != (e7 >= level):
		sum += Vector3(1.0, 1.0, (level - e5) / (e7 - e5))
		n += 1
	if (e0 >= level) != (e4 >= level):
		sum += Vector3(0.0, (level - e0) / (e4 - e0), 0.0)
		n += 1
	if (e1 >= level) != (e5 >= level):
		sum += Vector3(1.0, (level - e1) / (e5 - e1), 0.0)
		n += 1
	if (e2 >= level) != (e6 >= level):
		sum += Vector3(0.0, (level - e2) / (e6 - e2), 1.0)
		n += 1
	if (e3 >= level) != (e7 >= level):
		sum += Vector3(1.0, (level - e3) / (e7 - e3), 1.0)
		n += 1
	var at := sum / float(maxi(n, 1))
	var x := posmod(s, nx)
	var y := floori(float(s) / float(np))
	var z := floori(float(posmod(s, np)) / float(nx))
	at += Vector3(c.h(x, z, y + 5) - 0.5, c.h(x, z, y + 505) - 0.5, c.h(x, z, y + 905) - 0.5) * rough
	return ((Vector3(x, y, z) + at) * float(p) - Vector3.ONE * float(p) * 0.5 - Vector3(c.cx, c.gy, c.cz)) * PoiCanvas.S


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
