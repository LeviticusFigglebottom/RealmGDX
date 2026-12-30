class_name CreatureMesh
extends RefCounted
## Builds a creature's one mesh and the layout of its painted texture from a dressed spec (CreatureSpec.dressed).
##
## Parts:
##  - a loft: cross-sections (rings) swept along a frame: 4-sided (a box, tapered) or 8-sided (chamfered edges that
##    take the light). Every ring may belong to another bone, so a neck bends without a gap.
##  - a tube: a thin square rod through points (antlers, reins, bird legs, spider legs).
##  - a wrap: a skin laid over part of another loft, `grow` voxels out (saddle cloth, girth, bridle, barding), so
##    tack follows the body it is put on.
## Each side of a part is one strip of texels at the species' texel size, painted by CreaturePainter from the texel's
## place on the animal, so a marking runs unbroken from neck to shoulder. Vertices are stored in their bone's space;
## UV2.x is the bone and UV2.y the surface kind (CreatureLibrary.KINDS).

const PAD := 1

var spec: Dictionary
var bones: Array[Dictionary] = []
var bone_index: Dictionary = {}
var texel := 0.5                       # voxels
var strips: Array[Dictionary] = []
var part_frames: Dictionary = {}        # part name -> {o, b}
var part_rings: Dictionary = {}         # loft name -> Array of ring dictionaries (model space)
var size := 64
var _smooth := 1                       # of the part being cut
var _bulge := 0.7                       # how round: 0 flat with soft light, 0.7 flesh; beaten plate about 0.25
var _loose: Array = [0.0, 0.0]


func _init(p_spec: Dictionary) -> void:
	spec = p_spec
	texel = float(spec.get("texel", 0.5))
	bones = CreatureSpec.bones(spec)
	for i in bones.size():
		bone_index[bones[i]["name"]] = i
	for part: Dictionary in (spec.get("parts", []) as Array):
		_part(part, false)
		if bool(part.get("mirror", false)):
			_part(part, true)
	_pack()


func _bone(n: String, mirrored: bool) -> int:
	var nm := CreatureSpec.other(n) if mirrored else n
	if not bone_index.has(nm):
		push_error("CreatureMesh: %s: no bone '%s'" % [spec.get("id"), nm])
		return 0
	return int(bone_index[nm])


func _part(p: Dictionary, mirrored: bool) -> void:
	_smooth = int(p.get("smooth", 1))
	_bulge = float(p.get("bulge", 0.7))
	_loose = p.get("loose", [0.0, 0.0]) as Array
	var name := String(p["name"])
	if mirrored:
		name = CreatureSpec.other(name) if CreatureSpec.other(name) != name else name + "_r"
	if p.has("wrap"):
		_wrap(p, name)
	elif p.has("tube"):
		_tube(p, name, mirrored)
	else:
		_loft(p, name, mirrored)


static func _mx(v: Vector3, mirrored: bool) -> Vector3:
	return Vector3(-v.x, v.y, v.z) if mirrored else v


func _loft(p: Dictionary, name: String, mirrored: bool) -> void:
	var fr := CreatureSpec.frame(spec, p)
	var fb: Basis = fr["b"]
	var fo: Vector3 = fr["o"]
	var c0 := float(p.get("c", 0.0))
	var sides := int(p.get("sides", 8 if c0 > 0.0 else 4))
	var bone := String(p.get("bone", ""))
	var rings: Array = []
	for r_v: Variant in (p["rings"] as Array):
		var r := r_v as Dictionary
		var at := Vector3(float(r.get("x", 0.0)), float(r.get("v", 0.0)), float(r.get("s", 0.0)))
		var t := deg_to_rad(float(r.get("tilt", 0.0)))
		var rb := fb * Basis(Vector3(1, 0, 0), Vector3(0, cos(t), -sin(t)), Vector3(0, sin(t), cos(t)))
		var w := float(r.get("w", 1.0))
		var h := float(r.get("h", 1.0))
		var wt := w * float(r.get("top", p.get("top", 1.0)))
		var wb := w * float(r.get("bot", p.get("bot", 1.0)))
		var pts: Array[Vector2] = []
		if sides == 8:
			var c := minf(float(r.get("c", c0)), minf(minf(wt, wb), h) * 0.8)
			pts = [Vector2(-wt + c, h), Vector2(wt - c, h), Vector2(wt, h - c), Vector2(wb, -h + c),
				Vector2(wb - c, -h), Vector2(-wb + c, -h), Vector2(-wb, -h + c), Vector2(-wt, h - c)]
		else:
			pts = [Vector2(-wt, h), Vector2(wt, h), Vector2(wb, -h), Vector2(-wb, -h)]
		var cen := fo + fb * at
		var wp := PackedVector3Array()
		for q in pts:
			wp.append(_mx(cen + rb * Vector3(q.x, q.y, 0.0), mirrored))
		rings.append({"p": wp, "bone": _bone(String(r.get("bone", bone)), mirrored), "c": _mx(cen, mirrored), "s": at.z})
	part_rings[name] = rings
	part_frames[name] = fr
	_strips_of(name, rings, String(p.get("mat", "coat")), fr, mirrored, p.get("only", []) as Array, p.get("caps", [true, true]) as Array, bool(p.get("two_sided", false)))


