class_name PoiGem
extends RefCounted
## Crystals, blades of glass, and every slanting beam, rope and bough, as what they are: a prism has straight edges and a point, a blade bends in
## one sweep, a rafter is a square timber from end to end, and none of them has stairs.
## The kinds still draw them in voxels (canvas, digests, what stands on what) and tell here what they meant (`told`); PoiBody.make takes the
## voxels out of what is seen and walked against and lays the true body there. Any thread.

const META := &"poi_gems"
const SLIM := {"rope": 0.24, "string": 0.2, "net": 0.2, "chain": 0.3}      # half as thick as it is, in voxels: one voxel is a ship's hawser
const LEAST := 0.9                      # voxels it must move along a second axis to have stairs
const WIDEST := 4.5                     # radius in voxels above which a limb is a rock or a tower, and keeps its own body
const PIECE := 6.0                      # voxels of a board or slab that are there or gone together
const LENGTH := 5.0                     # voxels of one piece: what was cut away again leaves its gap


class Heap:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var cl := PackedColorArray()
	var uv := PackedVector2Array()
	var over := false                                # what comes now is its own mirror image


const ACROSS := [-1.0, -0.55, 0.0, 0.55, 1.0]      # a blade's points from edge to edge


## `gem`: {"form": "prism", "a", "b" (voxels: middle of its foot, its point), "rad", "tip", "turn", "ids" (a face each)} or {"form": "blade", "line" (its
## middle, voxels), "half", "thick" (voxels, a value a point), "side" (Vector3), "ids" (middle and edge a point)}. `cells`: the voxels it was drawn with.
static func told(c: PoiCanvas, gem: Dictionary, cells: PackedInt32Array) -> void:
	if not c.has_meta(META):
		c.set_meta(META, [])
	gem["cells"] = cells
	(c.get_meta(META) as Array).append(gem)


## A canvas whose maker lays what is told here (PoiBody.make): the others forget it.
static func open(c: PoiCanvas) -> void:
	if not c.has_meta(META):
		c.set_meta(META, [])


static func _slants(role: String, a: Vector3, b: Vector3) -> bool:
	var d := (b - a).abs()
	return SLIM.has(role) or int(d.x > LEAST) + int(d.y > LEAST) + int(d.z > LEAST) > 1


## A beam of square section, `thick` voxels, whose voxels begin at floor(a) and floor(b). Called when it is drawn.
static func beam(c: PoiCanvas, role: String, id_v: int, a: Vector3, b: Vector3, thick: int) -> void:
	if not c.has_meta(META) or not _slants(role, a, b):
		return
	var more := Vector3.ONE * float(thick) * 0.5
	var half := float(thick) * 0.5
	_limb_told(c, a.floor() + more, b.floor() + more, half, half, float(SLIM.get(role, 1.0)), 4 if not SLIM.has(role) else 5, PackedInt32Array([id_v]))


