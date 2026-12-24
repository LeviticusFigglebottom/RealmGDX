extends RefCounted
## The elder tree: an oak three times the height of its neighbours. Between its roots lie old offerings (a horseshoe, a child's carved
## bird), ribbons hang from the lowest bough, and an owl watches from it, turning its head.
##   plan    from the seed: a single `bole`; a `split` one, two trunks with a gate between that join overhead; a `hollow` one, struck by
##           lightning once, a small shrine burning inside; a `leaning` one, its long arm held up on props somebody still renews
##   card    ritual: at the bark worn pale by palms (a hand glows, the wood sprouts round it); rest: in the bay of two roots
##   wear    dead boughs, moss; abandoned: no ribbons, no lights; ruined: half its crown gone

const L := preload("res://world/pois/bodies/y/land_shapes.gd")


static func plan(spec: Dictionary) -> Dictionary:
	var s := int(spec["seed"])
	var u := func(n: int) -> float: return VoxelVolume.hash3(s, n, 37)
	var form: String = ["bole", "split", "hollow", "leaning"][L.pick(s, 21, 4)]
	var side := 1.0 if float(u.call(2)) < 0.5 else -1.0
	return {"form": form, "side": side, "r": {"bole": 1.55, "split": 1.05, "hollow": 1.95, "leaning": 1.45}[form] + 0.25 * float(u.call(3)),
		"top": 20.5 + 2.5 * float(u.call(4)), "wide": 8.6 + 1.2 * float(u.call(5)), "fork": 6.4 + 1.2 * float(u.call(6)),
		"owl": Vector3(-side * 2.6, 4.75, 2.3)}


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var p := plan(spec)
	var form: String = p["form"]
	var side: float = p["side"]
	var r: float = p["r"]
	var old := float(spec["wear"])
	var m := L.seat_marks(spec)
	var bark := L.tones(c, "bark")
	var o := Vector3(c.cx, float(c.ground_m(0.0, 0.0)), c.cz)
	_floor(c, m)
	# The trunk or trunks, from the earth to the fork.
	var lean := Vector3(side * (2.6 if form == "leaning" else 0.3), 0.0, -0.4)
	var fork := Vector3(0, float(p["fork"]), 0) + lean
	if form == "split":
		for s: float in [-1.0, 1.0]:
			_trunk(c, bark, o, [Vector3(s * 2.0, -0.6, 0), Vector3(s * 2.1, 2.2, 0.0), Vector3(s * 1.35, 5.0, -0.1), Vector3(0.1 * s, float(p["fork"]) - 0.6, -0.2)], [r * 1.35, r, r * 0.92, r * 0.95], 7, s * 0.5)
	else:
		var way := [Vector3(0, -0.6, 0), Vector3(0, 1.4, 0), lean * 0.35 + Vector3(0, float(p["fork"]) * 0.5, 0), fork]
		if form == "leaning":
			way = [Vector3(-side * 0.5, -0.6, 0), Vector3(-side * 0.3, 1.4, 0), Vector3(side * 0.9, 4.2, 0), fork]
		_trunk(c, bark, o, way, [r * 1.35, r, r * 0.88, r * 0.8], 9, 0.7 * side)
	_roots(c, bark, p, o)
	_crown(c, spec, p, bark, o, fork)
	_low_bough(c, spec, p, bark, o, m)
	if form == "hollow":
		_hollow(c, o, r, m)
	var acts := _acts(c, spec, p, o, bark, m)
	_gifts(c, spec, p, m)
	for a: Array in acts:
		L.hook(c, a[0], a[1], a[2], a[3], Vector2(0.0, 1.0))
	if old > 0.3 and L.grassy(c):
		_moss(c, o, r)


static func _w(o: Vector3, p: Vector3) -> Vector3:
	return o + p * 8.0