func _strips_of(name: String, rings: Array, mat: String, fr: Dictionary, mirrored: bool, only: Array, caps: Array, two := false) -> void:
	var n := (rings[0]["p"] as PackedVector3Array).size()
	for k in n:
		if not only.is_empty() and not only.has(float(k)):
			continue
		var a := PackedVector3Array()
		var b := PackedVector3Array()
		var bn := PackedInt32Array()
		var inner := PackedVector3Array()
		for r: Dictionary in rings:
			var pts: PackedVector3Array = r["p"]
			a.append(pts[k])
			b.append(pts[(k + 1) % n])
			bn.append(int(r["bone"]))
			inner.append(r["c"])
		_add_strip(name, mat, a, b, bn, inner, fr, mirrored, two)
	for e in 2:
		if not bool(caps[e]):
			continue
		var r: Dictionary = rings[0 if e == 0 else rings.size() - 1]
		var nx: Dictionary = rings[1 if e == 0 else rings.size() - 2]
		var pts: PackedVector3Array = r["p"]
		var a := PackedVector3Array()
		var b := PackedVector3Array()
		if n == 8:                           # the cap of a chamfered ring: three bands between its points
			a = PackedVector3Array([pts[0], pts[7], pts[6], pts[5]])
			b = PackedVector3Array([pts[1], pts[2], pts[3], pts[4]])
		else:
			a = PackedVector3Array([pts[0], pts[3]])
			b = PackedVector3Array([pts[1], pts[2]])
		var bn := PackedInt32Array()
		var inner := PackedVector3Array()
		for i in a.size():
			bn.append(int(r["bone"]))
			inner.append(nx["c"])
		_add_strip(name, mat, a, b, bn, inner, fr, mirrored, false)


func _add_strip(name: String, mat: String, a: PackedVector3Array, b: PackedVector3Array, bn: PackedInt32Array,
		inner: PackedVector3Array, fr: Dictionary, mirrored: bool, two: bool) -> void:
	var wmax := 0.0
	var along := PackedFloat32Array([0.0])
	for i in a.size():
		wmax = maxf(wmax, a[i].distance_to(b[i]))
		if i > 0:
			along.append(along[i - 1] + ((a[i] + b[i]) * 0.5).distance_to((a[i - 1] + b[i - 1]) * 0.5))
	var total := along[along.size() - 1]
	if total < 0.02 or wmax < 0.02:
		return
	strips.append({"part": name, "mat": mat, "a": a, "b": b, "bone": bn, "inner": inner, "frame": fr, "mirror": mirrored,
		"w": maxi(1, roundi(wmax / texel)), "h": maxi(1, roundi(total / texel)), "along": along, "total": total, "two": two,
		"smooth": clampi(_smooth, 1, 4), "loose": _loose, "bulge": _bulge})


func _tube(p: Dictionary, name: String, mirrored: bool) -> void:
	var pts: Array = p["tube"]
	var bone := String(p.get("bone", ""))
	var bn: Array = p.get("bones", []) as Array
	var rings: Array = []
	var cs: Array[Vector3] = []
	var fr := CreatureSpec.frame(spec, p)
	for q: Variant in pts:
		cs.append((fr["o"] as Vector3) + (fr["b"] as Basis) * CreatureSpec.v3(q))
	var up := CreatureSpec.v3(p.get("up"), Vector3.UP)
	for i in cs.size():
		var d := (cs[mini(i + 1, cs.size() - 1)] - cs[maxi(i - 1, 0)]).normalized()
		if absf(d.dot(up)) > 0.95:
			up = Vector3(0, 0, 1) if absf(d.z) < 0.9 else Vector3(1, 0, 0)
		var u := up.cross(d).normalized()
		var v := d.cross(u).normalized()
		up = v
		var q: Array = pts[i]
		var rw := float(q[3]) if q.size() > 3 else float(p.get("r", 0.3))
		var rh := float(q[4]) if q.size() > 4 else rw
		var wp := PackedVector3Array()
		for c: Vector2 in [Vector2(-rw, rh), Vector2(rw, rh), Vector2(rw, -rh), Vector2(-rw, -rh)]:
			wp.append(_mx(cs[i] + u * c.x + v * c.y, mirrored))
		rings.append({"p": wp, "bone": _bone(String(bn[i]) if i < bn.size() else bone, mirrored), "c": _mx(cs[i], mirrored), "s": float(i)})
	part_frames[name] = fr
	_strips_of(name, rings, String(p.get("mat", "coat")), fr, mirrored, [], p.get("caps", [true, true]) as Array, bool(p.get("two_sided", false)))


