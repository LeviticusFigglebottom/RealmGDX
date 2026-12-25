class_name EarthMesher
extends RefCounted
## Worker-side geometry of dug ground (lane DG, docs/cloud/dg/EARTH.md). Static, typed, no state.
##
##   cut()    takes a terrain tile's mesh arrays (VoxelTerrainMesher.build_tile) and the plots that are open in it:
##            gives back the tile without those plots, and each plot's own faces column by column.
##   patch()  a plot's mesh and collision: nature's own faces wherever the surface is whole (so untouched ground looks
##            exactly as it did), and cell faces where a hand has been.
##
## Vertex layout and colours are VoxelTerrainMesher's, so voxel_terrain.gdshader draws both.

const M := preload("res://world/grammar/voxel_terrain_mesher.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const CS := 0.25
const DARK := 0.40                     # light left in a covered passage
const DIRS: Array[Vector3i] = [Vector3i(-1, 0, 0), Vector3i(1, 0, 0), Vector3i(0, -1, 0), Vector3i(0, 1, 0), Vector3i(0, 0, -1), Vector3i(0, 0, 1)]
const NODE_DOWN := 60.0                # an opened plot's height-map nodes sink this far (EarthMesher.sink)

const TOP_MAT := {                      # what a trodden floor of it is to the terrain shader (VoxelTerrainField.Mat)
	EarthStrata.TURF: F.Mat.SOIL, EarthStrata.EARTH: F.Mat.SOIL, EarthStrata.CLAY: F.Mat.MUD, EarthStrata.SAND: F.Mat.SAND,
	EarthStrata.GRAVEL: F.Mat.GRAVEL, EarthStrata.STONE: F.Mat.ROCK, EarthStrata.STAINED: F.Mat.ROCK,
	EarthStrata.SET_EARTH: F.Mat.SOIL, EarthStrata.PALED: F.Mat.ROCK, EarthStrata.ORE_RED: F.Mat.ROCK, EarthStrata.ORE_PALE: F.Mat.ROCK, EarthStrata.COAL: F.Mat.ROCK,
}

static var _tone := {}                 # op_lint: static ok, filled on the main thread by ensure_tables() before the first job


static func ensure_tables() -> void:
	M.ensure_tables()
	if not _tone.is_empty():
		return
	var t := {}
	# sRGB, light to dark, by material name (data/ai/earth.json `tones`).
	var tones: Dictionary = AiData.load_doc("earth")["tones"]
	for id: int in EarthStrata.NAMES:
		var row := PackedColorArray()
		for hx: String in tones[EarthStrata.NAMES[id]]:
			var c := Color(hx).srgb_to_linear()
			row.append(Color(c.r * M.TONE, c.g * M.TONE, c.b * M.TONE, 1.0))
		t[id] = row
	_tone = t


## A bag of quads: four corners each, in VoxelTerrainMesher's order.
class Quads extends RefCounted:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var flip := PackedByteArray()
	var col := PackedInt32Array()       # owner column in its plot (z * 32 + x), -1 outside

	func add(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, nrm: Vector3, c0: Color, c1: Color, c2: Color, c3: Color, t: Vector2, fl: int, owner: int) -> void:
		v.append(p0)
		v.append(p1)
		v.append(p2)
		v.append(p3)
		c.append(c0)
		c.append(c1)
		c.append(c2)
		c.append(c3)
		for q in 4:
			n.append(nrm)
			uv.append(t)
		flip.append(fl)
		col.append(owner)

	func arrays() -> Array:
		var idx := PackedInt32Array()
		idx.resize(flip.size() * 6)
		for q in flip.size():
			var b: int = q * 4
			var o: int = q * 6
			if flip[q] != 0:
				idx[o] = b + 1
				idx[o + 1] = b + 2
				idx[o + 2] = b + 3
				idx[o + 3] = b + 1
				idx[o + 4] = b + 3
				idx[o + 5] = b
			else:
				idx[o] = b
				idx[o + 1] = b + 1
				idx[o + 2] = b + 2
				idx[o + 3] = b
				idx[o + 4] = b + 2
				idx[o + 5] = b + 3
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_INDEX] = idx
		return a