## A trunk through `pts` (metres), its bark in ridges that wind round it.
static func _trunk(c: PoiCanvas, tn: PackedInt32Array, o: Vector3, pts: Array, rs: Array, ridges: int, twist: float) -> void:
	for q in pts.size() - 1:
		c.vol.fill_taper(_w(o, pts[q]), _w(o, pts[q + 1]), float(rs[q]) * 8.0, float(rs[q + 1]) * 8.0, PackedInt32Array([tn[1]]))
	for e in ridges:
		var a := TAU * (float(e) + 0.5 * c.h(e, 3)) / float(ridges)
		var id_v := tn[0] if e % 3 == 0 else (tn[2] if e % 3 == 1 else tn[1])
		for q in pts.size() - 1:
			var a0 := a + twist * float(q)
			var a1 := a + twist * float(q + 1)
			var r0 := float(rs[q])
			var r1 := float(rs[q + 1])
			var v0: Vector3 = pts[q] + Vector3(cos(a0), 0, sin(a0)) * r0 * 0.93
			var v1: Vector3 = pts[q + 1] + Vector3(cos(a1), 0, sin(a1)) * r1 * 0.93
			c.vol.fill_taper(_w(o, v0), _w(o, v1), r0 * (1.9 + c.h(e, 5)), r1 * (1.8 + c.h(e, 6)), PackedInt32Array([id_v]))


## A limb through `pts`, thinning; bent, not ruled.
static func _limb(c: PoiCanvas, tn: PackedInt32Array, o: Vector3, a: Vector3, b: Vector3, ra: float, rb: float, bend: float, salt: int) -> Array:
	var way: Array = [a]
	var n := maxi(int(a.distance_to(b) / 2.2), 2)
	for q in range(1, n):
		var t := float(q) / float(n)
		way.append(a.lerp(b, t) + Vector3(c.h(salt, q, 1) - 0.5, (c.h(salt, q, 2) - 0.5) * 0.7 + 0.5 * sin(t * PI), c.h(salt, q, 3) - 0.5) * bend)
	way.append(b)
	for q in n:
		var r0 := lerpf(ra, rb, float(q) / float(n))
		var r1 := lerpf(ra, rb, float(q + 1) / float(n))
		_tube(c, _w(o, way[q]), _w(o, way[q + 1]), r0 * 8.0, r1 * 8.0, tn[(salt + q) % 2 + (1 if ra > 0.4 else 0)])
	return way


## A round limb in quarter-metre cells.
static func _tube(c: PoiCanvas, a: Vector3, b: Vector3, ra: float, rb: float, id_v: int) -> void:
	var n := maxi(int(a.distance_to(b) / 1.5), 1)
	for t in n + 1:
		var p := a.lerp(b, float(t) / float(n))
		var r := maxf(lerpf(ra, rb, float(t) / float(n)), 1.15)
		for e: Vector3 in ([Vector3(1.0, 0.45, 0.45), Vector3(0.45, 1.0, 0.45), Vector3(0.45, 0.45, 1.0), Vector3(0.75, 0.75, 0.75)] if r > 1.6 else [Vector3.ONE]):
			var u := p - e * r
			var v := p + e * r
			c.fill_id(id_v, int(floor(u.x * 0.5)) * 2, maxi(int(floor(u.y * 0.5)) * 2, 1), int(floor(u.z * 0.5)) * 2,
				maxi(int(floor(v.x * 0.5)) * 2 - 1, int(floor(u.x * 0.5)) * 2 + 1), maxi(int(floor(v.y * 0.5)) * 2 - 1, int(floor(u.y * 0.5)) * 2 + 1), maxi(int(floor(v.z * 0.5)) * 2 - 1, int(floor(u.z * 0.5)) * 2 + 1))


