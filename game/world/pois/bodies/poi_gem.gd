extends RefCounted
## Crystals and blades of glass as what they are: a prism has straight edges and a point, a blade bends in one sweep, and neither has stairs.
## The kinds still draw them in voxels (canvas, digests, what stands on what) and tell here what they meant (`told`); PoiBody.make takes the
## voxels out of what is seen and walked against and lays the true body there. Any thread.

const META := &"poi_gems"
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


## The place is turned over (K.finish): its crystals with it. Column i goes to 2 cx - i.
static func turned(c: PoiCanvas) -> void:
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


static func cell(c: PoiCanvas, x: int, y: int, z: int) -> int:
	return x + z * c.sx + y * c.sx * c.sz if x >= 0 and y >= 0 and z >= 0 and x < c.sx and y < c.sy and z < c.sz else -1


## {} where a kind has told of none, else {"data": `vol_d` without their voxels, "near", "far": surfaces, "faces"}.
static func lay(c: PoiCanvas, vol_d: PackedByteArray, visuals: bool) -> Dictionary:
	if not c.has_meta(META):
		return {}
	var gems: Array = c.get_meta(META)
	var kinds := PackedByteArray()
	kinds.resize(256)
	for gem: Dictionary in gems:
		for id_v: int in gem["ids"]:
			kinds[id_v] = 1
	var was := vol_d.duplicate()
	for gem: Dictionary in gems:
		for q: int in gem["cells"]:
			if q >= 0 and kinds[vol_d[q]] == 1:
				vol_d[q] = 0
	var o := Vector3(-c.cx, -c.gy, -c.cz)
	var near := Heap.new()
	var far := Heap.new()
	for gem: Dictionary in gems:
		near.over = bool(gem.get("over", false))
		far.over = near.over
		if String(gem["form"]) == "prism":
			_prism(c, near, gem, o)
			if (gem["b"] as Vector3).y - (gem["a"] as Vector3).y > 8.0:
				_prism(c, far, gem, o)
		else:
			_blade(c, near, gem, o, 1, true, was)
			_blade(c, far, gem, o, 4, false, PackedByteArray())
	var out := {"data": vol_d, "faces": near.v}
	if visuals:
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