## {"rest": Quads, "plots": {Vector2i: Quads}}. `holes`: the open plots (world plots, 8 m).
static func cut(a: Array, holes: Dictionary) -> Dictionary:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var rest := Quads.new()
	var plots := {}
	for p: Vector2i in holes:
		plots[p] = Quads.new()
	var nq: int = v.size() / 4
	for q in nq:
		var b: int = q * 4
		var p0: Vector3 = v[b]
		var p1: Vector3 = v[b + 1]
		var p2: Vector3 = v[b + 2]
		var p3: Vector3 = v[b + 3]
		var nr: Vector3 = n[b]
		var fl: int = 1 if ix[q * 6] == b + 1 else 0
		# The owner's cells: the quad's own box, drawn a little back into the ground it faces out of.
		var bx: float = nr.x * 0.1 if absf(nr.y) < 0.5 else 0.0
		var bz: float = nr.z * 0.1 if absf(nr.y) < 0.5 else 0.0
		var x0: float = minf(minf(p0.x, p1.x), minf(p2.x, p3.x)) - bx
		var x1: float = maxf(maxf(p0.x, p1.x), maxf(p2.x, p3.x)) - bx
		var z0: float = minf(minf(p0.z, p1.z), minf(p2.z, p3.z)) - bz
		var z1: float = maxf(maxf(p0.z, p1.z), maxf(p2.z, p3.z)) - bz
		var i0: int = floori((x0 + 0.01) / CS)
		var i1: int = maxi(i0, ceili((x1 - 0.01) / CS) - 1)
		var j0: int = floori((z0 + 0.01) / CS)
		var j1: int = maxi(j0, ceili((z1 - 0.01) / CS) - 1)
		var hit := false
		for pj in range(j0 >> 5, (j1 >> 5) + 1):
			for pi in range(i0 >> 5, (i1 >> 5) + 1):
				if holes.has(Vector2i(pi, pj)):
					hit = true
		var t: Vector2 = uv[b]
		if not hit:
			rest.add(p0, p1, p2, p3, nr, c[b], c[b + 1], c[b + 2], c[b + 3], t, fl, -1)
			continue
		if i0 == i1 and j0 == j1:
			(plots[Vector2i(i0 >> 5, j0 >> 5)] as Quads).add(p0, p1, p2, p3, nr, c[b], c[b + 1], c[b + 2], c[b + 3], t, fl, (j0 & 31) * 32 + (i0 & 31))
			continue
		# Split along x and z: whole pieces for closed plots, single cells inside an open one.
		var us: Array[Vector2i] = _spans(i0, i1, j0 >> 5, j1 >> 5, holes, true)
		var ws: Array[Vector2i] = _spans(j0, j1, i0 >> 5, i1 >> 5, holes, false)
		var u_is_x: bool = absf(p1.x - p0.x) > 0.01
		var flat: bool = absf(nr.y) > 0.5
		for w: Vector2i in ws:
			for u: Vector2i in us:
				var fx0: float = _frac(float(u.x) * CS, p0.x, p1.x if u_is_x else p3.x)
				var fx1: float = _frac(float(u.y + 1) * CS, p0.x, p1.x if u_is_x else p3.x)
				var fz0: float = _frac(float(w.x) * CS, p0.z, p3.z if u_is_x else p1.z)
				var fz1: float = _frac(float(w.y + 1) * CS, p0.z, p3.z if u_is_x else p1.z)
				var ua: float
				var ub: float
				var va: float = 0.0
				var vb: float = 1.0
				if flat:
					ua = fx0 if u_is_x else fz0
					ub = fx1 if u_is_x else fz1
					va = fz0 if u_is_x else fx0
					vb = fz1 if u_is_x else fx1
				elif u_is_x:
					ua = fx0
					ub = fx1
				else:
					ua = fz0
					ub = fz1
				if ua > ub:
					var sw := ua
					ua = ub
					ub = sw
				var pk := Vector2i(u.x >> 5, w.x >> 5)
				var into: Quads = plots[pk] if holes.has(pk) else rest
				var owner: int = (w.x & 31) * 32 + (u.x & 31) if holes.has(pk) else -1
				into.add(_bil(p0, p1, p2, p3, ua, va), _bil(p0, p1, p2, p3, ub, va), _bil(p0, p1, p2, p3, ub, vb), _bil(p0, p1, p2, p3, ua, vb), nr,
					_bilc(c, b, ua, va), _bilc(c, b, ub, va), _bilc(c, b, ub, vb), _bilc(c, b, ua, vb), t, fl, owner)
	return {"rest": rest, "plots": plots}