static func _roots(c: PoiCanvas, tn: PackedInt32Array, p: Dictionary, o: Vector3) -> void:
	var r: float = p["r"]
	var n := 7
	for q in n:
		var a := PI * 0.5 + 0.55 + (TAU - 1.1) * (float(q) + 0.5 * (c.h(q, 11) - 0.5)) / float(n - 1)    # none before the front
		var long := 3.2 + 3.4 * c.h(q, 12)
		var mid := Vector2.ZERO
		if p["form"] == "split":
			mid = Vector2(2.0 * signf(cos(a)), 0.0)
			if absf(cos(a)) < 0.3:
				continue
		var prev := Vector3(mid.x + cos(a) * r * 0.7, 1.3 + 0.9 * c.h(q, 13), mid.y + sin(a) * r * 0.7)
		var rr := 0.42 + 0.14 * c.h(q, 14)
		var bend := (c.h(q, 15) - 0.5) * 1.3
		for t in range(1, 6):
			var f := float(t) / 5.0
			var aa := a + bend * f * f
			var at := Vector2(mid.x + cos(aa) * (r * 0.7 + long * f), mid.y + sin(aa) * (r * 0.7 + long * f))
			var land := (float(c.ground_m(at.x, at.y)) - o.y) * 0.125
			var nx := Vector3(at.x, land + 0.34 * (1.0 - f) * (1.0 - f) * 3.0 - 0.12 + (0.22 if t == 3 else 0.0), at.y)
			c.vol.fill_taper(_w(o, prev), _w(o, nx), rr * 8.0 * (1.15 - f * 0.7), rr * 8.0 * (1.0 - f * 0.72), PackedInt32Array([tn[(q + t) % 2 + (1 if t == 2 else 0)]]))
			prev = nx


## The crown: a broad dome of leaf masses, light above and dark beneath, each on a limb of its own that comes from a great bough.
static func _crown(c: PoiCanvas, spec: Dictionary, p: Dictionary, bark: PackedInt32Array, o: Vector3, fork: Vector3) -> void:
	var lf := L.tones(c, "leaf")
	var top: float = p["top"]
	var wide: float = p["wide"]
	var ruin := String(spec["state"]) == "ruined"
	var bare := String(c.traits.get("family", "")) == "dark"
	var hurt: float = float(p["side"]) if p["form"] == "hollow" or ruin else 0.0                       # the side the lightning took
	var mid := Vector3(fork.x * 0.8, top * 0.62, -0.6)
	var on: Array = []                                                                                  # points along the great boughs
	var n := 5
	for q in n:
		var a := TAU * (float(q) + 0.6 * c.h(q, 21)) / float(n) + 0.3
		var up := 0.15 + 0.6 * c.h(q, 22)
		var e := mid + Vector3(cos(a) * wide * 0.72 * sqrt(1.0 - up * up * 0.6), up * (top - mid.y) * 0.8 - 1.0, sin(a) * wide * 0.66)
		var dead := hurt != 0.0 and cos(a) * hurt > 0.45
		var from := fork + Vector3(0, -1.6 + 1.6 * c.h(q, 23), 0)
		var way := _limb(c, bark, o, from, e if not dead else from.lerp(e, 0.75), 0.5, 0.18, 1.3, 100 + q)
		if dead:                                                                                        # bare, its fingers up
			var z: Vector3 = way[way.size() - 1]
			for t in 3:
				_limb(c, L.tones(c, "deadwood"), o, z, z + Vector3((c.h(q, t, 31) - 0.3) * 2.0 * hurt, 1.2 + 1.4 * c.h(q, t, 32), (c.h(q, t, 33) - 0.5) * 3.0), 0.18, 0.08, 0.5, 200 + q * 3 + t)
			continue
		on.append_array(way.slice(1))
	_limb(c, bark, o, fork + Vector3(0, -0.8, 0), Vector3(mid.x * 0.9, top - 4.0, mid.z), 0.7, 0.25, 1.2, 120)          # its leader
	on.append(Vector3(mid.x * 0.9, top - 4.0, mid.z))
	on.append(fork.lerp(Vector3(mid.x * 0.9, top - 4.0, mid.z), 0.6))
	# One great dome over all, and seven lesser masses about its hem and shoulder.
	if not bare and hurt == 0.0:
		var t := c.h(1, 40) * TAU
		var d := Vector3(cos(t), 0.0, sin(t)) * wide * 0.2
		_mass(c, lf, _w(o, mid + d + Vector3(0.0, (top - mid.y) * 0.4, 0.0)), Vector3(wide * 0.62, (top - mid.y) * 0.55, wide * 0.56) * 8.0, 0.55, 3)
		_mass(c, lf, _w(o, mid - d * 1.3 + Vector3(0.0, (top - mid.y) * 0.2, 0.0)), Vector3(wide * 0.55, (top - mid.y) * 0.5, wide * 0.6) * 8.0, 0.5, 5)
	elif not bare:                                                                                      # what the lightning left of it
		_mass(c, lf, _w(o, mid + Vector3(-hurt * wide * 0.3, (top - mid.y) * 0.4, 0.0)), Vector3(wide * 0.5, (top - mid.y) * 0.48, wide * 0.6) * 8.0, 0.55, 3)
	for q in 6:
		var a := TAU * (float(q) + 0.45 * c.h(q, 41)) / 6.0 + wide * 7.0
		if hurt != 0.0 and cos(a) * hurt > 0.3 or bare and c.h(q, 48) < 0.4:
			continue
		var v: float = [-0.28, 0.1, -0.1, 0.22][q % 4] + 0.16 * (c.h(q, 43) - 0.5)
		var big := 2.5 + 0.9 * c.h(q, 42)
		var out := (wide - big * 0.9) * (1.0 if v < 0.0 else 0.82)
		var at := mid + Vector3(cos(a) * out, v * (top - mid.y) + 0.4, sin(a) * out * 0.95)
		var best: Vector3 = on[0]
		for w: Vector3 in on:
			if w.distance_squared_to(at) < best.distance_squared_to(at):
				best = w
		_limb(c, bark, o, best, at, 0.2, 0.15, 0.6, 300 + q)
		_mass(c, lf, _w(o, at), Vector3(big, big * (0.52 + 0.14 * c.h(q, 46)), big * (0.85 + 0.2 * c.h(q, 49))) * 8.0, 0.42 + 0.3 * v, q)


