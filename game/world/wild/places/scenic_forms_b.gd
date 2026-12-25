extends "res://world/wild/places/scenic_forms.gd"
## The second ten of the scenic places' forms (scenic_forms.gd says how): the acorn bank, the council of lanterns, the last
## haystack, the axe in the oak, the trees with letters on, the house that has moved, the field of bells, the family of the
## hours, the shop on a rope, the stone on a leash.


# ------------------------------------------------------------------ the bank of acorns

func _f_acorn_bank() -> void:
	var zzt := Time.get_ticks_usec()
	const H := 8.8
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_acorn_bank:11")
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_acorn_bank:12")
	var rad := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_acorn_bank:13")
	for i in 10:
		var t := float(i) / 9.0
		pts.append(Vector3(0.10 * sin(t * 3.0), -0.3 if i == 0 else H * t, 0.07 * sin(t * 2.2 + 1.0)))
		rad.append(lerpf(0.66, 0.30, pow(t, 0.9)) * (1.25 if i == 0 else 1.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_acorn_bank:17")
	limb(pts, rad, "dead", 14, 0.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_acorn_bank:18")
	roots(7, 1.0, 0.62, 0.55, "dead", 0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_acorn_bank:19")
	stream(1200)
	# A broken crown, and three stubs of boughs.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_acorn_bank:21")
	for k in 6:
		var a := TAU * float(k) / 6.0
		var o := pts[9] + Vector3(cos(a) * 0.18, -0.05, sin(a) * 0.18)
		limb(PackedVector3Array([o, o + Vector3(cos(a) * 0.05, rr(0.25, 0.8), sin(a) * 0.05)]), PackedFloat32Array([0.10, 0.02]), "dead", 4, 0.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_acorn_bank:25")
	for k in 3:
		var a := 1.1 + 2.2 * float(k)
		var o := along(pts, 0.58 + 0.12 * float(k))
		bough(o, o + Vector3(cos(a) * 1.0, 0.45, sin(a) * 1.0), 0.13, 0.06, "dead", 6, 0.05, 2)
	# The savings: studs in rows all round, thickest where a man looks.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_acorn_bank:30")
	for iy in 70:
		var y := 0.55 + 0.112 * float(iy)
		var t := y / H
		if t > 0.96:
			break
		var ce := along(pts, t)
		var r0 := lerpf(0.66, 0.30, pow(t, 0.9))
		var n := int(TAU * r0 / 0.125)
		for k in n:
			if r() < 0.10 + 0.35 * t:
				continue
			var a := TAU * (float(k) + 0.5 * float(posmod(iy, 2))) / float(n)
			var u := Vector3(cos(a), 0.0, sin(a))
			_stud(ce + u * (r0 * 0.985), u)
	# The brass plate, not quite straight; cups and chips about the foot.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_acorn_bank:45")
	box(Vector3(0.02, 1.52, 0.66), Vector3(0.44, 0.27, 0.025), Basis(Vector3.BACK, 0.05), "metal_yellow", METAL)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_acorn_bank:46")
	for ln in 3:
		plank(Vector3(-0.14, 1.60 - 0.075 * float(ln), 0.676), Vector3(0.16 - 0.05 * float(ln), 1.605 - 0.075 * float(ln), 0.676), 0.022, 0.006, "ink", Vector3.BACK)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_acorn_bank:48")
	for k in 90:
		var a := r() * TAU
		var d := 0.75 + 1.3 * pow(r(), 1.6)
		mass(on(cos(a) * d, sin(a) * d, 0.012), Vector3(0.03, 0.018, 0.03), "log" if posmod(k, 3) != 0 else "straw", 0.3, 1.1, 0.0, 0.95, STONE, -0.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_acorn_bank:52")
	_solid(Vector3(0, 2.0, 0), Vector3(1.15, 4.0, 1.15))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_acorn_bank:53")
	beast("songbird", Vector3(0.0, 3.1, 0.60), 0.0, "stand")


func _stud(o: Vector3, u: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var s := u.cross(Vector3.UP).normalized() * 0.034
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stud:58")
	var h := Vector3(0, 0.040, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stud:59")
	var tip := o + u * 0.040
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stud:60")
	var c0 := col("log", r(), 1.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stud:61")
	var c1 := col("straw", r(), 0.75)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stud:62")
	tri(o - s, o + h, tip, (u + Vector3.UP - s * 9.0).normalized(), c0, c0, c1, Vector3.ZERO, WOOD, Vector2.ZERO)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stud:63")
	tri(o + h, o + s, tip, (u + Vector3.UP + s * 9.0).normalized(), c0, c0, c1, Vector3.ZERO, WOOD, Vector2.ZERO)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stud:64")
	tri(o + s, o - h, tip, (u - Vector3.UP + s * 9.0).normalized(), c0, c0, c1, Vector3.ZERO, WOOD, Vector2.ZERO)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _stud:65")
	tri(o - h, o - s, tip, (u - Vector3.UP - s * 9.0).normalized(), c0, c0, c1, Vector3.ZERO, WOOD, Vector2.ZERO)


# ------------------------------------------------------------------ the council of lanterns

## A gourd with a cut face, lit from within; `face` picks which of them it is.
func _gourd(rad: float, squash: float, face: int, lit := true) -> void:
	var zzt := Time.get_ticks_usec()
	var sides := 16
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _gourd:73")
	var rings := 8
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _gourd:74")
	for j in rings:
		for i in sides:
			var q: Array[Vector3] = []
			for c2: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var th := PI * (0.06 + 0.88 * float(c2.y) / float(rings))
				var ph := TAU * float(c2.x) / float(sides)
				var rib := 1.0 - 0.07 * (0.5 + 0.5 * cos(ph * 8.0))
				q.append(Vector3(sin(th) * cos(ph) * rad * rib, (cos(th) + 0.95) * rad * squash, sin(th) * sin(ph) * rad * rib))
			var mid := (q[0] + q[1] + q[2] + q[3]) * 0.25
			var nm := (mid - Vector3(0, 0.95 * rad * squash, 0)).normalized()
			var cc := col("gourd", VoxelVolume.hash3(3, face, sd), (0.80 + 0.22 * nm.y) * (1.0 if posmod(i, 2) == 0 else 0.90))
			quad(q[0], q[1], q[2], q[3], nm, cc, cc, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _gourd:86")
	limb(PackedVector3Array([Vector3(0, 1.88 * rad * squash, 0), Vector3(0.02, 2.05 * rad * squash + 0.03, 0.01), Vector3(0.06, 2.15 * rad * squash + 0.05, 0.02)]), PackedFloat32Array([0.05, 0.035, 0.025]), "bean", 5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _gourd:87")
	if not lit:
		return
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _gourd:89")
	var at_face := func(x: float, y: float) -> Vector3:      # a point on the front, x across, y up (in radii)
		var up := clampf(y, -0.8, 0.8)
		var ring := sqrt(maxf(1.0 - up * up, 0.05))
		var ph := x / maxf(ring, 0.2)
		return Vector3(sin(ph) * ring * rad * 1.04, (up + 0.95) * rad * squash, cos(ph) * ring * rad * 1.04)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _gourd:94")
	_of(LAMP, func() -> void:
		var wide := 0.26 + 0.05 * float(posmod(face, 3))
		for s: float in [-1.0, 1.0]:
			var ex := s * (0.30 + 0.03 * float(posmod(face, 4)))
			var ey := 0.20 + 0.04 * float(posmod(face, 3))
			var tilt := 0.12 * float(posmod(face, 5) - 2) * s
			_cut(at_face.call(ex - 0.13, ey - 0.06 - tilt), at_face.call(ex + 0.13, ey - 0.06 + tilt), at_face.call(ex + 0.02 * s, ey + 0.17))
		_cut(at_face.call(-0.05, 0.0), at_face.call(0.05, 0.0), at_face.call(0.0, 0.11))
		var curve := 0.16 if posmod(face, 4) != 3 else -0.10       # most of them grin
		var n := 6
		for k in n:
			var x0 := lerpf(-wide - 0.12, wide + 0.12, float(k) / float(n))
			var x1 := lerpf(-wide - 0.12, wide + 0.12, float(k + 1) / float(n))
			var y0 := -0.32 + curve * (x0 * x0) * 5.0
			var y1 := -0.32 + curve * (x1 * x1) * 5.0
			var tooth := 0.05 if posmod(k + face, 2) == 0 else 0.13
			_cut(at_face.call(x0, y0), at_face.call(x1, y1), at_face.call(x1, y1 - tooth))
			_cut(at_face.call(x0, y0), at_face.call(x1, y1 - tooth), at_face.call(x0, y0 - tooth)))


func _cut(a: Vector3, b: Vector3, d: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var cc := col("gourdlit", r())
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _cut:116")
	var nm := Vector3(a.x + b.x + d.x, 0.0, a.z + b.z + d.z).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _cut:117")
	tri(a, b, d, nm, cc, cc, cc, Vector3.ZERO, LAMP, Vector2(a.x, a.z))


func _f_gourd_council() -> void:
	var zzt := Time.get_ticks_usec()
	for k in 130:                                     # leaves nobody sweeps
		var a := r() * TAU
		var d := 0.4 + 4.6 * sqrt(r())
		var o := on(cos(a) * d, sin(a) * d, rr(0.015, 0.04))
		leaf(o, Vector3(rr(-1, 1), rr(0.0, 0.25), rr(-1, 1)), rr(0.12, 0.22), 0.12, Vector3.UP, col("fallleaf", r(), 0.8), col("fallleaf", r(), 1.2), 0.02)
	# Three crooked black trees lean over them.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_gourd_council:127")
	for k in 3:
		var a := deg_to_rad(200.0 + 70.0 * float(k))
		var o := on(cos(a) * 4.6, sin(a) * 4.4)
		_put(o, -a, func() -> void:
			var h := rr(3.4, 4.4)
			var top := Vector3(-rr(1.4, 2.0), h, rr(-0.3, 0.3))
			limb(PackedVector3Array([Vector3(0, -0.2, 0), Vector3(0.25, h * 0.35, 0.1), Vector3(-0.25, h * 0.68, -0.1), top]), PackedFloat32Array([0.30, 0.20, 0.15, 0.08]), "witchbark", 7, 0.4)
			for q in 7:
				var b := float(q) * 2.4
				var s0 := Vector3(0.0, h * rr(0.55, 0.75), 0.0).lerp(top, rr(0.2, 1.0))
				var e := s0 + Vector3(cos(b) * rr(0.7, 1.3), rr(0.1, 0.9), sin(b) * rr(0.7, 1.3))
				limb(PackedVector3Array([s0, s0.lerp(e, 0.5) + Vector3(rr(-0.15, 0.15), rr(-0.2, 0.2), rr(-0.15, 0.15)), e, e + Vector3(rr(-0.3, 0.3), rr(-0.25, 0.3), rr(-0.3, 0.3))]), PackedFloat32Array([0.065, 0.045, 0.025, 0.008]), "witchbark", 5, 0.4)
				for l in 6:
					leaf(s0.lerp(e, rr(0.5, 1.0)), Vector3(rr(-1, 1), -0.6, rr(-1, 1)), 0.16, 0.11, Vector3.UP, col("fallleaf", r(), 0.8), col("fallleaf", r(), 1.2), 0.6)
			_solid(Vector3(0.1, 1.0, 0), Vector3(0.5, 2.0, 0.5)))
	# Nineteen of them in a ring, on stumps and stones and on each other, open to the south; all turned to the middle.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_gourd_council:143")
	for k in 19:
		var a := PI * 0.5 + deg_to_rad(28.0) + deg_to_rad(304.0) * float(k) / 18.0
		var d := rr(2.35, 2.85)
		var o := on(cos(a) * d, sin(a) * d)
		var up := [0.0, 0.32, 0.0, 0.52, 0.18][posmod(k * 3, 5)] as float
		var rad := rr(0.20, 0.36)
		if up > 0.0:
			turned(o - Vector3(0, 0.1, 0), PackedVector2Array([Vector2(0.0, rad * 0.95), Vector2(up + 0.08, rad * 0.82)]), 9, "witchbark", WOOD, 1.8)
		_put(o + Vector3(0, up, 0), atan2(-o.x, -o.z) + rr(-0.2, 0.2), _gourd.bind(rad, rr(0.78, 1.25), k))
		_solid(o + Vector3(0, 0.35, 0), Vector3(0.6, 0.9, 0.6))
	# In the middle: the one that is not cut yet, a small bright knife, a stool that has been sat on.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_gourd_council:154")
	_put(on(0.15, -0.35), 0.0, _gourd.bind(0.30, 0.95, 0, false))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_gourd_council:155")
	plank(on(0.62, -0.05, 0.03), on(0.80, 0.02, 0.03), 0.028, 0.008, "ice", Vector3.UP, METAL)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_gourd_council:156")
	plank(on(0.80, 0.02, 0.03), on(0.90, 0.06, 0.03), 0.030, 0.022, "log")
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_gourd_council:157")
	var st := on(-0.75, -0.15)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_gourd_council:158")
	turned(st + Vector3(0, 0.38, 0), PackedVector2Array([Vector2(0.0, 0.19), Vector2(0.05, 0.20)]), 10, "plank", WOOD, 1.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_gourd_council:159")
	for k in 3:
		var a := TAU * float(k) / 3.0 + 0.5
		limb(PackedVector3Array([st + Vector3(cos(a) * 0.11, 0.38, sin(a) * 0.11), st + Vector3(cos(a) * 0.20, 0.0, sin(a) * 0.20)]), PackedFloat32Array([0.022, 0.018]), "wood", 5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_gourd_council:162")
	lights.append({"at": Vector3(-1.5, 0.9, -1.2), "color": lamp_shade("lamp_low"), "energy": 1.6, "range": 6.5, "beat": false})
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_gourd_council:163")
	lights.append({"at": Vector3(1.6, 0.8, -0.6), "color": lamp_shade("lamp_warm"), "energy": 1.4, "range": 6.5, "beat": false})
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_gourd_council:164")
	beast("crow", on(2.9, 2.1, 0.0), 3.6, "stand")


# ------------------------------------------------------------------ the last haystack

func _f_hay_cathedral() -> void:
	# A loaf 6 m high, shaggy, with a combed thatch cap.
	var zzt := Time.get_ticks_usec()
	const RINGS := 9
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hay_cathedral:172")
	var sides := 22
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hay_cathedral:173")
	var ring_at := func(t: float, sf: float) -> Vector3:
		var s := int(sf)
		var a := TAU * sf / float(sides)
		var belly := (1.0 + 0.10 * sin(t * PI)) * (1.0 - 0.10 * t)
		var lump := 0.96 + 0.09 * VoxelVolume.hash3(posmod(s, sides), int(t * 20.0), sd)
		return Vector3(cos(a) * 3.35 * belly * lump, 4.0 * t - (0.2 if t <= 0.0 else 0.0), sin(a) * 2.45 * belly * lump)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hay_cathedral:179")
	for j in RINGS - 1:
		for s in sides:
			var q0: Vector3 = ring_at.call(float(j) / float(RINGS - 1), float(s))
			var q1: Vector3 = ring_at.call(float(j) / float(RINGS - 1), float(s + 1))
			var q2: Vector3 = ring_at.call(float(j + 1) / float(RINGS - 1), float(s + 1))
			var q3: Vector3 = ring_at.call(float(j + 1) / float(RINGS - 1), float(s))
			var nm := Vector3((q0.x + q1.x) * 0.5, 0.4, (q0.z + q1.z) * 0.8).normalized()
			var cc := col("straw", 0.5, rr(0.90, 0.98))
			quad(q0, q1, q2, q3, nm, cc, cc, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hay_cathedral:188")
	for k in 900:
		var t := r() * 0.98
		var a := r() * float(sides)
		var o: Vector3 = ring_at.call(t, a)
		var u := Vector3(o.x, 0.0, o.z * 1.6).normalized()
		if o.z > 1.3 and absf(o.x - 1.7) < 0.55 and o.y < 1.0:
			continue
		leaf(o - u * 0.05, u * 0.55 + Vector3(rr(-0.5, 0.5), -0.75, rr(-0.5, 0.5)), rr(0.28, 0.55), 0.07, u, col("straw", r(), 0.85), col("straw", r(), 1.15), 0.12)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hay_cathedral:196")
	turned(Vector3(0, 3.9, 0), PackedVector2Array([Vector2(0.0, 3.0), Vector2(0.7, 2.55), Vector2(1.5, 1.6), Vector2(2.15, 0.85)]), 18, "reed", STONE, 0.7, 0.74)
	# The cap: four courses of long straw, a plaited ridge, ropes with stones against the wind.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hay_cathedral:198")
	for row in 5:
		var y := 6.15 - 0.52 * float(row)
		var out := 0.25 + 0.56 * float(row)
		for s in 46 + row * 6:
			var a := TAU * float(s) / float(46 + row * 6) + rr(-0.03, 0.03)
			var o := Vector3(cos(a) * (0.95 + out) * 1.06, y, sin(a) * (0.55 + out) * 0.95)
			var u := Vector3(cos(a), 0, sin(a) * 1.2).normalized()
			leaf(o - u * 0.35 + Vector3(0, 0.28, 0), u * 0.95 + Vector3(0, -0.75, 0), rr(0.95, 1.15), 0.26, (u * 0.6 + Vector3.UP).normalized(), col("reed", r(), 0.85), col("reed", r(), 1.10), 0.03)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hay_cathedral:206")
	limb(PackedVector3Array([Vector3(-1.15, 6.1, 0), Vector3(0, 6.32, 0), Vector3(1.15, 6.1, 0)]), PackedFloat32Array([0.10, 0.13, 0.10]), "reed", 7, 0.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hay_cathedral:207")
	for x: float in [-1.9, 0.0, 1.9]:
		var top := Vector3(x * 0.6, 6.2 - absf(x) * 0.12, 0)
		for s: float in [-1.0, 1.0]:
			var foot := Vector3(x, 3.0, s * 2.75)
			rope(top, Vector3(x * 0.9, 4.35, s * 2.45), 0.022, -0.25)
			rope(Vector3(x * 0.9, 4.35, s * 2.45), foot, 0.022, 0.0, "rope", 2)
			_stone(foot - Vector3(0, 0.12, 0), Vector3(0.14, 0.12, 0.12), 0.0, false)
	# The ladder, the nook with the cat in it, a mown stripe or two.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hay_cathedral:215")
	for s: float in [-1.0, 1.0]:
		plank(on(0.4 + s * 0.24, 3.55), Vector3(0.4 + s * 0.20, 4.55, 2.15), 0.07, 0.05, "wood", Vector3.BACK)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hay_cathedral:217")
	for k in 13:
		var t := 0.06 + 0.072 * float(k)
		var a := on(0.4, 3.55).lerp(Vector3(0.4, 4.55, 2.15), t)
		plank(a - Vector3(0.24, 0, 0), a + Vector3(0.24, 0, 0), 0.04, 0.035, "wood", Vector3.BACK)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hay_cathedral:221")
	mass(on(1.7, 2.35, 0.30), Vector3(0.48, 0.46, 0.35), "soil", 0.05, 0.6, 0.0, 0.3, STONE, -0.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hay_cathedral:222")
	for k in 26:
		var a := PI * float(k) / 25.0
		leaf(on(1.7 + cos(a) * 0.52, 2.62, 0.08 + sin(a) * 0.62), Vector3(cos(a) * 0.4, -0.3, 1.0), 0.30, 0.06, Vector3.BACK, col("straw", r(), 0.9), col("straw", r(), 1.2), 0.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hay_cathedral:225")
	_solid(Vector3(0, 2.0, 0), Vector3(6.2, 4.4, 3.4))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hay_cathedral:226")
	_solid(Vector3(0, 2.0, 0), Vector3(4.4, 4.4, 4.7))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hay_cathedral:227")
	beast("cat", on(1.72, 2.85), 0.2, "sit")
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hay_cathedral:228")
	beast("cat", on(1.25, 3.15), 1.2, "stand")
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hay_cathedral:229")
	tufts(0.0, 0.0, 5.2, 70, 0.26, 0.05, "straw", "straw", 0.6)


# ------------------------------------------------------------------ the axe in the oak

func _f_borrowed_axe() -> void:
	var zzt := Time.get_ticks_usec()
	const TR := 0.72
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_borrowed_axe:236")
	var pts := trunk(5.2, TR, 0.42, Vector3(0.35, 0, -0.25), 0.35, "bark", 13, 7, 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_borrowed_axe:237")
	roots(8, 1.5, TR, 0.95, "bark", 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_borrowed_axe:238")
	stream(1300)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_borrowed_axe:239")
	for k in 7:
		var a := TAU * float(k) / 7.0 + 0.2
		var s0 := along(pts, 0.62 + 0.05 * float(k))
		var e := s0 + Vector3(cos(a) * rr(1.8, 2.7), rr(0.9, 1.7), sin(a) * rr(1.8, 2.7))
		bough(s0, e, 0.24, 0.08, "bark", 7, 0.10, 3, 0.5)
		crown(e + Vector3(0, 0.3, 0), Vector3(rr(1.1, 1.5), rr(0.7, 0.95), rr(1.1, 1.5)), "leaf", 11.0, 0.24, 0.1, 0.62, 0.5, 1.45)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_borrowed_axe:245")
	crown(pts[7] + Vector3(0, 1.0, 0), Vector3(1.9, 1.2, 1.9), "leaf", 11.0, 0.24, 0.1, 0.62, 0.5, 1.45)
	# The living lip that has grown over the iron, the handle polished by a hundred pulls, the coat.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_borrowed_axe:247")
	var o := Vector3(0.0, 1.34, TR * 0.93)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_borrowed_axe:248")
	mass(o, Vector3(0.23, 0.27, 0.12), "bark", 0.20, 1.5, 0.0, 0.8, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_borrowed_axe:249")
	mass(o + Vector3(0, 0.12, 0.05), Vector3(0.17, 0.08, 0.10), "bark", 0.15, 1.7, 0.0, 0.8, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_borrowed_axe:250")
	box(o + Vector3(0.0, 0.0, 0.10), Vector3(0.05, 0.14, 0.10), Basis.IDENTITY, "metal_dark", METAL, 1.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_borrowed_axe:251")
	limb(PackedVector3Array([o + Vector3(0.0, 0.0, 0.12), o + Vector3(0.03, 0.02, 0.42), o + Vector3(0.02, -0.04, 0.74), o + Vector3(0.0, -0.08, 0.86)]), PackedFloat32Array([0.022, 0.020, 0.023, 0.028]), "rope", 7)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_borrowed_axe:252")
	var peg := o + Vector3(0.02, -0.02, 0.60)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_borrowed_axe:253")
	_hung(peg, func() -> void:
		sheet(peg + Vector3(-0.24, 0.0, 0.03), peg + Vector3(0.24, 0.0, 0.03), peg + Vector3(0.34, -0.96, 0.10), peg + Vector3(-0.34, -0.96, 0.10), 5, 7, "coat_c", 0.95)
		sheet(peg + Vector3(-0.24, 0.0, -0.05), peg + Vector3(0.24, 0.0, -0.05), peg + Vector3(0.34, -0.93, -0.12), peg + Vector3(-0.34, -0.93, -0.12), 5, 7, "coat_c", 0.75)
		for s: float in [-1.0, 1.0]:
			sheet(peg + Vector3(s * 0.22, -0.01, 0.0), peg + Vector3(s * 0.26, -0.10, 0.0), peg + Vector3(s * 0.40, -0.70, 0.02), peg + Vector3(s * 0.28, -0.70, 0.02), 2, 5, "coat_c", 0.88)
		for hole: Vector2 in [Vector2(-0.1, -0.4), Vector2(0.14, -0.62), Vector2(0.05, -0.78)]:
			gem(peg + Vector3(hole.x, hole.y, 0.10), 0.03, 0.03, "ink", false, CLOTH))
	# Where she ate her bread.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_borrowed_axe:261")
	_stone(on(1.05, 1.55, 0.12), Vector3(0.46, 0.20, 0.36), 0.7)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_borrowed_axe:262")
	for k in 9:
		mass(on(1.05 + rr(-0.2, 0.2), 1.55 + rr(-0.15, 0.15), 0.30), Vector3(0.014, 0.010, 0.012), "straw", 0.3, 1.1, 0.0, 0.95, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_borrowed_axe:264")
	for k in 5:
		_fern(on(cos(1.0 + float(k) * 1.1) * 2.4 - 0.6, -sin(1.0 + float(k) * 1.1) * 2.0 - 0.4), rr(0.8, 1.2))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_borrowed_axe:266")
	_solid(Vector3(0, 1.5, 0), Vector3(1.2, 3.0, 1.2))


# ------------------------------------------------------------------ the trees with letters on

func _f_letter_trees() -> void:
	var zzt := Time.get_ticks_usec()
	for k in 9:
		var x := (float(k) - 4.0) * 2.0 + rr(-0.25, 0.25)
		var z := -0.4 + 0.5 * sin(float(k) * 0.8) + rr(-0.15, 0.15)
		var o := on(x, z)
		_put(o, 0.0, _letter_birch.bind(k, float(k) * 0.37 + x))
		_solid(o + Vector3(0, 1.5, 0), Vector3(0.42, 3.0, 0.42))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_letter_trees:278")
	stream(1500)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_letter_trees:279")
	for k in 90:
		var o := on(rr(-9.0, 9.0), rr(-2.2, 2.0), rr(0.01, 0.03))
		leaf(o, Vector3(rr(-1, 1), 0.08, rr(-1, 1)), rr(0.07, 0.11), 0.07, Vector3.UP, col("sunpetal", r(), 0.75), col("sunpetal", r(), 1.05), 0.02)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_letter_trees:282")
	for k in 6:
		patch(rr(-8.0, 8.0), rr(-1.8, 0.4), rr(0.4, 0.9), rr(0.3, 0.6), "moss", 0.015, 0.75, 11)


func _letter_birch(k: int, phase: float) -> void:
	var zzt := Time.get_ticks_usec()
	stream(1400 + k * 40)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _letter_birch:288")
	var h := rr(5.6, 7.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _letter_birch:289")
	var r0 := rr(0.17, 0.23)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _letter_birch:290")
	var lean := Vector3(rr(-0.4, 0.4), 0, rr(-0.3, 0.3))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _letter_birch:291")
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _letter_birch:292")
	var rad := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _letter_birch:293")
	for i in 8:
		var t := float(i) / 7.0
		pts.append(Vector3(0.05 * sin(t * 5.0 + phase), -0.15 if i == 0 else h * t, 0.05 * cos(t * 4.0 + phase)) + lean * t * t)
		rad.append(lerpf(r0, 0.05, t) * (1.3 if i == 0 else 1.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _letter_birch:297")
	limb(pts, rad, "white", 10, 0.06)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _letter_birch:298")
	for q in 16:                                      # the bark's own black bars
		var t := rr(0.04, 0.9)
		var ce := along(pts, t)
		var rb := lerpf(r0, 0.05, t) * 1.01
		var a := r() * TAU
		_mark(ce, rb, a, a + rr(0.4, 1.3), 0.0, 0.0, rr(0.012, 0.03))
	# The names: rows of strokes round the front, stretched wide by the years; under some, a line.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _letter_birch:305")
	for row in 6:
		var y := 0.75 + 0.20 * float(row) + rr(-0.04, 0.04)
		var ce := along(pts, y / h)
		var rb := lerpf(r0, 0.05, y / h) * 1.015
		var a := PI * 0.5 + 0.95 + rr(-0.15, 0.15)
		var letters := 4 + int(r() * 4.0)
		var a0 := a
		for l in letters:
			var w := rr(0.13, 0.22)
			match int(r() * 5.0):
				0: _mark(ce, rb, a, a, -0.055, 0.055, 0.022); _mark(ce, rb, a, a - w, 0.05, 0.05, 0.018); _mark(ce, rb, a, a - w * 0.8, 0.0, 0.0, 0.018)
				1: _mark(ce, rb, a, a - w * 0.5, -0.055, 0.055, 0.022); _mark(ce, rb, a - w * 0.5, a - w, 0.055, -0.055, 0.022); _mark(ce, rb, a - w * 0.2, a - w * 0.8, -0.01, -0.01, 0.016)
				2: _mark(ce, rb, a, a, -0.055, 0.055, 0.022); _mark(ce, rb, a, a - w, -0.055, -0.055, 0.018)
				3: _mark(ce, rb, a, a - w, 0.055, -0.055, 0.022); _mark(ce, rb, a, a - w, -0.055, 0.055, 0.022)
				_: _mark(ce, rb, a, a, -0.055, 0.055, 0.022); _mark(ce, rb, a, a - w, 0.055, -0.055, 0.02); _mark(ce, rb, a - w, a - w, -0.055, 0.055, 0.022)
			a -= w + 0.09
		if r() < 0.36:                                 # he came back
			_mark(ce, rb, a0 + 0.03, a + 0.05, -0.095, -0.095, 0.016)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _letter_birch:323")
	for q in 8:
		var t := rr(0.45, 0.95)
		var s0 := along(pts, t)
		var a := float(q) * 2.4 + phase
		var e := s0 + Vector3(cos(a) * rr(0.7, 1.2), rr(0.3, 0.8), sin(a) * rr(0.7, 1.2))
		bough(s0, e, 0.045, 0.012, "witchbark", 4, 0.06, 2)
		_spray(e, Vector3(0.66, 0.52, 0.66), "larchneedle", 105, 0.13, 0.95)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _letter_birch:330")
	if k == 6:                                       # the knife, rusty, left in a fork
		plank(Vector3(0.02, 1.95, r0), Vector3(0.10, 2.10, r0 + 0.10), 0.03, 0.02, "wood")
		plank(Vector3(-0.05, 1.82, r0 - 0.06), Vector3(0.02, 1.95, r0), 0.028, 0.006, "metal_dark", Vector3.UP, METAL)


## A dark stroke lying on a round trunk from angle a0 to a1, from height y0 to y1 against `ce`.
func _mark(ce: Vector3, rad: float, a0: float, a1: float, y0: float, y1: float, w: float) -> void:
	var zzt := Time.get_ticks_usec()
	var n := maxi(1, int(absf(a1 - a0) / 0.22))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _mark:338")
	var cc := col("ink", 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _mark:339")
	for i in n:
		var t0 := float(i) / float(n)
		var t1 := float(i + 1) / float(n)
		var b0 := lerpf(a0, a1, t0)
		var b1 := lerpf(a0, a1, t1)
		var p0 := ce + Vector3(cos(b0) * rad, lerpf(y0, y1, t0), sin(b0) * rad)
		var p1 := ce + Vector3(cos(b1) * rad, lerpf(y0, y1, t1), sin(b1) * rad)
		var nm := Vector3(cos((b0 + b1) * 0.5), 0, sin((b0 + b1) * 0.5))
		var d := (p1 - p0)
		var side := (d.normalized().cross(nm) if d.length() > 0.001 else Vector3.RIGHT).normalized() * w * 0.5
		if a0 == a1:
			side = Vector3(-sin(b0), 0, cos(b0)) * w * 0.5
		quad(p0 - side, p1 - side, p1 + side, p0 + side, nm, cc, cc, WOOD)


# ------------------------------------------------------------------ the house that has moved

func _f_crooked_house() -> void:
	# Two furrows behind it, back into the wood.
	var zzt := Time.get_ticks_usec()
	for s: float in [-1.0, 1.0]:
		for k in 8:
			patch(s * 0.95 + 0.25 * sin(float(k) * 0.7), -2.6 - 0.62 * float(k), 0.30, 0.45, "soil", 0.018, 1.5, 9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:361")
	var b := Basis(Vector3.BACK, -0.10) * Basis(Vector3.RIGHT, 0.07)      # it leans over whoever comes
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:362")
	var o := Vector3(0, 0.62, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:363")
	const W := 2.7
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:364")
	const D := 2.5
	# Four feet like a bird's, tucked under the porch as if nobody would look.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:366")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var kn := Vector3(sx * 1.05, 0.0, sz * 0.95)
			limb(PackedVector3Array([o + kn + Vector3(0, 0.10, 0), kn + Vector3(sx * 0.22, 0.42, sz * 0.18), kn + Vector3(sx * 0.05, 0.12, sz * 0.25)]), PackedFloat32Array([0.17, 0.12, 0.10]), "root", 7, 0.4)
			for t in 4:
				var a := atan2(sz, sx * 0.4) + (float(t) - 1.0) * 0.55
				var f0 := kn + Vector3(sx * 0.05, 0.12, sz * 0.25)
				limb(PackedVector3Array([f0, f0 + Vector3(cos(a) * 0.24, 0.05, sin(a) * 0.24), f0 + Vector3(cos(a) * 0.46, -0.13, sin(a) * 0.46)]), PackedFloat32Array([0.075, 0.055, 0.015]), "root", 5, 0.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:374")
	box(o + b * Vector3(0, 1.05, 0), Vector3(W - 0.10, 2.05, D - 0.10), b, "ink", WOOD, 0.8)
	# The box of it: dark boards, no two of a width, wider above than below.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:376")
	for side in 4:
		var yaw := PI * 0.5 * float(side)
		var half := (D if posmod(side, 2) == 0 else W) * 0.5
		var run := W if posmod(side, 2) == 0 else D
		var x := -run * 0.5
		while x < run * 0.5 - 0.02:
			var w := minf(rr(0.16, 0.30), run * 0.5 - x)
			var c0 := Basis(Vector3.UP, yaw) * Vector3(x + w * 0.5, 1.05, half)
			var c1 := Basis(Vector3.UP, yaw) * Vector3((x + w * 0.5) * 1.10, 2.15, half * 1.10)
			var mid := (c0 + c1) * 0.5
			if not (side == 0 and absf(x + w * 0.5 + 0.35) < 0.46):
				plank(o + b * Vector3(c0.x, -0.02 + rr(-0.04, 0.02), c0.z), o + b * Vector3(c1.x, 2.12, c1.z), w - 0.012, 0.06, "witchbark", b * (Basis(Vector3.UP, yaw) * Vector3.BACK), WOOD, 1.9)
			else:
				plank(o + b * Vector3(mid.x * 1.04, 1.86, mid.z * 1.04), o + b * Vector3(c1.x, 2.12, c1.z), w - 0.012, 0.06, "witchbark", b * Vector3.BACK, WOOD, 1.9)
			x += w
	# The door, round at the top, a shade too narrow; a mat.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:392")
	box(o + b * Vector3(-0.35, 0.92, D * 0.5 + 0.06), Vector3(0.80, 1.78, 0.05), b, "door_dark", WOOD, 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:393")
	for y: float in [0.45, 1.45]:
		box(o + b * Vector3(-0.35, y, D * 0.5 + 0.10), Vector3(0.70, 0.05, 0.02), b, "metal_dark", METAL)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:395")
	gem(o + b * Vector3(-0.05, 0.95, D * 0.5 + 0.12), 0.04, 0.04, "metal_yellow", false, METAL)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:396")
	box(o + b * Vector3(-0.35, 0.02, D * 0.5 + 0.36), Vector3(1.15, 0.07, 0.62), b, "plank", WOOD, 1.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:397")
	box(on(-0.35, 2.15, 0.20), Vector3(0.90, 0.09, 0.32), Basis(Vector3.UP, 0.1), "plank", WOOD, 1.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:398")
	box(o + b * Vector3(-0.35, 0.065, D * 0.5 + 0.38), Vector3(0.62, 0.02, 0.36), b, "straw", CLOTH)
	# One round window like an eye, awake.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:400")
	_put(o + b * Vector3(0.80, 1.30, D * 0.5 * 1.07 + 0.05), 0.0, func() -> void:
		for k in 14:
			var a0 := TAU * float(k) / 14.0
			var a1 := TAU * float(k + 1) / 14.0
			var u0 := b * Vector3(cos(a0), sin(a0), 0)
			var u1 := b * Vector3(cos(a1), sin(a1), 0)
			var cc := col("gourdlit", 0.2)
			tri(u0 * 0.30, u1 * 0.30, Vector3(0, 0, 0.012), Vector3.BACK, cc, cc, cc, Vector3.ZERO, LAMP, Vector2.ZERO)
			limb(PackedVector3Array([u0 * 0.33, u1 * 0.33]), PackedFloat32Array([0.05, 0.05]), "wood", 5)
		box(Vector3(0, 0, 0.03), Vector3(0.62, 0.035, 0.03), b, "wood")
		box(Vector3(0, 0, 0.03), Vector3(0.035, 0.62, 0.03), b, "wood"))
	# A steep roof that has slipped over one ear, shingles missing.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:412")
	var top := o + b * Vector3(0.25, 4.15, -0.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:413")
	for s: float in [-1.0, 1.0]:
		var eave := o + b * Vector3(s * (W * 0.5 + 0.55), 1.86, 0.0)
		var slope := (eave - top)
		var nm := (b * Vector3(s * 2.2, 1.7, 0)).normalized()
		quad(top + b * Vector3(0, -0.05, -1.75), top + b * Vector3(0, -0.05, 1.75), eave + b * Vector3(0, -0.05, 1.95), eave + b * Vector3(0, -0.05, -1.95), nm, col("witchbark", 0.1, 1.2), col("witchbark", 0.6, 1.2), WOOD, true)
		for row in 9:
			var t := (float(row) + 0.6) / 9.0
			for q in 13:
				if r() < 0.07:
					continue
				var z := (float(q) - 6.0 + 0.5 * float(posmod(row, 2))) * 0.285 * lerpf(1.0, 1.10, t)
				var ce := top + slope * t + b * Vector3(0, 0, z) + nm * 0.04
				box(ce, Vector3(0.27, 0.035, 0.46), Basis((b * Vector3.BACK).normalized(), nm, (b * Vector3.BACK).cross(nm).normalized()) * Basis(Vector3.RIGHT, rr(-0.08, 0.08)) * Basis(Vector3.UP, rr(-0.06, 0.06)), "coat_a", WOOD, rr(0.6, 0.95))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:426")
	for z: float in [-1.0, 1.0]:                      # the gables, with a small black window up in the front one
		var gz := z * (D * 0.5 + 0.10)
		tri(o + b * Vector3(-W * 0.56, 2.08, gz), o + b * Vector3(W * 0.56, 2.08, gz), o + b * Vector3(0.25, 4.05, gz * 0.92), b * Vector3(0, 0, z), col("witchbark", 0.1, 1.7), col("witchbark", 0.5, 1.9), col("witchbark", 0.9, 1.6), Vector3.ZERO, WOOD, Vector2.ZERO, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:429")
	box(o + b * Vector3(0.12, 2.85, D * 0.5 + 0.12), Vector3(0.34, 0.40, 0.04), b * Basis(Vector3.BACK, 0.1), "ink")
	# A chimney with a bend in it, and what comes out: a question.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:431")
	var cp := PackedVector3Array([o + b * Vector3(0.95, 2.6, -0.5), o + b * Vector3(1.05, 3.9, -0.5), o + b * Vector3(1.40, 4.5, -0.45), o + b * Vector3(1.35, 5.0, -0.45)])
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:432")
	limb(cp, PackedFloat32Array([0.24, 0.20, 0.17, 0.19]), "stone", 7, 0.25, 0.4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:433")
	_solid(Vector3(0.05, 1.6, 0), Vector3(W + 0.1, 3.2, D + 0.1))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:434")
	lights.append({"at": o + b * Vector3(0.85, 1.35, D * 0.5 + 0.7), "color": lamp_shade("lamp_window"), "energy": 1.2, "range": 5.0, "beat": false})
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_crooked_house:435")
	beast("crow", top + Vector3(0, 0.10, 1.2), 0.4, "stand")


# ------------------------------------------------------------------ the field of bells

func _f_bell_field() -> void:
	# Two larches bent towards each other by what they carry.
	var zzt := Time.get_ticks_usec()
	for s: float in [-1.0, 1.0]:
		var o := on(s * 4.7, 0.0)
		_put(o, 0.0, func() -> void:
			var pts := PackedVector3Array([Vector3(0, -0.2, 0), Vector3(s * 0.12, 1.2, 0), Vector3(0.0, 2.6, 0), Vector3(-s * 0.42, 3.9, 0), Vector3(-s * 1.0, 4.9, 0)])
			limb(pts, PackedFloat32Array([0.26, 0.20, 0.16, 0.11, 0.04]), "larch", 8, 0.3, 0.4)
			for k in 13:
				var t := 0.32 + 0.052 * float(k)
				var s0 := along(pts, t)
				var a := float(k) * 2.4
				var e := s0 + Vector3(cos(a) * lerpf(1.35, 0.4, t), rr(-0.15, 0.10), sin(a) * lerpf(1.35, 0.4, t))
				bough(s0, e, 0.045, 0.012, "larch", 4, -0.05, 2)
				for q in 22:
					var c0 := s0.lerp(e, rr(0.2, 1.05)) + Vector3(rr(-0.08, 0.08), rr(-0.12, 0.02), rr(-0.08, 0.08))
					leaf(c0, Vector3(rr(-1, 1), rr(-0.7, 0.4), rr(-1, 1)), rr(0.13, 0.22), 0.05, Vector3.UP, col("larchneedle", r(), 0.7), col("larchneedle", r(), 1.15), 0.5))
		_solid(o + Vector3(0, 1.3, 0), Vector3(0.5, 2.6, 0.5))
	# The wire, slack, and forty bells from thimble to bucket, each to its own time.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_bell_field:458")
	var a0 := on(-4.7, 0.0) + Vector3(0.0, 2.95, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_bell_field:459")
	var a1 := on(4.7, 0.0) + Vector3(0.0, 2.95, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_bell_field:460")
	var at_wire := func(t: float) -> Vector3: return a0.lerp(a1, t) - Vector3(0, sin(PI * t) * 0.62, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_bell_field:461")
	var pw := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_bell_field:462")
	var rw := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_bell_field:463")
	for i in 25:
		pw.append(at_wire.call(float(i) / 24.0))
		rw.append(0.009)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_bell_field:466")
	_of(METAL, func() -> void: limb(pw, rw, "wire", 4))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_bell_field:467")
	for k in 40:
		var t := 0.05 + 0.90 * (float(k) + rr(0.25, 0.75)) / 40.0
		var hook: Vector3 = at_wire.call(t)
		var big := 0.030 + 0.125 * pow(r(), 2.2)
		var drop := rr(0.03, 0.22)
		_hung(hook, func() -> void: _of(METAL + HANGS, func() -> void:
			limb(PackedVector3Array([hook, hook - Vector3(0, drop, 0)]), PackedFloat32Array([0.006, 0.006]), "leather", 3)
			turned(hook - Vector3(0, drop + big * 2.2, 0), PackedVector2Array([Vector2(0.0, big * 1.10), Vector2(big * 0.25, big * 0.92), Vector2(big * 1.2, big * 0.72), Vector2(big * 1.9, big * 0.52), Vector2(big * 2.2, big * 0.12)]), 9, "metal_brown", METAL, rr(1.0, 1.4), 1.0, false)
			gem(hook - Vector3(0, drop + big * 2.35, 0), big * 0.22, big * 0.30, "metal_dark", false, METAL)))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_bell_field:476")
	swing = Vector4(0.3, 1.0, 0.16, 1.9)
	# Three have come down into the gentians; pegs and pliers in a pocket of rock.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_bell_field:478")
	for k in 3:
		var o := on(rr(-2.5, 2.5), rr(-1.2, -0.3), 0.05)
		mass(o, Vector3(0.09, 0.08, 0.11), "metal_brown", 0.05, 1.2, 0.0, 0.9, METAL)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_bell_field:481")
	stream(1700)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_bell_field:482")
	for k in 46:
		var x := rr(-5.5, 5.5)
		var z := rr(-3.6, 3.2)
		if absf(x) < 0.8 and z > 0.3:
			continue
		var o := on(x, z)
		for q in 4:
			var p0 := o + Vector3(rr(-0.12, 0.12), 0, rr(-0.12, 0.12))
			leaf(p0, Vector3(rr(-0.3, 0.3), 1, rr(-0.3, 0.3)), 0.12, 0.03, Vector3.UP, col("bean", r(), 0.7), col("bean", r()), 0.3)
			for l in 5:
				var a := TAU * float(l) / 5.0
				leaf(p0 + Vector3(0, 0.11, 0), Vector3(cos(a), 0.9, sin(a)), 0.06, 0.04, Vector3.UP, col("gentian", r(), 0.8), col("gentian", r(), 1.2), 0.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_bell_field:494")
	_stone(on(2.1, -1.7, 0.15), Vector3(0.6, 0.35, 0.45), 0.4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_bell_field:495")
	_stone(on(-2.6, -2.1, 0.25), Vector3(0.9, 0.55, 0.6), 0.3)


# ------------------------------------------------------------------ the family of the hours

func _f_hour_graves() -> void:
	var zzt := Time.get_ticks_usec()
	patch(0.0, 0.0, 7.9, 7.9, "gravel", 0.02, 0.72, 40)
	# The needle: four sides, a step, a gilt tip. The game's own sun does the rest.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hour_graves:503")
	for st in 3:
		var w := 2.1 - 0.5 * float(st)
		box(Vector3(0, 0.12 + 0.22 * float(st), 0), Vector3(w, 0.24, w), Basis.IDENTITY, "obelisk", STONE, 1.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hour_graves:506")
	var ys: Array[float] = [0.62, 3.0, 5.6, 8.1]
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hour_graves:507")
	var ws: Array[float] = [0.52, 0.44, 0.36, 0.29]
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hour_graves:508")
	for i in 3:
		for side in 4:
			var b := Basis(Vector3.UP, PI * 0.5 * float(side))
			var cc := col("obelisk", float(side) * 0.24, rr(1.2, 1.5))
			quad(b * Vector3(-ws[i], ys[i], ws[i]), b * Vector3(ws[i], ys[i], ws[i]), b * Vector3(ws[i + 1], ys[i + 1], ws[i + 1]), b * Vector3(-ws[i + 1], ys[i + 1], ws[i + 1]), b * Vector3(0, 0.04, 1).normalized(), cc, cc, GLASS)
			for q in 5:                               # the names, down each side in small gilt strokes
				var y := ys[i] + (ys[i + 1] - ys[i]) * (0.16 + 0.17 * float(q))
				var w := lerpf(ws[i], ws[i + 1], (y - ys[i]) / (ys[i + 1] - ys[i]))
				plank(b * Vector3(-w * 0.45, y, w + 0.006), b * Vector3(w * rr(0.0, 0.5), y, w + 0.006), 0.05, 0.008, "gilt", b * Vector3.BACK, METAL)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hour_graves:517")
	for side in 4:
		var b := Basis(Vector3.UP, PI * 0.5 * float(side))
		var g0 := col("gilt", float(side) * 0.3)
		tri(b * Vector3(-0.29, 8.1, 0.29), b * Vector3(0.29, 8.1, 0.29), Vector3(0, 8.95, 0), b * Vector3(0, 0.35, 1).normalized(), g0, g0, g0, Vector3.ZERO, METAL, Vector2.ZERO)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hour_graves:521")
	_solid(Vector3(0, 2.0, 0), Vector3(1.9, 4.0, 1.9))
	# Twelve slabs in half a ring, a number cut in each in bars, a few flowers on the smallest.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hour_graves:523")
	for k in 12:
		var a := PI * (0.02 + 0.96 * float(k) / 11.0) + PI
		var o := on(cos(a) * 6.3, sin(a) * 6.3)
		var small := 0.70 if k == 5 else 1.0
		_put(o, atan2(o.x, o.z), func() -> void:
			box(Vector3(0, 0.08, 0), Vector3(0.95, 0.18, 1.85) * Vector3(small, 1.0, small), Basis.IDENTITY, "slab", STONE, 1.0)
			box(Vector3(0, 0.185, 0), Vector3(0.80, 0.05, 1.65) * Vector3(small, 1.0, small), Basis.IDENTITY, "slab", STONE, 1.06)
			var n := k + 1
			var x := -0.05 * float(posmod(n, 5) + int(float(n) * 0.2 + 0.001)) * 0.8
			for q in int(float(n) * 0.2 + 0.001):     # fives and ones, as he wrote them
				plank(Vector3(x, 0.215, -0.45 * small), Vector3(x + 0.07, 0.215, -0.22 * small), 0.022, 0.008, "ink")
				plank(Vector3(x + 0.14, 0.215, -0.45 * small), Vector3(x + 0.07, 0.215, -0.22 * small), 0.022, 0.008, "ink")
				x += 0.20
			for q in posmod(n, 5):
				plank(Vector3(x, 0.215, -0.45 * small), Vector3(x, 0.215, -0.22 * small), 0.022, 0.008, "ink")
				x += 0.07
			for q in 3:
				plank(Vector3(-0.22 * small, 0.215, 0.02 + 0.13 * float(q)), Vector3((0.22 - 0.09 * float(q)) * small, 0.215, 0.02 + 0.13 * float(q)), 0.02, 0.008, "ink")
			if k == 5:
				for q in 9:
					var a2 := float(q) * 2.4
					leaf(Vector3(0.05, 0.22, 0.62), Vector3(cos(a2), 0.8, sin(a2)), 0.17, 0.07, Vector3.UP, col("bean", r()), col("yolk", r(), 1.1), 0.2)
			_solid(Vector3(0, 0.1, 0), Vector3(0.95, 0.24, 1.85)))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_hour_graves:546")
	beast("crow", on(3.1, 1.2), -1.2, "stand")


# ------------------------------------------------------------------ the shop on a rope

func _f_basket_shop() -> void:
	var zzt := Time.get_ticks_usec()
	const H := 13.2
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_basket_shop:553")
	var rings: Array[PackedVector3Array] = []
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_basket_shop:554")
	for i in 27:
		var t := float(i) / 26.0
		var y := H * t
		var fat := (1.45 - 0.55 * t + 0.30 * sin(t * 5.0 + 0.6)) * (1.0 + 0.35 * smoothstep(0.80, 1.0, t))
		var ring := PackedVector3Array()
		for s in 15:
			var a := TAU * float(s) / 15.0
			var flute := 0.86 + 0.26 * VoxelVolume.hash3(s, sd, 11) + 0.08 * VoxelVolume.hash3(s, i, sd + 1)
			ring.append(Vector3(cos(a) * fat * flute + 0.35 * sin(t * 2.4), y - (0.6 if i == 0 else 0.0), sin(a) * fat * flute - 0.6 + 0.25 * sin(t * 3.0)))
		rings.append(ring)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_basket_shop:564")
	var bands: Array[String] = ["karst"]
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_basket_shop:565")
	_strata(rings, bands, "karstrust")
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_basket_shop:566")
	stream(1800)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_basket_shop:567")
	for k in 26:                                      # ferns in the cracks
		var i := 2 + int(r() * 22.0)
		var s := int(r() * 14.9)
		var o := rings[i][s]
		var ce := Vector3(0.35 * sin(float(i) / 26.0 * 2.4), o.y, -0.6)
		var u := (o - ce).normalized()
		for q in 7:
			leaf(o, u + Vector3(rr(-0.8, 0.8), rr(-0.9, 0.3), rr(-0.8, 0.8)), rr(0.25, 0.5), 0.10, u, col("ficus", r(), 0.7), col("ficus", r(), 1.1), 0.6)
	# Up there: a mop of trees, a pulley on a beam, a hat, very small.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_basket_shop:576")
	var top := Vector3(0.24, H, -0.52)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_basket_shop:577")
	for k in 6:
		var a := TAU * float(k) / 6.0
		var o := top + Vector3(cos(a) * 0.9, 0.0, sin(a) * 0.8)
		limb(PackedVector3Array([o - Vector3(0, 0.2, 0), o + Vector3(cos(a) * 0.35, 1.0, sin(a) * 0.35)]), PackedFloat32Array([0.10, 0.05]), "bark", 5, 0.3)
		crown(o + Vector3(cos(a) * 0.5, 1.35, sin(a) * 0.5), Vector3(0.95, 0.65, 0.95), "ficus", 11.0, 0.22, 0.2, 0.55, 0.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_basket_shop:582")
	crown(top + Vector3(0, 1.9, 0), Vector3(1.0, 0.7, 1.0), "ficus", 11.0, 0.22, 0.2, 0.55, 0.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_basket_shop:583")
	var beam := top + Vector3(0.66, 0.35, 0.4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_basket_shop:584")
	var end := Vector3(0.9, H + 0.62, 2.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_basket_shop:585")
	limb(PackedVector3Array([beam, end]), PackedFloat32Array([0.075, 0.055]), "log", 6, 0.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_basket_shop:586")
	turned(top + Vector3(-0.15, 0.62, 1.15), PackedVector2Array([Vector2(0.0, 0.26), Vector2(0.03, 0.13), Vector2(0.15, 0.10)]), 9, "hatstraw", WOOD, 1.1)
	# The rope down to the basket, and the whole hanging swaying a little.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_basket_shop:588")
	var pull := Vector3(0.9, H + 0.52, 1.95)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_basket_shop:589")
	_hung(pull, func() -> void: _of(WOOD + HANGS, func() -> void:
		limb(PackedVector3Array([pull, Vector3(0.9, 7.0, 1.95), Vector3(0.9, 1.45, 1.95)]), PackedFloat32Array([0.018, 0.018, 0.018]), "rope", 4)
		for k in 3:
			var a := TAU * float(k) / 3.0
			limb(PackedVector3Array([Vector3(0.9, 1.45, 1.95), Vector3(0.9 + cos(a) * 0.33, 0.80, 1.95 + sin(a) * 0.33)]), PackedFloat32Array([0.011, 0.011]), "rope", 4)
		for row in 6:
			turned(Vector3(0.9, 0.36 + 0.075 * float(row), 1.95), PackedVector2Array([Vector2(0.0, 0.25 + 0.017 * float(row)), Vector2(0.06, 0.262 + 0.017 * float(row))]), 13, "wicker", WOOD, 1.0 + 0.25 * float(posmod(row, 2)), 1.0, row == 0)))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_basket_shop:596")
	swing = Vector4(1.0, 0.0, 0.012, 7.0)
	# The slate with the prices, and the bell on its string.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_basket_shop:598")
	_put(on(-0.55, 1.75), 0.35, func() -> void:
		for s: float in [-1.0, 1.0]:
			plank(Vector3(s * 0.26, 0.0, 0.12), Vector3(s * 0.20, 1.22, -0.06), 0.05, 0.04, "wood", Vector3.BACK)
		box(Vector3(0, 0.78, 0.02), Vector3(0.52, 0.66, 0.03), Basis(Vector3.RIGHT, -0.15), "slate", STONE, 1.2)
		for ln in 4:
			plank(Vector3(-0.18, 0.98 - 0.13 * float(ln), 0.075 - 0.004 * float(ln) + 0.018 * float(ln)), Vector3(rr(-0.02, 0.08), 0.98 - 0.13 * float(ln), 0.075 + 0.014 * float(ln)), 0.028, 0.006, "white", Vector3.BACK)
			plank(Vector3(0.14, 0.98 - 0.13 * float(ln), 0.075 + 0.014 * float(ln)), Vector3(0.20, 0.98 - 0.13 * float(ln), 0.075 + 0.014 * float(ln)), 0.045, 0.006, "white", Vector3.BACK))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_basket_shop:605")
	_solid(Vector3(0.0, 2.5, -0.6), Vector3(2.3, 5.5, 2.3))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_basket_shop:606")
	_solid(on(-0.55, 1.75, 0.5), Vector3(0.6, 1.1, 0.4), 0.35)


# ------------------------------------------------------------------ the stone on a leash

func _f_leashed_stone() -> void:
	var zzt := Time.get_ticks_usec()
	var rock := Vector3(-2.4, 9.6, -1.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_leashed_stone:613")
	var ring := Vector3(1.1, 0.25, 0.7)
	# Its shade is the sun's own work; pebbles that have begun to think of leaving.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_leashed_stone:615")
	_hung(Vector3(rock.x, rock.y + 10.0, rock.z), func() -> void:
		pin_y = 0.0
		_floating(rock))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_leashed_stone:618")
	for k in 26:
		var a := r() * TAU
		var h := pow(r(), 1.4) * 7.0
		_rides(on(-2.1 + cos(a) * rr(0.3, 2.4), -1.3 + sin(a) * rr(0.3, 2.0), 0.15 + h), func(o: Vector3) -> void: mass(o, Vector3(0.05, 0.045, 0.05) * rr(0.6, 1.8), "skyrock", 0.3, 1.1, 0.0, 0.95, STONE + RIDES))
	# A ring in the bedrock as thick as an arm, eight men's hold worn bright along the chain's first links.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_leashed_stone:623")
	_stone(on(1.1, 0.7, 0.02), Vector3(0.95, 0.30, 0.80), 0.2, false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_leashed_stone:624")
	var hoop := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_leashed_stone:625")
	var hr := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_leashed_stone:626")
	for k in 13:
		var a := TAU * float(k) / 12.0
		hoop.append(ring + Vector3(cos(a) * 0.20, 0.16 + sin(a) * 0.22, 0.05 * cos(a)))
		hr.append(0.045)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_leashed_stone:630")
	_of(METAL, func() -> void: limb(hoop, hr, "metal_dark", 6))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_leashed_stone:631")
	var foot := ring + Vector3(0, 0.34, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_leashed_stone:632")
	var head := rock + Vector3(1.0, -1.55, 0.75)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_leashed_stone:633")
	var d := head - foot
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_leashed_stone:634")
	var n := int(d.length() / 0.27)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_leashed_stone:635")
	var dir := d.normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_leashed_stone:636")
	for k in n:
		var t := (float(k) + 0.5) / float(n)
		var ce := foot + d * t - Vector3(0, sin(PI * t) * 0.18, 0)
		var side := dir.cross(Vector3.UP if posmod(k, 2) == 0 else Vector3.RIGHT).normalized()
		var lnk := PackedVector3Array()
		var lr := PackedFloat32Array()
		for q in 9:
			var a := TAU * float(q) / 8.0
			lnk.append(ce + dir * cos(a) * 0.185 + side * sin(a) * 0.095)
			lr.append(0.030)
		pin = Vector2(rock.x, rock.z)                 # the pull runs down it and dies at the ring
		pin_y = ce.y + t
		_of(METAL + RIDES, func() -> void: limb(lnk, lr, "metal_dark", 4))
		pin = Vector2.INF
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_leashed_stone:650")
	_solid(on(1.1, 0.7, 0.3), Vector3(0.7, 0.9, 0.6))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_leashed_stone:651")
	ride = Vector4(0.16, 4.6, 0.0, 0.0)


func _rides(o: Vector3, fn: Callable) -> void:
	var zzt := Time.get_ticks_usec()
	pin = Vector2(o.x, o.z)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _rides:656")
	pin_y = o.y + 1.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _rides:657")
	fn.call(o)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _rides:658")
	pin = Vector2.INF


## The rock: flat above with a turf cap, torn below, roots trailing, a ribbon that somebody tied. All of it rides as one.
func _floating(ce: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var was := stuff
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _floating:664")
	var one := func(kind: float, y: float) -> void:
		stuff = kind + RIDES
		pin_y = y
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _floating:667")
	one.call(STONE, ce.y + 4.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _floating:668")
	mass(ce, Vector3(2.9, 1.5, 2.4), "skyrock", 0.34, 1.0, 0.0, 0.95, STONE, -1.0, "turf", 0.55)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _floating:669")
	mass(ce + Vector3(0.7, -1.2, 0.2), Vector3(1.6, 1.3, 1.4), "skyrock", 0.40, 0.9, 0.0, 0.8, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _floating:670")
	mass(ce + Vector3(-0.9, -1.0, -0.4), Vector3(1.4, 1.1, 1.1), "skyrock", 0.40, 0.92, 0.0, 0.8, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _floating:671")
	stuff = LEAF + RIDES
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _floating:672")
	for k in 90:
		var a := r() * TAU
		var q := sqrt(r())
		leaf(ce + Vector3(cos(a) * 2.5 * q, 1.42 - 0.75 * q * q, sin(a) * 2.0 * q), Vector3(rr(-0.4, 0.4) + cos(a) * q, 0.8, rr(-0.4, 0.4) + sin(a) * q), rr(0.25, 0.5), 0.07, Vector3.UP, col("turf", r(), 0.7), col("turf", r(), 1.2), 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _floating:676")
	stuff = WOOD + RIDES
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _floating:677")
	for k in 14:
		var a := TAU * float(k) / 14.0
		var o := ce + Vector3(cos(a) * 1.9, -0.6 - 0.4 * r(), sin(a) * 1.5)
		limb(PackedVector3Array([o, o + Vector3(rr(-0.1, 0.1), -0.7, rr(-0.1, 0.1)), o + Vector3(rr(-0.25, 0.25), -rr(1.2, 2.2), rr(-0.25, 0.25))]), PackedFloat32Array([0.045, 0.028, 0.008]), "root", 4, 0.4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _floating:681")
	turned(ce + Vector3(1.0, -1.70, 0.75), PackedVector2Array([Vector2(0.0, 0.10), Vector2(0.35, 0.16)]), 8, "metal_dark", METAL + RIDES)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _floating:682")
	stuff = CLOTH + RIDES
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _floating:683")
	for s: float in [-1.0, 1.0]:                      # the ribbon
		sheet(ce + Vector3(1.0, -1.45, 0.92), ce + Vector3(1.12, -1.45, 0.92), ce + Vector3(1.35 + 0.35 * s, -2.55, 1.15), ce + Vector3(1.20 + 0.35 * s, -2.62, 1.15), 1, 5, "ropered", 1.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _floating:685")
	gem(ce + Vector3(1.05, -1.42, 0.95), 0.10, 0.08, "ropered", false, CLOTH + RIDES)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _floating:686")
	stuff = was


# ------------------------------------------------------------------ the hollow that answers

func _f_answering_hollow() -> void:
	# Two rings of white birches, a hand's breadth out of step, open to the south; gold leaves turning in the still middle.
	var zzt := Time.get_ticks_usec()
	for ring in 2:
		var cnt := 11 if ring == 0 else 14
		var d := 7.0 if ring == 0 else 9.4
		for k in cnt:
			var a := PI * 0.5 + deg_to_rad(24.0) + deg_to_rad(312.0) * (float(k) + 0.5 * float(ring)) / float(cnt - 1 + ring)
			var o := on(cos(a) * d + rr(-0.3, 0.3), sin(a) * d + rr(-0.3, 0.3))
			_put(o, 0.0, _eyed_birch.bind(ring * 20 + k, atan2(-o.x, -o.z)))
			_solid(o + Vector3(0, 1.5, 0), Vector3(0.34, 3.0, 0.34))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_answering_hollow:701")
	stream(2100)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_answering_hollow:702")
	for k in 170:                                     # what has fallen lies in one slow spiral
		var t := r()
		var a := t * 9.0 + rr(-0.35, 0.35)
		var d := 0.4 + 4.6 * t
		leaf(on(cos(a) * d, sin(a) * d, rr(0.012, 0.03)), Vector3(-sin(a), 0.05, cos(a)), rr(0.08, 0.13), 0.08, Vector3.UP, col("sunpetal", r(), 0.75), col("sunpetal", r(), 1.1), 0.02)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_answering_hollow:707")
	for k in 9:                                       # and a few that have not come down yet
		var a := float(k) * 2.4
		_rides(Vector3(cos(a) * rr(1.0, 3.2), rr(0.7, 2.6), sin(a) * rr(1.0, 3.2)), func(o: Vector3) -> void:
			_of(LEAF + RIDES, func() -> void: leaf(o, Vector3(cos(a), 0.2, sin(a)), 0.11, 0.08, Vector3.UP, col("sunpetal", r(), 0.9), col("sunpetal", r(), 1.2), 0.0)))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_answering_hollow:711")
	ride = Vector4(0.28, 5.2, 0.0, 0.0)
	# The two farms' wall runs up to it from either side and stops; between the ends, plum stones.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_answering_hollow:713")
	for s: float in [-1.0, 1.0]:
		for k in 15:
			for row in 3:
				if row == 2 and posmod(k, 5) == 1:
					continue
				var o := on(s * (0.95 + 0.42 * float(k) + 0.2 * float(posmod(row, 2))), 0.10 * sin(float(k) * 0.9), 0.14 + 0.24 * float(row))
				_block(o, Vector3(rr(0.36, 0.50), rr(0.22, 0.27), rr(0.34, 0.46) - 0.05 * float(row)), rr(-0.12, 0.12), "stone", 0.35, rr(-0.05, 0.05))
		_solid(on(s * 3.95, 0.0, 0.35), Vector3(6.4, 0.8, 0.5))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_answering_hollow:721")
	for k in 11:
		mass(on(rr(-0.5, 0.5), rr(-0.35, 0.35), 0.012), Vector3(0.018, 0.012, 0.014), "log", 0.1, 1.3, 0.0, 0.95, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_answering_hollow:723")
	turned(on(-0.80, 0.42), PackedVector2Array([Vector2(0.0, 0.11), Vector2(0.07, 0.15), Vector2(0.085, 0.13)]), 10, "coat_e", STONE, 1.1)


func _eyed_birch(k: int, look: float) -> void:
	var zzt := Time.get_ticks_usec()
	stream(2200 + k * 30)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _eyed_birch:728")
	var h := rr(5.8, 7.4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _eyed_birch:729")
	var r0 := rr(0.13, 0.18)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _eyed_birch:730")
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _eyed_birch:731")
	var rad := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _eyed_birch:732")
	var bow := Vector3(sin(look), 0, cos(look)) * rr(0.3, 0.9)      # they lean in to hear
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _eyed_birch:733")
	for i in 7:
		var t := float(i) / 6.0
		pts.append(Vector3(0.03 * sin(t * 6.0 + float(k)), -0.15 if i == 0 else h * t, 0.0) + bow * t * t)
		rad.append(lerpf(r0, 0.035, t) * (1.3 if i == 0 else 1.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _eyed_birch:737")
	limb(pts, rad, "white", 9, 0.06)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _eyed_birch:738")
	for q in 5:                                      # the black eyes, most of them on the inner side
		var t := 0.10 + 0.13 * float(q) + rr(-0.03, 0.03)
		var ce := along(pts, t)
		var rb := lerpf(r0, 0.035, t) * 1.02
		var a := PI * 0.5 - look + rr(-0.5, 0.5)
		for l in 5:
			var u := (float(l) - 2.0) / 2.0
			var hh := 0.055 * sqrt(1.0 - u * u * 0.9)
			_mark(ce, rb, a + u * 0.42, a + u * 0.42, -hh, hh, 0.032)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _eyed_birch:747")
	for q in 9:
		var t := rr(0.42, 1.0)
		var s0 := along(pts, t)
		var a := float(q) * 2.4 + float(k)
		var e := s0 + Vector3(cos(a) * rr(0.5, 1.0), rr(0.2, 0.7), sin(a) * rr(0.5, 1.0))
		bough(s0, e, 0.032, 0.010, "witchbark", 4, 0.06, 2)
		_spray(e, Vector3(0.58, 0.46, 0.58), "sunpetal", 48, 0.15, 0.95)


# ------------------------------------------------------------------ the wall between two hearths

## One croft of the two, from the shared gable at x 0 out to x `s` * 4. `kept`: roofed, limed, lit.
## Sods of a roof: turf, some of them green with ling, one in thirty in flower (whole clods of the heather's purple looked like paint).
static func _sod(q: float) -> String:
	var zzt := Time.get_ticks_usec()
	return "turf" if q < 0.75 else ("heather" if q > 0.97 else "heathgreen")


func _croft(s: float, kept: bool) -> void:
	var zzt := Time.get_ticks_usec()
	const L := 4.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _croft:766")
	const D := 1.55
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _croft:767")
	for row in 7:                                     # rough walls, their corners round
		var y := 0.13 + 0.24 * float(row)
		for side: float in [-1.0, 1.0]:
			for k in 9:
				var x := 0.25 + 0.44 * float(k) + 0.2 * float(posmod(row, 2))
				if side > 0.0 and x > 1.75 and x < 2.75 and row < 7:
					continue                              # the door
				if not kept and not (side > 0.0 and x > 0.8 and x < 3.7) and y > 1.55 - 0.5 * absf(sin(float(k) * 1.3 + side)):
					continue
				_block(on(s * x, side * D, y), Vector3(0.46, 0.25, 0.44), rr(-0.06, 0.06), "slab", 0.15 if kept else 0.6)
		for k in 7:
			var z := -D + 0.42 + 0.42 * float(k)
			if kept or y < 1.2 + 0.4 * sin(float(k) * 1.7):
				_block(on(s * L, z, y), Vector3(0.44, 0.25, 0.44), rr(-0.06, 0.06), "slab", 0.15 if kept else 0.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _croft:781")
	_solid(Vector3(s * 0.95, 0.9, D), Vector3(1.7, 1.8, 0.45))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _croft:782")
	_solid(Vector3(s * 3.4, 0.9, D), Vector3(1.4, 1.8, 0.45))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _croft:783")
	_solid(Vector3(s * 2.0, 0.9, -D), Vector3(4.2, 1.8, 0.45))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _croft:784")
	_solid(Vector3(s * L, 0.9, 0), Vector3(0.45, 1.8, 3.3))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _croft:785")
	if kept:
		for side: float in [-1.0, 1.0]:                 # what the turf lies on
			for row in 5:
				var t0 := float(row) / 5.0
				var t1 := float(row + 1) / 5.0
				var a0 := Vector3(s * 0.05, 2.88 - 1.25 * pow(t0, 1.35), side * lerpf(0.0, D + 0.40, t0))
				var a1 := Vector3(s * 0.05, 2.88 - 1.25 * pow(t1, 1.35), side * lerpf(0.0, D + 0.40, t1))
				var l := Vector3(s * 4.25, 0, 0)
				quad(a0, a0 + l, a1 + l, a1, Vector3(0, 1, side * 0.7).normalized(), col("turf", 0.1, 0.6), col("turf", 0.1, 0.6), STONE)
		for z in 7:                                     # and the end wall up to it
			for y2 in 6:
				var zz := -1.26 + 0.42 * float(z)
				var yy := 1.80 + 0.24 * float(y2)
				if yy < 2.80 - 1.25 * pow(absf(zz) / (D + 0.40), 1.35):
					_block(on(s * L, zz, yy), Vector3(0.44, 0.25, 0.44), rr(-0.06, 0.06), "slab", 0.15)
		for side: float in [-1.0, 1.0]:                 # turf laid like fish scales over a low round roof, roped with stones
			for row in 6:
				for k in 9:
					var t := float(row) / 5.0
					var z := side * lerpf(0.12, D + 0.42, t)
					var y := 2.95 - 1.25 * pow(t, 1.35)
					mass(Vector3(s * (0.25 + 0.48 * float(k)), y, z), Vector3(0.36, 0.13, 0.30), _sod(r()), 0.25, rr(0.8, 1.0), 0.0, 0.95, STONE)
			for k in 3:
				var x := s * (0.9 + 1.25 * float(k))
				rope(Vector3(x, 3.10, 0), Vector3(x, 1.72, side * (D + 0.62)), 0.018, -0.28)
				_stone(Vector3(x, 1.58, side * (D + 0.64)), Vector3(0.12, 0.13, 0.10), 0.0, false)
		for k in 60:
			var side := -1.0 if r() < 0.5 else 1.0
			var t := r()
			leaf(Vector3(s * rr(0.1, 4.2), 3.05 - 1.25 * pow(t, 1.35), side * lerpf(0.05, D + 0.45, t)), Vector3(rr(-0.3, 0.3), 1.0, side * 0.5), rr(0.15, 0.3), 0.04, Vector3.UP, col("turf", r(), 0.7), col("turf", r(), 1.15), 0.4)
		box(Vector3(s * 2.25, 0.88, D - 0.05), Vector3(0.92, 1.72, 0.06), Basis.IDENTITY, "gatepaint", WOOD, 0.9)
		box(Vector3(s * 3.35, 1.15, D + 0.18), Vector3(0.42, 0.40, 0.06), Basis.IDENTITY, "wood", WOOD, 1.2)
		_of(LAMP, func() -> void: box(Vector3(s * 3.35, 1.15, D + 0.22), Vector3(0.32, 0.30, 0.02), Basis.IDENTITY, "gourdlit", LAMP))
	else:
		for k in 3:                                     # his rafters, still up, and nettles where the bed was
			var x := s * (0.9 + 1.2 * float(k))
			for side: float in [-1.0, 1.0]:
				if k == 1 and side > 0.0:
					continue
				plank(Vector3(x, 1.55, side * D), Vector3(x + rr(-0.05, 0.05), 2.75, 0.0), 0.10, 0.09, "driftwood", Vector3.RIGHT, WOOD, 0.9)
		for k in 34:
			leaf(on(s * rr(0.8, 3.6), rr(-1.0, 0.8)), Vector3(rr(-0.2, 0.2), 1, rr(-0.2, 0.2)), rr(0.4, 0.8), 0.13, Vector3(rr(-1, 1), 0.4, rr(-1, 1)).normalized(), col("fern", r(), 0.7), col("fern", r(), 1.1), 0.6)


func _f_two_crofts() -> void:
	var zzt := Time.get_ticks_usec()
	_croft(-1.0, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_two_crofts:831")
	_croft(1.0, false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_two_crofts:832")
	stream(2400)
	# The one gable they share, and its one squat chimney; an open hearth on the roofless side, embers in it.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_two_crofts:834")
	for row in 11:
		var y := 0.13 + 0.24 * float(row)
		var half := D_GABLE * (1.0 if y < 1.6 else clampf(1.0 - (y - 1.6) / 1.5, 0.25, 1.0))
		var cnt := maxi(1, int(half * 2.0 / 0.44))
		for k in cnt:
			var z := (float(k) - float(cnt - 1) * 0.5) * 0.44
			if absf(z) < 0.40 and y < 0.80:
				continue
			_block(Vector3(0.0, y, z), Vector3(0.50, 0.25, 0.46), rr(-0.05, 0.05), "slab", 0.25)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_two_crofts:843")
	for row in 4:
		for k in 4:
			var a := TAU * (float(k) + 0.5) / 4.0
			_block(Vector3(cos(a) * 0.22, 2.75 + 0.22 * float(row), sin(a) * 0.22), Vector3(0.34, 0.23, 0.34), rr(-0.1, 0.1), "slab", 0.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_two_crofts:847")
	_solid(Vector3(0, 1.4, 0), Vector3(0.6, 2.8, 3.2))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_two_crofts:848")
	_block(Vector3(0.34, 0.06, 0), Vector3(0.9, 0.14, 1.1), 0.0, "stone", 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_two_crofts:849")
	for k in 14:
		mass(Vector3(0.34 + rr(-0.22, 0.22), 0.17, rr(-0.28, 0.28)), Vector3(0.07, 0.05, 0.06), "char", 0.3, 1.2, 0.0, 0.8, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_two_crofts:851")
	for k in 11:
		_of(LAMP, func() -> void: gem(Vector3(0.34 + rr(-0.18, 0.18), 0.215, rr(-0.24, 0.24)), 0.035, 0.03, "gourdlit", false, LAMP))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_two_crofts:853")
	lights.append({"at": Vector3(0.6, 0.55, 0.0), "color": lamp_shade("lamp_ember"), "energy": 1.1, "range": 4.0, "beat": false})
	# The ram they fell out over.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_two_crofts:855")
	var sk := Vector3(2.25, 1.86, D_GABLE + 0.06)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_two_crofts:856")
	box(Vector3(2.25, 1.72, D_GABLE), Vector3(1.25, 0.16, 0.50), Basis.IDENTITY, "driftwood", WOOD, 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_two_crofts:857")
	mass(sk + Vector3(0, 0.10, 0.12), Vector3(0.10, 0.12, 0.14), "bone", 0.12, 1.0, 0.0, 0.95, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_two_crofts:858")
	mass(sk + Vector3(0, 0.02, 0.27), Vector3(0.06, 0.06, 0.12), "bone", 0.12, 1.0, 0.0, 0.95, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_two_crofts:859")
	for s: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		var rad := PackedFloat32Array()
		for k in 10:
			var a := 0.4 + 0.62 * float(k)
			pts.append(sk + Vector3(s * (0.09 + 0.022 * float(k)), 0.14 + cos(a) * 0.12, 0.10 - sin(a) * 0.13))
			rad.append(lerpf(0.042, 0.010, float(k) / 9.0))
		limb(pts, rad, "driftwood", 6, 0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_two_crofts:867")
	for k in 26:                                      # a stack of cut peat between them that both draw on
		var row := int(float(k) * 0.2 + 0.001)
		box(on(0.0, -D_GABLE - 0.75, 0.07 + 0.13 * float(row)) + Vector3((float(posmod(k, 5)) - 2.0) * 0.30, 0, rr(-0.03, 0.03)), Vector3(0.27, 0.12, 0.42), Basis(Vector3.UP, rr(-0.08, 0.08)), "soil", WOOD, 1.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_two_crofts:870")
	beast("sheep", on(3.6, 3.6), 0.6, "graze")


const D_GABLE := 1.55


# ------------------------------------------------------------------ the school of stumps

func _f_stump_school() -> void:
	# The one who teaches: tall, squared by an axe, a book of birch bark open on it.
	var zzt := Time.get_ticks_usec()
	_stump(on(0.0, -2.9), 0.46, 0.92)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_stump_school:881")
	_solid(on(0.0, -2.9, 0.45), Vector3(0.9, 0.9, 0.9))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_stump_school:882")
	for s: float in [-1.0, 1.0]:
		box(on(s * 0.14, -2.86, 0.965), Vector3(0.27, 0.02, 0.36), Basis(Vector3.BACK, s * 0.12), "bone", CLOTH)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_stump_school:884")
	var n := 0
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_stump_school:885")
	for row in 3:                                     # eleven of them, the smallest in front
		var cnt := 4 if row < 2 else 3
		for k in cnt:
			var x := (float(k) - float(cnt - 1) * 0.5) * 1.35 + (0.34 if cnt == 4 and k > 1 else (-0.34 if cnt == 4 else 0.0)) + rr(-0.08, 0.08)
			var o := on(x if row != 2 else ([-1.45, 1.30, 2.55][k] as float), -0.9 + 1.35 * float(row) + rr(-0.08, 0.08))
			var h := 0.28 + 0.06 * float(row)
			_stump(o, rr(0.24, 0.30), h)
			_solid(o + Vector3(0, h * 0.5, 0), Vector3(0.5, h, 0.5))
			if posmod(n * 5, 7) < 4:                     # a slate, sums and a cat on it
				var b := Basis(Vector3.UP, rr(-0.5, 0.5)) * Basis(Vector3.RIGHT, 0.05)
				box(o + Vector3(0.02, h + 0.035, 0.0), Vector3(0.27, 0.016, 0.20), b, "slate", STONE, 1.3)
				for ln in 3:
					plank(o + b * Vector3(-0.09, h + 0.045, -0.06 + 0.05 * float(ln)), o + b * Vector3(rr(0.0, 0.09), h + 0.045, -0.06 + 0.05 * float(ln)), 0.010, 0.004, "white")
			n += 1
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_stump_school:899")
	stream(2500)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_stump_school:900")
	for k in 12:
		var a := TAU * float(k) / 12.0
		if absf(cos(a)) < 0.35 and sin(a) > 0.0:
			continue                                  # the way in
		_fern(on(cos(a) * rr(3.6, 5.0), -0.4 + sin(a) * rr(3.6, 4.6) * (0.6 if sin(a) > 0.0 else 1.0)), rr(0.7, 1.1))
	# The oak that was left to hold the bell; under it, a row of pegs with one small cap.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_stump_school:906")
	_put(on(-3.4, -3.3), 0.0, func() -> void:
		var pts := PackedVector3Array([Vector3(0, -0.2, 0), Vector3(0.10, 1.4, 0), Vector3(0.0, 2.9, 0.1), Vector3(0.25, 4.6, 0)])
		limb(pts, PackedFloat32Array([0.42, 0.32, 0.26, 0.14]), "bark", 9, 0.25, 0.6)
		var e := Vector3(2.0, 2.75, 0.75)
		bough(Vector3(0.05, 2.3, 0.05), e, 0.15, 0.06, "bark", 6, 0.12, 4, 0.5)
		for q in 5:
			var a := TAU * float(q) / 5.0 + 0.5
			var c1 := Vector3(0.2, 4.3, 0) + Vector3(cos(a) * 1.5, rr(-0.2, 0.6), sin(a) * 1.5)
			bough(Vector3(0.15, 3.6, 0), c1, 0.11, 0.04, "bark", 5, 0.08)
			crown(c1, Vector3(1.05, 0.75, 1.05), "leaf", 11.0, 0.22, 0.1, 0.62, 0.5, 1.45)
		crown(e + Vector3(0.3, 0.45, 0), Vector3(0.7, 0.4, 0.6), "leaf", 11.0, 0.2, 0.1, 0.55, 0.5)
		var hook := Vector3(1.75, 2.62, 0.68)
		_hung(hook, func() -> void: _of(METAL + HANGS, func() -> void:
			limb(PackedVector3Array([hook, hook - Vector3(0, 0.16, 0)]), PackedFloat32Array([0.010, 0.010]), "metal_dark", 4)
			turned(hook - Vector3(0, 0.44, 0), PackedVector2Array([Vector2(0.0, 0.155), Vector2(0.05, 0.13), Vector2(0.18, 0.10), Vector2(0.27, 0.07), Vector2(0.30, 0.02)]), 10, "metal_dark", METAL, 1.2, 1.0, false)
			gem(hook - Vector3(0, 0.46, 0), 0.03, 0.04, "metal_dark", false, METAL)
			limb(PackedVector3Array([hook - Vector3(0, 0.46, 0), hook - Vector3(0, 1.10, 0)]), PackedFloat32Array([0.008, 0.008]), "rope", 3)))
		_solid(Vector3(0.05, 1.3, 0), Vector3(0.7, 2.6, 0.7)))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_stump_school:924")
	swing = Vector4(1.0, 0.0, 0.10, 2.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_stump_school:925")
	beast("songbird", on(0.0, -2.9, 0.98) + Vector3(0.30, 0, 0.12), 0.4, "stand")


# ------------------------------------------------------------------ the sawmill with no saw

func _f_echo_saw() -> void:
	# The stream on its way past, over granite; the wheel in it, turning at nothing.
	var zzt := Time.get_ticks_usec()
	for k in 24:
		var z0 := -7.4 + 0.62 * float(k)
		var z1 := z0 + 0.62
		var x0 := -3.7 + 0.28 * sin(z0 * 0.8)
		var x1 := -3.7 + 0.28 * sin(z1 * 0.8)
		for t: Array in [[Vector2(x0 - 0.85, z0), Vector2(x0 + 0.85, z0), Vector2(x1 + 0.85, z1)], [Vector2(x0 - 0.85, z0), Vector2(x1 + 0.85, z1), Vector2(x1 - 0.85, z1)]]:
			for q: Vector2 in t:
				water.append(on(q.x, q.y, 0.05))
		for s: float in [-1.0, 1.0]:
			if r() < 0.8:
				_stone(on(x0 + s * rr(0.9, 1.2), z0, 0.06), Vector3(rr(0.16, 0.38), rr(0.12, 0.26), rr(0.15, 0.32)), 0.35, false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:943")
	var hub := Vector3(-3.55, 1.10, 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:944")
	spin = Vector2(hub.y, hub.z)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:945")
	for s: float in [-1.0, 1.0]:
		var rim := PackedVector3Array()
		var rad := PackedFloat32Array()
		for k in 21:
			var a := TAU * float(k) / 20.0
			rim.append(hub + Vector3(s * 0.34, cos(a) * 1.18, sin(a) * 1.18))
			rad.append(0.045)
		limb(rim, rad, "log", 4)
		for k in 6:
			var a := TAU * float(k) / 6.0
			plank(hub + Vector3(s * 0.34, 0, 0), hub + Vector3(s * 0.34, cos(a) * 1.16, sin(a) * 1.16), 0.08, 0.05, "log", Vector3.RIGHT)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:956")
	for k in 14:
		var a := TAU * float(k) / 14.0
		var u := Vector3(0, cos(a), sin(a))
		box(hub + u * 1.12, Vector3(0.66, 0.05, 0.32), Basis(Vector3.RIGHT, Vector3(0, -sin(a), cos(a)), u) * Basis(Vector3.RIGHT, 0.35), "plank", WOOD, 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:960")
	spin = Vector2.INF
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:961")
	limb(PackedVector3Array([hub - Vector3(0.6, 0, 0), hub + Vector3(1.9, 0, 0)]), PackedFloat32Array([0.09, 0.09]), "log", 8, 0.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:962")
	_solid(hub, Vector3(0.8, 2.3, 2.3))
	# The shed: open to the south, four posts and a shingled roof with moss on it.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:964")
	const X0 := -2.4
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:965")
	const X1 := 3.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:966")
	const Z0 := -2.4
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:967")
	const Z1 := 1.9
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:968")
	for x: float in [X0, 0.3, X1]:
		for z: float in [Z0, Z1]:
			if x == 0.3 and z == Z1:
				continue
			limb(PackedVector3Array([on(x, z, -0.2), Vector3(x, 2.55, z)]), PackedFloat32Array([0.13, 0.11]), "log", 6, 0.12)
			_solid(Vector3(x, 1.3, z), Vector3(0.28, 2.6, 0.28))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:974")
	for k in 18:
		plank(Vector3(X0 + 0.15 + 0.305 * float(k), 0.05, Z0 - 0.04), Vector3(X0 + 0.15 + 0.305 * float(k), 2.45 if posmod(k, 7) != 3 else 1.7, Z0 - 0.04), 0.27, 0.045, "plank", Vector3.BACK, WOOD, rr(0.85, 1.15))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:976")
	_solid(Vector3((X0 + X1) * 0.5, 1.2, Z0), Vector3(X1 - X0, 2.4, 0.2))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:977")
	for z: float in [Z0, Z1]:
		plank(Vector3(X0 - 0.3, 2.62, z), Vector3(X1 + 0.3, 2.62, z), 0.16, 0.18, "log", Vector3.UP)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:979")
	var ridge := Vector3((X0 + X1) * 0.5, 4.05, (Z0 + Z1) * 0.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:980")
	for s: float in [-1.0, 1.0]:
		var eave := Vector3(ridge.x, 2.50, ridge.z + s * 2.75)
		var nm := Vector3(0, 2.75, s * 1.55).normalized()
		quad(Vector3(X0 - 0.4, ridge.y - 0.05, ridge.z), Vector3(X1 + 0.4, ridge.y - 0.05, ridge.z), Vector3(X1 + 0.4, eave.y - 0.05, eave.z), Vector3(X0 - 0.4, eave.y - 0.05, eave.z), nm, col("plank", 0.2, 0.9), col("plank", 0.7, 0.9), WOOD, true)
		for row in 9:
			var t := (float(row) + 0.55) / 9.0
			for q in 17:
				if posmod(q * 7 + row * 3, 41) == 0:
					continue
				var ce := Vector3(X0 - 0.25 + 0.37 * (float(q) + 0.5 * float(posmod(row, 2))), lerpf(ridge.y, eave.y, t), lerpf(ridge.z, eave.z, t)) + nm * 0.035
				var mossy := r() < 0.16 + (0.18 if s < 0.0 else 0.0)
				box(ce, Vector3(0.345, 0.03, 0.46), Basis(Vector3.RIGHT, nm, Vector3.RIGHT.cross(nm)) * Basis(Vector3.UP, rr(-0.04, 0.04)), "moss" if mossy else "driftwood", STONE if mossy else WOOD, rr(0.75, 1.0) if not mossy else 0.8)
	# The bench, the slot where the saw was, and on it one pale plank without a knot.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:993")
	for z: float in [-0.55, 0.35]:
		plank(Vector3(-1.5, 0.82, z), Vector3(2.4, 0.82, z), 0.16, 0.18, "log", Vector3.UP)
		for x: float in [-1.3, 0.5, 2.2]:
			limb(PackedVector3Array([on(x, z, -0.05), Vector3(x, 0.78, z)]), PackedFloat32Array([0.08, 0.08]), "log", 6, 0.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:997")
	box(Vector3(0.45, 0.945, -0.10), Vector3(3.1, 0.055, 0.42), Basis(Vector3.UP, 0.012), "sack", WOOD, 1.25)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:998")
	_solid(Vector3(0.45, 0.5, -0.10), Vector3(4.0, 1.0, 1.2))
	# Two hats on two pegs. Sawdust gone to moss.
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:1000")
	for k in 2:
		var o := Vector3(1.25 + 0.55 * float(k), 1.72, Z0 + 0.02)
		plank(o, o + Vector3(0, 0.03, 0.16), 0.035, 0.035, "wood")
		_put(o + Vector3(0, -0.04, 0.10), 0.0, func() -> void:
			var b := Basis(Vector3.RIGHT, 1.15)
			for q in 12:
				var a0 := TAU * float(q) / 12.0
				var a1 := TAU * float(q + 1) / 12.0
				var c0 := col("coat_f" if k == 0 else "hatstraw", 0.4, 0.95)
				quad(b * Vector3(cos(a0) * 0.20, 0, sin(a0) * 0.20), b * Vector3(cos(a1) * 0.20, 0, sin(a1) * 0.20), b * Vector3(cos(a1) * 0.10, 0.02, sin(a1) * 0.10), b * Vector3(cos(a0) * 0.10, 0.02, sin(a0) * 0.10), b.y, c0, c0, CLOTH, true)
				quad(b * Vector3(cos(a0) * 0.10, 0.02, sin(a0) * 0.10), b * Vector3(cos(a1) * 0.10, 0.02, sin(a1) * 0.10), b * Vector3(cos(a1) * 0.08, 0.13, sin(a1) * 0.08), b * Vector3(cos(a0) * 0.08, 0.13, sin(a0) * 0.08), b * Vector3(cos(a0), 0.2, sin(a0)), c0, c0, CLOTH, true)
				tri(b * Vector3(cos(a0) * 0.08, 0.13, sin(a0) * 0.08), b * Vector3(cos(a1) * 0.08, 0.13, sin(a1) * 0.08), b * Vector3(0, 0.12, 0), b.y, c0, c0, c0, Vector3.ZERO, CLOTH, Vector2.ZERO, true))
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:1012")
	mass(on(1.2, -1.5, -0.02), Vector3(0.9, 0.34, 0.6), "moss", 0.18, 0.85, 0.0, 0.95, STONE, -0.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:1013")
	patch(0.6, 0.9, 1.9, 0.9, "sack", 0.015, 0.8, 22)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:1014")
	for k in 5:                                       # logs that are still waiting
		var row := 0 if k < 3 else 1
		var z := 3.15 - 0.36 * (float(k) if k < 3 else float(k) - 2.5)
		limb(PackedVector3Array([on(2.2, z, 0.17 + 0.30 * float(row)), on(5.6, z, 0.17 + 0.30 * float(row))]), PackedFloat32Array([0.18, 0.165]), "needle", 9, 0.08, 0.4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_b.gd _f_echo_saw:1018")
	_solid(on(3.9, 2.8, 0.35), Vector3(3.5, 0.7, 1.1))


## Loose leaves about a twig's end, with sky between them.
func _spray(ce: Vector3, rad: Vector3, role: String, count: int, size: float, tone := 1.0) -> void:
	var zzt := Time.get_ticks_usec()
	for k in count:
		var u := Vector3(rr(-1, 1), rr(-1, 1), rr(-1, 1))
		if u.length() > 1.0:
			u = u.normalized() * rr(0.6, 1.0)
		var nm := (u + Vector3(0, 0.6, 0)).normalized()
		leaf(ce + Vector3(u.x * rad.x, u.y * rad.y, u.z * rad.z), Vector3(rr(-1, 1), rr(-1.1, 0.1), rr(-1, 1)), size * rr(0.75, 1.25), size * 0.7, nm, col(role, r(), tone * 0.85), col(role, r(), tone * 1.12), 0.6)