## The cell spans of a0..a1 along one axis: by plot, and by cell in a plot that any open plot of the other axis shares.
static func _spans(a0: int, a1: int, o0: int, o1: int, holes: Dictionary, along_x: bool) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for p in range(a0 >> 5, (a1 >> 5) + 1):
		var lo: int = maxi(a0, p * 32)
		var hi: int = mini(a1, p * 32 + 31)
		var open := false
		for o in range(o0, o1 + 1):
			if holes.has(Vector2i(p, o) if along_x else Vector2i(o, p)):
				open = true
		if open:
			for k in range(lo, hi + 1):
				out.append(Vector2i(k, k))
		else:
			out.append(Vector2i(lo, hi))
	return out


static func _frac(at: float, a: float, b: float) -> float:
	return clampf((at - a) / (b - a), 0.0, 1.0) if absf(b - a) > 0.001 else 0.0


static func _bil(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, u: float, w: float) -> Vector3:
	return p0.lerp(p1, u).lerp(p3.lerp(p2, u), w)


static func _bilc(c: PackedColorArray, b: int, u: float, w: float) -> Color:
	return c[b].lerp(c[b + 1], u).lerp(c[b + 3].lerp(c[b + 2], u), w)


## The faces a plot shows: (i, y, j, dir, bare) for cell faces no longer nature's own, and for the bare tops and sides
## of a lode that comes to the day (bare 1: the floor under those is nature's still, so they carry no triangles).
## i, j on the snapshot's 34-grid (1..32 is the plot).
static func faces_of(s: EarthSnap) -> PackedInt32Array:
	const W := EarthSnap.W
	var want: Dictionary[int, bool] = {}
	# Cells that a dug cell laid bare, and set blocks.
	for k: int in s.e:
		var i: int = k & 63
		var j: int = (k >> 6) & 63
		var y: int = (k >> 12) - 2048
		if s.e[k] == 0:
			for d: Vector3i in DIRS:
				if s.solid_in(i + d.x, y + d.y, j + d.z):
					want[((y + d.y + 2048) << 12) | ((j + d.z) << 6) | (i + d.x)] = true
		elif i >= 1 and j >= 1 and i <= 32 and j <= 32:
			want[k] = true
	# A column whose surface was changed draws all of itself: its sides down to its lowest natural neighbour.
	for j in range(1, 33):
		for i in range(1, 33):
			var k2: int = j * W + i
			if s.t[k2] == 0 and s.o[k2] == 0:
				continue
			var lo: int = mini(mini(s.h[k2 - 1], s.h[k2 + 1]), mini(s.h[k2 - W], s.h[k2 + W]))
			for y in range(mini(lo, s.h[k2]) - 1, s.h[k2]):
				if s.solid(i, y, j):
					want[((y + 2048) << 12) | (j << 6) | i] = true
	var out := PackedInt32Array()
	var keys: Array = want.keys()
	keys.sort()
	for k: int in keys:
		var i: int = k & 63
		var j: int = (k >> 6) & 63
		var y: int = (k >> 12) - 2048
		if i < 1 or j < 1 or i > 32 or j > 32:
			continue
		var whole: bool = s.t[j * W + i] == 0
		for d in 6:
			var o: Vector3i = DIRS[d]
			if s.solid(i + o.x, y + o.y, j + o.z):
				continue
			# Nature's own face of a whole column stands in the base mesh already.
			var bare: int = 1 if whole and y < s.h[j * W + i] and y + o.y >= s.h[(j + o.z) * W + i + o.x] else 0
			if bare == 1 and s.o[j * W + i] == 0:
				continue
			out.append(i)
			out.append(y)
			out.append(j)
			out.append(d)
			out.append(bare)
	return out