## One mass of leaves in half-metre tufts (the cells it is drawn in from afar as well), sprays hanging under it.
static func _mass(c: PoiCanvas, lf: PackedInt32Array, ctr: Vector3, r: Vector3, light: float, salt: int) -> void:
	var nt := lf.size()
	var ky := int(floor(ctr.y / 4.0))
	var cold := L.family(c) == "cold"
	for y in range(int((ctr.y - r.y * 0.42) / 4.0) * 4, int(ctr.y + r.y) + 1, 4):
		if y < 4 or y > c.sy - 8:
			continue
		var v := (float(y) + 2.0 - ctr.y) / r.y
		var id_v := L.tones(c, "snow")[1] if cold and float(y) + 4.0 > ctr.y + r.y * (0.72 if r.x < 36.0 else 0.8) else lf[clampi(int((light + float(y / 4 - ky) * 0.13) * float(nt)), 0, nt - 1)]
		for z in range(int((ctr.z - r.z * 1.25) / 4.0) * 4, int(ctr.z + r.z * 1.25) + 1, 4):
			var w := (float(z) + 2.0 - ctr.z) / r.z
			var from := 99999
			var to := -1
			for x in range(int((ctr.x - r.x * 1.25) / 4.0) * 4, int(ctr.x + r.x * 1.25) + 5, 4):
				var u := (float(x) + 2.0 - ctr.x) / r.x
				var a := atan2(w, u)
				var lobe := 1.0 + 0.16 * sin(a * 3.0 + float(salt)) + 0.1 * sin(a * 5.0 + float(salt) * 2.3)
				if (u * u + w * w) / (lobe * lobe) + v * v < 1.0:
					from = mini(from, x)
					to = x + 3
			if to > 0:
				c.vol.fill_box(Vector3i(maxi(from, 4), y, maxi(z, 4)), Vector3i(mini(to, c.sx - 5), y + 3, mini(z + 3, c.sz - 5)), id_v)
	for q in 3:
		var i := int(ctr.x + (c.h(salt, q, 51) - 0.5) * r.x * 1.3)
		var k := int(ctr.z + (c.h(salt, q, 52) - 0.5) * r.z * 1.3)
		if i < 5 or k < 5 or i > c.sx - 7 or k > c.sz - 7:
			continue
		var y := int(ctr.y)
		while y > int(ctr.y - r.y) - 1 and c.vol.get_voxel(i, y - 1, k) != 0:
			y -= 1
		c.vol.fill_box(Vector3i(i, y - 2 - int(c.h(salt, q, 53) * 4.0), k), Vector3i(i + 1, y, k + 1), lf[0])