## A skin over the named loft between `s` (along its frame): {wrap, s: [a, b], grow, sides: [...], cut: {side: [t0, t1]}}.
## A cut keeps only that stretch of a side, t from the side's first edge (a saddle cloth ends half way down the flank).
func _wrap(p: Dictionary, name: String) -> void:
	var src := String(p["wrap"])
	if not part_rings.has(src):
		push_error("CreatureMesh: wrap %s: no loft %s" % [name, src])
		return
	var rings: Array = part_rings[src]
	var fr: Dictionary = part_frames[src]
	var s0 := float((p["s"] as Array)[0])
	var s1 := float((p["s"] as Array)[1])
	var ss: Array[float] = [s0]
	for r: Dictionary in rings:
		if float(r["s"]) > s0 + 0.05 and float(r["s"]) < s1 - 0.05:
			ss.append(float(r["s"]))
	ss.append(s1)
	var grow := float(p.get("grow", 0.25))
	var axis := (fr["b"] as Basis).z
	var out: Array = []
	for s in ss:
		var r := _ring_at(rings, s)
		var src_p: PackedVector3Array = r["p"]
		var n := src_p.size()
		var pts := PackedVector3Array()
		for i in n:                          # each corner out along both its edges, so flat sides stay flat
			var to := src_p[i] - (r["c"] as Vector3)
			var n0 := _out((src_p[i] - src_p[(i + n - 1) % n]).cross(axis), to)
			var n1 := _out((src_p[(i + 1) % n] - src_p[i]).cross(axis), to)
			var m := (n0 + n1).normalized()
			pts.append(src_p[i] + m * grow / maxf(0.4, m.dot(n0)))
		r["p"] = pts
		out.append(r)
	var sides: Array = p.get("sides", []) as Array
	var cut: Dictionary = p.get("cut", {}) as Dictionary
	var count := (out[0]["p"] as PackedVector3Array).size()
	for k in count:
		if not sides.is_empty() and not sides.has(float(k)):
			continue
		var c: Array = cut.get(str(k), [0.0, 1.0]) as Array
		var a := PackedVector3Array()
		var b := PackedVector3Array()
		var bn := PackedInt32Array()
		var inner := PackedVector3Array()
		for r: Dictionary in out:
			var pts: PackedVector3Array = r["p"]
			a.append(pts[k].lerp(pts[(k + 1) % count], float(c[0])))
			b.append(pts[k].lerp(pts[(k + 1) % count], float(c[1])))
			bn.append(int(r["bone"]))
			inner.append(r["c"])
		_add_strip(name, String(p.get("mat", "cloth")), a, b, bn, inner, fr, false, true)
	part_frames[name] = fr


static func _out(v: Vector3, toward: Vector3) -> Vector3:
	v = v.normalized()
	return v if v.dot(toward) >= 0.0 else -v


static func _ring_at(rings: Array, s: float) -> Dictionary:
	for i in range(1, rings.size()):
		var r0: Dictionary = rings[i - 1]
		var r1: Dictionary = rings[i]
		if s <= float(r1["s"]) or i == rings.size() - 1:
			var t := clampf((s - float(r0["s"])) / maxf(0.001, float(r1["s"]) - float(r0["s"])), 0.0, 1.0)
			var p := PackedVector3Array()
			for k in (r0["p"] as PackedVector3Array).size():
				p.append((r0["p"] as PackedVector3Array)[k].lerp((r1["p"] as PackedVector3Array)[k], t))
			return {"p": p, "bone": r0["bone"] if t < 0.5 else r1["bone"], "c": (r0["c"] as Vector3).lerp(r1["c"], t), "s": s}
	return (rings[0] as Dictionary).duplicate()


# ------------------------------------------------------------------ atlas and arrays