const _U: Array[Vector3] = [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(1, 0, 0)]
const _V: Array[Vector3] = [Vector3(0, -1, 0), Vector3(0, -1, 0), Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(0, -1, 0), Vector3(0, -1, 0)]


## {"arrays": the plot's mesh arrays, "tris": its collision triangles, "faces": how many cell faces}
## `own`: the plot's natural faces from cut() (null: the terrain above it is still whole).
static func patch(s: EarthSnap, own: Quads, open: bool) -> Dictionary:
	const W := EarthSnap.W
	var out := Quads.new()
	var ox: float = float(s.plot.x * 32 - 1) * CS
	var oz: float = float(s.plot.y * 32 - 1) * CS
	if is_instance_valid(own):
		for q in own.flip.size():
			var cc: int = own.col[q]
			if s.t[((cc >> 5) + 1) * W + (cc & 31) + 1] != 0 or s.o[((cc >> 5) + 1) * W + (cc & 31) + 1] != 0:
				continue
			var b: int = q * 4
			out.add(own.v[b], own.v[b + 1], own.v[b + 2], own.v[b + 3], own.n[b], own.c[b], own.c[b + 1], own.c[b + 2], own.c[b + 3], own.uv[b], own.flip[q], cc)
	var faces := faces_of(s)
	var tris := PackedVector3Array()
	var roof: Dictionary[int, int] = {}
	for q in range(0, faces.size(), 5):
		var i: int = faces[q]
		var y: int = faces[q + 1]
		var j: int = faces[q + 2]
		var d: int = faces[q + 3]
		var o: Vector3i = DIRS[d]
		var u: Vector3 = _U[d]
		var w: Vector3 = _V[d]
		var mid := Vector3(ox + (float(i) + 0.5) * CS, (float(y) + 0.5) * CS, oz + (float(j) + 0.5) * CS) + Vector3(o) * (CS * 0.5)
		var hu: Vector3 = u * (CS * 0.5)
		var hw: Vector3 = w * (CS * 0.5)
		var p0: Vector3 = mid - hu - hw
		var p1: Vector3 = mid + hu - hw
		var p2: Vector3 = mid + hu + hw
		var p3: Vector3 = mid - hu + hw
		if d != 2 and s.t[j * W + i] == 0 and not s.r.is_empty() and s.r[j * W + i] != 0:      # a hole's wall reaches up to the slope beside it, a bare lode lies on it
			p0 = _to_slope(s, p0, i, y, j, ox, oz)
			p1 = _to_slope(s, p1, i, y, j, ox, oz)
			p2 = _to_slope(s, p2, i, y, j, ox, oz)
			p3 = _to_slope(s, p3, i, y, j, ox, oz)
		if faces[q + 4] == 0:
			tris.append_array([p0, p1, p2, p0, p2, p3])
		var mt: int = s.mat(i, y, j)
		var row: PackedColorArray = _tone[mt]
		var hs: float = EarthStrata.hash3(s.plot.x * 32 + i, y, s.plot.y * 32 + j, 77)
		var cl: Color = row[int(hs * (float(row.size()) - 0.001))]
		# Daylight: the open sky, or a passage's dusk that falls off with the depth of the roof over it.
		var ai: int = i + o.x
		var aj: int = j + o.z
		var ay: int = y + o.y
		var lk: int = (ay + 2048) << 12 | aj << 6 | ai
		if not roof.has(lk):
			roof[lk] = _light(s, ai, ay, aj)
		var light: float = float(roof[lk]) / 255.0
		var i4: Vector3i = Vector3i(u)
		var w4: Vector3i = Vector3i(w)
		var l0: float = _ao(s, ai, ay, aj, -i4, -w4) * light
		var l1: float = _ao(s, ai, ay, aj, i4, -w4) * light
		var l2: float = _ao(s, ai, ay, aj, i4, w4) * light
		var l3: float = _ao(s, ai, ay, aj, -i4, w4) * light
		var rock: bool = mt >= EarthStrata.GRAVEL and mt <= EarthStrata.PALED or mt == EarthStrata.SET_STONE
		var kd: float = M.KIND_STONE if rock else M.KIND_SOIL
		var mb: int = int(TOP_MAT[mt]) * 4 + int(hs * 3.999) if d == 3 and TOP_MAT.has(mt) else 0
		out.add(p0, p1, p2, p3, Vector3(o), Color(cl.r * l0, cl.g * l0, cl.b * l0), Color(cl.r * l1, cl.g * l1, cl.b * l1),
			Color(cl.r * l2, cl.g * l2, cl.b * l2), Color(cl.r * l3, cl.g * l3, cl.b * l3), Vector2(float(mb), kd), 1 if l0 + l2 < l1 + l3 else 0, -2)
	if open:
		_ground_tris(s, tris, ox, oz)
	return {"arrays": out.arrays(), "tris": tris, "faces": faces.size() / 5}