## The lowest bough, over the way in: ribbons on it, small lamps where the place is kept, the owl's perch. The leaning tree's is long
## and rests on props.
static func _low_bough(c: PoiCanvas, spec: Dictionary, p: Dictionary, bark: PackedInt32Array, o: Vector3, m: Dictionary) -> void:
	var side: float = p["side"]
	var owl: Vector3 = p["owl"]
	var from := Vector3(-side * 0.9, 3.6, 0.6) if p["form"] != "split" else Vector3(-side * 1.9, 3.4, 0.4)
	var way := _limb(c, bark, o, from, owl + Vector3(0, -0.3, 0), 0.36, 0.26, 0.2, 400)
	way.append_array(_limb(c, bark, o, owl + Vector3(0, -0.3, 0), Vector3(-side * 5.4, 5.6, 4.2), 0.26, 0.12, 0.5, 401))
	_mass(c, L.tones(c, "leaf"), _w(o, Vector3(-side * 5.6, 6.1, 4.4)), Vector3(14, 9, 13), 0.5, 77)
	_mass(c, L.tones(c, "leaf"), _w(o, Vector3(-side * 7.0, 6.6, 3.2)), Vector3(12, 8, 13), 0.5, 79)
	if p["form"] == "leaning":
		var far := Vector3(side * 7.6, 4.0, 2.4)
		way.append_array(_limb(c, bark, o, Vector3(side * 1.6, 4.9, 0.2), far, 0.5, 0.28, 0.5, 402))
		_mass(c, L.tones(c, "leaf"), _w(o, far + Vector3(side * 1.2, 0.8, 0.3)), Vector3(17, 10, 17), 0.5, 78)
		for q in 2:
			var x := side * (4.4 + 2.6 * q)
			var z := 1.3 + 0.8 * q
			var g := c.ground_m(x, z)
			var top := g
			while top < c.sy - 4 and c.vol.get_voxel(c.vi(x), top, c.vk(z)) == 0 and top - g < 48:
				top += 1
			for s: float in [-1.0, 1.0]:
				c.beam("timber", Vector3(c.vi(x + s * 0.55), g, c.vk(z)), Vector3(c.vi(x), top + 1, c.vk(z)), 2)
	_owl_body(c, o, owl)
	if m["forsaken"]:
		return
	var cols := ["cloth", "accent", "canvas", "cloth"]
	for q in 9:
		var w0: Vector3 = way[q % way.size()]
		var w1: Vector3 = way[(q + 1) % way.size()]
		if w0.distance_to(w1) > 4.0:
			continue
		var at := _w(o, w0.lerp(w1, c.h(q, 61)))
		var i := int(at.x)
		var k := int(at.z)
		var y := int(at.y)
		while y > c.gy and c.vol.get_voxel(i, y, k) != 0:
			y -= 1
		var long := 4 + int(c.h(q, 62) * 7.0)
		if q % 4 == 3:
			c.vol.fill_column(i, k, y - long, y, c.ids("rope")[0])
			c.fill("iron", i, y - long - 1, k, i, y - long - 1, k)
			c.fill("lamp", i, y - long - 2, k, i, y - long - 2, k)
			c.fill("iron", i, y - long - 3, k, i, y - long - 3, k)
			c.light(c.at_m(i, y - long - 2, k), Color("#ffc878"), 0.7, 5.0)
		else:
			c.vol.fill_column(i, k, y - long, y, c.shade(cols[q % 4], q))