func _pack() -> void:
	var order := range(strips.size())
	order.sort_custom(func(i: int, j: int) -> bool:
		return int(strips[i]["h"]) > int(strips[j]["h"]) if int(strips[i]["h"]) != int(strips[j]["h"]) else i < j)
	size = 32
	while not _try_pack(order, size):
		size += 32


func _try_pack(order: Array, w: int) -> bool:
	var x := 0
	var y := 0
	var row := 0
	for i: int in order:
		var st := strips[i]
		var sw := int(st["w"]) + PAD * 2
		var sh := int(st["h"]) + PAD * 2
		if sw > w:
			return false
		if x + sw > w:
			x = 0
			y += row
			row = 0
		if y + sh > w:
			return false
		st["x"] = x + PAD
		st["y"] = y + PAD
		x += sw
		row = maxi(row, sh)
	return true


static func quad_normal(a0: Vector3, b0: Vector3, a1: Vector3, b1: Vector3, inner: Vector3) -> Vector3:
	var n := (b1 - a0).cross(a1 - b0)
	if n.length() < 1e-6:
		n = (b0 - a0).cross(a1 - a0)
	n = n.normalized()
	return n if n.dot((a0 + b0 + a1 + b1) * 0.25 - inner) >= 0.0 else -n


## The mesh arrays: metres, every vertex in its bone's space, bones and weights for a skeleton. `only`: 0 the strips one
## cannot see through, 1 those one can (CreatureLibrary.VEILS), -1 all.
##
## A part may say `smooth`: n (each quad becomes n x n, rounded between its corners: skin that curves, not a box) and
## `loose`: [a, b] (0 fast .. 1 free, from its first ring to its last: how much cloth, fur, leaf or chain moves of itself;
## the shader moves it by its mat's kind). A smooth part also bends between two bones instead of breaking at them:
## CUSTOM0 is what takes a vertex into the second bone's space, and that bone's number plus its share.
func arrays(kinds: Dictionary, only := -1) -> Array:
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var bi := PackedInt32Array()
	var bw := PackedFloat32Array()
	var ix := PackedInt32Array()
	var cu := PackedFloat32Array()
	var fine := is_fine()
	var mats: Dictionary = spec.get("mats", {}) as Dictionary
	var round_of := _round_normals() if fine else {}
	for st in strips:
		var a: PackedVector3Array = st["a"]
		var b: PackedVector3Array = st["b"]
		var al: PackedFloat32Array = st["along"]
		var bn: PackedInt32Array = st["bone"]
		var inr: PackedVector3Array = st["inner"]
		var kname := String((mats.get(st["mat"], {}) as Dictionary).get("kind", "matte"))
		if only >= 0 and int(CreatureLibrary.VEILS.has(kname)) != only:
			continue
		var kind := float(kinds.get(kname, 0))
		var loose: Array = st["loose"]
		var sub: int = st["smooth"]
		var x0 := float(st["x"]) / size
		var x1 := float(int(st["x"]) + int(st["w"])) / size
		for i in a.size() - 1:
			var n := quad_normal(a[i], b[i], a[i + 1], b[i + 1], (inr[i] + inr[i + 1]) * 0.5)
			var y0 := (float(st["y"]) + al[i] / float(st["total"]) * float(st["h"])) / size
			var y1 := (float(st["y"]) + al[i + 1] / float(st["total"]) * float(st["h"])) / size
			var l0 := lerpf(float(loose[0]), float(loose[1]), al[i] / float(st["total"]))
			var l1 := lerpf(float(loose[0]), float(loose[1]), al[i + 1] / float(st["total"]))
			var q: Array[Vector3] = [a[i], b[i], b[i + 1], a[i + 1]]
			var cn: Array[Vector3] = [n, n, n, n]
			if sub > 1:
				for j in 4:
					cn[j] = _round_at(round_of, String(st["part"]), q[j], n)
			var o0: Vector3 = bones[bn[i]]["at"]
			var o1: Vector3 = bones[bn[i + 1]]["at"]
			for back in (2 if bool(st["two"]) else 1):
				for gv in sub:
					for gu in sub:
						var base := vs.size()
						var p: Array[Vector3] = []
						for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
							var u := float(gu + c.x) / sub
							var v := float(gv + c.y) / sub
							var w := PackedFloat32Array([(1.0 - u) * (1.0 - v), u * (1.0 - v), u * v, (1.0 - u) * v])
							var at := q[0] * w[0] + q[1] * w[1] + q[2] * w[2] + q[3] * w[3]
							var nn := n
							if sub > 1:                       # drawn out onto the round the corners' normals ask for
								var on := Vector3.ZERO
								nn = Vector3.ZERO
								for j in 4:
									on += (at - cn[j] * (at - q[j]).dot(cn[j])) * w[j]
									nn += cn[j] * w[j]
								var low := minf(minf(q[0].y, q[1].y), minf(q[2].y, q[3].y))
								at = at.lerp(on, float(st["bulge"]))
								if low < 0.8:                # what it stands or lies on stays flat
									at.y = maxf(at.y, low)
								nn = nn.normalized() if nn.length() > 0.05 else n
							p.append(at)
							var bone := bn[i] if sub > 1 or c.y == 0 else bn[i + 1]
							var from := o0 if sub > 1 or c.y == 0 else o1
							vs.append((at - from) * CreatureSpec.S)
							ns.append(-nn if back == 1 else nn)
							uv.append(Vector2(lerpf(x0, x1, u), lerpf(y0, y1, v)))
							uv2.append(Vector2(float(bone), kind + clampf(lerpf(l0, l1, v), 0.0, 0.98)))
							var share := smoothstep(0.0, 1.0, v) if sub > 1 and bn[i] != bn[i + 1] else 0.0
							bi.append_array(PackedInt32Array([bone, bn[i + 1] if share > 0.5 else bone, 0, 0]))
							bw.append_array(PackedFloat32Array([1.0, 0.0, 0.0, 0.0]))
							if fine:
								var off := (o0 - o1) * CreatureSpec.S if share > 0.0 else Vector3.ZERO
								cu.append_array(PackedFloat32Array([off.x, off.y, off.z, float(bn[i + 1]) + share * 0.96]))
						var f := (p[1] - p[0]).cross(p[2] - p[0])
						if f.length() < 1e-5:
							f = (p[2] - p[0]).cross(p[3] - p[0])
						if f.dot(-n if back == 1 else n) > 0.0:             # Godot's front faces are clockwise
							ix.append_array(PackedInt32Array([base, base + 2, base + 1, base, base + 3, base + 2]))
						else:
							ix.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	if vs.is_empty():
		return []
	out[Mesh.ARRAY_VERTEX] = vs
	out[Mesh.ARRAY_NORMAL] = ns
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_TEX_UV2] = uv2
	out[Mesh.ARRAY_BONES] = bi
	out[Mesh.ARRAY_WEIGHTS] = bw
	out[Mesh.ARRAY_INDEX] = ix
	if fine:
		out[Mesh.ARRAY_CUSTOM0] = cu
	return out