## A corner of a face of the unaltered column (i, j), whose top lies on the natural slope: nothing of it stands above the
## slope, and its topmost cell ends at the slope.
static func _to_slope(s: EarthSnap, p: Vector3, i: int, y: int, j: int, ox: float, oz: float) -> Vector3:
	var top: float = s.top_at(i, j, clampi(roundi((p.x - ox) / CS) - i, 0, 1), clampi(roundi((p.z - oz) / CS) - j, 0, 1))
	if p.y > top or (y == s.h[j * EarthSnap.W + i] - 1 and p.y > (float(y) + 0.5) * CS):
		p.y = top
	return p


## A plot's triangles by the part of it they lie in: `share` x `share` squares, row by row, by each one's middle.
static func parts(tris: PackedVector3Array, plot: Vector2i, share: int) -> Array:
	var bags: Array[PackedVector3Array] = []
	bags.resize(share * share)
	var side: float = 8.0 / float(share)
	var ox: float = float(plot.x) * 8.0
	var oz: float = float(plot.y) * 8.0
	for i in range(0, tris.size(), 3):
		var a: Vector3 = tris[i]
		var b: Vector3 = tris[i + 1]
		var c: Vector3 = tris[i + 2]
		var x: int = clampi(floori(((a.x + b.x + c.x) / 3.0 - ox) / side), 0, share - 1)
		var z: int = clampi(floori(((a.z + b.z + c.z) / 3.0 - oz) / side), 0, share - 1)
		var k: int = z * share + x
		bags[k].append(a)
		bags[k].append(b)
		bags[k].append(c)
	var out: Array = []
	for bag: PackedVector3Array in bags:
		out.append(bag)
	return out


static func _light(s: EarthSnap, i: int, y: int, j: int) -> int:
	if i < 0 or j < 0 or i >= EarthSnap.W or j >= EarthSnap.W:
		return 255
	var h: int = s.h[j * EarthSnap.W + i]
	for up in range(y + 1, maxi(h, y + 1) + 8):
		if s.solid(i, up, j):
			return int(255.0 * DARK)
	return int(255.0 * clampf(1.0 - 0.035 * float(maxi(h - 1 - y, 0)), 0.55, 1.0))


static func _ao(s: EarthSnap, i: int, y: int, j: int, u: Vector3i, w: Vector3i) -> float:
	var a: bool = s.solid_in(i + u.x, y + u.y, j + u.z)
	var b: bool = s.solid_in(i + w.x, y + w.y, j + w.z)
	if a and b:
		return M.AO_LEVEL[0]
	return M.AO_LEVEL[3 - int(a) - int(b) - int(s.solid_in(i + u.x + w.x, y + u.y + w.y, j + u.z + w.z))]