static func _owl_body(c: PoiCanvas, o: Vector3, at: Vector3) -> void:
	var w := _w(o, at)
	var i := int(w.x)
	var y := int(w.y)
	var k := int(w.z)
	while y < c.sy - 12 and c.vol.get_voxel(i, y, k) != 0:
		y += 1
	c.fill("deadwood", i - 2, y, k - 1, i + 2, y + 4, k + 1)
	c.fill("bone", i - 1, y + 1, k + 2, i + 1, y + 4, k + 2)
	c.fill("timber", i - 3, y + 1, k - 1, i - 3, y + 4, k + 1)
	c.fill("timber", i + 3, y + 1, k - 1, i + 3, y + 4, k + 1)
	c.fill("timber", i - 1, y - 2, k - 2, i + 1, y, k - 2)
	c.hook("owl", c.at_m(i, y + 5, k), 0.0)


## Struck once and hollow since: a cleft as high as a man, black inside, a figure and its lights in the dark; the scar runs up.
static func _hollow(c: PoiCanvas, o: Vector3, r: float, m: Dictionary) -> void:
	var g := int(o.y)
	var rr := r * 8.0
	c.vol.fill_blob(Vector3(c.cx + 0.5, g + 9, c.cz), Vector3(rr * 0.68, 15.0, rr * 0.68), c.ids("dark"), 0.0)
	c.vol.fill_blob(Vector3(c.cx + 0.5, g + 9, c.cz), Vector3(rr * 0.68 - 1.2, 13.8, rr * 0.68 - 1.2), PackedInt32Array([0]), 0.0)
	for y in range(0, 21):
		var w := int(5.4 * sqrt(maxf(1.0 - pow(float(y) / 21.0, 3.0), 0.0)))
		c.clear(c.cx - w, g + y, c.cz + 1, c.cx + w, g + y, c.cz + int(rr * 1.5))
	for q in 60:                                                          # the scar
		var y := g + 21 + q / 1
		var i := c.cx + int(2.4 * sin(float(q) * 0.13)) - q / 14
		L.mark(c, c.ids("char")[0], i, y, c.cz + int(rr * 1.8), 0, -1, 24)
		L.mark(c, c.ids("deadwood")[0], i + 1, y, c.cz + int(rr * 1.8), 0, -1, 24)
	c.fill("soil", c.cx - 7, g - 1, c.cz - 7, c.cx + 7, g - 1, c.cz + 8)
	var k := c.cz - int(rr * 0.45)
	c.fill("rubble", c.cx - 5, g, k - 1, c.cx + 5, g + 3, k + 2)
	c.fill("timber", c.cx - 1, g + 4, k, c.cx + 1, g + 9, k + 1)          # an old carved mother, her hands gone
	c.fill("bone", c.cx, g + 8, k + 2, c.cx, g + 9, k + 2)
	if not m["forsaken"]:
		for i: int in [-4, -3, 4]:
			c.fill("bone", c.cx + i, g + 4, k + 1, c.cx + i, g + 4, k + 1)
			c.fill("lamp", c.cx + i, g + 5, k + 1, c.cx + i, g + 5, k + 1)
		c.light(Vector3(0, 1.3, 0.1), Color("#ffb060"), 1.6, 5.0)


