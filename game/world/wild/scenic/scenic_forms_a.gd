extends "res://world/wild/scenic/scenic_kit.gd"
## Scenic forms, first hand (alpine to deepwood): one function a place, `_<id>()`, from its `form` in SCENIC.md.

const IDS := ["chamois_stair", "tide_chapel", "puffin_parliament", "glass_footprints", "sulphur_garden", "listening_heads", "last_garden", "clock_house",  # theme-lint: ok (place ids of data/surfacing/scenic.json)
	"petal_weir", "long_table", "dew_mirror", "organ_cave", "widows_benches", "rose_window", "tuning_field", "drowned_light",  # theme-lint: ok (place ids of data/surfacing/scenic.json)
	"moss_king"]  # theme-lint: ok (place ids of data/surfacing/scenic.json)
## The metals' colour roles, by their look.
const DULL := "iron"  # theme-lint: ok (a colour role's key in scenic_palette.json)
const RUDDY := "bronze"  # theme-lint: ok (a colour role's key in scenic_palette.json)
const BRIGHT := "gold"  # theme-lint: ok (a colour role's key in scenic_palette.json)
const PALE := "silver"  # theme-lint: ok (a colour role's key in scenic_palette.json)
const YELLOW := "brass"  # theme-lint: ok (a colour role's key in scenic_palette.json)
const GOLDEN := 2.399963
## Letters as knife strokes in a unit box (x, y up); "*" is a heart, "o" a hoof print's half.
const CUTS := {
	"A": [[0.0, 0.0, 0.5, 1.0], [0.5, 1.0, 1.0, 0.0], [0.2, 0.4, 0.8, 0.4]], "E": [[0.1, 0.0, 0.1, 1.0], [0.1, 1.0, 0.9, 1.0], [0.1, 0.5, 0.7, 0.5], [0.1, 0.0, 0.9, 0.0]],
	"H": [[0.1, 0.0, 0.1, 1.0], [0.9, 0.0, 0.9, 1.0], [0.1, 0.5, 0.9, 0.5]], "I": [[0.5, 0.0, 0.5, 1.0]], "J": [[0.7, 1.0, 0.7, 0.2], [0.7, 0.2, 0.4, 0.0], [0.4, 0.0, 0.1, 0.2]],
	"K": [[0.1, 0.0, 0.1, 1.0], [0.9, 1.0, 0.1, 0.45], [0.3, 0.55, 0.9, 0.0]], "L": [[0.1, 1.0, 0.1, 0.0], [0.1, 0.0, 0.8, 0.0]],
	"M": [[0.0, 0.0, 0.1, 1.0], [0.1, 1.0, 0.5, 0.3], [0.5, 0.3, 0.9, 1.0], [0.9, 1.0, 1.0, 0.0]], "N": [[0.1, 0.0, 0.1, 1.0], [0.1, 1.0, 0.9, 0.0], [0.9, 0.0, 0.9, 1.0]],
	"O": [[0.5, 1.0, 0.1, 0.5], [0.1, 0.5, 0.5, 0.0], [0.5, 0.0, 0.9, 0.5], [0.9, 0.5, 0.5, 1.0]], "R": [[0.1, 0.0, 0.1, 1.0], [0.1, 1.0, 0.8, 0.8], [0.8, 0.8, 0.1, 0.5], [0.3, 0.5, 0.9, 0.0]],
	"S": [[0.9, 0.9, 0.3, 1.0], [0.3, 1.0, 0.2, 0.6], [0.2, 0.6, 0.8, 0.4], [0.8, 0.4, 0.7, 0.0], [0.7, 0.0, 0.1, 0.1]], "T": [[0.5, 0.0, 0.5, 1.0], [0.0, 1.0, 1.0, 1.0]],
	"V": [[0.0, 1.0, 0.5, 0.0], [0.5, 0.0, 1.0, 1.0]], "+": [[0.5, 0.2, 0.5, 0.8], [0.2, 0.5, 0.8, 0.5]], "_": [[0.0, 0.0, 1.0, 0.0]],
	"*": [[0.5, 0.0, 0.0, 0.6], [0.0, 0.6, 0.2, 1.0], [0.2, 1.0, 0.5, 0.75], [0.5, 0.75, 0.8, 1.0], [0.8, 1.0, 1.0, 0.6], [1.0, 0.6, 0.5, 0.0]]}


# ------------------------------------------------------------------ this hand's own tools

## A facet: one flat shade, looking the way of `out`.
func h_face(a: Vector3, b: Vector3, d: Vector3, out: Vector3, cc: Color, kind := STONE, lit := false) -> void:
	var zzt := Time.get_ticks_usec()
	var nm := (b - a).cross(d - a)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_face:31")
	if nm.length() < 1e-9:
		return
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_face:33")
	nm = nm.normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_face:34")
	if nm.dot(out) < 0.0:
		nm = -nm
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_face:36")
	tri(a, b, d, nm, cc, cc, cc, Vector3.ZERO, kind, Vector2.ZERO, false, lit)


## A skin over a grid of nu x nv: `pf`(u, v) gives the place, `cf`(middle, normal) the shade; it looks the way of `out`.
func h_skin(nu: int, nv: int, pf: Callable, cf: Callable, out: Vector3, kind := STONE) -> void:
	var zzt := Time.get_ticks_usec()
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_skin:42")
	for j in nv + 1:
		for i in nu + 1:
			pts.append(pf.call(float(i) / float(nu), float(j) / float(nv)))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_skin:45")
	for j in nv:
		for i in nu:
			var a := pts[j * (nu + 1) + i]
			var b := pts[j * (nu + 1) + i + 1]
			var d := pts[(j + 1) * (nu + 1) + i + 1]
			var e := pts[(j + 1) * (nu + 1) + i]
			for t: Array in ([[a, b, d], [a, d, e]] if posmod(i + j, 2) == 0 else [[a, b, e], [b, d, e]]):
				var nm := ((t[1] as Vector3) - (t[0] as Vector3)).cross((t[2] as Vector3) - (t[0] as Vector3))
				if nm.length() < 1e-9:
					continue
				nm = nm.normalized()
				if nm.dot(out) < 0.0:
					nm = -nm
				var cc: Color = cf.call(((t[0] as Vector3) + (t[1] as Vector3) + (t[2] as Vector3)) / 3.0, nm)
				tri(t[0], t[1], t[2], nm, cc, cc, cc, Vector3.ZERO, kind, Vector2.ZERO)


## Rings of one count joined by facets; `roles` one a band (the last one goes on), `cap` closes the top.
func h_loft(rings: Array, roles: Array, cap := "", tone := 1.0, kind := STONE, lit := false) -> void:
	var zzt := Time.get_ticks_usec()
	for i in rings.size() - 1:
		var lo: PackedVector3Array = rings[i]
		var hi: PackedVector3Array = rings[i + 1]
		var m0 := h_mid(lo)
		var m1 := h_mid(hi)
		var role := String(roles[mini(i, roles.size() - 1)])
		for s in lo.size():
			var s2 := posmod(s + 1, lo.size())
			var out := (lo[s] + lo[s2] + hi[s] + hi[s2]) * 0.25 - (m0 + m1) * 0.5
			var h := VoxelVolume.hash3(s, i, sd + 61)
			h_face(lo[s], lo[s2], hi[s2], out, h_shade(role, h, tone, 1.0), kind, lit)
			h_face(lo[s], hi[s2], hi[s], out, h_shade(role, h, tone, 1.05), kind, lit)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_loft:76")
	if cap != "":
		var top: PackedVector3Array = rings[rings.size() - 1]
		var mt := h_mid(top)
		var lift := mt - h_mid(rings[rings.size() - 2])
		for s in top.size():
			h_face(top[s], top[posmod(s + 1, top.size())], mt, lift, h_shade(cap, r(), tone, 1.05), kind, lit)


## A skin through rings that may be hollow in places (a face): every facet keeps the turn of its neighbours.
func h_face_skin(rings: Array, roles: Array, tone: float) -> void:
	var zzt := Time.get_ticks_usec()
	var turn := 0.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_face_skin:87")
	for pass_no in 2:                                      # first which way is out, then the facets
		for i in rings.size() - 1:
			var lo: PackedVector3Array = rings[i]
			var hi: PackedVector3Array = rings[i + 1]
			var m := (h_mid(lo) + h_mid(hi)) * 0.5
			for s in lo.size():
				var s2 := posmod(s + 1, lo.size())
				for t: Array in [[lo[s], lo[s2], hi[s2]], [lo[s], hi[s2], hi[s]]]:
					var nm := ((t[1] as Vector3) - (t[0] as Vector3)).cross((t[2] as Vector3) - (t[0] as Vector3))
					if pass_no == 0:
						turn += nm.dot((t[0] as Vector3) - m)
					else:
						h_face(t[0], t[1], t[2], nm * signf(turn), h_shade(String(roles[mini(i, roles.size() - 1)]), r(), tone))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_face_skin:100")
	for e in 2:
		var ring: PackedVector3Array = rings[0 if e == 0 else rings.size() - 1]
		var out := h_mid(ring) - h_mid(rings[1 if e == 0 else rings.size() - 2])
		for s in ring.size():
			h_face(ring[s], ring[posmod(s + 1, ring.size())], h_mid(ring), out, h_shade(String(roles[0]) if posmod(s, 3) == 1 else String(roles[2]), r(), tone))


func h_mid(ring: PackedVector3Array) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var m := Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_mid:109")
	for q in ring:
		m += q
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_mid:111")
	return m / float(ring.size())


func h_shade(role: String, h: float, tone := 1.0, k := 1.0) -> Color:
	var zzt := Time.get_ticks_usec()
	var cc := col(role, h, tone * k * (0.90 + 0.20 * h))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_shade:116")
	cc.a = 0.92
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_shade:117")
	return cc


## A ring of `sides` points; `rough` knocks its corners.
func h_ring(o: Vector3, rx: float, rz: float, sides: int, rough := 0.0, turn := 0.0, salt := 0) -> PackedVector3Array:
	var zzt := Time.get_ticks_usec()
	var out := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_ring:123")
	for s in sides:
		var a := TAU * float(s) / float(sides) + turn
		var k := 1.0 + (VoxelVolume.hash3(s, salt, sd + 83) - 0.5) * 2.0 * rough
		out.append(o + Vector3(cos(a) * rx * k, 0, sin(a) * rz * k))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_ring:127")
	return out