## The open plot's walked surface where it is whole: the height map's own ramps (0.5 m, each node the mean of its four
## cells), and flat cell tops with a short skirt beside a change, so no crack opens between the two.
static func _ground_tris(s: EarthSnap, tris: PackedVector3Array, ox: float, oz: float) -> void:
	const W := EarthSnap.W
	for b in 16:
		for a in 16:
			var i: int = 1 + a * 2
			var j: int = 1 + b * 2
			var whole := true
			# A ramp's nodes lean on the cells round them: whole only when all of those are.
			for dj in range(-1, 3):
				for di in range(-1, 3):
					if s.t[(j + dj) * W + i + di] != 0:
						whole = false
			var x0: float = ox + float(i) * CS
			var z0: float = oz + float(j) * CS
			if whole:
				var y00: float = _node(s, i, j)
				var y10: float = _node(s, i + 2, j)
				var y01: float = _node(s, i, j + 2)
				var y11: float = _node(s, i + 2, j + 2)
				var q00 := Vector3(x0, y00, z0)
				var q10 := Vector3(x0 + 0.5, y10, z0)
				var q01 := Vector3(x0, y01, z0 + 0.5)
				var q11 := Vector3(x0 + 0.5, y11, z0 + 0.5)
				tris.append_array([q00, q10, q01, q10, q11, q01])
				continue
			for dj in 2:
				for di in 2:
					var k: int = (j + dj) * W + i + di
					if s.t[k] != 0:
						continue
					var xa: float = x0 + float(di) * CS
					var za: float = z0 + float(dj) * CS
					var c0 := Vector3(xa, s.top_at(i + di, j + dj, 0, 0), za)
					var c1 := Vector3(xa + CS, s.top_at(i + di, j + dj, 1, 0), za)
					var c2 := Vector3(xa + CS, s.top_at(i + di, j + dj, 1, 1), za + CS)
					var c3 := Vector3(xa, s.top_at(i + di, j + dj, 0, 1), za + CS)
					tris.append_array([c0, c1, c2, c0, c2, c3])
					var dn := Vector3(0.0, -0.5, 0.0)
					for e: Array in [[c1, c0, -W], [c2, c1, 1], [c3, c2, W], [c0, c3, -1]]:
						var nk: int = k + int(e[2])
						var low: Vector3 = dn
						if s.t[nk] == 0:
							low.y = minf(dn.y, float(s.h[nk] - s.h[k]) * CS) - (absf(s.top_at(i + di, j + dj, 0, 0) - float(s.h[k]) * CS))
						var ea: Vector3 = e[0]
						var eb: Vector3 = e[1]
						tris.append_array([ea, eb, eb + low, ea, eb + low, ea + low])


## Height (m) of the node at the low corner of cell (i, j), VoxelTerrainField.node_height.
static func _node(s: EarthSnap, i: int, j: int) -> float:
	const W := EarthSnap.W
	if not s.n.is_empty():
		return s.n[(j >> 1) * 17 + (i >> 1)]
	return float(s.h[j * W + i] + s.h[j * W + i - 1] + s.h[(j - 1) * W + i] + s.h[(j - 1) * W + i - 1]) * (CS * 0.25)


## Sinks the height map's nodes inside the open plots. `at`: the map's first node in world nodes (0.5 m), `k`: units a
## metre of the map's data. A node goes down only when all four squares round it are open.
static func sink(data: PackedFloat32Array, at: Vector2i, w: int, d: int, holes: Dictionary, k: float) -> PackedFloat32Array:
	for p: Vector2i in holes:
		var n0: Vector2i = p * 16
		for nj in range(maxi(n0.y, at.y), mini(n0.y + 16, at.y + d)):
			for ni in range(maxi(n0.x, at.x), mini(n0.x + 16, at.x + w)):
				var ok := true
				for q in 4:
					if not holes.has(Vector2i((ni - (q & 1)) >> 4, (nj - (q >> 1)) >> 4)):
						ok = false
						break
				if ok:
					data[(nj - at.y) * w + ni - at.x] -= NODE_DOWN * k
	return data