static func _acts(c: PoiCanvas, spec: Dictionary, p: Dictionary, o: Vector3, bark: PackedInt32Array, m: Dictionary) -> Array:
	var acts: Array = []
	var side: float = p["side"]
	var form: String = p["form"]
	var x: float = {"bole": 0.0, "split": side * 2.0, "hollow": side * 1.15, "leaning": -side * 0.3}[form]
	var i := c.vi(x)
	var g := int(o.y)
	var front := c.vk(3.6)
	# The bark where palms have lain, worn to the pale wood.
	var pale := L.tones(c, "deadwood")
	var kp := front
	while kp > c.vk(0.2) and c.vol.get_voxel(i, g + 11, kp) == 0:
		kp -= 1
	for dy in range(-6, 8):
		for di in range(-5, 6):
			if float(di * di) / 25.0 + float(dy * dy) / 49.0 < 0.8 + 0.3 * c.h(di, dy, 71):
				c.clear(i + di, g + 11 + dy, kp + 1, i + di, g + 11 + dy, kp + 5)
				c.vol.fill_box(Vector3i(i + di, g + 11 + dy, kp - 6), Vector3i(i + di, g + 11 + dy, kp), pale[1] if absi(di) + absi(dy) < 7 else pale[0])
	if PoiBody.did(spec, "ritual"):
		L.hand(c, c.ids("glow")[0], i, g + 9, kp + 5, 0, -1)
		for q in 34:                                                      # it sprouts where he listened
			var a := c.h(q, 72) * TAU
			var rr := 7.0 + 6.0 * c.h(q, 73)
			var ii := i + int(cos(a) * rr * 0.8)
			var y := g + 12 + int(sin(a) * rr)
			for t in 26:
				if c.vol.get_voxel(ii, y, front - t) != 0:
					c.vol.set_voxel(ii, y, front - t + 1, L.tones(c, "leaf")[2])
					if q % 4 == 0:
						c.vol.set_voxel(ii, y, front - t + 2, c.ids("accent")[0])
					break
		c.light(Vector3(x, 1.5, float(p["r"]) + 0.8), Color("#b8f0b0"), 1.0, 5.0)
	acts.append(["act:ritual", x, float(kp - c.cz) * 0.125 + 0.6, PI])
	# The bay of two roots, moss for a seat.
	var sx := side * 2.6
	var sz := 2.7
	if form == "split":
		sx = side * 3.9
	for s: float in [-1.0, 1.0]:
		var a := Vector3(sx - side * 0.6 + s * 0.85, 0.75, sz - 1.4)
		c.vol.fill_taper(_w(o, a), Vector3(c.vi(sx + s * 1.0), float(c.ground_m(sx + s, sz + 0.6)), c.vk(sz + 0.6)), 3.0, 2.0, PackedInt32Array([bark[1]]))
	var yy := c.ground_m(sx, sz - 0.6)
	c.vol.fill_blob(Vector3(c.vi(sx), yy, c.vk(sz - 0.7)), Vector3(5.5, 3.2, 4.0), PackedInt32Array([L.tones(c, "moss")[1]]), 0.2)
	if PoiBody.did(spec, "rest"):
		L.sat_here(c, sx + side * 0.2, sz + 1.5)
	acts.append(["act:rest", sx, sz + 0.5, 0.0])
	return acts


static func _gifts(c: PoiCanvas, spec: Dictionary, p: Dictionary, m: Dictionary) -> void:
	var all := ["horseshoe", "bird", "coins", "doll", "bowl", "candle", "jar", "bird", "flowers", "bread"]
	var n := 9 if not m["forsaken"] else 3
	for q in n:
		var s := -1.0 if q % 2 == 0 else 1.0
		var x := s * (0.95 + 0.33 * float(q / 2) + 0.2 * c.h(q, 81)) + (float(p["side"]) * 2.0 if p["form"] == "split" else 0.0)
		L.gift(c, all[(q + (0 if q < 2 else int(c.h(1, 82) * 5.0))) % all.size()], x, float(p["r"]) * 1.35 + 0.55 + 0.6 * c.h(q, 83))
	if c.h(4, 84) < 0.4 and p["form"] != "split":                         # somebody small lives here, or somebody's child thinks so
		var i := c.vi(-float(p["side"]) * 1.0)
		var g := c.ground_m(0.0, 0.0)
		for y in 6:
			for d in range(-2, 3):
				if y < 5 or absi(d) < 2:
					L.mark(c, c.shade("door", d) if absi(d) < 2 and y < 5 else c.ids("timber")[0], i + d, g + y, c.vk(3.4), 0, -1, 24)
		L.mark(c, c.ids("gold")[0], i + 1, g + 2, c.vk(3.4), 0, -1, 24)