## Has it any part that is rounded?
func is_fine() -> bool:
	for st in strips:
		if int(st["smooth"]) > 1:
			return true
	return false


## How many vertices arrays() writes for a strip.
static func vertices_of(st: Dictionary) -> int:
	return ((st["a"] as PackedVector3Array).size() - 1) * 4 * (2 if bool(st["two"]) else 1) * int(st["smooth"]) * int(st["smooth"])


static func _key(p: Vector3) -> Vector3i:
	return Vector3i(roundi(p.x * 50.0), roundi(p.y * 50.0), roundi(p.z * 50.0))


## part -> corner -> the sum of the faces that meet there, each by its size.
func _round_normals() -> Dictionary:
	var out := {}
	for st in strips:
		if int(st["smooth"]) < 2:
			continue
		if not out.has(st["part"]):
			out[st["part"]] = {}
		var at: Dictionary = out[st["part"]]
		var a: PackedVector3Array = st["a"]
		var b: PackedVector3Array = st["b"]
		var inr: PackedVector3Array = st["inner"]
		for i in a.size() - 1:
			var n := quad_normal(a[i], b[i], a[i + 1], b[i + 1], (inr[i] + inr[i + 1]) * 0.5) * maxf(0.01, (b[i + 1] - a[i]).cross(a[i + 1] - b[i]).length())
			for p: Vector3 in [a[i], b[i], a[i + 1], b[i + 1]]:
				at[_key(p)] = (at.get(_key(p), Vector3.ZERO) as Vector3) + n
	return out


static func _round_at(all: Dictionary, part: String, p: Vector3, flat: Vector3) -> Vector3:
	var n: Vector3 = (all.get(part, {}) as Dictionary).get(_key(p), flat)
	return n.normalized() if n.length() > 1e-5 else flat


## The rest pose's bounds in metres.
func bounds() -> AABB:
	var out := AABB()
	var first := true
	for st in strips:
		for l: PackedVector3Array in [st["a"], st["b"]]:
			for v in l:
				if first:
					out = AABB(v * CreatureSpec.S, Vector3.ZERO)
					first = false
				else:
					out = out.expand(v * CreatureSpec.S)
	return out