## A round limb from `a` (radius ra) to `b`, in voxels.
static func bough(c: PoiCanvas, role: String, ids: PackedInt32Array, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	if c.has_meta(META) and maxf(ra, rb) <= WIDEST and _slants(role, a, b):
		_limb_told(c, a, b, ra, rb, 1.0, 7 if maxf(ra, rb) > 1.6 else 5, ids)


static func _limb_told(c: PoiCanvas, a: Vector3, b: Vector3, ra: float, rb: float, slim: float, sides: int, ids: PackedInt32Array) -> void:
	var is_of := PackedByteArray()
	is_of.resize(256)
	for id_v in ids:
		is_of[id_v] = 1
	var cells := PackedInt32Array()
	var m := maxf(ra, rb) * 1.5 + 0.6
	var ab := b - a
	var len2 := maxf(ab.length_squared(), 0.0001)
	var n := ceili(sqrt(len2))
	var last := Vector3i(-9, -9, -9)
	for s in n + 1:                                              # what of it lies round its line: a box about every step, each voxel once
		var p := a.lerp(b, float(s) / float(maxi(n, 1)))
		var lo := Vector3i((p - Vector3.ONE * m).floor())
		var hi := Vector3i((p + Vector3.ONE * m).floor())
		if lo == last:
			continue
		for y in range(lo.y, hi.y + 1):
			for k in range(lo.z, hi.z + 1):
				for i in range(lo.x, hi.x + 1):
					var q := cell(c, i, y, k)
					if q < 0 or is_of[c.vol.get_voxel(i, y, k)] == 0:
						continue
					var at := Vector3(float(i) + 0.5, float(y) + 0.5, float(k) + 0.5)
					var t := (at - a).dot(ab) / len2
					if t * float(n) < float(s) - 0.5 and s > 0 or t * float(n) >= float(s) + 0.5 and s < n:
						continue                                         # another step's
					t = clampf(t, 0.0, 1.0)
					var far := lerpf(ra, rb, t) * (1.45 if sides == 4 else 1.0) + 0.75      # (a square's corners lie farther out)
					if at.distance_squared_to(a.lerp(b, t)) <= far * far:
						cells.append(q)
		last = lo
	if cells.size() < 2:
		return
	told(c, {"form": "limb", "a": a, "b": b, "ra": maxf(ra * slim, 0.2), "rb": maxf(rb * slim, 0.2), "sides": sides, "ids": ids}, cells)


## Whether an oriented box has stairs: `bb` its axes, `half` its half sizes in voxels.
static func leans(bb: Basis, half: Vector3) -> bool:
	for q in 3:
		var a := bb[q].abs()
		var most := maxf(a.x, maxf(a.y, a.z))
		var off := sqrt(maxf(a.length_squared() - most * most, 0.0))
		if half[q] * 2.0 * off > LEAST:
			return true
	return false


## A board, a slab, a stone laid askew: `m` its middle (voxels), `bb` its axes, `half` its half sizes (voxels).
static func slab(c: PoiCanvas, id_v: int, m: Vector3, bb: Basis, half: Vector3, cells: PackedInt32Array) -> void:
	if c.has_meta(META) and not cells.is_empty():
		told(c, {"form": "slab", "m": m, "bb": bb, "half": Vector3(maxf(half.x, 0.3), maxf(half.y, 0.3), maxf(half.z, 0.3)), "ids": PackedInt32Array([id_v])}, cells)


## Planks bent to a hull or laid as a deck: `strips` each {"lo", "hi" (its edges, voxels, a point a station), "back" (its thickness, a vector a
## station), "ids" (a shade a station)}; `ids` all their shades. Where the canvas has none of it any more there is none.
static func planks(c: PoiCanvas, strips: Array, ids: PackedInt32Array, cells: PackedInt32Array) -> void:
	if c.has_meta(META) and not cells.is_empty():
		told(c, {"form": "planks", "strips": strips, "ids": ids}, cells)


## The canvas's voxels without those of its limbs: a wall a rope is made fast to is whole behind it.
static func beside(c: PoiCanvas) -> PackedByteArray:
	var data := c.vol.get_data()
	for gem: Dictionary in (c.get_meta(META) if c.has_meta(META) else []):
		if String(gem["form"]) in ["limb", "slab", "planks"]:
			for q: int in gem["cells"]:
				if q >= 0:
					data[q] = 0
	return data


## The place is turned over (K.finish): its crystals with it. Column i goes to 2 cx - i.
static func turned(c: PoiCanvas) -> void:
	PoiRound.turned(c)
	if not c.has_meta(META):
		return
	for gem: Dictionary in c.get_meta(META):
		gem["over"] = not bool(gem.get("over", false))
		var cells: PackedInt32Array = gem["cells"]
		for n in cells.size():
			var q := cells[n]
			if q >= 0:
				var i := posmod(q, c.sx)
				cells[n] = q - i + 2 * c.cx - i if 2 * c.cx - i < c.sx else -1
		gem["cells"] = cells


## What was told on `sub` goes with it onto `c`: its middle column to `at` (y: up by so much), mirrored, turned by quarters (as Kit.stamp lays it).
static func brought(sub: PoiCanvas, c: PoiCanvas, at: Vector3i, quarter: int, mirror: bool) -> void:
	if not c.has_meta(META):
		return
	var bb := Basis(Vector3.UP, PI * 0.5 * float(quarter))
	if mirror:
		bb = bb * Basis.from_scale(Vector3(-1.0, 1.0, 1.0))
	var from := Vector3(float(sub.cx) + 0.5, 0.0, float(sub.cz) + 0.5)
	var to := Vector3(float(at.x) + 0.5, float(at.y), float(at.z) + 0.5)
	for gem: Dictionary in (sub.get_meta(META) if sub.has_meta(META) else []):
		var form := String(gem["form"])
		var out := gem.duplicate()
		match form:
			"limb":
				out["a"] = bb * ((gem["a"] as Vector3) - from) + to
				out["b"] = bb * ((gem["b"] as Vector3) - from) + to
			"slab":
				out["m"] = bb * ((gem["m"] as Vector3) - from) + to
				out["bb"] = bb * (gem["bb"] as Basis)
			_:
				continue                                         # (none of those is drawn apart)
		var cells := PackedInt32Array()
		for q: int in gem["cells"]:
			if q < 0:
				continue
			var i := posmod(q, sub.sx)
			var k := posmod(q / sub.sx, sub.sz)
			var p := bb * Vector3(float(i - sub.cx), 0.0, float(k - sub.cz))
			cells.append(cell(c, at.x + roundi(p.x), q / (sub.sx * sub.sz) + at.y, at.z + roundi(p.z)))
		told(c, out, cells)
	for r: PackedFloat32Array in (sub.get_meta(PoiRound.META) if sub.has_meta(PoiRound.META) else []):
		var m := bb * Vector3(r[0] - float(sub.cx), 0.0, r[1] - float(sub.cz))
		PoiRound.told(c, at.x + roundi(m.x), at.z + roundi(m.z), r[2], r[3], r[4], int(r[5]) + at.y, int(r[6]) + at.y, int(r[7]))


static func cell(c: PoiCanvas, x: int, y: int, z: int) -> int:
	return x + z * c.sx + y * c.sx * c.sz if x >= 0 and y >= 0 and z >= 0 and x < c.sx and y < c.sy and z < c.sz else -1


## {} where a kind has told of none, else {"data": `vol_d` without their voxels, "near", "far": surfaces, "faces"}.
static func lay(c: PoiCanvas, vol_d: PackedByteArray, visuals: bool) -> Dictionary:
	if not c.has_meta(META) or (c.get_meta(META) as Array).is_empty():
		return {}
	var gems: Array = c.get_meta(META)
	var kinds := PackedByteArray()
	kinds.resize(256)
	for gem: Dictionary in gems:
		if String(gem["form"]) in ["prism", "blade"]:
			for id_v: int in gem["ids"]:
				kinds[id_v] = 1
	var was := vol_d.duplicate()
	var worn := PackedInt32Array()                                  # what the weather and a fire made of a plank: it is still that plank
	for r: String in ["moss", "char"]:
		if c.roles.has(r):
			worn.append_array(PackedInt32Array(c.ids(r)))
	for gem: Dictionary in gems:
		var of: PackedInt32Array = gem["ids"]
		var form := String(gem["form"])
		var is_limb := form == "limb"
		if form == "slab" or form == "planks":
			for q: int in gem["cells"]:
				if q >= 0 and vol_d[q] != 0 and (of.has(vol_d[q]) or worn.has(vol_d[q])):
					vol_d[q] = 0
			continue
		for q: int in gem["cells"]:
			if q >= 0 and vol_d[q] != 0 and (of.has(vol_d[q]) if is_limb else kinds[vol_d[q]] == 1):
				vol_d[q] = 0
	var o := Vector3(-c.cx, -c.gy, -c.cz)
	var near := Heap.new()
	var far := Heap.new()
	var bent := Heap.new()                                         # planks as they are seen: walked against plainer
	var stiff := Heap.new()                                        # ... and as they are walked against
	for gem: Dictionary in gems:
		near.over = bool(gem.get("over", false))
		far.over = near.over
		bent.over = near.over
		stiff.over = near.over
		if String(gem["form"]) == "limb":
			_limb(c, near, far, gem, o, was)
		elif String(gem["form"]) == "slab":
			_slab(c, near, far, gem, o, was, worn)
		elif String(gem["form"]) == "planks":
			for strip: Dictionary in gem["strips"]:
				_strip(c, bent, stiff, far, strip, gem["ids"], o, was, worn)
		elif String(gem["form"]) == "prism":
			_prism(c, near, gem, o)
			if (gem["b"] as Vector3).y - (gem["a"] as Vector3).y > 8.0:
				_prism(c, far, gem, o)
		else:
			_blade(c, near, gem, o, 1, true, was)
			_blade(c, far, gem, o, 4, false, PackedByteArray())
	var walls := near.v.duplicate()
	walls.append_array(stiff.v)
	var out := {"data": vol_d, "faces": walls}
	if visuals:
		near.v.append_array(bent.v)
		near.n.append_array(bent.n)
		near.cl.append_array(bent.cl)
		near.uv.append_array(bent.uv)
		out["near"] = _arrays(near)
		out["far"] = _arrays(far)
	return out


static func _there(c: PoiCanvas, was: PackedByteArray, at: Vector3, over: bool) -> bool:
	var i := int(floorf(at.x))
	if over:
		i = 2 * c.cx - i
	for dy in range(-2, 3):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var q := cell(c, i + dx, int(floorf(at.y)) + dy, int(floorf(at.z)) + dz)
				if q >= 0 and was[q] != 0:
					return true
	return false


static func _arrays(b: Heap) -> Array:
	if b.v.is_empty():
		return []
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = b.v
	arr[Mesh.ARRAY_NORMAL] = b.n
	arr[Mesh.ARRAY_COLOR] = b.cl
	arr[Mesh.ARRAY_TEX_UV] = b.uv
	return arr


## A triangle that looks away from `core`, whichever way round its corners come.
static func _tri(b: Heap, p: Vector3, q: Vector3, r: Vector3, core: Vector3, col: Color, uv: Vector2) -> void:
	if b.over:
		p.x = PoiCanvas.S - p.x
		q.x = PoiCanvas.S - q.x
		r.x = PoiCanvas.S - r.x
		core.x = PoiCanvas.S - core.x
	var no := (r - p).cross(q - p)
	if no.length_squared() < 1.0e-12:
		return
	if no.dot((p + q + r) / 3.0 - core) < 0.0:
		var t := q
		q = r
		r = t
		no = -no
	no = no.normalized()
	for e: Vector3 in [p, q, r]:
		b.v.append(e)
		b.n.append(no)
		b.cl.append(col)
		b.uv.append(uv)


static func _paint(c: PoiCanvas, id_v: int, dark: float) -> Color:
	var col := c.pal.color_of(id_v).srgb_to_linear().darkened(dark)
	col.a = 1.0
	return col


static func _prism(c: PoiCanvas, b: Heap, gem: Dictionary, o: Vector3) -> void:
	var ids: PackedInt32Array = gem["ids"]
	var n := ids.size()
	var step := TAU / float(n)
	var foot: Vector3 = gem["a"]
	var top: Vector3 = gem["b"]
	var wide := maxf(float(gem["rad"]), 0.7) / cos(step * 0.5)
	var neck := 1.0 - float(gem["tip"])
	var mid := foot.lerp(top, neck)
	var point := (top + o) * PoiCanvas.S
	for k in n:
		var u := float(k) * step - float(gem["turn"])
		var w := u + step
		var e := Vector3(cos(u), 0.0, sin(u))
		var f := Vector3(cos(w), 0.0, sin(w))
		var p := (foot + e * wide + o) * PoiCanvas.S
		var q := (foot + f * wide + o) * PoiCanvas.S
		var r := (mid + e * wide * 0.86 + o) * PoiCanvas.S
		var s := (mid + f * wide * 0.86 + o) * PoiCanvas.S
		var core := ((foot + mid) * 0.5 + o) * PoiCanvas.S
		var uv := Vector2(0.0, float(c.pal.surface_of(ids[k])))
		var col := _paint(c, ids[k], 0.14 * c.h(k, int(foot.x), int(foot.z)))
		_tri(b, p, q, r, core, col, uv)
		_tri(b, q, s, r, core, col, uv)
		_tri(b, r, s, point, core, _paint(c, ids[k], 0.0).lightened(0.12), uv)


static func _blade(c: PoiCanvas, b: Heap, gem: Dictionary, o: Vector3, skip: int, whole: bool, was: PackedByteArray) -> void:
	var line: PackedVector3Array = gem["line"]
	var half: PackedFloat32Array = gem["half"]
	var thick: PackedFloat32Array = gem["thick"]
	var ids: PackedInt32Array = gem["ids"]
	var side: Vector3 = gem["side"]
	var last := line.size() - 1
	var u_n := ACROSS.size()
	var at := PackedInt32Array()
	var i := 0
	while i < last:
		at.append(i)
		i += skip
	at.append(last)
	for j in at.size() - 1:
		var from := at[j]
		var to := at[j + 1]
		var ring: Array = []
		for t: int in [from, to]:
			var along := (line[mini(t + 1, last)] - line[maxi(t - 1, 0)]).normalized()
			var back := side.cross(along).normalized()
			var front := PackedVector3Array()
			var rear := PackedVector3Array()
			for e: float in ACROSS:
				var p := line[t] + side * e * half[t] - Vector3(0.0, e * e * 1.3, 0.0)
				var d := back * thick[t] * (0.5 - 0.34 * absf(e))      # thin at its edges
				front.append((p + d + o) * PoiCanvas.S)
				rear.append((p - d + o) * PoiCanvas.S)
			ring.append([front, rear])
		var core := ((line[from] + line[to]) * 0.5 + o) * PoiCanvas.S
		var open := PackedByteArray()                               # what the kind cleared again for its way stays clear
		for k in u_n - 1:
			var mid := (line[from] + line[to]) * 0.5 + side * (float(ACROSS[k]) + float(ACROSS[k + 1])) * 0.25 * (half[from] + half[to])
			open.append(0 if was.is_empty() or _there(c, was, mid, b.over) else 1)
		for k in u_n - 1:
			if open[k] == 1:
				continue
			var id_v := ids[from * 2 + int(k == 0 or k == u_n - 2)]
			var uv := Vector2(0.0, float(c.pal.surface_of(id_v)))
			var col := _paint(c, id_v, 0.12 * c.h(k, j, int(line[0].x)))
			for f in 2:
				var a4: PackedVector3Array = ring[0][f]
				var b4: PackedVector3Array = ring[1][f]
				var in_it := (a4[k] + a4[k + 1] + b4[k] + b4[k + 1]) * 0.25 + ((ring[0][1 - f] as PackedVector3Array)[k] + (ring[1][1 - f] as PackedVector3Array)[k + 1] - a4[k] - b4[k + 1])
				_tri(b, a4[k], a4[k + 1], b4[k], in_it, col, uv)
				_tri(b, a4[k + 1], b4[k + 1], b4[k], in_it, col, uv)
		if whole:                                                 # its two edges
			for k: int in [0, u_n - 1]:
				if open[mini(k, u_n - 2)] == 1:
					continue
				var uv2 := Vector2(0.0, float(c.pal.surface_of(ids[from * 2 + 1])))
				var a1: Vector3 = (ring[0][0] as PackedVector3Array)[k]
				var a2: Vector3 = (ring[0][1] as PackedVector3Array)[k]
				var b1: Vector3 = (ring[1][0] as PackedVector3Array)[k]
				var b2: Vector3 = (ring[1][1] as PackedVector3Array)[k]
				var col2 := _paint(c, ids[from * 2 + 1], 0.0)
				_tri(b, a1, a2, b1, core, col2, uv2)
				_tri(b, a2, b2, b1, core, col2, uv2)


## A timber or a bough. Of its length only what still stands on the canvas; from afar one piece with four sides, and nothing of a rope.
static func _limb(c: PoiCanvas, near: Heap, far: Heap, gem: Dictionary, o: Vector3, was: PackedByteArray) -> void:
	var a: Vector3 = gem["a"]
	var b: Vector3 = gem["b"]
	var ra: float = gem["ra"]
	var rb: float = gem["rb"]
	var ids: PackedInt32Array = gem["ids"]
	var sides: int = gem["sides"]
	var long := a.distance_to(b)
	var along := (b - a) / maxf(long, 0.001)
	var side := Vector3.UP.cross(along)
	side = side.normalized() if side.length_squared() > 0.001 else Vector3.RIGHT
	var up := along.cross(side)
	var n := maxi(roundi(long / LENGTH), 1)
	var from := -1
	for s in n + 1:
		var here := s < n and _still(c, was, ids, a.lerp(b, (float(s) + 0.5) / float(n)), near.over)
		if here and from < 0:
			from = s
		elif not here and from >= 0:
			var t0 := float(from) / float(n)
			var t1 := float(s) / float(n)
			var p := a.lerp(b, t0)
			var q := a.lerp(b, t1)
			var r0 := lerpf(ra, rb, t0)
			var r1 := lerpf(ra, rb, t1)
			_tube(c, near, p - along * r0 * 0.4, q + along * r1 * 0.4, r0, r1, side, up, sides, ids, o)
			if maxf(r0, r1) >= 0.45 and p.distance_to(q) > 5.0:
				_tube(c, far, p, q, r0, r1, side, up, 4, ids, o)
			from = -1


## Whether the canvas still has any of it here, in its own shades.
static func _still(c: PoiCanvas, was: PackedByteArray, ids: PackedInt32Array, at: Vector3, over: bool) -> bool:
	var i := int(floorf(at.x))
	if over:
		i = 2 * c.cx - i
	for dy in range(-1, 2):
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var q := cell(c, i + dx, int(floorf(at.y)) + dy, int(floorf(at.z)) + dz)
				if q >= 0 and ids.has(was[q]):
					return true
	return false


## The shade that is there on the canvas: `own` where it is one of `ids`, that of its wear where it is worn, 0 where nothing of it is left.
static func _shade_there(c: PoiCanvas, was: PackedByteArray, ids: PackedInt32Array, worn: PackedInt32Array, own: int, at: Vector3, over: bool) -> int:
	var i := int(floorf(at.x))
	if over:
		i = 2 * c.cx - i
	var got := 0
	for dy: int in [0, -1, 1]:
		for dz: int in [0, -1, 1]:
			for dx: int in [0, -1, 1]:
				var q := cell(c, i + dx, int(floorf(at.y)) + dy, int(floorf(at.z)) + dz)
				if q < 0 or was[q] == 0:
					continue
				if ids.has(was[q]):
					return own
				if got == 0 and worn.has(was[q]):
					got = was[q]
	return got


## The six sides of a box, `x`, `y`, `z` its half axes in voxels.
static func _box(c: PoiCanvas, b: Heap, m: Vector3, x: Vector3, y: Vector3, z: Vector3, id_v: int, o: Vector3) -> void:
	var core := (m + o) * PoiCanvas.S
	var uv := Vector2(0.0, float(c.pal.surface_of(id_v)))
	var col := _paint(c, id_v, 0.10 * c.h(int(m.x), int(m.y), int(m.z)))
	for t: Array in [[x, y, z], [y, z, x], [z, x, y]]:
		for s: float in [-1.0, 1.0]:
			var f: Vector3 = core + (t[0] as Vector3) * s * PoiCanvas.S
			var u: Vector3 = (t[1] as Vector3) * PoiCanvas.S
			var w: Vector3 = (t[2] as Vector3) * PoiCanvas.S
			_tri(b, f - u - w, f + u - w, f - u + w, core, col, uv)
			_tri(b, f + u - w, f + u + w, f - u + w, core, col, uv)


static func _slab(c: PoiCanvas, near: Heap, far: Heap, gem: Dictionary, o: Vector3, was: PackedByteArray, worn: PackedInt32Array) -> void:
	var bb: Basis = gem["bb"]
	var half: Vector3 = gem["half"]
	var m: Vector3 = gem["m"]
	var ids: PackedInt32Array = gem["ids"]
	var thin := half.min_axis_index()
	var u := (thin + 1) % 3
	var w := (thin + 2) % 3
	if half[u] < half[w]:
		var t := u
		u = w
		w = t
	var nu := maxi(roundi(half[u] * 2.0 / PIECE), 1)
	var nw := maxi(roundi(half[w] * 2.0 / PIECE), 1)
	var hw := bb[w] * (half[w] / float(nw))
	var deep := bb[thin] * half[thin]
	for j in nw:
		var row := m + bb[w] * (half[w] * ((2.0 * float(j) + 1.0) / float(nw) - 1.0))
		var from := 0
		var had := 0
		for i in nu + 1:
			var id_v := 0
			if i < nu:
				id_v = _shade_there(c, was, ids, worn, ids[0], row + bb[u] * (half[u] * ((2.0 * float(i) + 1.0) / float(nu) - 1.0)), near.over)
			if id_v == had and i < nu:
				continue
			if had != 0:
				var a := half[u] * (2.0 * float(from) / float(nu) - 1.0)
				var e := half[u] * (2.0 * float(i) / float(nu) - 1.0)
				var at := row + bb[u] * (a + e) * 0.5
				_box(c, near, at, bb[u] * (e - a) * 0.5, hw, deep, had, o)
				if half[thin] >= 0.45 and half[u] > 3.0:
					_box(c, far, at, bb[u] * (e - a) * 0.5, hw, deep, had, o)
			from = i
			had = id_v


static func _strip(c: PoiCanvas, seen: Heap, walls: Heap, far: Heap, strip: Dictionary, ids: PackedInt32Array, o: Vector3, was: PackedByteArray, worn: PackedInt32Array) -> void:
	var lo: PackedVector3Array = strip["lo"]
	var hi: PackedVector3Array = strip["hi"]
	var back: PackedVector3Array = strip["back"]
	var own: PackedInt32Array = strip["ids"]
	var n := lo.size() - 1
	var shade := PackedInt32Array()
	for s in n:
		var at := (lo[s] + hi[s] + lo[s + 1] + hi[s + 1]) * 0.25 + (back[s] + back[s + 1]) * 0.25
		shade.append(_shade_there(c, was, ids, worn, own[s], at, seen.over) if own[s] > 0 else 0)
	for s in n:
		if shade[s] == 0:
			continue
		var a := (lo[s] + o) * PoiCanvas.S
		var b := (hi[s] + o) * PoiCanvas.S
		var d := (lo[s + 1] + o) * PoiCanvas.S
		var e := (hi[s + 1] + o) * PoiCanvas.S
		var t0 := back[s] * PoiCanvas.S
		var t1 := back[s + 1] * PoiCanvas.S
		var core := (a + b + d + e) * 0.25 + (t0 + t1) * 0.25
		var uv := Vector2(0.0, float(c.pal.surface_of(shade[s])))
		var col := _paint(c, shade[s], 0.05 * c.h(int(lo[0].y * 3.0), int(lo[0].x), 7))
		_quad(seen, a, b, d, e, core, col, uv)
		_quad(seen, a + t0, b + t0, d + t1, e + t1, core, col, uv)
		_quad(seen, a, a + t0, d, d + t1, core, col, uv)
		_quad(seen, b, b + t0, e, e + t1, core, col, uv)
		if s == 0 or shade[s - 1] == 0:
			_quad(seen, a, b, a + t0, b + t0, core, col, uv)
		if s == n - 1 or shade[s + 1] == 0:
			_quad(seen, d, e, d + t1, e + t1, core, col, uv)
		if s % 2 == 0 or shade[s - 1] == 0:                           # walls and the far view: two stations at a time
			var to := s + 2 if s % 2 == 0 and s + 1 < n and shade[s + 1] != 0 else s + 1
			var d2 := (lo[to] + o) * PoiCanvas.S
			var e2 := (hi[to] + o) * PoiCanvas.S
			var t2 := back[to] * PoiCanvas.S
			_quad(walls, a, b, d2, e2, core, col, uv)
			_quad(walls, a + t0, b + t0, d2 + t2, e2 + t2, core, col, uv)
			_quad(far, a, b, d2, e2, core, col, uv)


## p and q one edge, r and s the one over against it.
static func _quad(b: Heap, p: Vector3, q: Vector3, r: Vector3, s: Vector3, core: Vector3, col: Color, uv: Vector2) -> void:
	_tri(b, p, q, r, core, col, uv)
	_tri(b, q, s, r, core, col, uv)


static func _tube(c: PoiCanvas, b: Heap, p: Vector3, q: Vector3, r0: float, r1: float, side: Vector3, up: Vector3, sides: int, ids: PackedInt32Array, o: Vector3) -> void:
	var out := 1.0 / cos(PI / float(sides)) if sides == 4 else 1.06      # a square timber is as thick as it was drawn from face to face
	var turn := PI * 0.25 if sides == 4 else 0.0
	var foot := (p + o) * PoiCanvas.S
	var head := (q + o) * PoiCanvas.S
	var core := (foot + head) * 0.5
	for k in sides:
		var u := TAU * float(k) / float(sides) + turn
		var w := TAU * float(k + 1) / float(sides) + turn
		var e := (side * cos(u) + up * sin(u)) * out * PoiCanvas.S
		var f := (side * cos(w) + up * sin(w)) * out * PoiCanvas.S
		var id_v := ids[posmod(k + int(p.x) + int(p.z), ids.size())]
		var uv := Vector2(0.0, float(c.pal.surface_of(id_v)))
		var col := _paint(c, id_v, 0.10 * c.h(k, int(p.x), int(p.z)))
		_tri(b, foot + e * r0, foot + f * r0, head + e * r1, core, col, uv)
		_tri(b, foot + f * r0, head + f * r1, head + e * r1, core, col, uv)
		_tri(b, foot, foot + e * r0, foot + f * r0, core, col, uv)
		_tri(b, head, head + e * r1, head + f * r1, core, col, uv)