static func _floor(c: PoiCanvas, m: Dictionary) -> void:
	var so := L.tones(c, "soil")
	for q in 9:                                                          # little grows in its shade
		var a := c.h(q, 91) * TAU
		var d := 2.0 + 6.0 * sqrt(c.h(q, 92))
		L.patch(c, so, cos(a) * d, sin(a) * d, 0.5 + 0.9 * c.h(q, 93), 0.5 + 0.8 * c.h(q, 94), 0.6)
	if not m["forsaken"]:
		L.path(c, L.tones(c, "path"), [Vector2(0.3, 10.8), Vector2(-0.3, 8.0), Vector2(0.0, 4.4), Vector2(0.0, 2.6)], 1.0)
	for q in 16:
		var a := c.h(q, 95) * TAU
		var d := 4.6 + 6.0 * c.h(q, 96)
		if absf(cos(a) * d) > 1.2 or sin(a) < 0.0:
			if q % 5 == 0:                                                  # caps in the shade
				var i := c.vi(cos(a) * d)
				var k := c.vk(sin(a) * d)
				var y := c.ground_at(i, k)
				c.fill("bone", i, y, k, i, y + 1, k)
				c.fill("hide", i - 1, y + 2, k - 1, i + 1, y + 2, k + 1)
			else:
				L.tuft(c, cos(a) * d, sin(a) * d, 4)


static func _moss(c: PoiCanvas, o: Vector3, r: float) -> void:
	var tn := L.tones(c, "moss")
	for q in 500:
		var y := int(o.y) + int(pow(c.h(q, 97), 1.6) * 40.0)
		var i := c.cx + int((c.h(q, 98) - 0.5) * r * 26.0)
		L.mark(c, tn[q % tn.size()], i, y, c.cz - int(r * 20.0), 0, 1, int(r * 20.0))


# ------------------------------------------------------------------ the owl's head, which turns

static func parts(spec: Dictionary) -> Array:
	var p := plan(spec)
	if String(spec["state"]) == "ruined":
		return []
	return [{"id": "owl", "at": _head_at(spec, p), "axis": Vector3.UP, "half": Vector3(0.6, 0.6, 0.6), "motion": "sway", "amp": 0.9, "rate": 0.7}]


static func _head_at(spec: Dictionary, p: Dictionary) -> Vector3:
	var at: Vector3 = p["owl"]
	return at + Vector3(0.0625, 1.05 + PoiBody.land_at(spec, 0.0, 0.0), 0.0625)


static func draw_part(_id: String, c: PoiCanvas, _spec: Dictionary) -> void:
	var i := c.cx - 1
	var k := c.cz - 1
	var y := c.gy
	c.fill("deadwood", i - 2, y, k - 1, i + 2, y + 3, k + 1)
	c.fill("bone", i - 2, y + 1, k + 2, i + 2, y + 2, k + 2)
	c.fill("lamp", i - 1, y + 2, k + 2, i - 1, y + 2, k + 2)
	c.fill("lamp", i + 1, y + 2, k + 2, i + 1, y + 2, k + 2)
	c.fill("dark", i, y + 1, k + 3, i, y + 1, k + 3)
	c.fill("timber", i - 2, y + 4, k, i - 2, y + 4, k)
	c.fill("timber", i + 2, y + 4, k, i + 2, y + 4, k)