## A rock drawn up through `prof` rows [y, rx, rz, dx, dz], each corner keeping its own bulge as it climbs.
func h_rock(o: Vector3, prof: Array, sides: int, rough: float, roles: Array, cap: String, tone := 1.0) -> void:
	var zzt := Time.get_ticks_usec()
	var rings: Array = []
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_rock:133")
	var salt := int(r() * 9000.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_rock:134")
	for i in prof.size():
		var q: Array = prof[i]
		var ring := PackedVector3Array()
		for s in sides:
			var a := TAU * float(s) / float(sides) + float(salt)
			var k := 1.0 + (VoxelVolume.hash3(s, salt, sd) - 0.5) * 1.3 * rough + (VoxelVolume.hash3(s, salt + i + 1, sd) - 0.5) * 0.7 * rough
			ring.append(o + Vector3(float(q[3]) + cos(a) * float(q[1]) * k, float(q[0]) + (VoxelVolume.hash3(s, salt + i, sd + 3) - 0.5) * rough * 0.35 * (1.0 if i > 0 else 0.0), float(q[4]) + sin(a) * float(q[2]) * k))
		rings.append(ring)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_rock:142")
	h_loft(rings, roles, cap, tone)


## A small rough thing of few facets.
func h_lump(ce: Vector3, rad: Vector3, role: String, rough := 0.2, tone := 1.0) -> void:
	var zzt := Time.get_ticks_usec()
	mass(ce, rad, role, rough, tone, 0.0, 0.95, WOOD)


## Points come through a frame: things that lean.
func h_tilted(rings: Array, at_p: Vector3, b: Basis) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_tilted:153")
	for g0: PackedVector3Array in rings:
		var q := PackedVector3Array()
		for w in g0:
			q.append(at_p + b * w)
		out.append(q)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_tilted:158")
	return out


## Everything built since vertex `from` moved by `fn`(place from the form's own spot) -> place.
func h_warp(from: int, fn: Callable) -> void:
	var zzt := Time.get_ticks_usec()
	for i in range(from, v.size()):
		v[i] = fn.call(v[i])


## A flat stroke on a face with the normal `nm`.
func h_stroke(a: Vector3, b: Vector3, w: float, nm: Vector3, role: String, tone := 1.0, lit := false, w1 := -1.0) -> void:
	var zzt := Time.get_ticks_usec()
	var side := (b - a).cross(nm).normalized() * w * 0.5
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_stroke:170")
	var s1 := side * (1.0 if w1 < 0.0 else w1 / w)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_stroke:171")
	var cc := h_shade(role, r(), tone)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_stroke:172")
	quad(a - side, b - s1, b + s1, a + side, nm, cc, STONE, lit)


## Letters cut on a flat face: `o` the foot of the first, `right` along the line.
func h_cut(word: String, o: Vector3, right: Vector3, up: Vector3, size: float, role: String, w := 0.02) -> void:
	var zzt := Time.get_ticks_usec()
	var nm := right.cross(up).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_cut:178")
	for k in word.length():
		if CUTS.has(word[k]):
			for q: Array in CUTS[word[k]]:
				var at_x := (float(k) * 0.95 + float(q[0]) * 0.65) * size
				var to_x := (float(k) * 0.95 + float(q[2]) * 0.65) * size
				h_stroke(o + right * at_x + up * float(q[1]) * size, o + right * to_x + up * float(q[3]) * size, w, nm, role)


## Still water on a slope: `full` 1 stands clear of all its ground, 0 half drowned in the uphill side, whose shore then comes in
## of itself. The shore runs down to the ground, the longer the farther it has to fall. Returns the water's height.
func h_pond(x: float, z: float, rx: float, rz: float, shore: String, lift := 0.07, wide := 0.7, full := 1.0) -> float:
	var zzt := Time.get_ticks_usec()
	var top := -INF
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_pond:190")
	var mean := 0.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_pond:191")
	for i in 24:
		var a := TAU * float(i) / 24.0
		var h := gy(x + cos(a) * rx, z + sin(a) * rz)
		top = maxf(top, h)
		mean += h / 24.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_pond:196")
	var y := lerpf(mean, top, full) + lift
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_pond:197")
	pool(Vector3(x, y, z), rx, rz, 0.0, 40)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_pond:198")
	h_skin(40, 4, func(u: float, w: float) -> Vector3:
		var a := TAU * u
		var fall := maxf(y - gy(x + cos(a) * rx, z + sin(a) * rz), 0.0)
		var out := maxf(w - 0.25, 0.0) / 0.75 * (wide * (1.25 + 0.35 * sin(a * 3.0 + rx) + 0.22 * sin(a * 7.0) + 0.15 * sin(a * 13.0)) + fall * 2.6)
		if w < 0.1:
			out = -0.25
		var px := x + cos(a) * (rx - 0.02 + out)
		var pz := z + sin(a) * (rz - 0.02 + out)
		var k := clampf((w - 0.25) / 0.75, 0.0, 1.0)
		return Vector3(px, maxf(lerpf(y + (0.04 if w > 0.1 else -0.03), gy(px, pz) - 0.05, k * k * (3.0 - 2.0 * k)), gy(px, pz) + (0.03 if w < 0.9 else -0.05)), pz),
		func(_m: Vector3, _nm: Vector3) -> Color: return h_shade(shore, r()), Vector3.UP)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_pond:209")
	return y


## Petals, leaves or shells lying flat: `n_of` of them in an oval, thinner to its rim.
func h_strew(x: float, z: float, rx: float, rz: float, n_of: int, role: String, size: float, up := 0.04, y := INF) -> void:
	var zzt := Time.get_ticks_usec()
	for i in n_of:
		var a := r() * TAU
		var d := pow(r(), 0.7)
		var px := x + cos(a) * rx * d
		var pz := z + sin(a) * rz * d
		var o := Vector3(px, y, pz) if y != INF else on(px, pz)
		leaf(o + Vector3(0, up * rr(0.6, 1.4), 0), Vector3(rr(-1, 1), rr(-0.1, 0.25), rr(-1, 1)), size * rr(0.7, 1.3), size * 0.8, Vector3.UP, col(role, r(), 0.95), col(role, r(), 1.05), 0.0)


## A flower of flat petals on a stalk.
func h_flower(o: Vector3, high: float, wide: float, role: String, heart: String, petals := 6) -> void:
	var zzt := Time.get_ticks_usec()
	var top := o + Vector3(rr(-0.06, 0.06), high, rr(-0.06, 0.06))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_flower:226")
	leaf(o, top - o, high, 0.035, Vector3(0, 0.3, 1), col("grass", r(), 0.8), col("grass", r(), 1.0), 0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_flower:227")
	for k in petals:
		var a := TAU * float(k) / float(petals) + r() * 0.3
		leaf(top, Vector3(cos(a), 0.35, sin(a)), wide, wide * 0.75, Vector3.UP, col(role, r(), 0.9), col(role, r(), 1.1), 0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_flower:230")
	if heart != "":
		gem(top + Vector3(0, wide * 0.25, 0), wide * 0.28, wide * 0.22, heart, false)


## A cushion of thrift: a low green dome stuck with pink heads.
func h_thrift(o: Vector3, s: float, heads := 9) -> void:
	var zzt := Time.get_ticks_usec()
	h_lump(o + Vector3(0, s * 0.12, 0), Vector3(s, s * 0.45, s), "moss", 0.3, 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_thrift:237")
	for k in heads:
		var a := GOLDEN * float(k)
		var d := s * 0.92 * sqrt((float(k) + 0.5) / float(heads))
		gem(o + Vector3(cos(a) * d, s * (0.62 - 0.32 * d / s) + rr(0, 0.05), sin(a) * d), s * 0.17, s * 0.13, "pink" if posmod(k, 3) == 0 else "rose", false)


## A thread of steam or spray: pale slips climbing and curling, thinner to the top.
func h_steam(o: Vector3, high: float, wide: float, role := "snow", n_of := 12) -> void:
	var zzt := Time.get_ticks_usec()
	for i in n_of:
		var t := float(i) / float(n_of)
		var a := t * 7.0 + o.x
		var q := o + Vector3(cos(a) * wide * t, high * t, sin(a) * wide * t)
		leaf(q, Vector3(cos(a + 1.3) * 0.55, 1.0, sin(a + 1.3) * 0.3), high / float(n_of) * 2.6, wide * (0.55 - 0.35 * t), Vector3(0, 0.4, 1), col(role, r(), 0.82), col(role, r(), 1.0), 1.2)


# ------------------------------------------------------------------ alpine, archipelago

## A bell of so wide a mouth, swung by `swing`, on its strap from `at_p`.
func h_bell(at_p: Vector3, s: float, strap: float, swing: float, yaw: float, role: String) -> void:
	var zzt := Time.get_ticks_usec()
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, swing)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_bell:257")
	var top := at_p + b * Vector3(0, -strap, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_bell:258")
	limb(PackedVector3Array([at_p, top]), PackedFloat32Array([0.008 + s * 0.05, 0.008 + s * 0.05]), "plank", 3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_bell:259")
	var rings: Array = []
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_bell:260")
	for q: Array in [[0.0, 0.50], [-0.30, 0.74], [-1.50, 0.94], [-1.75, 1.10]]:
		rings.append(h_ring(Vector3(0, float(q[0]) * s, 0), float(q[1]) * s, float(q[1]) * s * 0.70, 8, 0.0, PI / 8.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_bell:262")
	rings.reverse()
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_bell:263")
	var tilted := h_tilted(rings, top, b)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_bell:264")
	h_loft(tilted, [role, role, role], role)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_bell:265")
	var lip: PackedVector3Array = tilted[0]
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_bell:266")
	for k in 8:
		h_face(lip[k], lip[posmod(k + 1, 8)], top + b * Vector3(0, -s * 1.3, 0), Vector3.DOWN, h_shade("char", 0.2))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_bell:268")
	if s > 0.06:
		h_lump(top + b * Vector3(s * 0.2, -s * 1.86, 0), Vector3(s, s, s) * 0.20, DULL)


## A mountain larch the snow has bent, leaning back in at its top.
func h_larch(o: Vector3, lean: float, high: float) -> PackedVector3Array:
	var zzt := Time.get_ticks_usec()
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_larch:275")
	var rs := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_larch:276")
	for i in 9:
		var t := float(i) / 8.0
		pts.append(o + Vector3(lean * (-0.55 * sin(PI * minf(t * 1.6, 1.0)) + 1.9 * t * t), high * t - (0.15 if i == 0 else 0.0), 0.12 * sin(t * 6.0)))
		rs.append(lerpf(0.25, 0.03, t) * (1.35 if i == 0 else 1.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_larch:280")
	limb(pts, rs, "bark", 8, 0.3, 0.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_larch:281")
	for i in 50:
		var t2 := lerpf(0.47, 0.98, float(i) / 49.0)
		var from := along(pts, t2)
		var a := GOLDEN * float(i)
		var l := lerpf(1.95, 0.30, (t2 - 0.47) / 0.51) * rr(0.8, 1.15)
		var to := from + Vector3(cos(a) * l, -0.10 * l, sin(a) * l)
		bough(from, to, 0.035, 0.010, "bark", 3, -0.05, 2)
		for k in 9:
			var u := (float(k) + 0.6) / 9.0
			var q := from.lerp(to, u) - Vector3(0, 0.05 * l * sin(PI * u), 0)
			var side := 1.0 if posmod(k, 2) == 0 else -1.0
			leaf(q, Vector3(cos(a + side * 0.9), -0.55, sin(a + side * 0.9)), 0.58 * (1.15 - 0.5 * u), 0.26, Vector3(cos(a) * 0.3, 1, sin(a) * 0.3), col("moss", r(), 0.75), col("moss", r(), 1.2), 0.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_larch:293")
	_solid(o + Vector3(0, 1.5, 0), Vector3(0.5, 3.0, 0.5))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_larch:294")
	return pts


## Where the ledges of the stair lie: [middle x, height, half length].
func h_ledge(k: int) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return Vector3((-1.0 if posmod(k, 2) == 0 else 1.0) * (2.7 - 0.20 * float(k)) + 0.4 + 0.5 * sin(float(k) * 2.3), 0.95 + 1.04 * float(k), 2.35 - 0.11 * float(k) + 0.3 * sin(float(k) * 1.7))


func h_cliff(x: float, y: float) -> float:
	var zzt := Time.get_ticks_usec()
	var k := VoxelVolume.hash3(int(floorf(x * 0.75 + 40.0)), 3, sd)                   # buttress beside gully
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_cliff:304")
	var q := VoxelVolume.hash3(int(floorf(x * 1.6 + 40.0)), int(floorf(y * 0.7 + x * 0.2)), sd)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_cliff:305")
	return -3.0 - y * 0.15 - 0.03 * x * x + (k - 0.5) * 1.1 * (0.35 + 0.65 * smoothstep(2.0, 5.0, absf(x - 0.4))) + (q - 0.5) * 0.45


## The cliff's edge against the sky: towers, notches and shoulders.
func h_crest(x: float) -> float:
	var zzt := Time.get_ticks_usec()
	const E := [-8.2, 0.0, -7.5, 3.4, -6.1, 4.5, -5.5, 6.9, -4.0, 7.4, -3.4, 9.7, -2.0, 10.9, -0.9, 10.2, 0.6, 9.9, 1.9, 10.5, 2.8, 11.6, 3.7, 9.2, 5.0, 8.4, 5.6, 5.9, 7.2, 5.1, 7.9, 2.9, 9.0, 0.0]
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_crest:311")
	for i in range(0, E.size() - 2, 2):
		if x <= float(E[i + 2]):
			return lerpf(float(E[i + 1]), float(E[i + 3]), clampf((x - float(E[i])) / (float(E[i + 2]) - float(E[i])), 0.0, 1.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_crest:314")
	return 0.0


## Eight ledges in a zigzag up a pale cliff, and the bowl licked smooth at its head.
func _chamois_stair() -> void:
	var zzt := Time.get_ticks_usec()
	var y0 := gy(0, -4.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _chamois_stair:320")
	h_skin(46, 34, func(u: float, w: float) -> Vector3:
		var x := lerpf(-8.1, 9.0, u)
		var h: float = maxf(h_crest(x), 0.05)
		if w > 0.82:                                       # over the top and down behind
			var b := (w - 0.82) / 0.18
			return Vector3(x, y0 + h * (1.0 - b * b) - b * 0.5, h_cliff(x, h) - 2.6 * b)
		var y := h * w / 0.82
		var dish := Vector2((x - 0.5) / 1.75, (y - 9.55) / 1.25).length()      # the bowl, licked out of the rock
		var z := lerpf(h_cliff(x, y), h_cliff(0.5, 9.4) + 0.12, smoothstep(1.7, 1.0, dish)) - 1.25 * maxf(1.0 - dish * dish, 0.0)
		return Vector3(x + 0.12 * sin(y * 3.0), y0 + y - (0.6 if w < 0.01 else 0.0), z),
		func(m: Vector3, nm: Vector3) -> Color:
			var dish := Vector2((m.x - 0.5) / 1.75, (m.y - y0 - 9.55) / 1.25).length()
			if dish < 1.12:
				return h_shade("snow" if dish < 0.9 else "salt", r(), 1.0)
			if nm.y > 0.62:
				return h_shade("grass", r(), 0.9)
			var band := sin(m.y * 2.4 + m.x * 0.35)
			return h_shade("lichen" if band > 0.80 else ("bone" if band < -0.80 else "cream"), r(), 0.95), Vector3(0, 0.25, 1.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _chamois_stair:338")
	for k in 8:
		var g0 := h_ledge(k)
		var rise := 0.10 * (1.0 if posmod(k, 2) == 0 else -1.0)
		var low := PackedVector3Array()
		var mid := PackedVector3Array()
		var hi := PackedVector3Array()
		for s in 12:
			var a := TAU * float(s) / 12.0
			var cx := signf(cos(a)) * pow(absf(cos(a)), 0.6)
			var px := g0.x + cx * g0.z * (1.0 + 0.12 * (VoxelVolume.hash3(s, k + 9, sd) - 0.5))
			var zz := lerpf(h_cliff(g0.x, g0.y), h_cliff(px, g0.y), 0.6) + 0.05 + signf(sin(a)) * pow(absf(sin(a)), 0.6) * 0.62 * (1.0 + 0.55 * (VoxelVolume.hash3(s, k, sd) - 0.5))
			var py := y0 + g0.y + rise * cos(a) * g0.z
			hi.append(Vector3(px, py, zz))
			mid.append(Vector3(px + cos(a) * 0.03, py - 0.08, zz + sin(a) * 0.03))
			low.append(Vector3(g0.x + cx * g0.z * 0.86, py - 0.42 - 0.5 * VoxelVolume.hash3(s, k + 4, sd), h_cliff(px, g0.y - 0.7) - 0.15 + 0.12 * sin(a)))
		h_loft([low, mid, hi], ["cream", "salt"], "grass")
		for i in 16:                                       # turf on the ledge, worn through where the hooves go
			var gx0 := g0.x + rr(-0.85, 0.85) * g0.z
			leaf(Vector3(gx0, y0 + g0.y + rise * (gx0 - g0.x), h_cliff(g0.x, g0.y) + rr(0.0, 0.45)), Vector3(rr(-0.5, 0.5), 1, rr(-0.1, 0.6)), rr(0.16, 0.34), 0.06, Vector3(0, 0.6, 1), col("grass", r(), 0.8), col("grass", r(), 1.25), 0.4)
		if k < 7:                                          # a hoof's step between one ledge and the next
			var g1 := h_ledge(k + 1)
			for t: float in [0.38, 0.62]:
				var e := Vector3(lerpf(g0.x, g1.x, t), lerpf(g0.y, g1.y, t), 0)
				_block(Vector3(e.x, y0 + e.y - 0.05, h_cliff(e.x, e.y) + 0.10), Vector3(0.50, 0.24, 0.50), rr(-0.5, 0.5), "cream", 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _chamois_stair:362")
	for i in 5:                                            # what the swallows built, and the swallows
		var g2 := h_ledge(i + 2)
		var nx := g2.x + rr(-0.9, 0.9)
		h_lump(Vector3(nx, y0 + g2.y - 0.32, h_cliff(g2.x, g2.y) + 0.42), Vector3(0.15, 0.13, 0.14), "mud")
		var b0 := Vector3(rr(-5.0, 5.0), y0 + rr(3.4, 8.4), -2.0 + rr(-0.5, 0.8))
		var d := Vector3(rr(-1, 1), rr(-0.3, 0.3), 0.3).normalized()
		leaf(b0, d, 0.30, 0.09, Vector3.UP, col("blue", 0.1, 0.4), col("white", 0.1), 0.0)
		for s2: float in [-1.0, 1.0]:
			leaf(b0 + d * 0.12, (d.cross(Vector3.UP) * s2 - d * 0.75 + Vector3(0, 0.25, 0)), 0.40, 0.09, Vector3.UP, col("blue", 0.1, 0.35), col("blue", 0.9, 0.5), 0.0)
	# the oath, and its seal
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _chamois_stair:372")
	var st := on(2.7, -1.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _chamois_stair:373")
	h_rock(st, [[-0.2, 0.75, 0.34, 0, 0], [0.9, 0.72, 0.30, 0, -0.04], [1.55, 0.50, 0.22, 0.03, -0.08]], 9, 0.10, ["cream"], "lichen")
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _chamois_stair:374")
	var up := Vector3(0, 1, -0.05).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _chamois_stair:375")
	h_cut("NOT", st + Vector3(-0.42, 0.98, 0.32), Vector3.RIGHT, up, 0.26, "dark", 0.035)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _chamois_stair:376")
	h_cut("HERE", st + Vector3(-0.44, 0.66, 0.335), Vector3.RIGHT, up, 0.22, "dark", 0.03)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _chamois_stair:377")
	for s3: float in [-1.0, 1.0]:
		h_stroke(st + Vector3(0.06 * s3, 0.28, 0.35), st + Vector3(0.035 * s3, 0.50, 0.345), 0.085, Vector3(0, 0, 1), "dark", 1.0, false, 0.03)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _chamois_stair:379")
	_solid(st + Vector3(0, 0.7, 0), Vector3(1.4, 1.5, 0.6))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _chamois_stair:380")
	for i in 9:
		var x3 := lerpf(-7.5, 8.2, float(i) / 8.0)
		_solid(Vector3(x3, y0 + 1.5, h_cliff(x3, 0.5) - 1.2), Vector3(2.0, 3.6, 2.4))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _chamois_stair:383")
	for i in 9:
		var z4 := rr(-2.6, -1.4)
		var x4 := rr(2.2, 7.5) * (1.0 if posmod(i, 2) == 0 else -1.0)
		var s4 := rr(0.2, 0.5)
		_stone(on(x4, z4 - 0.6, s4 * 0.3), Vector3(s4 * 1.2, s4 * 0.8, s4), 0.2, s4 > 0.35, "cream")
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _chamois_stair:388")
	tufts(0, -1.5, 8.0, 1.6, 70, "grass", 0.26)


## The hermit's cell on its rock, weed to the tide's clean line, and the stones one walks when the sea allows.
func _tide_chapel() -> void:
	var zzt := Time.get_ticks_usec()
	var y := h_pond(0, -8.4, 11.2, 7.8, "sand", 0.06, 1.0, 0.25)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:394")
	for i in 34:                                           # turquoise where the sand lies near
		var a := r() * TAU
		var d := rr(0.42, 0.95)
		var o := Vector3(cos(a) * 10.4 * d, y + 0.012, -8.4 + sin(a) * 7.1 * d)
		var s := rr(0.5, 1.5)
		var ring := h_ring(o, s * 1.6, s * 0.55, 9, 0.25, r())
		for k in 9:
			h_face(ring[k], ring[posmod(k + 1, 9)], o, Vector3.UP, h_shade("turquoise", r(), 0.95))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:402")
	var c0 := Vector3(0, y, -8.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:403")
	h_rock(c0, [[-0.4, 4.3, 3.5, 0, 0], [0.30, 3.8, 3.1, 0, 0], [0.62, 2.9, 2.5, 0, 0.1], [0.95, 2.35, 2.15, 0, 0]], 15, 0.22, ["jungle", "dark", "cinder"], "dark")
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:404")
	for i in 30:                                           # foam about its foot
		var a2 := TAU * float(i) / 30.0
		leaf(c0 + Vector3(cos(a2) * rr(3.9, 4.6), 0.03, sin(a2) * rr(3.2, 3.8)), Vector3(-sin(a2), 0.05, cos(a2)), rr(0.5, 1.0), 0.16, Vector3.UP, col("snow", r()), col("snow", r()), 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:407")
	var fy := y + 0.93
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:408")
	var cz := -8.7
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:409")
	for course in 9:                                       # the wall, stone by stone; the tide has drawn its line
		var hy := 0.27 * float(course)
		var weed := course < 4
		for i in 15:
			var a3 := TAU * (float(i) + 0.5 * float(posmod(course, 2))) / 15.0
			var off := absf(angle_difference(a3, PI * 0.5))
			if off < 0.34 and course < 7:
				continue
			_block(Vector3(cos(a3) * 1.5, fy + hy + 0.135, cz + sin(a3) * 1.5), Vector3(0.38, 0.285, 0.68), -a3, "jungle" if weed else "chalk", 0.35 if weed else 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:418")
	for q: Array in [[2.43, 1.52, 2.86, 1.24], [2.86, 1.24, 3.26, 0.90], [3.26, 0.90, 3.56, 0.52], [3.56, 0.52, 3.76, 0.20]]:
		lathe(Vector3(0, fy, cz), PackedVector2Array([Vector2(float(q[1]) + 0.10, float(q[0])), Vector2(float(q[1]) + 0.07, float(q[0]) + 0.10), Vector2(float(q[3]) + 0.05, float(q[2]) + 0.02)]), "chalk", 13)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:420")
	lathe(Vector3(0, fy, cz), PackedVector2Array([Vector2(1.38, 0.0), Vector2(1.38, 2.5)]), "cinder", 10, STONE, false, 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:421")
	_block(Vector3(0, fy + 1.98, cz + 1.52), Vector3(1.35, 0.26, 0.55), 0.0, "chalk", 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:422")
	for s2: float in [-1.0, 1.0]:
		_block(Vector3(0.58 * s2, fy + 0.93, cz + 1.44), Vector3(0.24, 1.86, 0.45), 0.0, "chalk", 0.0)
		_block(Vector3(0.58 * s2, fy + 0.53, cz + 1.47), Vector3(0.27, 1.08, 0.47), 0.0, "jungle", 0.4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:425")
	box(Vector3(0, fy + 0.8, cz + 0.9), Vector3(0.95, 1.7, 0.05), "cinder", 0, 0, 0, 0.7)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:426")
	for i in 30:                                           # the curtain of weed from the lintel
		var x := lerpf(-0.46, 0.46, r())
		leaf(Vector3(x, fy + 1.90, cz + 1.66 + rr(-0.05, 0.12)), Vector3(rr(-0.08, 0.08), -1, 0.05), (0.35 + 0.75 * absf(x) * 2.0) * rr(0.8, 1.2), 0.09, Vector3(0, 0.3, 1), col("moss", r(), 0.6), col("jungle", r(), 1.2), 0.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:429")
	light(Vector3(0.0, fy + 0.62, cz + 1.05), 0.045)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:430")
	limb(PackedVector3Array([Vector3(0, fy, cz + 1.05), Vector3(0, fy + 0.55, cz + 1.05)]), PackedFloat32Array([0.09, 0.05]), "linen", 6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:431")
	box(Vector3(0, fy + 4.15, cz), Vector3(0.10, 0.95, 0.10), "verdigris")
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:432")
	box(Vector3(0, fy + 4.30, cz), Vector3(0.58, 0.10, 0.10), "verdigris")
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:433")
	for q2: Vector3 in [Vector3(0, 4.66, 0), Vector3(0.32, 4.30, 0), Vector3(-0.32, 4.30, 0)]:
		gem(Vector3(q2.x, fy + q2.y, cz), 0.085, 0.09, YELLOW, false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:435")
	_solid(Vector3(0, fy + 1.4, cz), Vector3(3.0, 4.4, 3.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:436")
	for i in 9:                                            # the way over
		var t := float(i) / 8.0
		var o2 := Vector3(0.42 * sin(t * 5.0), y + 0.07 + 0.09 * t, lerpf(-1.1, -5.1, t))
		h_rock(o2, [[-0.35, 0.50, 0.33, 0, 0], [0.02, 0.44, 0.29, 0, 0], [0.09, 0.36, 0.23, 0, 0]], 8, 0.22, ["jungle", "stone"], "lichen")
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:440")
	for k in 3:
		_block(Vector3(0, y + 0.25 + 0.24 * float(k), -5.5 - 0.42 * float(k)), Vector3(1.25 - 0.1 * float(k), 0.3, 0.55), rr(-0.08, 0.08), "stone", 0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tide_chapel:442")
	for i in 8:
		var a4 := 0.45 + 0.75 * float(i)
		var s4 := rr(0.35, 0.95)
		if absf(cos(a4) * 9.0) < 1.8 and sin(a4) > 0.0:
			continue
		var o4 := Vector3(cos(a4) * rr(7.0, 9.5), y, -8.4 + sin(a4) * 5.6)
		h_rock(o4, [[-0.3, s4 * 1.3, s4, 0, 0], [s4 * 0.30, s4 * 1.05, s4 * 0.8, 0, 0], [s4 * 0.85, s4 * 0.62, s4 * 0.45, s4 * 0.2, 0], [s4 * 1.25, s4 * 0.18, s4 * 0.14, s4 * 0.38, 0]], 7, 0.5, ["jungle", "dark", "cinder"], "dark")


## A small bird in a black coat, looking at you.
func h_puffin(o: Vector3, yaw: float, s: float, low := false) -> void:
	var zzt := Time.get_ticks_usec()
	_put(o, yaw, func() -> void:
		var nod := rr(-0.02, 0.03)
		var rings: Array = [h_ring(Vector3(0, 0.03, 0), 0.10, 0.10, 6, 0.0, PI / 6.0), h_ring(Vector3(0, 0.15, 0.015), 0.145, 0.145, 6, 0.0, PI / 6.0), h_ring(Vector3(0, 0.29, 0.0), 0.080, 0.078, 6, 0.0, PI / 6.0),
			h_ring(Vector3(0, 0.36, 0.015 + nod), 0.096, 0.095, 6, 0.0, PI / 6.0), h_ring(Vector3(0, 0.435, 0.01 + nod), 0.045, 0.045, 6, 0.0, PI / 6.0)]
		for i in 4:
			if low and i == 0:
				continue
			for k in 6:                                        # white shirt and white cheeks; the rest is the coat
				var a: Vector3 = (rings[i] as PackedVector3Array)[k] * s
				var b: Vector3 = (rings[i] as PackedVector3Array)[posmod(k + 1, 6)] * s
				var d: Vector3 = (rings[i + 1] as PackedVector3Array)[posmod(k + 1, 6)] * s
				var e: Vector3 = (rings[i + 1] as PackedVector3Array)[k] * s
				var out := (a + b) * 0.5 * Vector3(1, 0, 1)
				var shirt := (k == 1 and i < 2) or (i == 2 and k < 3)
				var cc := h_shade("featherwhite" if shirt else "tar", 0.4)
				h_face(a, b, d, out, cc)
				h_face(a, d, e, out, cc)
		var tip := Vector3(0, 0.325, 0.225 + nod) * s
		var bk: Array[Vector3] = [Vector3(0, 0.405, 0.085 + nod) * s, Vector3(0.036, 0.35, 0.085 + nod) * s, Vector3(0, 0.30, 0.080 + nod) * s, Vector3(-0.036, 0.35, 0.085 + nod) * s]
		for k in 4:
			h_face(bk[k], bk[posmod(k + 1, 4)], tip, (bk[k] + bk[posmod(k + 1, 4)]) * 0.5 - Vector3(0, 0.355, 0.07) * s, col("orange" if k < 3 else "beak", r(), 1.1))
		h_face((rings[4] as PackedVector3Array)[0] * s, (rings[4] as PackedVector3Array)[2] * s, (rings[4] as PackedVector3Array)[4] * s, Vector3.UP, h_shade("tar", 0.4))
		if not low:
			for q: float in [-1.0, 1.0]:
				h_face(Vector3(0.05 * q, 0.03, 0.02) * s, Vector3(0.01 * q, 0.012, 0.14) * s, Vector3(0.10 * q, 0.012, 0.13) * s, Vector3.UP, col("orange", 0.2)))


## The turf of the stack at (x, z): it climbs away from him, bench over bench.
func h_stack(x: float, z: float) -> float:
	var zzt := Time.get_ticks_usec()
	var t := clampf((-3.0 - z) / 8.0, 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_stack:483")
	return 0.95 + 3.1 * t + 0.16 * sin(t * 24.0) - 0.026 * x * x + 0.10 * sin(x * 1.7 + z)


## A session of puffins on the green head of a sea stack, every beak turned towards the one who is late.
func _puffin_parliament() -> void:
	var zzt := Time.get_ticks_usec()
	var y := h_pond(0, -7.2, 11.4, 7.0, "silt", 0.06, 0.8, 0.25)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _puffin_parliament:489")
	var ce := Vector3(0, 0, -7.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _puffin_parliament:490")
	h_skin(38, 11, func(u: float, w: float) -> Vector3:
		var a := TAU * u
		var bump := 1.0 + 0.09 * sin(a * 3.0 + 1.0) + 0.05 * sin(a * 7.0)
		if w < 0.70:
			var d := w / 0.70 * bump
			var px := cos(a) * 7.4 * d
			var pz := ce.z + sin(a) * 4.8 * d
			return Vector3(px, y + h_stack(px, pz), pz)
		var t := (w - 0.70) / 0.30
		var jag := 1.0 + 0.10 * (VoxelVolume.hash3(int(u * 38.0), int(w * 11.0), sd) - 0.5)
		var ex := cos(a) * 7.4 * bump
		var ez := ce.z + sin(a) * 4.8 * bump
		return Vector3(ex * (1.0 + 0.09 * t) * jag, y + lerpf(h_stack(ex, ez) - 0.15, -0.3, t), ce.z + (ez - ce.z) * (1.0 + 0.12 * t) * jag),
		func(m: Vector3, nm: Vector3) -> Color:
			if nm.y > 0.74:
				return h_shade("grass", r(), 0.95)
			var streak := VoxelVolume.hash3(int(floorf((m.x + 20.0) * 2.0)), 5, sd)
			return h_shade("chalk" if streak > 0.80 else ("dark" if m.y - y < 0.5 or streak < 0.4 else "stone"), r(), 0.9), Vector3(0, 1, 0.3))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _puffin_parliament:508")
	for i in 34:
		var a2 := TAU * float(i) / 34.0
		leaf(Vector3(cos(a2) * rr(8.2, 9.3), y + 0.03, ce.z + sin(a2) * rr(5.4, 6.2)), Vector3(-sin(a2), 0.04, cos(a2)), rr(0.8, 1.5), 0.26, Vector3.UP, col("snow", r()), col("ice", r(), 1.1), 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _puffin_parliament:511")
	const BIRDS := 190
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _puffin_parliament:512")
	for i in BIRDS:
		var d2 := sqrt((float(i) + 0.8) / float(BIRDS)) * 0.93
		var a3 := GOLDEN * float(i)
		var x := cos(a3) * 7.1 * d2 + rr(-0.12, 0.12)
		var z := ce.z + sin(a3) * 4.5 * d2 + rr(-0.12, 0.12)
		var o := Vector3(x, y + h_stack(x, z) - 0.02, z)
		var yaw := atan2(-x, 1.6 - z) + rr(-0.16, 0.16)
		if posmod(i, 5) == 2:                              # a burrow, and who lives there
			_put(o, yaw, func() -> void:
				for k in 8:
					var b0 := PI * float(k) / 8.0
					var b1 := PI * float(k + 1) / 8.0
					var p0 := Vector3(cos(b0) * 0.24, 0.02 + sin(b0) * 0.24, 0.14)
					var p1 := Vector3(cos(b1) * 0.24, 0.02 + sin(b1) * 0.24, 0.14)
					h_face(p0, p1, Vector3(0, 0, 0.14), Vector3(0, 0.3, 1), h_shade("cinder", 0.9, 0.5))
					var q0 := Vector3(cos(b0) * 0.38, sin(b0) * 0.34, 0.02)
					var q1 := Vector3(cos(b1) * 0.38, sin(b1) * 0.34, 0.02)
					quad(p0, p1, q1, q0, Vector3(0, 1, 0.5).normalized(), h_shade("earth", r()))
				h_lump(Vector3(0, 0.0, 0.36), Vector3(0.24, 0.06, 0.20), "earth", 0.4, 1.1))
			o += Vector3(cos(yaw) * 0.42, 0, -sin(yaw) * 0.42)
		h_puffin(o, yaw, rr(1.05, 1.35), posmod(i, 9) == 4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _puffin_parliament:533")
	var sy := Vector3(0.3, y + h_stack(0.3, -10.2), -10.2)      # the one who has the word
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _puffin_parliament:534")
	h_rock(sy, [[-0.3, 0.62, 0.5, 0, 0], [0.45, 0.5, 0.42, 0, 0], [0.62, 0.36, 0.3, 0, 0]], 8, 0.2, ["stone"], "chalk")
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _puffin_parliament:535")
	h_puffin(sy + Vector3(0, 0.60, 0), 0.0, 1.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _puffin_parliament:536")
	for i in 26:
		var a4 := GOLDEN * float(i) + 0.8
		var d4 := rr(0.82, 0.97)
		var x4 := cos(a4) * 7.3 * d4
		var z4 := ce.z + sin(a4) * 4.7 * d4
		h_thrift(Vector3(x4, y + h_stack(x4, z4) - 0.03, z4), rr(0.24, 0.42), 8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _puffin_parliament:542")
	for i in 5:
		_solid(Vector3(-5.2 + 2.6 * float(i), y + 1.2, ce.z), Vector3(2.6, 3.4, 7.4 if i > 0 and i < 4 else 4.4))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _puffin_parliament:544")
	for q: Vector3 in [Vector3(-3.4, 0, -0.9), Vector3(3.0, 0, -0.7), Vector3(4.3, 0, -1.4)]:
		h_rock(Vector3(q.x, gy(q.x, q.z), q.z), [[-0.3, 0.7, 0.5, 0, 0], [0.35, 0.55, 0.4, 0, 0], [0.55, 0.3, 0.25, 0, 0]], 7, 0.25, ["dark"], "stone")
		h_puffin(Vector3(q.x, gy(q.x, q.z) + 0.54, q.z), atan2(-q.x, 1.8 - q.z), 1.3)


# ------------------------------------------------------------------ ashlands, badlands

## One bare print: heel, waist, ball and five toes, sunk, with its far wall lit and the ash it pushed up about it.
func h_foot(o: Vector3, yaw: float, l: float, side: float, deep: float) -> void:
	var zzt := Time.get_ticks_usec()
	_put(o, yaw, func() -> void:
		var sole: Array[Vector3] = []
		for q: Vector2 in [Vector2(0.0, -0.50), Vector2(0.15, -0.44), Vector2(0.17, -0.28), Vector2(0.13, -0.05), Vector2(0.20, 0.14), Vector2(0.21, 0.27), Vector2(0.08, 0.34), Vector2(-0.12, 0.29), Vector2(-0.19, 0.16), Vector2(-0.10, -0.08), Vector2(-0.14, -0.30), Vector2(-0.13, -0.44)]:
			sole.append(Vector3(q.x * l * side, 0.0, -q.y * l))
		for k in sole.size():
			var a := sole[k]
			var b := sole[posmod(k + 1, sole.size())]
			h_face(a, b, Vector3(0, 0, 0.02 * l), Vector3.UP, h_shade("ash", r() * 0.3 + 0.5, 0.85 - deep * 4.0))
			var ao := a * 0.80
			var bo := b * 0.80
			var up := Vector3(0, 0.004, 0)
			quad(ao + up, bo + up, b * 0.62 + up, a * 0.62 + up, Vector3.UP, h_shade("cinder", 0.5, 1.0 + 0.6 * float(a.x < 0.0)))
			# the lip: high outside, falling in and out
			var rim := Vector3(0, 0.02 + deep * 0.5, 0)
			quad(a, b, b * 1.14 + rim, a * 1.14 + rim, Vector3(-a.x, 0.12, -a.z).normalized(), h_shade("lichen", r(), 0.95))
			quad(a * 1.14 + rim, b * 1.14 + rim, b * (1.35 + deep * 4.0), a * (1.35 + deep * 4.0), Vector3(a.x, 0.35, a.z).normalized(), h_shade("lichen", r(), 1.1))
		for k in 5:
			var t := float(k) / 4.0
			var w := (0.056 if k == 0 else 0.034 - 0.006 * t) * l
			var c0 := Vector3((-0.15 if k == 0 else lerpf(-0.045, 0.21, (t - 0.25) / 0.75)) * l * side, 0.030, -(lerpf(0.60, 0.47, t * t)) * l)
			var ring := h_ring(c0, w, w * 1.25, 6)
			for s in 6:
				h_face(ring[s], ring[posmod(s + 1, 6)], c0, Vector3.UP, h_shade("cinder", 0.5, 1.5)))


## Two walk over the grey sheet; half way one of them is carried.
func _glass_footprints() -> void:
	var zzt := Time.get_ticks_usec()
	patch(0, -3.0, 11.0, 11.0, "cinder", 0.02, 5, 34, 0.12)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _glass_footprints:581")
	var z0 := 4.6
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _glass_footprints:582")
	var z1 := -10.6
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _glass_footprints:583")
	h_skin(9, 22, func(u: float, w: float) -> Vector3:     # the sheet of tuff, broken along its edges
		var z := lerpf(z0, z1, w)
		var half := 2.9 + 0.5 * sin(z * 0.9) + 0.45 * (VoxelVolume.hash3(int(w * 22.0), 1 if u < 0.5 else 2, sd) - 0.5)
		var x := lerpf(-half, half, u)
		var edge := u < 0.01 or u > 0.99 or w < 0.01 or w > 0.99
		return on(x, z, -0.05 if edge else 0.10),
		func(_m: Vector3, nm: Vector3) -> Color: return h_shade("lichen" if nm.y > 0.9 else "stone", 0.35 + 0.3 * r(), 1.05), Vector3.UP)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _glass_footprints:590")
	for i in 17:                                           # the large one, on and out of sight
		var t := float(i) / 16.0
		var side := 1.0 if posmod(i, 2) == 0 else -1.0
		var z := lerpf(3.7, -9.6, t)
		var x := -0.45 + 0.40 * sin(z * 0.35) + 0.24 * side
		h_foot(on(x, z, 0.112), 0.08 * side + 0.12 * cos(z * 0.35), 0.62, side, 0.015 if t < 0.5 else 0.055)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _glass_footprints:596")
	for i in 11:                                           # the small one, as far as here
		var side2 := 1.0 if posmod(i, 2) == 0 else -1.0
		var z2 := lerpf(3.4, -2.7, float(i) / 10.0)
		h_foot(on(0.62 + 0.36 * sin(z2 * 0.35) + 0.13 * side2, z2, 0.112), 0.06 * side2, 0.36, side2, 0.005)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _glass_footprints:600")
	for i in 14:                                           # plates heaved up along the edge
		var s := 1.0 if posmod(i, 2) == 0 else -1.0
		var z3 := lerpf(3.4, -10.4, float(i) / 13.0)
		var o := on(s * (3.3 + rr(0.0, 0.5)), z3, 0.12)
		var b := Basis(Vector3.UP, r() * TAU) * Basis(Vector3.RIGHT, rr(0.25, 0.7))
		var q := rr(0.5, 0.95)
		h_loft(h_tilted([h_ring(Vector3(0, -0.08, 0), q, q * 0.7, 6, 0.25, 0.0, i), h_ring(Vector3(0, 0.08, 0), q, q * 0.7, 6, 0.25, 0.0, i)], o, b), ["stone"], "lichen")
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _glass_footprints:607")
	for i in 22:                                           # cinders, higher behind: the edge of the flow that buried the rest
		var a := lerpf(-0.35, PI + 0.35, float(i) / 21.0)
		var back := sin(clampf(a, 0.0, PI))
		var o2 := on(cos(a) * rr(6.2, 8.6), -4.6 - sin(a) * rr(7.2, 8.4))
		var h := 0.45 + 2.3 * back * back * rr(0.55, 1.1)
		var w2 := rr(0.8, 1.5)
		h_rock(o2, [[-0.3, w2 * 1.35, w2 * 1.2, 0, 0], [h * 0.45, w2, w2 * 0.8, 0.1, 0.1], [h * 0.8, w2 * 0.55, w2 * 0.5, 0.15, 0.3], [h, w2 * 0.12, w2 * 0.12, 0.2, 0.45]], 7, 0.42, ["cinder", "tar", "cinder"], "ash")
		if h > 0.9:
			_solid(o2 + Vector3(0, h * 0.4, 0), Vector3(w2 * 1.7, h * 0.9, w2 * 1.5))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _glass_footprints:616")
	for i in 26:
		var a3 := r() * TAU
		var x3 := cos(a3) * rr(4.6, 9.5)
		if absf(x3) > 3.9:
			h_lump(on(x3, -3.0 + sin(a3) * 8.0, 0.05), Vector3(rr(0.1, 0.3), rr(0.08, 0.2), rr(0.1, 0.3)), "cinder", 0.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _glass_footprints:621")
	_tree(on(6.4, -7.0), "charred_snag", 0.75)


## An aster of sulphur: two rounds of crystal blades about a heart.
func h_aster(o: Vector3, s: float, role: String, tip: String, lit := false) -> void:
	var zzt := Time.get_ticks_usec()
	for k in 13:
		var a := TAU * float(k) / 13.0
		var inner := posmod(k, 2) == 0
		leaf(o, Vector3(cos(a), 1.5 if inner else 0.35, sin(a)), s * (0.75 if inner else 1.0), s * 0.30, Vector3(0, 1, 0.2), col(role, r(), 0.8), col(tip, r(), 1.1), 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_aster:630")
	gem(o + Vector3(0, s * 0.22, 0), s * 0.20, s * 0.22, "ember" if lit else "orange", lit)


## Late flowers: chimneys, asters and corals of sulphur in a warm black hollow, and the one pot he made.
func _sulphur_garden() -> void:
	var zzt := Time.get_ticks_usec()
	h_skin(44, 13, func(u: float, w: float) -> Vector3:
		var a := TAU * u
		var d := lerpf(0.0, 10.6, pow(w, 0.8))
		var gap := smoothstep(0.55, 0.90, sin(a))          # open towards him
		var wall := smoothstep(5.8, 8.2, d) * (1.0 - smoothstep(8.4, 10.4, d))
		var x := cos(a) * d
		var z := -3.2 + sin(a) * d * 0.86
		return on(x, z, 0.05 + 1.55 * wall * (1.0 - gap) * (0.75 + 0.5 * VoxelVolume.hash3(int(u * 44.0), int(w * 13.0), sd)) - (0.2 if w > 0.99 else 0.0)),
		func(m: Vector3, nm: Vector3) -> Color:
			if Vector2(m.x, m.z + 3.2).length() < 2.4:
				return h_shade("cinder", 0.4, 0.9)
			var warm := nm.y > 0.93 and absf(sin(m.x * 1.1 + 2.0 * sin(m.z * 0.7))) < 0.10
			return h_shade("ochre" if warm else ("cinder" if r() < 0.7 else "ash"), r(), 0.9), Vector3.UP)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _sulphur_garden:648")
	var n_ch := 0
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _sulphur_garden:649")
	for i in 90:
		if n_ch >= 30:
			break
		var a2 := GOLDEN * float(i) + 0.4
		var d2 := 1.5 + 5.2 * sqrt(float(i) / 52.0)
		var x2 := cos(a2) * d2
		var z2 := -3.2 + sin(a2) * d2 * 0.8
		if (absf(x2) < 1.25 and z2 > -2.0) or z2 > 0.6 or Vector2(x2 - 1.45, z2 + 0.5).length() < 2.0:
			continue
		n_ch += 1
		var h := (0.45 + 1.9 * pow(r(), 1.8)) * (0.75 + 0.45 * clampf(-z2 / 6.0, 0.0, 1.0))
		if n_ch == 3 or n_ch == 8 or n_ch == 15:
			h = 2.5
		var w0 := 0.20 + h * 0.17
		var o := on(x2, z2)
		h_rock(o, [[-0.1, w0 * 1.7, w0 * 1.6, 0, 0], [h * 0.18, w0 * 1.05, w0, 0, 0], [h * 0.50, w0 * 0.70, w0 * 0.68, 0.04, 0], [h * 0.82, w0 * 0.55, w0 * 0.55, 0.02, 0.02], [h, w0 * 0.66, w0 * 0.62, 0, 0.02], [h * 0.95, w0 * 0.36, w0 * 0.36, 0, 0.02]],
			9, 0.34, ["ochre", "sulphur", "sulphur", BRIGHT, "sulphur"], "")
		var th := h_ring(o + Vector3(0, h * 0.90, 0.02), w0 * 0.40, w0 * 0.40, 7)
		for k in 7:
			h_face(th[k], th[posmod(k + 1, 7)], h_mid(th) - Vector3(0, 0.02, 0), Vector3.UP, h_shade("ember", r()), STONE, true)
		for k in 5:                                        # fire looks over the brim
			var e0 := TAU * float(k) / 5.0 + r()
			gem(o + Vector3(cos(e0) * w0 * 0.44, h * 0.985, 0.02 + sin(e0) * w0 * 0.44), 0.05 + w0 * 0.10, 0.07 + w0 * 0.12, "ember", true)
		for k in 10:                                       # crystals grown out of its sides
			var b := GOLDEN * float(k)
			var t := rr(0.08, 0.95)
			var u := Vector3(cos(b), rr(0.1, 0.9), sin(b))
			var rad := w0 * lerpf(1.1, 0.55, t)
			leaf(o + Vector3(cos(b) * rad, h * t, sin(b) * rad), u, rr(0.10, 0.24) + w0 * 0.3, 0.09, Vector3(cos(b), 0.6, sin(b)), col("sulphur", r(), 0.9), col("orange" if posmod(k, 3) == 0 else "sulphur", r(), 1.15), 0.0)
		if h > 0.9:
			_solid(o + Vector3(0, h * 0.5, 0), Vector3(w0 * 1.6, h, w0 * 1.6))
			h_steam(o + Vector3(0, h, 0), 1.3 + h * 0.5, 0.30, "chalk", 9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _sulphur_garden:681")
	for i in 38:
		var a3 := GOLDEN * float(i) + 1.9
		var d3 := 1.0 + 6.0 * sqrt((float(i) + 0.5) / 38.0)
		var x3 := cos(a3) * d3
		var z3 := -3.0 + sin(a3) * d3 * 0.85
		if (absf(x3) < 0.75 and z3 > -1.4) or Vector2(x3 - 1.45, z3).length() < 1.1:
			continue
		if posmod(i, 4) == 3:                              # a coral: forked fingers with bright ends
			for k in 7:
				var b2 := TAU * float(k) / 7.0 + r()
				var o3 := on(x3, z3, 0.05)
				var m := o3 + Vector3(cos(b2) * 0.18, rr(0.18, 0.30), sin(b2) * 0.18)
				bough(o3, m, 0.055, 0.045, "orange", 4, 0.0, 1)
				for f: float in [-0.5, 0.5]:
					var e := m + Vector3(cos(b2 + f) * 0.14, rr(0.14, 0.24), sin(b2 + f) * 0.14)
					bough(m, e, 0.042, 0.035, "orange", 4, 0.0, 1)
					gem(e, 0.055, 0.06, "sulphur", false)
		else:
			h_aster(on(x3, z3, 0.05), rr(0.38, 0.80), "sulphur" if posmod(i, 3) != 0 else "orange", "sulphur" if posmod(i, 2) == 0 else BRIGHT, posmod(i, 6) == 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _sulphur_garden:700")
	var pot := on(1.45, -0.1, -0.16)                      # the potter's own, to its shoulders in ash
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _sulphur_garden:701")
	var pr: Array = []
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _sulphur_garden:702")
	for q: Array in [[0.0, 0.26], [0.22, 0.40], [0.40, 0.36], [0.52, 0.20], [0.60, 0.21], [0.66, 0.27]]:
		pr.append(h_ring(Vector3(0, float(q[0]), 0), float(q[1]), float(q[1]), 14))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _sulphur_garden:704")
	h_loft(h_tilted(pr, pot, Basis(Vector3.BACK, -0.28)), ["tile", "tile", "cream", "tile", "tile"], "char")
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _sulphur_garden:705")
	h_aster(pot + Vector3(0.17, 0.62, 0), 0.34, "sulphur", "orange", true)


## A head of clay on its thin neck, hat and all, bent towards `to`.
func h_head(o: Vector3, high: float, yaw: float, salt: int) -> void:
	var zzt := Time.get_ticks_usec()
	_put(o, yaw, func() -> void:
		var wide := high * 0.165
		var rows: Array = []
		var prof: Array = [[-0.05, 1.65], [0.10, 1.22], [0.22, 0.80], [0.34, 0.56], [0.46, 0.43], [0.56, 0.38], [0.62, 0.56], [0.68, 0.96], [0.75, 1.10], [0.82, 1.08], [0.89, 0.90]]
		for i in prof.size():
			var t := float(prof[i][0])
			var bend := 0.30 * high * pow(maxf(t, 0.0), 2.1)
			var chin := (0.10 if i == 7 else (0.16 if i == 9 else 0.0)) * wide
			rows.append([t * high, float(prof[i][1]) * wide, float(prof[i][1]) * wide * 1.05, 0.0, bend + chin])
		h_rock(Vector3.ZERO, rows, 11, 0.13, [["clayrose", "cream", "claygreen", "clayrose", "cream", "clay", "cream", "clayrose", "claygreen", "cream"], ["clay", "clayrose", "cream", "claygreen", "cream", "clayrose", "claygreen", "cream", "clayrose", "clay"]][posmod(salt, 2)], "clay")
		var hb := 0.30 * high * pow(0.94, 2.1)
		h_rock(Vector3(0, high * 0.885, hb), [[0.0, wide * 1.25, wide * 1.3, 0, 0.12], [high * 0.035, wide * 1.42, wide * 1.45, 0, 0.18], [high * 0.075, wide * 1.0, wide * 1.0, 0, 0.1], [high * 0.10, wide * 0.5, wide * 0.5, 0.1, 0]], 9, 0.22, ["dark", "rust"], "rust")
		# what the rain has made of the side it turns
		var fz := 0.30 * high * pow(0.79, 2.1) + wide * 1.04
		var ey := high * 0.795
		for s: float in [-1.0, 1.0]:
			var c0 := Vector3(0.42 * wide * s, ey, fz - 0.02 * wide)
			var ring := PackedVector3Array()
			for k in 6:
				ring.append(c0 + Vector3(cos(TAU * float(k) / 6.0) * wide * 0.23, sin(TAU * float(k) / 6.0) * wide * 0.16, 0.05 * wide))
			for k in 6:
				h_face(ring[k], ring[posmod(k + 1, 6)], c0 - Vector3(0, 0, 0.02), Vector3(0, 0, 1), h_shade("cinder", 0.4, 1.2))
			h_lump(c0 + Vector3(0, wide * 0.20, 0.02 * wide), Vector3(wide * 0.36, wide * 0.10, wide * 0.18), "clay", 0.2)
		h_loft([h_ring(Vector3(0, high * 0.715, fz + wide * 0.02), wide * 0.20, wide * 0.24, 5, 0.1), h_ring(Vector3(0, high * 0.80, fz - wide * 0.04), wide * 0.08, wide * 0.08, 5)], ["cream"], "cream")
		h_stroke(Vector3(-0.30 * wide, high * 0.688, fz - wide * 0.06), Vector3(0.28 * wide, high * 0.684, fz - wide * 0.06), wide * 0.11, Vector3(0, 0, 1), "cinder"))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_head:735")
	_solid(o + Vector3(0, high * 0.3, 0), Vector3(high * 0.30, high * 0.6, high * 0.30), yaw)


## Eleven heads of striped clay leaning over one bare round of ground.
func _listening_heads() -> void:
	var zzt := Time.get_ticks_usec()
	patch(0, 0, 9.8, 9.8, "clayrose", 0.02, 5, 34, 0.12)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _listening_heads:741")
	patch(0, 0, 2.6, 2.6, "cream", 0.05, 3, 26, 0.03)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _listening_heads:742")
	for i in 11:
		var t := float(i) / 10.0
		var a := lerpf(0.98, TAU - 0.98, t) + PI * 0.5
		var d := 7.0 + (1.1 if posmod(i, 2) == 0 else -0.3) + rr(-0.2, 0.2)
		var o := on(cos(a) * d, sin(a) * d)
		h_head(o, [6.4, 4.4, 5.6, 7.0, 4.8, 6.6, 4.2, 6.9, 5.2, 4.6, 6.0][i], atan2(-o.x, -o.z), i)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _listening_heads:748")
	for i in 23:                                           # every crack in the clay runs there too
		var a2 := TAU * float(i) / 23.0 + rr(-0.08, 0.08)
		var from := rr(7.5, 9.0)
		var last := on(cos(a2) * from, sin(a2) * from, 0.045)
		for k in 6:
			var u := float(k + 1) / 6.0
			var d2 := lerpf(from, 2.55, u)
			var b := a2 + rr(-0.07, 0.07) * (1.0 - u)
			var q := on(cos(b) * d2, sin(b) * d2, 0.045)
			h_stroke(last, q, 0.05 + 0.07 * (1.0 - u), Vector3.UP, "cinder", 1.2)
			last = q
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _listening_heads:759")
	for i in 16:
		var a3 := r() * TAU
		var d3 := rr(8.5, 10.5)
		h_lump(on(cos(a3) * d3, sin(a3) * d3, 0.1), Vector3(rr(0.2, 0.5), rr(0.15, 0.3), rr(0.2, 0.5)), ["clay", "cream", "claygreen"][posmod(i, 3)], 0.4)


# ------------------------------------------------------------------ birch hills, the blight

## A wide old birch: `rad` its girth's half. Its front (+z) is where the knives went.
func h_birch(o: Vector3, rad: float, high: float, lean: float, words: Array) -> void:
	var zzt := Time.get_ticks_usec()
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_birch:770")
	var rs := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_birch:771")
	for i in 9:
		var t := float(i) / 8.0
		pts.append(o + Vector3(lean * t * t + 0.10 * sin(t * 7.0 + o.x) * t, high * t - (0.2 if i == 0 else 0.0), -0.4 * lean * t * t))
		rs.append(rad * lerpf(1.0, 0.24, pow(t, 0.9)) * (1.40 if i == 0 else 1.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_birch:775")
	limb(pts, rs, "white", 12, 0.05, 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_birch:776")
	var skin := func(a: float, y: float) -> Array:         # a place on the bark: the angle from the front, the height
		var t := clampf((y - o.y) / high, 0.0, 0.999)
		var c0 := along(pts, t)
		var q := lerpf(rs[int(t * 8.0)], rs[int(t * 8.0) + 1], t * 8.0 - floorf(t * 8.0)) + 0.012
		return [c0 + Vector3(sin(a) * q, 0, cos(a) * q), Vector3(sin(a), 0, cos(a))]
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_birch:781")
	for k in 26:                                           # the bark's own black marks: lids and bars
		var y := o.y + high * (rr(0.02, 0.10) if k < 5 else rr(0.36, 0.95))
		var a := rr(-1.7, 1.7)
		var w := rr(0.18, 0.45)
		var p0: Array = skin.call(a - w, y)
		var p1: Array = skin.call(a, y - 0.03)
		var p2: Array = skin.call(a + w, y)
		h_stroke(p0[0], p1[0], 0.03, p1[1], "char", 1.0, false, 0.10)
		h_stroke(p1[0], p2[0], 0.10, p1[1], "char", 1.0, false, 0.02)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_birch:790")
	var yy := o.y + 2.12
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_birch:791")
	for word: String in words:
		var size := rr(0.17, 0.25)
		var stretch := rr(1.0, 1.7) if posmod(int(yy * 10.0), 2) == 0 else 1.0       # the old ones have grown wide
		var wide := minf(size * 0.95 * stretch / rad, 1.45 / float(word.trim_suffix("_").length()))
		var a0 := -0.5 * wide * float(word.trim_suffix("_").length()) + rr(-0.12, 0.12)
		for k in word.length():
			if word[k] == "_":                             # he came back, and cut a line under it
				var u0: Array = skin.call(a0, yy - size * 1.18)
				var u1: Array = skin.call(a0 * 0.05, yy - size * 1.22)
				var u2: Array = skin.call(-a0 * 0.95, yy - size * 1.16)
				h_stroke(u0[0], u1[0], 0.035, ((u0[1] as Vector3) + (u1[1] as Vector3)).normalized(), "char")
				h_stroke(u1[0], u2[0], 0.035, ((u2[1] as Vector3) + (u1[1] as Vector3)).normalized(), "char")
				continue
			for q: Array in CUTS.get(word[k], []):
				var g0: Array = skin.call(a0 + (float(k) + float(q[0]) * 0.72) * wide, yy + (float(q[1]) - 1.0) * size)
				var g1: Array = skin.call(a0 + (float(k) + float(q[2]) * 0.72) * wide, yy + (float(q[3]) - 1.0) * size)
				h_stroke(g0[0], g1[0], 0.026 + 0.012 * stretch, ((g0[1] as Vector3) + (g1[1] as Vector3)).normalized(), "char")
		yy -= size * 1.55
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_birch:809")
	for i in 7:                                            # boughs and their gold
		var t2 := lerpf(0.48, 1.0, float(i) / 6.0)
		var from := along(pts, t2)
		var a2 := GOLDEN * float(i) + o.x
		var l := lerpf(1.9, 0.3, float(i) / 6.0)
		var to := from + Vector3(cos(a2) * l, 0.75 * l * 0.7 + 0.2, sin(a2) * l)
		if i < 6:
			bough(from, to, 0.08, 0.02, "white", 5, 0.03, 3)
		var q2 := lerpf(1.35, 0.85, float(i) / 6.0)
		crown(to + Vector3(0, -0.15, 0), Vector3(q2 * rr(0.8, 1.15), q2 * rr(0.65, 1.0), q2), "yolk" if posmod(i, 3) != 0 else BRIGHT, 5.0, 0.37, 0.5, 0.7, 0.8, 1.25)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_birch:819")
	_solid(o + Vector3(0, 1.5, 0), Vector3(rad * 1.7, 3.0, rad * 1.7))


## A cat of one body: "loaf" or curled asleep.
func h_cat(o: Vector3, yaw: float, role: String, stripe: String) -> void:
	var zzt := Time.get_ticks_usec()
	_put(o, yaw, func() -> void:
		var pts := PackedVector3Array()
		var rs := PackedFloat32Array()
		for i in 11:                                       # rump round to shoulder, the back a ring
			var a := lerpf(-0.6, 3.9, float(i) / 10.0)
			pts.append(Vector3(cos(a) * 0.17, 0.10 + 0.02 * sin(PI * float(i) / 10.0), sin(a) * 0.14))
			rs.append(0.095 + 0.03 * sin(PI * float(i) / 10.0))
		for i in 10:                                       # striped band by band
			limb(PackedVector3Array([pts[i], pts[i + 1]]), PackedFloat32Array([rs[i], rs[i + 1]]), stripe if posmod(i, 2) == 1 else role, 8)
		h_lump(pts[0], Vector3(0.10, 0.09, 0.10), role)
		var hd := Vector3(0.02, 0.17, 0.17)
		h_lump(hd, Vector3(0.088, 0.075, 0.08), role, 0.08, 1.05)
		h_lump(hd + Vector3(0, -0.02, 0.065), Vector3(0.04, 0.03, 0.035), "white", 0.05)
		gem(hd + Vector3(0, -0.005, 0.10), 0.012, 0.01, "rose", false)
		for s: float in [-1.0, 1.0]:
			h_loft([h_ring(hd + Vector3(0.05 * s, 0.045, 0), 0.034, 0.02, 4), h_ring(hd + Vector3(0.062 * s, 0.125, 0), 0.003, 0.003, 4)], [stripe], "")
			h_stroke(hd + Vector3(0.022 * s, 0.018, 0.082), hd + Vector3(0.056 * s, 0.022, 0.070), 0.012, Vector3(0.3 * s, 0.2, 1).normalized(), "char")
		limb(PackedVector3Array([pts[0], Vector3(0.24, 0.05, 0.08), Vector3(0.12, 0.045, 0.24), Vector3(-0.08, 0.045, 0.25)]), PackedFloat32Array([0.04, 0.035, 0.032, 0.02]), stripe, 6))


## The square of dry stone that holds: beans, marigolds, one apple tree, and the blight stopped at the wall's foot.
func _last_garden() -> void:
	var zzt := Time.get_ticks_usec()
	h_skin(40, 7, func(u: float, w: float) -> Vector3:     # what the well did to the land, up to the wall's foot
		var a := TAU * u
		var d := lerpf(3.9, 12.5, w)
		return on(cos(a) * d * 1.05, -2.6 + sin(a) * d * 0.92, 0.05 + 0.14 * VoxelVolume.hash3(int(u * 40.0), int(w * 7.0), sd) - (0.25 if w > 0.99 else 0.0)),
		func(_m: Vector3, _nm: Vector3) -> Color: return h_shade("blight" if r() < 0.75 else "ash", r(), 0.85), Vector3.UP)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _last_garden:851")
	h_skin(8, 8, func(u: float, w: float) -> Vector3: return on(lerpf(-4.0, 4.0, u), lerpf(1.4, -6.6, w), 0.07),
		func(m: Vector3, _nm: Vector3) -> Color: return h_shade("lichen" if absf(m.x) < 0.8 and m.z > -3.0 else "grass", r(), 0.95), Vector3.UP)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _last_garden:853")
	for side in 4:                                         # the wall, 8 m a side, a gap for the gate
		for i in 14:
			var t := -4.0 + 0.6 * float(i) + 0.1
			if side == 0 and absf(t) < 1.45:
				continue
			for k in 4:
				var q := t + 0.28 * float(posmod(k, 2))
				var o: Vector3 = [on(q, 1.4), on(q, -6.6), on(-4.0, q - 2.6), on(4.0, q - 2.6)][side]
				_block(o + Vector3(0, 0.13 + 0.245 * float(k), 0), Vector3(0.60, 0.26, 0.50 - 0.03 * float(k)), rr(-0.07, 0.07) + (0.0 if side < 2 else PI * 0.5), "lichen" if posmod(i + k * 2, 5) == 0 else "stone", 0.55 if k == 3 else 0.10)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _last_garden:862")
	for s: float in [-1.0, 1.0]:
		_solid(on(2.75 * s, 1.4, 0.5), Vector3(2.6, 1.0, 0.55))
		_solid(on(4.0 * s, -2.6, 0.5), Vector3(0.55, 1.0, 8.2))
		_block(on(1.42 * s, 1.4, 0.62), Vector3(0.36, 1.3, 0.5), 0.0, "stone", 0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _last_garden:866")
	_solid(on(0, -6.6, 0.5), Vector3(8.4, 1.0, 0.55))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _last_garden:867")
	for row in 2:                                          # beans on their poles
		for i in 5:
			var o2 := on(-3.3 + 1.15 * float(row), -0.4 - 1.15 * float(i), 0.05)
			for k in 3:
				var a2 := TAU * float(k) / 3.0 + 0.5
				bough(o2 + Vector3(cos(a2) * 0.34, 0, sin(a2) * 0.34), o2 + Vector3(-cos(a2) * 0.05, 2.35, -sin(a2) * 0.05), 0.022, 0.018, "wood", 4, 0.0, 1)
			for k in 58:
				var t2 := rr(0.04, 0.98)
				var a3 := GOLDEN * float(k)
				var u2 := Vector3(cos(a3), 0, sin(a3))
				leaf(o2 + u2 * lerpf(0.36, 0.08, t2) + Vector3(0, 2.35 * t2, 0), u2 + Vector3(0, rr(-0.8, 0.2), 0), 0.21, 0.17, (u2 + Vector3(0, 0.6, 0)).normalized(), col("moss", r(), 0.8), col("fern", r(), 1.35), 0.5)
				if posmod(k, 7) == 0:
					gem(o2 + u2 * lerpf(0.42, 0.13, t2) + Vector3(0, 2.35 * t2, 0), 0.035, 0.035, "poppy", false)
				elif posmod(k, 7) == 3:
					leaf(o2 + u2 * lerpf(0.42, 0.14, t2) + Vector3(0, 2.35 * t2, 0), Vector3(0.05, -1, 0), 0.24, 0.03, u2, col("moss", 0.6, 1.3), col("moss", 0.6, 1.6), 0.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _last_garden:882")
	for row in 3:                                          # marigolds
		for i in 8:
			var o3 := on(1.25 + 0.62 * float(row), 0.55 - 0.52 * float(i), 0.05)
			h_lump(o3 + Vector3(0, 0.14, 0), Vector3(0.24, 0.17, 0.24), "leaf", 0.35, 0.9)
			for k in 3:
				var a4 := TAU * float(k) / 3.0 + r()
				var hd := o3 + Vector3(cos(a4) * 0.13, 0.33 + rr(0, 0.07), sin(a4) * 0.13)
				lathe(hd, PackedVector2Array([Vector2(0.02, -0.04), Vector2(0.10, 0.0), Vector2(0.075, 0.05), Vector2(0.0, 0.065)]), "orange" if posmod(i + k + row, 3) != 0 else "yolk", 7)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _last_garden:890")
	_tree(on(2.3, -5.0, 0.05), "apple_wild", 0.95)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _last_garden:891")
	_solid(on(2.3, -5.0, 1.0), Vector3(0.4, 2.0, 0.4))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _last_garden:892")
	for i in 9:
		gem(on(2.3 + rr(-1.2, 1.2), -5.0 + rr(-0.9, 1.1), 0.11), 0.05, 0.055, "apple", false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _last_garden:894")
	for i in 14:                                           # a row of cabbages between
		var o4 := on(0.0 + 0.55 * float(posmod(i, 2)) - 0.9, -3.6 - 0.36 * float(int(i * 0.5)), 0.05)
		for k in 7:
			var a5 := TAU * float(k) / 7.0
			leaf(o4, Vector3(cos(a5), 0.7, sin(a5)), 0.24, 0.20, Vector3.UP, col("claygreen", r(), 0.9), col("moss", r(), 1.3), 0.1)
	# the spade, and who has the use of it
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _last_garden:900")
	var sp := on(-0.62, 0.75, 0.13)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _last_garden:901")
	bough(sp + Vector3(0.15, 0.03, -0.1), sp + Vector3(1.0 - 0.15, 0.10, -1.15), 0.024, 0.022, "wood", 5, 0.0, 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _last_garden:902")
	_put(sp, -0.65, func() -> void: box(Vector3(0, 0.0, 0.22), Vector3(0.36, 0.025, 0.46), DULL))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _last_garden:903")
	h_cat(sp + Vector3(-0.08, 0.02, 0.16), 0.5, "orange", "tile")
	# her hut: nothing in it is square
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _last_garden:905")
	var hv := v.size()
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _last_garden:906")
	_put(on(-5.9, -5.9), 0.55, func() -> void:
		box(Vector3(0, 1.0, 0), Vector3(2.5, 2.0, 2.1), "plaster")
		for x: float in [-1.25, 0.0, 1.25]:
			box(Vector3(x, 1.0, 1.06), Vector3(0.14, 2.05, 0.10), "plank")
		box(Vector3(-0.62, 0.85, 1.08), Vector3(0.78, 1.7, 0.06), "clothgreen")
		box(Vector3(0.62, 1.15, 1.07), Vector3(0.55, 0.55, 0.05), "flame", 0, 0, 0, 1.0, WOOD, true)
		box(Vector3(0.62, 1.15, 1.11), Vector3(0.05, 0.6, 0.04), "plank")
		for s2: float in [-1.0, 1.0]:                      # thatch, course on course
			for k in 5:
				var t5 := float(k) / 5.0
				box(Vector3(s2 * lerpf(1.55, 0.18, t5), lerpf(1.92, 3.25, t5) + 0.12, 0), Vector3(0.62, 0.20, 2.75 - 0.05 * float(k)), "thatch", 0.0, -s2 * 0.76)
		for s3: float in [-1.0, 1.0]:
			h_face(Vector3(-1.25, 2.0, 1.04 * s3), Vector3(1.25, 2.0, 1.04 * s3), Vector3(0, 3.15, 1.04 * s3), Vector3(0, 0, s3), h_shade("plank", 0.3))
		box(Vector3(0.75, 3.1, -0.4), Vector3(0.42, 1.1, 0.42), "stone"))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _last_garden:920")
	var h0 := on(-5.9, -5.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _last_garden:921")
	h_warp(hv, func(q3: Vector3) -> Vector3: return q3 + Vector3(0.16 * (q3.y - h0.y) + 0.05 * sin(q3.y * 2.0), 0, 0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _last_garden:922")
	_solid(h0 + Vector3(0.2, 1.2, 0), Vector3(2.6, 2.6, 2.2), 0.55)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _last_garden:923")
	for q4: Vector2 in [Vector2(7.4, -7.4), Vector2(7.9, 0.4), Vector2(-7.6, 0.8)]:
		_tree(on(q4.x, q4.y), "charred_snag", rr(0.45, 0.75))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _last_garden:925")
	for i in 22:                                           # it reaches the wall, and there it stops
		var a6 := TAU * float(i) / 22.0
		var o6 := on(cos(a6) * 8.6, -2.6 + sin(a6) * 7.8, 0.16)
		var to := on(clampf(cos(a6) * 6.5, -4.5, 4.5), -2.6 + clampf(sin(a6) * 6.2, -4.5, 4.5), 0.16)
		if absf(to.x) < 1.6 and to.z > 0.0:
			continue
		var m6 := o6.lerp(to, 0.5) + Vector3(rr(-0.5, 0.5), 0, rr(-0.5, 0.5))
		h_stroke(o6, m6, 0.10, Vector3.UP, "blightvein", 0.8, false, 0.07)
		h_stroke(m6, to, 0.07, Vector3.UP, "blightvein", 0.8, false, 0.02)


## A vein of the blight climbing a wall's face from `o`, forking as it goes.
func h_vein(o: Vector3, dir: Vector3, l: float, w: float, nm: Vector3, forks: int) -> void:
	var zzt := Time.get_ticks_usec()
	var at_p := o
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_vein:939")
	var d := dir
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_vein:940")
	for i in 4:
		var side := d.cross(nm).normalized()
		var to := at_p + (d + side * rr(-0.55, 0.55)).normalized() * l * 0.25
		h_stroke(at_p, to, w * (1.0 - 0.22 * float(i)), nm, "blightvein", 0.9, true, w * (0.78 - 0.22 * float(i)))
		if forks > 0 and i > 0:
			h_vein(to, (d + side * (0.8 if posmod(i, 2) == 0 else -0.8)).normalized(), l * 0.45, w * 0.5, nm, forks - 1)
		at_p = to


## The leaning farmhouse, grey and veined, and its one clean window: five places laid, a loaf that steams, four o'clock.
func _clock_house() -> void:
	var zzt := Time.get_ticks_usec()
	patch(0, -4.2, 9.6, 8.6, "ash", 0.03, 5, 46, 0.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:952")
	var hv := v.size()
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:953")
	var y := gy(0, -5.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:954")
	var f := -3.0                                          # the front's face
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:955")
	var o := Vector3(0, y, 0)
	# the front wall, round a door and the window
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:957")
	for q: Array in [[-3.55, 0.75, 0.0, 2.8], [-2.0, 1.0, 2.05, 2.8], [-1.05, 0.9, 0.0, 2.8], [0.95, 3.1, 0.0, 0.78], [0.95, 3.1, 2.35, 2.8], [3.2, 1.4, 0.0, 2.8]]:
		box(o + Vector3(float(q[0]), (float(q[2]) + float(q[3])) * 0.5, f - 0.12), Vector3(float(q[1]), float(q[3]) - float(q[2]), 0.24), "plaster", 0, 0, 0, 0.62)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:959")
	for s: float in [-1.0, 1.0]:
		box(o + Vector3(3.88 * s, 1.4, f - 2.4), Vector3(0.24, 2.8, 4.8), "plaster", 0, 0, 0, 0.58)
		h_face(o + Vector3(-3.9, 2.8, f - 2.4 + 2.35 * s), o + Vector3(3.9, 2.8, f - 2.4 + 2.35 * s), o + Vector3(0, 2.8, f - 2.4 + 2.35 * s), Vector3(0, 0, s), h_shade("plaster", 0.4, 0.6))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:962")
	box(o + Vector3(0, 1.4, f - 4.7), Vector3(7.8, 2.8, 0.24), "plaster", 0, 0, 0, 0.55)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:963")
	for x: float in [-3.9, -2.55, -1.45, -0.62, 2.52, 3.9]:
		box(o + Vector3(x, 1.4, f + 0.02), Vector3(0.18, 2.85, 0.14), "dead", 0, 0, 0, 0.62)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:965")
	box(o + Vector3(0, 2.72, f + 0.03), Vector3(8.0, 0.2, 0.16), "dead", 0, 0, 0, 0.62)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:966")
	box(o + Vector3(3.2, 1.3, f + 0.03), Vector3(0.13, 1.9, 0.10), "dead", 0, 0.62, 0, 0.62)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:967")
	box(o + Vector3(-1.05, 1.3, f + 0.03), Vector3(0.11, 1.9, 0.10), "dead", 0, -0.42, 0, 0.62)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:968")
	box(o + Vector3(-2.0, 1.02, f - 0.06), Vector3(1.0, 2.05, 0.08), "plank", 0, 0, 0, 0.65)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:969")
	gem(o + Vector3(-1.66, 1.0, f + 0.02), 0.045, 0.05, DULL, false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:970")
	box(o + Vector3(-2.0, 0.08, f + 0.35), Vector3(1.4, 0.16, 0.6), "ash")
	# the room: warm, whole, and at the table nobody
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:972")
	var wz := f - 2.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:973")
	box(o + Vector3(0.95, 1.5, wz), Vector3(3.4, 2.6, 0.05), "amber", 0, 0, 0, 1.15, WOOD, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:974")
	for s: float in [-1.0, 1.0]:
		box(o + Vector3(0.95 + 1.68 * s, 1.5, f - 1.1), Vector3(0.05, 2.6, 1.8), "amber", 0, 0, 0, 0.75, WOOD, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:976")
	box(o + Vector3(0.95, 2.55, f - 1.1), Vector3(3.4, 0.05, 1.8), "amber", 0, 0, 0, 0.45, WOOD, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:977")
	box(o + Vector3(0.95, 0.35, f - 1.1), Vector3(3.4, 0.05, 1.8), RUDDY, 0, 0, 0, 0.8, WOOD, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:978")
	box(o + Vector3(0.95, 1.02, f - 0.95), Vector3(2.3, 0.05, 0.85), "linen", 0, 0, 0, 1.0, WOOD, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:979")
	box(o + Vector3(0.95, 0.90, f - 0.53), Vector3(2.3, 0.22, 0.02), "cream", 0, 0, 0, 0.75, WOOD, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:980")
	for i in 5:                                            # five chairs, five places
		var cx: float = 0.95 + float([-0.75, 0.0, 0.75, -1.38, 1.38][i])
		var cz: float = f - (1.62 if i < 3 else 0.95)
		for e: float in [-0.16, 0.16]:
			box(o + Vector3(cx + (e if i < 3 else 0.0), 1.05, cz + (0.0 if i < 3 else e)), Vector3(0.045, 1.0, 0.045), "plank", 0, 0, 0, 0.8)
		for k in 2:
			box(o + Vector3(cx, 1.28 + 0.2 * float(k), cz), Vector3(0.34 if i < 3 else 0.04, 0.09, 0.04 if i < 3 else 0.34), "plank", 0, 0, 0, 0.8)
		var px: float = 0.95 + float([-0.72, 0.0, 0.72, -0.98, 0.98][i])
		var pz: float = f - (1.20 if i < 3 else 0.86)
		lathe(o + Vector3(px, 1.05, pz), PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.12, 0.03), Vector2(0.0, 0.02)]), "blue", 9, STONE, true, 1.6)
		lathe(o + Vector3(px + 0.17, 1.05, pz + 0.04), PackedVector2Array([Vector2(0.035, 0.0), Vector2(0.04, 0.12), Vector2(0.0, 0.11)]), "wood", 7, STONE, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:991")
	h_loft([h_ring(o + Vector3(0.95, 1.05, f - 0.78), 0.24, 0.13, 10), h_ring(o + Vector3(0.95, 1.14, f - 0.78), 0.25, 0.14, 10), h_ring(o + Vector3(0.95, 1.22, f - 0.78), 0.14, 0.07, 10)], ["ochre", "ochre"], BRIGHT, 1.0, STONE, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:992")
	h_steam(o + Vector3(0.95, 1.24, f - 0.78), 0.60, 0.10, "linen", 7)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:993")
	var ck := o + Vector3(0.95, 2.02, wz + 0.06)           # and the clock
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:994")
	box(ck + Vector3(0, -0.12, 0), Vector3(0.46, 0.86, 0.08), "plank")
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:995")
	var dial := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:996")
	for k in 12:
		dial.append(ck + Vector3(sin(TAU * float(k) / 12.0), cos(TAU * float(k) / 12.0), 0) * 0.19 + Vector3(0, 0.08, 0.05))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:998")
	for k in 12:
		h_face(dial[k], dial[posmod(k + 1, 12)], ck + Vector3(0, 0.08, 0.05), Vector3(0, 0, 1), h_shade("white", 0.3), STONE, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:1000")
	h_stroke(ck + Vector3(0, 0.08, 0.056), ck + Vector3(0, 0.25, 0.056), 0.022, Vector3(0, 0, 1), "char")
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:1001")
	h_stroke(ck + Vector3(0, 0.08, 0.056), ck + Vector3(0.095, 0.025, 0.056), 0.030, Vector3(0, 0, 1), "char")
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:1002")
	h_stroke(ck + Vector3(0, -0.16, 0.052), ck + Vector3(0, -0.42, 0.052), 0.014, Vector3(0, 0, 1), YELLOW, 1.2, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:1003")
	lathe(ck + Vector3(0, -0.47, 0.05), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.055, 0.05), Vector2(0.0, 0.10)]), YELLOW, 8, STONE, true, 1.2)
	# its frame, scrubbed
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:1005")
	for q2: Array in [[0.95, 2.37, 3.24, 0.09], [0.95, 0.76, 3.36, 0.11]]:
		box(o + Vector3(float(q2[0]), float(q2[1]), f + 0.06), Vector3(float(q2[2]), float(q2[3]), 0.24), "white")
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:1007")
	for x2: float in [-0.63, 2.53]:
		box(o + Vector3(x2, 1.56, f + 0.06), Vector3(0.09, 1.60, 0.2), "white")
	# the roof, grey with thirty years, its back broken a little; tiles gone in one place
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:1010")
	for s2: float in [-1.0, 1.0]:
		for row in 9:
			var t := float(row) / 9.0
			for i in 15:
				if s2 > 0.0 and row > 3 and row < 7 and i > 10 and i < 14 - posmod(row, 2):
					continue
				var x3 := (float(i) - 7.0) * 0.60 + (0.3 if posmod(row, 2) == 0 else 0.0)
				var sag := -0.34 * sin(PI * clampf((x3 + 4.4) / 8.8, 0.0, 1.0)) * t
				box(o + Vector3(x3, lerpf(2.62, 5.15, t) + sag, f - 2.4 + s2 * lerpf(3.0, 0.22, t)), Vector3(0.60, 0.09, 0.50), "ash" if r() < 0.72 else "tile", 0.0, rr(-0.03, 0.03), s2 * 0.74, rr(0.8, 1.15))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:1019")
	for s4: float in [-1.0, 1.0]:
		h_face(o + Vector3(3.9 * s4, 2.7, f + 0.0), o + Vector3(3.9 * s4, 2.7, f - 4.8), o + Vector3(3.9 * s4, 5.1, f - 2.4), Vector3(s4, 0, 0), h_shade("plaster", 0.5, 0.55))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:1021")
	for i in 15:
		var x4 := (float(i) - 7.0) * 0.60
		box(o + Vector3(x4, 5.22 - 0.34 * sin(PI * clampf((x4 + 4.4) / 8.8, 0.0, 1.0)), f - 2.4), Vector3(0.62, 0.13, 0.46), "ash", 0.0, rr(-0.03, 0.03), 0.0, rr(0.8, 1.1))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:1024")
	for k in 6:
		_block(o + Vector3(-2.7, 4.2 + 0.36 * float(k), f - 2.9), Vector3(0.85 - 0.03 * float(k), 0.38, 0.75), 0.0, "stone", 0.0)
	# the veins that came up through the floor
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:1027")
	for q3: Array in [[-3.6, 0.0, 0.10], [-2.75, 0.0, -0.05], [-1.25, 0.0, -0.22], [3.0, 0.0, 0.16], [3.75, 0.0, -0.10], [3.4, 0.0, 0.05]]:
		h_vein(o + Vector3(float(q3[0]), 0.0, f + 0.11), Vector3(float(q3[2]), 1, 0).normalized(), rr(2.0, 2.7), 0.10, Vector3(0, 0, 1), 2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:1029")
	for z: float in [f - 0.9, f - 2.4, f - 3.8]:
		h_vein(o + Vector3(4.02, 0.0, z), Vector3(0, 1, rr(-0.2, 0.2)).normalized(), rr(1.9, 2.6), 0.10, Vector3(1, 0, 0), 2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:1031")
	h_warp(hv, func(q4: Vector3) -> Vector3: return q4 + Vector3(0.085 * (q4.y - y), 0, 0.03 * (q4.y - y)) if q4.y > y else q4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:1032")
	_solid(o + Vector3(0.2, 1.6, f - 2.4), Vector3(8.0, 3.2, 5.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:1033")
	for i in 12:                                           # and out along the ground
		var a := lerpf(0.15, PI - 0.15, float(i) / 11.0)
		var p0 := on(cos(a) * 3.8, f + 0.25, 0.06)
		var p1 := on(cos(a) * 5.6, f + 0.3 + sin(a) * 1.5, 0.06)
		h_stroke(p0, p1, 0.12, Vector3.UP, "blightvein", 0.7, false, 0.06)
		h_stroke(p1, on(cos(a + 0.1) * 7.2, f + 0.3 + sin(a) * 3.4, 0.06), 0.06, Vector3.UP, "blightvein", 0.6, false, 0.01)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:1039")
	_tree(on(-6.4, -5.0), "charred_snag", 0.95)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:1040")
	_solid(on(-6.4, -5.0, 1.0), Vector3(0.5, 2.0, 0.5))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:1041")
	for i in 9:                                            # a fence that gave up
		var fx := (3.2 + 0.85 * float(i)) if i < 5 else -(3.4 + 0.85 * float(i - 5))
		var fo := on(fx, 1.0)
		bough(fo - Vector3(0, 0.1, 0), fo + Vector3(rr(-0.15, 0.15), rr(0.5, 1.0), rr(-0.15, 0.15)), 0.05, 0.04, "dead", 5, 0.0, 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:1045")
	bough(on(3.1, 1.0, 0.7), on(5.8, 1.0, 0.35), 0.035, 0.03, "dead", 4, 0.0, 2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _clock_house:1046")
	h_lump(on(0.0, 0.0, -0.06), Vector3(0.01, 0.01, 0.01), "ash")


# ------------------------------------------------------------------ blossom vale, chalk downs

func h_petals(x: float, z: float, rx: float, rz: float, n_of: int, y := INF, size := 0.11) -> void:
	var zzt := Time.get_ticks_usec()
	h_strew(x, z, rx, rz, n_of, "blossom", size, 0.035, y)


## A clear brook held by an old weir of timbers, and the valley's petals lying behind it, slowly turning.
func _petal_weir() -> void:
	var zzt := Time.get_ticks_usec()
	var y := gy(0, -3.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1058")
	var up := y + 0.80                                     # the water behind the weir
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1059")
	var edge := func(z: float) -> float: return 3.1 + 0.5 * sin(z * 0.8) - 0.12 * maxf(-z - 9.0, 0.0) * (-z - 9.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1060")
	for s: float in [-1.0, 1.0]:                           # its banks
		h_skin(22, 7, func(u: float, w: float) -> Vector3:
			var z := lerpf(-2.7, -13.0, u)
			var e: float = maxf(float(edge.call(z)), 0.0)
			var x := s * (e - 0.35 + 5.6 * w)
			var ends := smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.86, 1.0, u))
			var lift := (0.42 if w < 0.05 else (1.12 - 0.05 * sin(z * 2.0)) * (1.0 - smoothstep(0.35, 1.0, w))) * maxf(ends, 0.35 if w < 0.5 else 0.0)
			return Vector3(x, lerpf(y, gy(x, z), w) + lift - (0.10 if w > 0.9 else 0.0), z),
			func(m: Vector3, _nm: Vector3) -> Color: return h_shade("moss" if absf(m.x) < 4.3 else "grass", r(), 0.8), Vector3.UP)
		_solid(on(s * 5.4, -7.6, 0.4), Vector3(4.2, 1.2, 9.4))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1070")
	const N := 14
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1071")
	for i in N:
		var z0 := lerpf(-3.0, -12.4, float(i) / float(N))
		var z1 := lerpf(-3.0, -12.4, float(i + 1) / float(N))
		var e0: float = maxf(float(edge.call(z0)), 0.05)
		var e1: float = maxf(float(edge.call(z1)), 0.05)
		still.append_array([Vector3(-e0, up, z0), Vector3(e0, up, z0), Vector3(-e1, up, z1), Vector3(e0, up, z0), Vector3(e1, up, z1), Vector3(-e1, up, z1)])
	# the weir: three timbers on their posts, worn low in the middle
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1078")
	for k in 3:
		var ly := y + 0.16 + 0.27 * float(k)
		limb(PackedVector3Array([Vector3(-3.7, ly + 0.02, -2.85), Vector3(-1.2, ly, -2.80), Vector3(0.0, ly - (0.10 if k == 2 else 0.0), -2.78), Vector3(1.3, ly, -2.80), Vector3(3.7, ly + 0.03, -2.85)]), PackedFloat32Array([0.19, 0.18, 0.16, 0.18, 0.19]), "bark", 9, 0.12, 1.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1081")
	for x: float in [-3.1, -1.75, 1.75, 3.1]:
		bough(Vector3(x, y - 0.2, -2.52), Vector3(x + rr(-0.05, 0.05), y + 1.30 + rr(-0.15, 0.2), -2.58), 0.12, 0.09, "plank", 6, 0.0, 2, 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1083")
	_solid(Vector3(0, y + 0.4, -2.85), Vector3(7.2, 0.95, 0.45))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1084")
	for i in 26:                                           # what goes over: thin bright sheets
		var x2 := lerpf(-1.55, 1.55, float(i) / 25.0)
		var from := Vector3(x2, up - 0.04 + 0.02 * absf(x2), -2.66)
		var mid := from + Vector3(rr(-0.02, 0.02), -0.12, 0.16)
		var foot := Vector3(x2 + rr(-0.05, 0.05), y + 0.08, -2.36)
		h_stroke(from, mid, 0.11, Vector3(0, 0.5, 1).normalized(), "ice", rr(0.85, 1.1))
		h_stroke(mid, foot, 0.11, Vector3(0, 0.25, 1).normalized(), "snow" if posmod(i, 3) == 0 else "ice", rr(0.8, 1.05), false, 0.13)
		if posmod(i, 2) == 0:
			h_lump(foot + Vector3(0, 0.0, 0.10), Vector3(0.17, 0.07, 0.14), "snow", 0.4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1093")
	h_pond(0.3, -1.8, 3.1, 0.75, "moss", 0.05, 0.12)       # the brook below, off to the right past him
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1094")
	for i in 9:
		var t0 := float(i) / 9.0
		var t1 := float(i + 1) / 9.0
		var a0 := Vector3(2.6 + 5.2 * t0, 0, -1.6 + 1.7 * t0 * t0)
		var a1 := Vector3(2.6 + 5.2 * t1, 0, -1.6 + 1.7 * t1 * t1)
		var w0 := 0.62 * (1.0 - 0.6 * t0)
		var w1 := 0.62 * (1.0 - 0.6 * t1)
		var q := [on(a0.x, a0.z - w0, 0.05), on(a0.x, a0.z + w0, 0.05), on(a1.x, a1.z + w1, 0.05), on(a1.x, a1.z - w1, 0.05)]
		still.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1103")
	for i in 30:                                           # stones along its lip
		var a := TAU * float(i) / 30.0
		var o := on(0.3 + cos(a) * 3.35, -1.72 + sin(a) * 0.92, 0.04)
		if (absf(o.x) < 0.8 and o.z > -1.3) or (o.x > 2.7 and o.z > -1.8):
			continue
		_stone(o, Vector3(rr(0.16, 0.34), rr(0.10, 0.22), rr(0.14, 0.26)), 0.9, false)
	# the raft: petal on petal, thickest at the timbers, a duck's road through it
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1110")
	var duck := Vector3(-1.35, up, -5.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1111")
	for i in 2700:
		var t := pow(r(), 1.35)
		var z2 := lerpf(-3.05, -10.6, t)
		var e2: float = float(edge.call(z2)) - 0.08
		var x3 := rr(-e2, e2)
		var behind := (x3 - duck.x) * 0.80 + (duck.z - z2) * 0.60
		var beside := absf((x3 - duck.x) * 0.60 - (duck.z - z2) * 0.80)
		if behind > -0.30 and behind < 4.6 and beside < 0.16 + 0.10 * behind:
			continue
		var sw := Vector3(-(z2 + 5.6), 0, x3).normalized()         # they lie the way the water turns
		var deep := 0.07 * (1.0 - t)
		leaf(Vector3(x3, up + 0.012 + deep * r(), z2), sw + Vector3(rr(-0.5, 0.5), rr(0.0, 0.2), rr(-0.5, 0.5)), rr(0.17, 0.27), 0.20, Vector3.UP, col("blossom", r(), 0.92), col("white" if posmod(i, 4) == 0 else "blossom", r(), 1.05), 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1123")
	_put(duck + Vector3(0, 0.0, 0), -0.93 + PI * 0.5 + PI, func() -> void:
		h_loft([h_ring(Vector3(0, -0.04, 0), 0.10, 0.20, 8), h_ring(Vector3(0, 0.07, 0), 0.15, 0.27, 8), h_ring(Vector3(0, 0.16, -0.03), 0.10, 0.20, 8), h_ring(Vector3(0, 0.19, -0.05), 0.04, 0.10, 8)], ["wood", "feather", "wood"], "wood", 1.1)
		leaf(Vector3(0, 0.10, -0.20), Vector3(0, 0.5, -1), 0.17, 0.12, Vector3.UP, col("wood", 0.5), col("featherwhite", 0.5), 0.0)
		limb(PackedVector3Array([Vector3(0, 0.10, 0.17), Vector3(0, 0.24, 0.23), Vector3(0, 0.33, 0.22)]), PackedFloat32Array([0.065, 0.045, 0.045]), "featherwhite", 6)
		h_lump(Vector3(0, 0.37, 0.24), Vector3(0.065, 0.06, 0.08), "jade")
		leaf(Vector3(0, 0.365, 0.29), Vector3(0, -0.1, 1), 0.11, 0.07, Vector3.UP, col("yolk", 0.2), col("yolk", 0.9), 0.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1129")
	_tree(on(-3.75, -4.7, 0.7), "blossom", 1.50)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1130")
	_tree(on(3.8, -5.9, 0.7), "blossom", 1.55)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1131")
	_tree(on(-4.9, -9.6, 0.7), "blossom", 1.15)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1132")
	_tree(on(4.6, -10.6, 0.6), "blossom", 1.10)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1133")
	for i in 70:                                           # still coming down
		leaf(Vector3(rr(-4.5, 4.5), y + rr(1.0, 4.6), rr(-9.5, -1.0)), Vector3(rr(-1, 1), rr(-1, 0.4), rr(-1, 1)), 0.10, 0.09, Vector3(rr(-1, 1), 1, rr(-1, 1)), col("blossom", r(), 1.0), col("blossom", r(), 1.05), 1.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1135")
	h_petals(0, -0.6, 6.0, 2.2, 130)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _petal_weir:1136")
	for i in 9:
		var s5 := 1.0 if posmod(i, 2) == 0 else -1.0
		_fern(on(s5 * rr(4.0, 6.5), rr(-3.4, -1.9), 0.0), rr(0.7, 1.1))


func h_chair(o: Vector3, yaw: float, role: String, slats: int) -> void:
	var zzt := Time.get_ticks_usec()
	_put(o, yaw, func() -> void:                           # it faces +z
		for x: float in [-0.20, 0.20]:
			box(Vector3(x, 0.24, 0.19), Vector3(0.05, 0.48, 0.05), role)
			box(Vector3(x, 0.52, -0.20), Vector3(0.05, 1.05, 0.05), role, 0, 0, -0.06)
		box(Vector3(0, 0.48, 0), Vector3(0.48, 0.05, 0.46), role)
		for k in slats:
			box(Vector3(0, 0.98 - 0.42 / float(slats) * float(k), -0.215), Vector3(0.40, 0.08 if slats > 2 else 0.20, 0.03), role))


## Thirteen places under blossoming trees, twelve chairs pushed in and one drawn back for you.
func _long_table() -> void:
	var zzt := Time.get_ticks_usec()
	patch(0, -2.3, 8.8, 6.0, "blossom", 0.02, 5, 50, 0.07)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _long_table:1154")
	var y := maxf(maxf(gy(-3.2, -2.3), gy(3.2, -2.3)), gy(0, -2.3))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _long_table:1155")
	var o := Vector3(0, y, -2.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _long_table:1156")
	for x: float in [-2.5, 0.0, 2.5]:                      # trestles
		for s: float in [-1.0, 1.0]:
			bough(o + Vector3(x - 0.25, -0.5, 0.36 * s), o + Vector3(x + 0.05, 0.76, 0.14 * s), 0.04, 0.035, "wood", 4, 0.0, 1)
			bough(o + Vector3(x + 0.25, -0.5, 0.36 * s), o + Vector3(x - 0.05, 0.76, 0.14 * s), 0.04, 0.035, "wood", 4, 0.0, 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _long_table:1160")
	box(o + Vector3(0, 0.80, 0), Vector3(6.2, 0.05, 1.02), "linen")
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _long_table:1161")
	for s2: float in [-1.0, 1.0]:                          # the cloth's fall
		cloth(o + Vector3(-3.12 * s2, 0.82, 0.52 * s2), o + Vector3(3.12 * s2, 0.82, 0.52 * s2), o + Vector3(3.16 * s2, 0.34, 0.60 * s2), o + Vector3(-3.16 * s2, 0.34, 0.60 * s2), "linen", 0.07, 22)
		cloth(o + Vector3(3.12 * s2, 0.82, 0.52 * s2), o + Vector3(3.12 * s2, 0.82, -0.52 * s2), o + Vector3(3.22 * s2, 0.32, -0.56 * s2), o + Vector3(3.22 * s2, 0.32, 0.56 * s2), "linen", 0.07, 6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _long_table:1164")
	_solid(o + Vector3(0, 0.5, 0), Vector3(6.4, 1.0, 1.1))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _long_table:1165")
	for i in 13:                                           # six behind, five before, one at each end
		var ps := Vector3.ZERO
		var yaw := 0.0
		if i < 6:
			ps = Vector3(-2.45 + 0.98 * float(i), 0, -0.36)
		elif i < 11:
			ps = Vector3(-2.4 + 1.2 * float(i - 6), 0, 0.36)
			yaw = PI
		else:
			ps = Vector3(2.85 * (1.0 if i == 11 else -1.0), 0, 0)
			yaw = -PI * 0.5 if i == 11 else PI * 0.5
		var out := Basis(Vector3.UP, yaw) * Vector3(0, 0, -1)
		var ch := o + ps + out * 0.55
		var role: String = ["wood", "plank", "dead", "wood", "clothgreen", "plank", "blue"][posmod(i, 7)]
		if i == 9:                                         # the thirteenth
			ch = Vector3(1.35, 0, -0.55)
			h_chair(on(ch.x, ch.z), PI + 0.75, "wood", 3)
		else:
			h_chair(Vector3(ch.x, gy(ch.x, ch.z), ch.z), yaw + rr(-0.05, 0.05), role, 2 + posmod(i, 3))
			_solid(Vector3(ch.x, gy(ch.x, ch.z) + 0.5, ch.z), Vector3(0.48, 1.0, 0.48), yaw)
		var t := o + ps * Vector3(1, 1, 0.92) + Vector3(0, 0.83, 0)
		lathe(t, PackedVector2Array([Vector2(0.07, 0.0), Vector2(0.135, 0.022), Vector2(0.10, 0.016), Vector2(0.0, 0.014)]), PALE if posmod(i, 2) == 0 else "wood", 10)
		var cp := t + Basis(Vector3.UP, yaw) * Vector3(0.20, 0, 0.04)
		if posmod(i, 3) == 0:                              # a silver goblet or a wooden cup; wine in both
			lathe(cp, PackedVector2Array([Vector2(0.045, 0.0), Vector2(0.012, 0.02), Vector2(0.012, 0.08), Vector2(0.05, 0.11), Vector2(0.052, 0.18)]), PALE, 8, STONE, false, 1.0, true)
		else:
			lathe(cp, PackedVector2Array([Vector2(0.036, 0.0), Vector2(0.046, 0.06), Vector2(0.048, 0.15)]), "wood", 8, STONE, false, 1.0, true)
		var wy := 0.15 if posmod(i, 3) == 0 else 0.12
		lathe(cp, PackedVector2Array([Vector2(0.046, wy), Vector2(0.0, wy + 0.001)]), "blood", 8)
		if posmod(i, 3) == 1:                              # a heel of bread on the plate
			h_lump(t + Vector3(0, 0.045, 0), Vector3(0.075, 0.045, 0.055), "ochre", 0.15)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _long_table:1196")
	for i in 5:                                            # candles, lit at noon
		var c0 := o + Vector3(-2.2 + 1.1 * float(i), 0.83, 0.0)
		var hi := [0.22, 0.34, 0.42, 0.30, 0.25][i] as float
		lathe(c0, PackedVector2Array([Vector2(0.07, 0.0), Vector2(0.03, 0.03), Vector2(0.03, 0.08)]), YELLOW, 8)
		limb(PackedVector3Array([c0 + Vector3(0, 0.05, 0), c0 + Vector3(0, hi, 0)]), PackedFloat32Array([0.024, 0.022]), "white", 6)
		light(c0 + Vector3(0, hi + 0.06, 0), 0.028)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _long_table:1202")
	h_loft([h_ring(o + Vector3(-0.55, 0.83, 0), 0.24, 0.14, 10), h_ring(o + Vector3(-0.55, 0.93, 0), 0.25, 0.15, 10), h_ring(o + Vector3(-0.55, 1.01, 0), 0.14, 0.08, 10)], ["ochre", RUDDY], "ochre")
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _long_table:1203")
	lathe(o + Vector3(0.55, 0.83, 0), PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.20, 0.09), Vector2(0.23, 0.14), Vector2(0.17, 0.10), Vector2(0.0, 0.08)]), "clay", 12)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _long_table:1204")
	for i in 11:
		var a := GOLDEN * float(i)
		gem(o + Vector3(0.55 + cos(a) * 0.048 * sqrt(float(i)), 1.00 - 0.008 * float(i), sin(a) * 0.048 * sqrt(float(i))), 0.05, 0.055, "apple", false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _long_table:1207")
	lathe(o + Vector3(1.68, 0.83, 0.05), PackedVector2Array([Vector2(0.07, 0.0), Vector2(0.11, 0.10), Vector2(0.05, 0.22), Vector2(0.06, 0.28)]), "tile", 10)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _long_table:1208")
	for q: Array in [[-4.6, -4.6, 1.25], [4.7, -4.9, 1.30], [-0.3, -5.6, 1.35], [-5.4, 0.2, 1.10], [5.5, 0.1, 1.15]]:
		_tree(on(float(q[0]), float(q[1])), "blossom", float(q[2]))
		_solid(on(float(q[0]), float(q[1]), 1.0), Vector3(0.6, 2.0, 0.6))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _long_table:1211")
	h_petals(0, -2.2, 8.6, 5.8, 420)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _long_table:1212")
	h_petals(0, -2.3, 3.0, 0.42, 26, y + 0.80, 0.07)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _long_table:1213")
	for i in 40:
		leaf(on(rr(-6, 6), rr(-6, 1.5), rr(0.8, 4.0)), Vector3(rr(-1, 1), rr(-1, 0.4), rr(-1, 1)), 0.10, 0.09, Vector3(rr(-1, 1), 1, rr(-1, 1)), col("blossom", r(), 1.0), col("blossom", r(), 1.05), 1.6)


func h_sheep(o: Vector3, yaw: float, pose: String) -> void:
	var zzt := Time.get_ticks_usec()
	_put(o, yaw, func() -> void:                           # its head to +z
		var by := 0.62 if pose != "lie" else 0.32
		mass(Vector3(0, by, 0), Vector3(0.31, 0.31, 0.50), "linen", 0.22, 1.0, 0.0, 1.0, STONE)
		h_lump(Vector3(0, by + 0.13, -0.24), Vector3(0.25, 0.22, 0.25), "linen", 0.25)
		h_lump(Vector3(0, by + 0.15, 0.24), Vector3(0.24, 0.22, 0.24), "linen", 0.25)
		var hd := Vector3(0, by + 0.32, 0.60)
		if pose == "drink":
			hd = Vector3(0, 0.14, 0.80)
		limb(PackedVector3Array([Vector3(0, by + 0.10, 0.36), hd - Vector3(0, 0.02, 0.06)]), PackedFloat32Array([0.18, 0.11]), "linen", 7)
		var fwd := Vector3(0, -0.75, 0.6) if pose == "drink" else Vector3(0, -0.35, 1.0)
		fwd = fwd.normalized()
		limb(PackedVector3Array([hd - fwd * 0.08, hd + fwd * 0.06, hd + fwd * 0.20]), PackedFloat32Array([0.095, 0.095, 0.055]), "tar", 7)
		h_lump(hd - fwd * 0.08 + Vector3(0, 0.07, -0.02), Vector3(0.10, 0.07, 0.09), "linen")
		for s: float in [-1.0, 1.0]:
			leaf(hd + Vector3(0.07 * s, 0.03, -0.04), Vector3(s, -0.25, -0.1), 0.16, 0.07, Vector3.UP, col("tar", 0.8, 1.4), col("tar", 0.8, 1.4), 0.0)
			for z: float in [-0.30, 0.30]:
				if pose != "lie":
					limb(PackedVector3Array([Vector3(0.15 * s, 0.45, z), Vector3(0.14 * s, -0.03, z)]), PackedFloat32Array([0.055, 0.035]), "tar", 5))


## A round pond on a bare hill, flat as a coin, its white rim, three sheep, and nothing else.
func _dew_mirror() -> void:
	var zzt := Time.get_ticks_usec()
	var cz := -7.6
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _dew_mirror:1241")
	var y := h_pond(0, cz, 6.0, 6.0, "chalk", 0.42, 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _dew_mirror:1242")
	h_skin(56, 6, func(u: float, w: float) -> Vector3:     # the puddled bank: chalk at its lip, then short turf down to the hill
		var a := TAU * u
		var d: float = [5.75, 6.02, 6.62, 7.0, 8.4, 10.2, 12.4][int(w * 6.0 + 0.5)]
		var t := clampf((d - 6.62) / 5.78, 0.0, 1.0)
		if d > 7.1:
			d *= 1.0 + 0.10 * sin(a * 3.0 + 1.0) + 0.06 * sin(a * 7.0) + 0.05 * (VoxelVolume.hash3(posmod(int(u * 56.0 + 0.5), 56), int(w * 6.0), sd) - 0.5)
		var x := cos(a) * d
		var z := cz + sin(a) * d
		var top: float = [-0.10, 0.10, 0.13][mini(int(w * 6.0 + 0.5), 2)]
		return Vector3(x, lerpf(y + top, gy(x, z) - 0.08, t * t * (3.0 - 2.0 * t)), z),
		func(m: Vector3, _nm: Vector3) -> Color:
			var d2 := Vector2(m.x, m.z - cz).length()
			return h_shade("chalk" if d2 < 6.75 else "grass", 0.3 + 0.4 * r(), 1.0), Vector3.UP)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _dew_mirror:1255")
	for i in 26:
		var a2 := TAU * float(i) / 26.0 + rr(-0.1, 0.1)
		if absf(angle_difference(a2, PI * 0.5)) > 0.28:
			h_lump(Vector3(cos(a2) * 6.6, y + 0.12, cz + sin(a2) * 6.6), Vector3(rr(0.10, 0.24), rr(0.06, 0.13), rr(0.10, 0.22)), "chalk", 0.4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _dew_mirror:1259")
	h_sheep(Vector3(-4.3, y + 0.10, cz + 4.95), PI - 0.72, "drink")
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _dew_mirror:1260")
	h_sheep(Vector3(5.7, y + 0.10, cz + 3.6), -0.75, "stand")
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _dew_mirror:1261")
	h_sheep(Vector3(2.9, y + 0.10, cz + 6.25), 2.2, "lie")
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _dew_mirror:1262")
	for q: Vector2 in [Vector2(-4.3, cz + 4.95), Vector2(5.7, cz + 3.6), Vector2(2.9, cz + 6.25)]:
		_solid(Vector3(q.x, y + 0.4, q.y), Vector3(0.7, 0.9, 1.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _dew_mirror:1264")
	tufts(0, cz, 13.0, 13.0, 70, "grass", 0.13, "", 7.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _dew_mirror:1265")
	tufts(0, cz, 12.0, 12.0, 24, "grass", 0.12, "crystalblue", 7.4)


## The hill the hand is cut in: a plane where the hand lies, so that its edge is as crisp as a knife's.
func h_down(x: float, z: float) -> float:
	var zzt := Time.get_ticks_usec()
	var t := clampf((-2.2 - z) / 27.0, 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_down:1271")
	var rise := 15.0 * t
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_down:1272")
	var crest := clampf((-29.2 - z) / 12.0, 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_down:1273")
	rise = lerpf(rise, 0.0, crest * crest * (3.0 - 2.0 * crest))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_down:1274")
	rise += 4.6 * exp(-x * x * 0.016) * smoothstep(-28.6, -32.5, z) * (1.0 - smoothstep(-33.0, -40.0, z))       # the brow of the down over it
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_down:1275")
	var side := smoothstep(9.6 if x > 0.0 else 11.4, 22.0, absf(x) + 0.9 * sin(z * 0.35) * smoothstep(9.0, 14.0, absf(x)))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_down:1276")
	return rise * (1.0 - side)


## A shape laid on the slope between two sides, row by row: [height up the slope, left, right].
func h_scrape(rows: Array, fn: Callable, role: String, rough := 0.0) -> void:
	var zzt := Time.get_ticks_usec()
	for i in rows.size() - 1:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		for k in 3:
			var u0 := float(k) / 3.0
			var u1 := float(k + 1) / 3.0
			var j := func(q: float) -> float: return q + rr(-rough, rough)
			var p := [fn.call(j.call(lerpf(float(a[1]), float(a[2]), u0)), float(a[0])), fn.call(j.call(lerpf(float(a[1]), float(a[2]), u1)), float(a[0])),
				fn.call(j.call(lerpf(float(b[1]), float(b[2]), u1)), float(b[0])), fn.call(j.call(lerpf(float(b[1]), float(b[2]), u0)), float(b[0]))]
			var up := Vector3(0, 0.87, 0.48)
			h_face(p[0], p[1], p[2], up, h_shade(role, r(), 1.0))
			h_face(p[0], p[2], p[3], up, h_shade(role, r(), 1.0))


# ------------------------------------------------------------------ cliffs, crystal, the deep wood

## A hole in the turf that breathes: grass combed flat from it, thrift about it, the sea's light far down.
func _organ_cave() -> void:
	var zzt := Time.get_ticks_usec()
	var hole := Vector3(0, 0, -2.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _organ_cave:1300")
	var hump := func(a: float, d: float) -> Vector3:
		var x := cos(a) * d
		var z := hole.z + sin(a) * d * 0.92
		var q := clampf(1.0 - d / 7.2, 0.0, 1.0)
		var lift := (1.28 - 0.40 * sin(a)) * q * q * (3.0 - 2.0 * q) + 0.10 * sin(a * 5.0) * q
		return on(x, z, lift - 0.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _organ_cave:1306")
	var rock := 7.6
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _organ_cave:1307")
	h_skin(36, 9, func(u: float, w: float) -> Vector3: return hump.call(TAU * u, lerpf(0.42, rock, pow(w, 1.25))),
		func(m: Vector3, _nm: Vector3) -> Color:
			var d := Vector2(m.x, m.z - hole.z).length()
			return h_shade("stone" if d < 0.62 else ("moss" if d < 2.0 and r() < 0.5 else "grass"), r(), 0.9), Vector3.UP)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _organ_cave:1311")
	var rings: Array = []                                  # the throat
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _organ_cave:1312")
	for q: Array in [[0.44, 0.0], [0.33, -0.10], [0.36, -0.45], [0.42, -0.80]]:
		var ring := PackedVector3Array()
		for s in 14:
			var p0: Vector3 = hump.call(TAU * float(s) / 14.0, 0.44)
			var c0 := hole + Vector3(0, gy(0, hole.z) + 1.18, 0)
			var dir := (p0 - c0) * Vector3(1, 0, 1)
			ring.append(Vector3(c0.x, p0.y + float(q[1]), c0.z) + dir.normalized() * float(q[0]) * (1.0 + 0.10 * sin(float(s) * 2.6)))
		rings.append(ring)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _organ_cave:1320")
	for i in 3:
		for s in 14:
			var a0: Vector3 = rings[i][s]
			var a1: Vector3 = rings[i][posmod(s + 1, 14)]
			var b0: Vector3 = rings[i + 1][s]
			var b1: Vector3 = rings[i + 1][posmod(s + 1, 14)]
			var into := (hole - a0) * Vector3(1, 0, 1)
			quad(a0, a1, b1, b0, into.normalized(), h_shade(["stone", "dark", "cinder"][i], r(), 0.9))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _organ_cave:1328")
	var low: PackedVector3Array = rings[3]
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _organ_cave:1329")
	var lm := h_mid(low)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _organ_cave:1330")
	for s in 14:
		h_face(low[s], low[posmod(s + 1, 14)], lm, Vector3.UP, h_shade("tealglow", r(), 0.9), STONE, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _organ_cave:1332")
	for i in 520:                                          # every blade lies away from it
		var a2 := GOLDEN * float(i)
		var d2 := 0.62 + 4.6 * sqrt((float(i) + 0.5) / 520.0)
		var o: Vector3 = hump.call(a2, d2)
		var o2: Vector3 = hump.call(a2 + rr(-0.1, 0.1), d2 + 0.5)
		leaf(o, o2 - o + Vector3(0, 0.10 + 0.03 * d2, 0), rr(0.45, 0.72), 0.09, Vector3.UP, col("grass", r(), 0.75), col("drygrass" if r() < 0.4 else "grass", r(), 1.25), 0.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _organ_cave:1338")
	for i in 30:                                           # thrift: a ring close to, and scattered beyond
		var a3 := TAU * float(i) / 17.0 + 0.1
		var d3 := rr(0.80, 1.05) if i < 17 else rr(2.0, 5.5)
		if i >= 17:
			a3 = GOLDEN * float(i)
		var o3: Vector3 = hump.call(a3, d3)
		if i >= 17 and absf(o3.x) < 0.8 and o3.z > -0.8:
			continue
		h_thrift(o3, rr(0.20, 0.32) if i < 17 else rr(0.25, 0.45), 12)
	# the breath: spray thrown up and falling out
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _organ_cave:1348")
	var mouth := lm + Vector3(0, 0.75, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _organ_cave:1349")
	for i in 230:
		var t := pow(r(), 0.75)
		var a4 := r() * TAU
		var d4 := (0.05 + 0.95 * t * t * t) * sqrt(r())
		var drop := mouth + Vector3(cos(a4) * d4 + 0.35 * t * t, 3.1 * t - 0.5 * d4 * d4, sin(a4) * d4)
		leaf(drop, Vector3(cos(a4) * t + 0.2, 1.2 - 1.9 * t, sin(a4) * t), lerpf(0.42, 0.13, t) * rr(0.7, 1.2), lerpf(0.15, 0.08, t), Vector3(0, 0.6, 1), col("ice", r(), 1.05), col("snow", r(), 1.0), 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _organ_cave:1355")
	for i in 60:
		var a5 := GOLDEN * float(i)
		var t2 := rr(0.45, 1.0)
		gem(mouth + Vector3(cos(a5) * 1.15 * t2 * t2 + 0.3, 2.9 * t2 * rr(0.7, 1.1), sin(a5) * 1.15 * t2 * t2), 0.022, 0.035, "snow", false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _organ_cave:1359")
	_solid(hole + Vector3(0, gy(0, hole.z) + 0.5, 0), Vector3(1.0, 1.4, 1.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _organ_cave:1360")
	for i in 6:                                            # the cliff's own bones, showing behind
		var a6: float = PI + float([0.15, 0.48, 0.70, 1.12, 2.35, 2.62][i])
		var o6 := on(cos(a6) * 7.4, hole.z + sin(a6) * 6.4)
		var h: float = [0.7, 1.5, 0.9, 0.5, 0.6, 1.1][i]
		var w := rr(0.7, 1.3)
		h_rock(o6, [[-0.4, w * 1.2, w, 0, 0], [h * 0.55, w, w * 0.8, 0, 0], [h, w * 0.65, w * 0.5, 0.1, 0]], 7, 0.35, ["stone", "dark"], "grass")
		_solid(o6 + Vector3(0, h * 0.45, 0), Vector3(w * 1.7, h, w * 1.4))


## A seat worn by three, turned to the open sea.
func _widows_benches() -> void:
	# the edge, and the water beyond and below it
	var zzt := Time.get_ticks_usec()
	var sea := h_pond(0, -12.6, 15.0, 10.0, "grass", 0.10, 0.3, 0.30)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _widows_benches:1373")
	var lip := func(x: float) -> float: return -3.3 + 0.40 * sin(x * 0.55 + 0.4) + 0.30 * sin(x * 1.7) - 10.0 * (1.0 - sqrt(maxf(1.0 - x * x / 225.0, 0.0)))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _widows_benches:1374")
	h_skin(40, 6, func(u: float, w: float) -> Vector3:
		var x := lerpf(-14.0, 14.0, u)
		var e: float = lip.call(x)
		var jag := 0.5 * (VoxelVolume.hash3(int(u * 40.0), 2, sd) - 0.5)
		match int(w * 6.0 + 0.5):
			0: return on(x, e + 3.6, -0.06)
			1: return on(x, e + 2.2, 0.12)
			2: return Vector3(x, maxf(gy(x, e + 1.0) + 0.34, sea + 0.12) + jag * 0.3, e + 1.0)
			3: return Vector3(x, maxf(gy(x, e) + 0.50, sea + 0.38) + jag * 0.5, e + jag * 0.6)
			4: return Vector3(x, maxf(gy(x, e) + 0.22, sea + 0.15), e - 0.45 + jag)
			5: return on(x, e - 0.60 + jag, -0.3)
		return on(x, e - 0.9 + jag, -0.8),
		func(m: Vector3, nm: Vector3) -> Color:
			var near_edge: float = m.z - float(lip.call(m.x))
			return h_shade("stone" if near_edge < 0.45 or nm.y < 0.7 else "grass", r(), 0.92), Vector3(0, 1, 0.1))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _widows_benches:1389")
	for i in 110:                                          # the sun's road over it
		var t := r()
		var zz := lerpf(-4.4, -21.6, t)
		var o := Vector3(3.0 + rr(-0.4, 0.4) * (1.0 + 2.4 * (1.0 - t)), sea + 0.02, zz)
		quad(o + Vector3(-rr(0.2, 0.75), 0, 0), o + Vector3(0, 0, 0.05), o + Vector3(rr(0.2, 0.75), 0, 0), o + Vector3(0, 0, -0.05), Vector3.UP, h_shade("amber" if posmod(i, 3) == 0 else "flame", r(), 1.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _widows_benches:1394")
	for i in 34:
		var xx := rr(-9.0, 9.0)
		var zs: float = float(lip.call(xx)) - rr(0.9, 6.0)
		leaf(Vector3(xx, sea + 0.02, zs), Vector3(1, 0.02, rr(-0.15, 0.15)), rr(0.5, 1.4), 0.10, Vector3.UP, col("ice", r(), 0.9), col("snow", r()), 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _widows_benches:1398")
	for q0: Vector3 in [Vector3(-6.6, 3.2, -10.6), Vector3(-8.9, 1.7, -9.2), Vector3(9.4, 1.4, -14.2)]:      # stacks standing off
		h_rock(Vector3(q0.x, sea, q0.z), [[-0.3, q0.y * 0.55, q0.y * 0.5, 0, 0], [q0.y * 0.5, q0.y * 0.40, q0.y * 0.36, 0, 0], [q0.y, q0.y * 0.34, q0.y * 0.30, 0.1, 0]], 8, 0.32, ["dark", "stone"], "grass")
	# the bench, side on to him, so that he sees what is worn in it
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _widows_benches:1401")
	var at_b := on(-1.75, -1.25, 0.03)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _widows_benches:1402")
	var high := sea - gy(-1.75, -2.7)                      # where the sea stands over the slope, the bench stands on its bank
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _widows_benches:1403")
	if high > 0.15:
		var k0 := clampf(1.45 / (0.4 + 2.6 * high), 0.0, 1.0)
		at_b.y = maxf(at_b.y, lerpf(sea, at_b.y, k0 * k0 * (3.0 - 2.0 * k0)))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _widows_benches:1406")
	var bv := v.size()
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _widows_benches:1407")
	_put(at_b, 2.05, func() -> void:                       # its back is at -z, its sitters look to +z
		for x: float in [-0.78, 0.78]:
			_block(Vector3(x, 0.20, 0.02), Vector3(0.30, 0.44, 0.50), 0.0, "stone", 0.25)
		h_skin(20, 6, func(u: float, w: float) -> Vector3:
			var x := lerpf(-1.05, 1.05, u)
			var z := lerpf(0.30, -0.30, w)
			var dip := 0.0
			for q: Vector3 in [Vector3(-0.64, 0.30, 0.085), Vector3(0.0, 0.17, 0.055), Vector3(0.62, 0.29, 0.085)]:
				dip = maxf(dip, q.z * clampf(1.35 * (1.0 - pow((x - q.x) / q.y, 2.0) - pow((z - 0.02) / 0.27, 2.0)), 0.0, 1.0))
			return Vector3(x, 0.56 - dip, z),
			func(m: Vector3, _nm: Vector3) -> Color: return h_shade("lichen" if m.y < 0.535 else "grave", 0.3 + 0.4 * r(), 0.78 if m.y < 0.535 else 1.0), Vector3.UP)
		for q2: Array in [[Vector3(0, 0.47, 0.30), Vector3(2.1, 0.18, 0.02)], [Vector3(-1.05, 0.47, 0), Vector3(0.02, 0.18, 0.6)], [Vector3(1.05, 0.47, 0), Vector3(0.02, 0.18, 0.6)], [Vector3(0, 0.40, 0), Vector3(2.1, 0.03, 0.6)]]:
			box(q2[0], q2[1], "grave")
		h_rock(Vector3(0, 0, -0.37), [[0.30, 1.10, 0.13, 0, 0], [0.84, 1.08, 0.12, 0, -0.02], [1.02, 1.00, 0.11, 0, -0.05], [1.10, 0.70, 0.09, 0.05, -0.06]], 14, 0.02, ["grave"], "lichen")
		h_cut("M", Vector3(-0.78, 0.68, -0.255), Vector3.RIGHT, Vector3.UP, 0.20, "dark", 0.03)
		h_cut("E", Vector3(-0.07, 0.68, -0.250), Vector3.RIGHT, Vector3.UP, 0.15, "dark", 0.025)
		h_cut("H", Vector3(0.50, 0.68, -0.255), Vector3.RIGHT, Vector3.UP, 0.20, "dark", 0.03)
		for i in 6:
			h_thrift(Vector3(-1.0 + 0.4 * float(i), 0.0, -0.52 + rr(-0.05, 0.05)), rr(0.13, 0.22), 9)
			h_thrift(Vector3(-0.95 + 0.38 * float(i), 0.0, 0.33), rr(0.09, 0.17), 7))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _widows_benches:1427")
	h_warp(bv, func(q3: Vector3) -> Vector3: return at_b + (q3 - at_b) * 1.15)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _widows_benches:1428")
	_solid(at_b + Vector3(0, 0.55, 0), Vector3(2.4, 1.2, 0.95), 2.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _widows_benches:1429")
	for i in 9:
		_solid(on(-10.4 + 2.6 * float(i), float(lip.call(-10.4 + 2.6 * float(i))) - 0.6, 0.6), Vector3(2.7, 2.0, 0.9))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _widows_benches:1431")
	for i in 13:
		var x5 := rr(-7.0, 7.0)
		h_thrift(on(x5, float(lip.call(x5)) + rr(0.4, 1.6), 0.30), rr(0.22, 0.42), 11)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _widows_benches:1434")
	tufts(0, -1.2, 9.0, 2.0, 80, "grass", 0.24, "", 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _widows_benches:1435")
	limb(PackedVector3Array([on(2.7, -1.9, 0.0), on(2.75, -1.9, 1.2), on(2.72, -1.92, 2.3)]), PackedFloat32Array([0.08, 0.07, 0.06]), "dead", 6, 0.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _widows_benches:1436")
	bough(on(2.72, -1.92, 2.2), on(3.35, -2.0, 2.25), 0.035, 0.03, DULL, 5, 0.0, 1)       # the lamp they brought
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _widows_benches:1437")
	box(on(3.25, -2.0, 1.97), Vector3(0.20, 0.05, 0.20), DULL)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _widows_benches:1438")
	box(on(3.25, -2.0, 1.69), Vector3(0.20, 0.04, 0.20), DULL)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _widows_benches:1439")
	light(on(3.25, -2.0, 1.82), 0.055)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _widows_benches:1440")
	for s: float in [-0.085, 0.085]:
		for s2: float in [-0.085, 0.085]:
			box(on(3.25 + s, -2.0 + s2, 1.83), Vector3(0.02, 0.26, 0.02), DULL)


## A rose of thin crystal, upright and alone, and its light lying on the ground in pieces.
func _rose_window() -> void:
	var zzt := Time.get_ticks_usec()
	patch(0.4, -0.9, 7.8, 6.6, "stone", 0.02, 5, 40, 0.07)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _rose_window:1448")
	var ce := Vector3(0, gy(0, -3.7) + 2.45, -3.7)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _rose_window:1449")
	var shards: Array = []                                 # [corners in the pane, role]
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _rose_window:1450")
	var cell := func(a0: float, a1: float, e0: Callable, e1: Callable, role: String) -> void:
		var pts: Array = []
		for k in 5:
			var a := lerpf(a0, a1, float(k) / 4.0)
			pts.append(Vector2(cos(a), sin(a)) * float(e1.call(a)))
		for k in 5:
			var a := lerpf(a1, a0, float(k) / 4.0)
			pts.append(Vector2(cos(a), sin(a)) * float(e0.call(a)))
		shards.append([pts, role, 0])
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _rose_window:1459")
	var eye := func(_a: float) -> float: return 0.46
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _rose_window:1460")
	var petal := func(a: float) -> float: return 0.72 + 0.88 * pow(absf(cos(a * 4.0)), 0.55)          # eight petals, their tips at each eighth
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _rose_window:1461")
	var band := func(_a: float) -> float: return 1.66
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _rose_window:1462")
	var leafy := func(a: float) -> float: return 1.74 + 0.62 * pow(absf(cos(a * 8.0)), 0.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _rose_window:1463")
	var rim := func(a: float) -> float: return 2.52 + 0.30 * (VoxelVolume.hash3(int(floorf(a * 5.1)), 8, sd) - 0.5) + 0.08 * sin(a * 9.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _rose_window:1464")
	var none := func(_a: float) -> float: return 0.02
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _rose_window:1465")
	for i in 8:
		var a0 := TAU * (float(i) - 0.5) / 8.0
		cell.call(a0, a0 + TAU / 8.0, none, eye, "amber" if posmod(i, 2) == 0 else "flame")
		cell.call(a0, a0 + TAU / 8.0, eye, petal, "crystalrose")
		cell.call(a0 + TAU / 16.0, a0 + TAU * 3.0 / 16.0, petal, band, "crystalblue")
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _rose_window:1470")
	for i in 16:
		var a0 := TAU * (float(i) - 0.5) / 16.0
		cell.call(a0, a0 + TAU / 16.0, band, leafy, "rose" if posmod(i, 2) == 0 else "violet")
		if posmod(i, 11) != 3:                             # its rim has gone in places
			cell.call(a0 + TAU / 32.0, a0 + TAU * 3.0 / 32.0, leafy, rim, "ice" if posmod(i, 2) == 0 else "crystalblue")
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _rose_window:1475")
	for sh: Array in shards:
		var pts2: Array = sh[0]
		var m := Vector2.ZERO
		for q: Vector2 in pts2:
			m += q / float(pts2.size())
		var thick := 0.055 + 0.02 * r()
		var bulge := thick + 0.05
		var tone := rr(0.95, 1.25)
		for k in pts2.size():
			var a: Vector2 = m + ((pts2[k] as Vector2) - m) * 0.96
			var b: Vector2 = m + ((pts2[posmod(k + 1, pts2.size())] as Vector2) - m) * 0.95
			var facet := 0.78 + 0.45 * VoxelVolume.hash3(k, int(m.x * 50.0), int(m.y * 50.0))
			for s: float in [-1.0, 1.0]:                   # it holds its own light: a window with the sun behind it
				h_face(ce + Vector3(a.x, a.y, thick * s), ce + Vector3(b.x, b.y, thick * s), ce + Vector3(m.x, m.y, bulge * s), Vector3(0, 0, s), h_shade(String(sh[1]), r(), tone * facet), STONE, true)
			quad(ce + Vector3(a.x, a.y, -thick), ce + Vector3(b.x, b.y, -thick), ce + Vector3(b.x, b.y, thick), ce + Vector3(a.x, a.y, thick), Vector3(a.x + b.x - 2.0 * m.x, a.y + b.y - 2.0 * m.y, 0).normalized(), h_shade("snow", r(), 0.9))
		# and where its light falls: the same rose, drawn long over the ground towards him
		if true:
			var g := func(q3: Vector2) -> Vector3:
				var hy := q3.y + 2.45
				return on(q3.x * 1.15 + hy * 0.42 - 0.95, ce.z + 0.75 + hy * 1.18, 0.05)
			var gm: Vector3 = g.call(m)
			for k in pts2.size():
				h_face(g.call(m + ((pts2[k] as Vector2) - m) * 0.88), g.call(m + ((pts2[posmod(k + 1, pts2.size())] as Vector2) - m) * 0.88), gm, Vector3.UP, h_shade(String(sh[1]), r(), 1.25))
	# the rock it grew from
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _rose_window:1499")
	for q4: Array in [[-1.7, -3.9, 1.1, 1.0], [-0.5, -4.1, 1.0, 0.55], [0.7, -4.0, 1.1, 0.60], [1.9, -3.8, 1.0, 1.15], [-3.1, -4.4, 1.2, 0.8], [3.3, -4.5, 1.3, 0.7]]:
		var w: float = q4[2]
		var h: float = q4[3]
		h_rock(on(float(q4[0]), float(q4[1])), [[-0.3, w * 1.1, w * 0.85, 0, 0], [h * 0.5, w * 0.9, w * 0.65, 0, 0], [h, w * 0.45, w * 0.35, 0.1, 0]], 8, 0.35, ["dark", "stone"], "grave")
		_solid(on(float(q4[0]), float(q4[1]), h * 0.5), Vector3(w * 1.6, h, w * 1.2))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _rose_window:1504")
	for i in 13:                                           # splinters of the same about it
		var a4 := lerpf(PI * 0.95, TAU + 0.15, float(i) / 12.0)
		var o4 := on(cos(a4) * rr(3.0, 5.2), -3.5 + sin(a4) * rr(1.4, 2.6))
		h_spire(o4, rr(0.4, 1.3), rr(0.10, 0.22), rr(-0.4, 0.4), ["crystalrose", "crystalblue", "rose"][posmod(i, 3)], posmod(i, 3) == 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _rose_window:1508")
	_solid(ce, Vector3(4.8, 4.8, 0.4))


## One crystal: six sides, a cut point, leaning a little.
func h_spire(o: Vector3, high: float, rad: float, lean: float, role: String, lit := false) -> void:
	var zzt := Time.get_ticks_usec()
	var b := Basis(Vector3.BACK, lean) * Basis(Vector3.RIGHT, rr(-0.2, 0.2))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_spire:1514")
	var turn := r() * TAU
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_spire:1515")
	h_loft(h_tilted([h_ring(Vector3(0, -0.15, 0), rad * 0.85, rad * 0.85, 6, 0.10, turn), h_ring(Vector3(0, high * 0.72, 0), rad, rad, 6, 0.10, turn), h_ring(Vector3(rad * 0.2, high, 0), rad * 0.10, rad * 0.10, 6, 0.0, turn)], o, b), [role], role, rr(0.95, 1.2), STONE, lit)


## Sixty spires in rows on grey rock; the note runs down each, and the dust dances to it.
func _tuning_field() -> void:
	var zzt := Time.get_ticks_usec()
	var rise := func(x: float, z: float) -> float: return 0.05 + 0.17 * maxf(-z - 1.0, 0.0) + 0.05 * sin(x * 1.3 + z)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tuning_field:1521")
	h_skin(24, 16, func(u: float, w: float) -> Vector3:
		var x := lerpf(-8.6, 8.6, u)
		var z := lerpf(2.2, -11.4, w)
		var e := maxf(pow(absf(x) / 8.6, 6.0), pow(absf(z + 4.6) / 6.8, 8.0))
		return on(x * (1.0 - 0.10 * absf(sin(z * 1.1))), z, float(rise.call(x, z)) * (1.0 - e) - 0.3 * e),
		func(_m: Vector3, _nm: Vector3) -> Color: return h_shade("grave" if r() < 0.6 else "stone", r(), 0.72), Vector3.UP)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tuning_field:1527")
	var count := 0
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tuning_field:1528")
	for row in 10:                                         # ten rows going away from him, six in each
		for k in 6:
			var x2 := (float(row) - 4.5) * 1.62 + 0.10 * sin(float(k) * 2.0 + float(row)) + rr(-0.10, 0.10)
			var z2 := -1.3 - 1.62 * float(k) + 0.30 * sin(float(row) * 1.7) + rr(-0.12, 0.12)
			var h := rr(0.62, 0.85) + 0.085 * float(k)
			var o := on(x2, z2, float(rise.call(x2, z2)))
			var rings_here := posmod(k + row * 2, 6)       # where the pulse stands in this row just now
			var role := "crystalrose" if posmod(row, 2) == 1 else "crystalblue"
			h_spire(o, h, rr(0.13, 0.18), rr(-0.10, 0.10), ("pink" if posmod(row, 2) == 1 else "ice") if rings_here == 0 else role, rings_here < 2)
			for s in 2:
				h_spire(o + Vector3(rr(-0.24, 0.24), 0, rr(-0.24, 0.24)), h * rr(0.22, 0.42), rr(0.05, 0.08), rr(-0.4, 0.4), role, false)
			_solid(o + Vector3(0, h * 0.5, 0), Vector3(0.32, h, 0.32))
			count += 1
			if rings_here < 2:                             # dust standing in rings about the one that sounds
				for ring in 3:
					var d := 0.34 + 0.15 * float(ring)
					for s in 14:
						var a := TAU * float(s) / 14.0
						var p0 := o + Vector3(cos(a) * d, 0, sin(a) * d)
						p0.y = gy(p0.x, p0.z) + float(rise.call(p0.x, p0.z)) + 0.055
						gem(p0, 0.030, 0.035 + 0.02 * r(), "snow", false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tuning_field:1549")
	var st := on(1.05, 0.55)                               # her hammer on its stone
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tuning_field:1550")
	h_rock(st, [[-0.2, 0.52, 0.42, 0, 0], [0.30, 0.48, 0.38, 0, 0], [0.38, 0.42, 0.33, 0, 0]], 9, 0.12, ["dark"], "stone")
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tuning_field:1551")
	bough(st + Vector3(-0.28, 0.42, 0.10), st + Vector3(0.18, 0.43, -0.06), 0.022, 0.020, "wood", 6, 0.0, 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tuning_field:1552")
	_put(st + Vector3(0.20, 0.445, -0.065), 0.33, func() -> void: box(Vector3.ZERO, Vector3(0.085, 0.085, 0.24), DULL))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tuning_field:1553")
	_solid(st + Vector3(0.1, 0.2, 0), Vector3(0.7, 0.4, 0.7))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _tuning_field:1554")
	for i in 9:
		var a3 := lerpf(PI + 0.2, TAU - 0.2, float(i) / 8.0)
		var o3 := on(cos(a3) * 8.6, -5.5 + sin(a3) * 6.2)
		var w3 := rr(0.7, 1.4)
		var h3 := rr(1.2, 2.4)
		h_rock(o3, [[-0.4, w3 * 1.2, w3, 0, 0], [h3 * 0.6, w3 * 0.8, w3 * 0.7, 0, 0], [h3, w3 * 0.35, w3 * 0.3, 0.1, 0]], 7, 0.38, ["grave", "stone"], "stone")
		_solid(o3 + Vector3(0, h3 * 0.4, 0), Vector3(w3 * 1.6, h3 * 0.8, w3 * 1.4))


func h_foxglove(o: Vector3, high: float, role: String) -> void:
	var zzt := Time.get_ticks_usec()
	var lean := Vector3(rr(-0.10, 0.10), 1.0, rr(-0.10, 0.10)) * high
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_foxglove:1565")
	limb(PackedVector3Array([o, o + lean]), PackedFloat32Array([0.018, 0.008]), "fern", 3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_foxglove:1566")
	for k in 5:
		var a := TAU * float(k) / 5.0 + r()
		leaf(o, Vector3(cos(a), 0.6, sin(a)), high * 0.30, high * 0.11, Vector3.UP, col("fern", r(), 0.8), col("fern", r(), 1.2), 0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_foxglove:1569")
	for k in 13:
		var t := 0.36 + 0.60 * float(k) / 12.0
		var a2 := GOLDEN * float(k)
		var s := high * 0.085 * (1.25 - t * 0.85)
		var d := Vector3(cos(a2), -0.55, sin(a2)).normalized()
		var p0 := o + lean * t
		var tip := p0 + d * s * 1.9
		var u := d.cross(Vector3.UP).normalized() * s * 0.62
		var w := d.cross(u).normalized() * s * 0.62
		for q: Array in [[u, w], [w, -u], [-u, -w], [-w, u]]:
			h_face(p0, tip + (q[0] as Vector3), tip + (q[1] as Vector3), (q[0] as Vector3) + (q[1] as Vector3), col(role, r(), 1.05))
		h_face(tip + u, tip + w, tip - u, d, col("pink", 0.9, 1.0))
		h_face(tip + u, tip - w, tip - u, d, col("pink", 0.9, 1.0))


## One round of sun in the dark wood, every flower for a mile inside it, and the oak whose place it was.
func _drowned_light() -> void:
	var zzt := Time.get_ticks_usec()
	patch(0, -1.2, 11.0, 10.0, "leaf", 0.02, 5, 40, 0.08, 0.32)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _drowned_light:1587")
	patch(0, -0.6, 3.25, 3.1, "grass", 0.05, 4, 40, 0.02, 1.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _drowned_light:1588")
	for q: Array in [["yew", -7.6, -5.0, 1.5], ["yew", 5.6, -5.0, 1.55], ["oak_b", -1.4, -8.6, 1.15], ["yew", -8.4, 0.2, 1.4], ["yew", 7.8, -0.6, 1.45], ["yew", 2.6, -7.4, 1.3], ["yew", -4.4, -8.8, 1.6], ["yew", 6.6, -8.8, 1.6]]:
		_tree(on(float(q[1]), float(q[2])), String(q[0]), float(q[3]))
		_solid(on(float(q[1]), float(q[2]), 1.2), Vector3(0.8, 2.4, 0.8))
	# foxgloves, thick at the round's edge, low before him
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _drowned_light:1592")
	for i in 62:
		var a := GOLDEN * float(i) + 0.3
		var d := 1.15 + 1.85 * sqrt((float(i) + 0.5) / 62.0)
		var x := cos(a) * d
		var z := -0.6 + sin(a) * d * 0.95
		if absf(x) < 0.85 and z > -1.5:
			continue
		h_foxglove(on(x, z, 0.04), rr(0.75, 1.15) * (1.0 if z > -0.6 else 1.35), ["rose", "crystalrose", "violet", "featherwhite", "crystalrose"][posmod(i, 5)])
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _drowned_light:1600")
	tufts(0, -0.6, 3.0, 2.85, 150, "grass", 0.42, "", 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _drowned_light:1601")
	tufts(0, -0.6, 2.95, 2.8, 46, "moss", 0.34, "yolk", 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _drowned_light:1602")
	tufts(0, -0.6, 2.95, 2.8, 40, "moss", 0.40, "white", 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _drowned_light:1603")
	tufts(0, -0.6, 2.95, 2.8, 26, "moss", 0.36, "crystalblue", 0.8)
	# the light itself, coming down aslant: dust and midges caught in it
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _drowned_light:1605")
	var sun := Vector3(-0.30, 1.0, -0.18)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _drowned_light:1606")
	for i in 120:
		var a2 := r() * TAU
		var d2 := 3.0 * sqrt(r()) if posmod(i, 2) == 0 else rr(2.75, 3.05)
		var h := rr(0.6, 11.0)
		var o := on(cos(a2) * d2, -0.6 + sin(a2) * d2 * 0.95) + sun * h
		var l := rr(0.5, 1.9)
		var w := rr(0.006, 0.014)
		h_face(o - Vector3(w, 0, 0), o + Vector3(w, 0, 0), o + sun * l, Vector3(-0.3, 0.8, 0.5), h_shade("flame", r(), 1.3))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _drowned_light:1614")
	for i in 44:
		var a3 := r() * TAU
		var d3 := 2.9 * sqrt(r())
		var h2 := rr(0.5, 5.0)
		gem(on(cos(a3) * d3, -0.6 + sin(a3) * d3) + sun * h2, 0.018, 0.018, "firefly", true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _drowned_light:1619")
	for i in 14:                                           # butterflies
		var b := on(rr(-2.4, 2.4), rr(-2.6, 1.6), rr(0.9, 2.3))
		var u := Vector3(rr(-1, 1), 0.1, rr(-1, 1)).normalized()
		var sd2 := u.cross(Vector3.UP).normalized()
		for s: float in [-1.0, 1.0]:
			leaf(b, sd2 * s + Vector3(0, 0.7, 0) + u * 0.4, 0.12, 0.10, Vector3.UP, col(["orange", "white", "skyblue"][posmod(i, 3)], 0.5), col(["orange", "white", "skyblue"][posmod(i, 3)], 0.9, 1.1), 0.6)
	# the oak that fell: its root plate stands at the edge of the round, the trunk goes back into the dark
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _drowned_light:1626")
	var rp := on(-3.9, -2.9, 0.75)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _drowned_light:1627")
	var back := Vector3(-0.62, 0.0, -0.78)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _drowned_light:1628")
	limb(PackedVector3Array([rp, rp + back * 3.0 + Vector3(0, 0.05, 0), rp + back * 6.5 + Vector3(0, -0.05, 0)]), PackedFloat32Array([0.80, 0.68, 0.55]), "bark", 11, 0.2, 1.7)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _drowned_light:1629")
	_solid(rp + back * 3.2, Vector3(1.4, 1.5, 6.4), 0.67)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _drowned_light:1630")
	var face := -back
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _drowned_light:1631")
	var rt := face.cross(Vector3.UP).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _drowned_light:1632")
	for i in 34:
		var a4 := TAU * (float(i) + rr(-0.3, 0.3)) / 34.0
		var l2 := rr(1.5, 2.5) if posmod(i, 3) == 0 else rr(0.9, 1.6)
		var u2 := rt * cos(a4) + Vector3(0, sin(a4), 0)
		var mid := rp + u2 * l2 * 0.55 + face * rr(0.0, 0.25)
		var to := mid + (rt * cos(a4 + rr(-0.5, 0.5)) + Vector3(0, sin(a4 + rr(-0.4, 0.4)), 0) + face * rr(-0.3, 0.4)) * l2 * 0.5
		mid.y = maxf(mid.y, rp.y - 0.75)
		to.y = maxf(to.y, rp.y - 0.85)
		var w2 := 0.17 if posmod(i, 3) == 0 else 0.09
		limb(PackedVector3Array([rp, mid, to]), PackedFloat32Array([w2, w2 * 0.6, 0.012]), "bark", 5, 0.3, 0.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _drowned_light:1642")
	for i in 9:
		var a5 := TAU * float(i) / 9.0
		mass(rp + (rt * cos(a5) + Vector3(0, sin(a5), 0)) * 0.72 + face * 0.08, Vector3(0.48, 0.48, 0.42), "earth", 0.5, 0.95, 0.0, 0.9, STONE, -2.0, "moss", 0.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _drowned_light:1645")
	_solid(rp + Vector3(0, 0.4, 0), Vector3(2.6, 2.6, 0.9), 0.67)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _drowned_light:1646")
	for i in 16:
		var a6 := r() * TAU
		var o6 := on(cos(a6) * rr(4.2, 7.0), -1.2 + sin(a6) * rr(3.8, 6.0))
		if absf(o6.x) > 1.2 or o6.z < -3.0:
			_fern(o6, rr(0.8, 1.3))


## The sleeper's shape as a height over the ground: x along him from the crown of his head, z across.
func h_king(x: float, z: float) -> float:
	var zzt := Time.get_ticks_usec()
	var h := 0.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_king:1656")
	h = maxf(h, 1.05 * exp(-pow((x + 3.55) / 0.75, 2.0) - pow((z + 3.8) / 0.85, 2.0)))             # throat and beard
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_king:1657")
	h = maxf(h, 2.75 * sqrt(maxf(1.0 - pow((x + 1.95) / 1.55, 2.0) - pow((z + 3.0) / 1.45, 2.0), 0.0)))    # the shoulder: a hill
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_king:1658")
	h = maxf(h, 2.05 * sqrt(maxf(1.0 - pow(absf(x + 0.55) / 2.6, 2.4) - pow(absf(z + 4.5) / 1.9, 2.4), 0.0)))    # chest
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_king:1659")
	h = maxf(h, 1.55 * sqrt(maxf(1.0 - pow(absf(x - 2.1) / 2.2, 2.2) - pow(absf(z + 4.4) / 1.6, 2.2), 0.0)))     # belly
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_king:1660")
	h = maxf(h, 2.30 * sqrt(maxf(1.0 - pow((x - 4.15 - 0.2 * (z + 4.6)) / 0.95, 2.0) - pow((z + 4.7) / 0.95, 2.0), 0.0)))   # a knee drawn up
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_king:1661")
	h = maxf(h, 1.05 * sqrt(maxf(1.0 - pow((x - 5.6) / 1.6, 2.0) - pow((z + 4.2) / 0.85, 2.0), 0.0)))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd h_king:1662")
	return h


## The one who lay down to listen: twelve metres of stone under moss, a birch between his fingers.
func _moss_king() -> void:
	var zzt := Time.get_ticks_usec()
	patch(0, -2.6, 9.4, 5.6, "moss", 0.02, 5, 40, 0.08, 0.42)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1668")
	var y := gy(0, -4.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1669")
	h_skin(48, 22, func(u: float, w: float) -> Vector3:
		var x := lerpf(-4.8, 7.4, u)
		var z := lerpf(-1.3, -6.7, w)
		var h := h_king(x, z)
		var rough := 0.16 * (VoxelVolume.hash3(int(x * 3.0 + 60.0), int(z * 3.0 + 60.0), sd) - 0.5)
		return Vector3(x, lerpf(gy(x, z), y, clampf(h, 0.0, 1.0)) + (h + rough if h > 0.05 else -0.12), z),
		func(m: Vector3, nm: Vector3) -> Color:
			var q := nm.y + 0.30 * (r() - 0.5)
			if q > 0.16:
				return h_shade("moss" if r() < 0.7 else "leaf", r(), 0.62 + 0.22 * nm.y)
			return h_shade("dark" if q < -0.05 else "stone", r(), 0.85), Vector3(0, 1, 0.35))
	# the head: his profile cut across the sky, slice behind slice, rolled a little this way
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1681")
	var line := PackedVector2Array([Vector2(-1.85, -0.3), Vector2(-2.02, 0.7), Vector2(-1.72, 1.42), Vector2(-1.20, 1.80), Vector2(-0.70, 1.98), Vector2(-0.50, 1.66), Vector2(-0.18, 1.98), Vector2(0.10, 2.42), Vector2(0.27, 2.32), Vector2(0.31, 1.82),
		Vector2(0.47, 1.90), Vector2(0.60, 1.74), Vector2(0.75, 1.86), Vector2(0.90, 1.66), Vector2(1.16, 1.86), Vector2(1.46, 1.82), Vector2(1.55, 1.30), Vector2(1.25, 0.75), Vector2(1.30, -0.3)])
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1683")
	var cheek := PackedVector2Array([Vector2(-1.72, -0.3), Vector2(-1.85, 0.7), Vector2(-1.58, 1.30), Vector2(-1.12, 1.60), Vector2(-0.72, 1.76), Vector2(-0.50, 1.24), Vector2(-0.16, 1.32), Vector2(0.10, 1.60), Vector2(0.27, 1.62), Vector2(0.34, 1.56),
		Vector2(0.48, 1.52), Vector2(0.60, 1.44), Vector2(0.75, 1.46), Vector2(0.90, 1.44), Vector2(1.12, 1.42), Vector2(1.30, 1.28), Vector2(1.34, 1.02), Vector2(1.10, 0.65), Vector2(1.12, -0.3)])
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1685")
	var temple := PackedVector2Array([Vector2(-1.60, -0.3), Vector2(-1.72, 0.7), Vector2(-1.45, 1.22), Vector2(-1.05, 1.48), Vector2(-0.70, 1.58), Vector2(-0.46, 1.52), Vector2(-0.16, 1.54), Vector2(0.10, 1.55), Vector2(0.27, 1.52), Vector2(0.38, 1.49),
		Vector2(0.50, 1.45), Vector2(0.62, 1.40), Vector2(0.75, 1.35), Vector2(0.90, 1.29), Vector2(1.05, 1.20), Vector2(1.16, 1.06), Vector2(1.18, 0.86), Vector2(1.02, 0.55), Vector2(1.0, -0.3)])
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1687")
	var hc := Vector3(-5.35, y, -3.55)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1688")
	var roll := Basis(Vector3.RIGHT, 0.45)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1689")
	var slices: Array = []
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1690")
	for q: Array in [[-1.32, 2.0, 0.45], [-1.12, 2.0, 0.76], [-0.80, 1.7, 0.98], [-0.50, 0.75, 1.0], [-0.20, 0.10, 1.0], [0.0, 0.0, 1.02], [0.20, 0.10, 1.0], [0.50, 0.75, 1.0], [0.80, 1.7, 0.98], [1.12, 2.0, 0.76], [1.32, 2.0, 0.45]]:
		var ring := PackedVector3Array()
		for k in line.size():
			var w2 := line[k].lerp(cheek[k], minf(float(q[1]), 1.0)).lerp(temple[k], maxf(float(q[1]) - 1.0, 0.0))
			w2 = Vector2(-0.25, 0.5).lerp(w2, float(q[2]))
			ring.append(hc + roll * Vector3(w2.x * 1.12, w2.y * 1.12, float(q[0]) * 1.05))
		slices.append(ring)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1697")
	h_face_skin(slices, ["moss", "moss", "stone", "stone", "stone", "stone", "stone", "stone", "stone", "moss"], 0.88)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1698")
	for s: float in [-1.0, 1.0]:                           # closed lids, and ferns for eyebrows
		h_lump(hc + roll * Vector3(-0.42, 1.50, 0.50 * s), Vector3(0.24, 0.17, 0.22), "stone", 0.10, 1.0)
		for k in 7:
			var eo := hc + roll * Vector3(-0.80, 2.14 - 0.05 * float(k), s * (0.14 + 0.115 * float(k)))
			for j in 3:
				leaf(eo, Vector3(rr(-0.9, -0.1), rr(0.35, 0.8), s * 0.35 + rr(-0.3, 0.5)), 0.44, 0.15, Vector3.UP, col("fern", r(), 0.9), col("fern", r(), 1.4), 0.4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1704")
	h_loft([h_ring(hc + roll * Vector3(-0.70, 0.45, 1.34), 0.18, 0.12, 8), h_ring(hc + roll * Vector3(-0.72, 0.80, 1.36), 0.34, 0.14, 8), h_ring(hc + roll * Vector3(-0.78, 1.10, 1.24), 0.20, 0.08, 8)], ["stone"], "stone")    # his ear
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1705")
	for i in 110:                                          # a beard and hair of hanging moss
		var beard := i < 60
		var bz := rr(-0.9, 1.15)
		var bo := hc + roll * (Vector3(rr(1.0, 1.55), rr(0.3, 1.35) - 0.35 * absf(bz), bz) if beard else Vector3(rr(-2.25, -1.55), rr(0.5, 1.75) - 0.2, bz))
		leaf(bo, Vector3(0.5 if beard else -0.7, -0.55, rr(-0.1, 0.7)), rr(0.4, 0.75), 0.17, Vector3(0, 0.8, 0.5), col("moss", r(), 0.6), col("moss", r(), 1.1), 0.4)
	# the arm he sleeps before: down from the shoulder, along the ground, and the hand
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1711")
	bark_gain = 0.78
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1712")
	limb(PackedVector3Array([Vector3(-1.85, y + 1.55, -2.75), Vector3(-1.2, y + 1.25, -1.90), Vector3(-0.6, y + 0.82, -1.50), Vector3(0.1, y + 0.60, -1.30), Vector3(0.8, y + 0.50, -1.25), Vector3(1.5, y + 0.44, -1.35), Vector3(2.1, y + 0.40, -1.45), Vector3(2.6, y + 0.40, -1.5)]), PackedFloat32Array([0.80, 0.76, 0.66, 0.60, 0.58, 0.50, 0.40, 0.38]), "moss", 11, 0.38)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1713")
	bark_gain = 0.95
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1714")
	mass(Vector3(3.15, y + 0.34, -1.5), Vector3(0.80, 0.40, 0.72), "stone", 0.16, 0.95, 0.0, 0.95, STONE, -0.8, "moss", 0.80)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1715")
	for k in 5:                                            # five fingers, bent over the turf
		var fz: float = [-2.15, -1.80, -1.42, -1.02, -0.62][k]
		var fl: float = [1.15, 1.45, 1.55, 1.40, 0.80][k]
		var spread := (fz + 1.45) * 0.45
		var root := Vector3(3.55 if k < 4 else 2.95, y + 0.42, fz * 0.75 - 0.38)
		var tip := Vector3(root.x + fl, y - 0.08, fz + spread)
		limb(PackedVector3Array([root, root.lerp(tip, 0.36) + Vector3(0, 0.34, 0), root.lerp(tip, 0.70) + Vector3(0, 0.24, 0), tip]), PackedFloat32Array([0.215, 0.20, 0.175, 0.13]), "stone", 9, 0.12, 0.9 if k != 2 else 0.4)
		mass(root.lerp(tip, 0.36) + Vector3(0, 0.36, 0), Vector3(0.22, 0.17, 0.21), "stone", 0.15, 1.05, 0.0, 0.95, WOOD, -1.0, "moss", 0.7)
		mass(tip + Vector3(-0.08, 0.16, 0), Vector3(0.14, 0.05, 0.10), "bone", 0.1, 0.8, 0.0, 0.95, WOOD)      # and the nails
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1724")
	_tree(on(4.62, -1.62), "birch_young", 0.85)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1725")
	_solid(Vector3(-5.25, y + 0.9, -3.7), Vector3(3.0, 1.8, 2.1))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1726")
	_solid(Vector3(-0.6, y + 1.0, -4.3), Vector3(5.2, 2.2, 3.2))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1727")
	_solid(Vector3(3.8, y + 0.7, -4.6), Vector3(4.4, 1.6, 1.9))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1728")
	_solid(Vector3(2.4, y + 0.4, -1.6), Vector3(4.8, 0.9, 1.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1729")
	for i in 24:
		var fx := rr(-7.8, 7.8)
		var o := on(fx, -6.6 + rr(-0.6, 0.5)) if posmod(i, 2) == 0 else on(fx, rr(-1.1, -0.2))
		if absf(o.x) < 1.4 and o.z > -1.6:
			continue
		_fern(o, rr(0.6, 1.15))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1735")
	for q: Vector2 in [Vector2(-1.9, -3.0), Vector2(0.8, -4.4), Vector2(4.1, -4.6), Vector2(-0.6, -4.9), Vector2(2.3, -4.0)]:
		_fern(Vector3(q.x, y + h_king(q.x, q.y) - 0.05, q.y), rr(0.6, 0.95))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1737")
	for i in 9:
		var mx := rr(-1.2, 3.2)
		_mushroom(Vector3(mx, y + h_king(mx, -4.0), -4.0), rr(0.10, 0.2), rr(0.08, 0.15), "capred", true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1740")
	_tree(on(-8.0, -6.8), "oak_b", 1.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1741")
	_tree(on(7.6, -7.2), "yew", 1.35)
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1742")
	_solid(on(-8.0, -6.8, 1.2), Vector3(0.9, 2.4, 0.9))
	zzt = LoadTrace.zz(zzt, "scenic_forms_a.gd _moss_king:1743")
	_solid(on(7.6, -7.2, 1.2), Vector3(0.9, 2.4, 0.9))
