extends "res://world/wild/scenic/scenic_kit.gd"
## Scenic forms, fourth hand (the six places that came last): one function a place, `_<id>()`, from its `form` in tools/scenic/places_*.txt.

const IDS := ["agate_log", "combed_gold", "flowering_boots", "hand_wall", "lace_lady", "red_thread"]  # theme-lint: ok (place ids of data/surfacing/scenic.json)
const HAIR := "gold"  # theme-lint: ok (a colour role's key in scenic_palette.json)
const GREY := "iron"  # theme-lint: ok (a colour role's key in scenic_palette.json)
const GOLDEN := 2.399963
const WALL_STEP := 0.4                                    # metres between the corners of the painted wall
const WALL_HALF := 6.4
const WALL_FACE := Vector3(0, -0.2, 0.98)


# ------------------------------------------------------------------ this hand's own tools

## A skin over nu x nv: `at`(u, w) -> place, `paint`(u, w, normal) -> shade; it looks the way of (d/du x d/dw) * side.
func h_sheet(at: Callable, nu: int, nv: int, paint: Callable, side := 1.0, kind := STONE, lit := false, both := false) -> void:
	var zzt := Time.get_ticks_usec()
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_sheet:18")
	for j in nv + 1:
		for i in nu + 1:
			pts.append(at.call(float(i) / float(nu), float(j) / float(nv)))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_sheet:21")
	for j in nv:
		for i in nu:
			var a := pts[j * (nu + 1) + i]
			var b := pts[j * (nu + 1) + i + 1]
			var d := pts[(j + 1) * (nu + 1) + i + 1]
			var e := pts[(j + 1) * (nu + 1) + i]
			for k in 2:
				var t: Array[Vector3] = [a, b, d]
				if k == 1:
					t = [a, d, e]
				var nm := (t[1] - t[0]).cross(t[2] - t[0]) * side
				if nm.length() < 1e-9:
					continue
				nm = nm.normalized()
				var cc: Color = paint.call((float(i) + 0.5) / float(nu), (float(j) + 0.5) / float(nv), nm)
				tri(t[0], t[1], t[2], nm, cc, cc, cc, Vector3.ZERO, kind, Vector2.ZERO, both, lit)


## Two roles run together, `t` of the second.
func h_mix(a: String, b: String, t: float, k := 1.0) -> Color:
	var zzt := Time.get_ticks_usec()
	var cc := col(a, r(), k).lerp(col(b, r(), k), clampf(t, 0.0, 1.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_mix:42")
	cc.a = 0.92
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_mix:43")
	return cc


## Smooth numbers 0..1 over the plane.
func h_noise(x: float, z: float) -> float:
	var zzt := Time.get_ticks_usec()
	var ix0 := floori(x)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_noise:49")
	var iz0 := floori(z)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_noise:50")
	var fx := smoothstep(0.0, 1.0, x - float(ix0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_noise:51")
	var fz := smoothstep(0.0, 1.0, z - float(iz0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_noise:52")
	return lerpf(lerpf(VoxelVolume.hash3(ix0, iz0, sd + 211), VoxelVolume.hash3(ix0 + 1, iz0, sd + 211), fx),
		lerpf(VoxelVolume.hash3(ix0, iz0 + 1, sd + 211), VoxelVolume.hash3(ix0 + 1, iz0 + 1, sd + 211), fx), fz)


## A flat band along `pts`, `w` wide, drawn to a point when `taper` is 0; `up` is the way its face looks.
func h_ribbon(pts: PackedVector3Array, w: float, cc: Color, up := Vector3.UP, taper := 1.0, both := false, lit := false, kind := STONE) -> void:
	var zzt := Time.get_ticks_usec()
	var last := pts.size() - 1
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_ribbon:59")
	for i in last:
		var side := (pts[i + 1] - pts[i]).cross(up)
		if side.length() < 1e-7:
			continue
		side = side.normalized() * w * 0.5
		var s0 := side * lerpf(1.0, taper, float(i) / float(last))
		var s1 := side * lerpf(1.0, taper, float(i + 1) / float(last))
		tri(pts[i] - s0, pts[i + 1] - s1, pts[i] + s0, up, cc, cc, cc, Vector3.ZERO, kind, Vector2.ZERO, both, lit)
		if s1.length() > 1e-5:
			tri(pts[i + 1] - s1, pts[i + 1] + s1, pts[i] + s0, up, cc, cc, cc, Vector3.ZERO, kind, Vector2.ZERO, both, lit)


## A fan over a ring of points.
func h_fan(pts: PackedVector3Array, nm: Vector3, cc: Color, both := false) -> void:
	var zzt := Time.get_ticks_usec()
	for i in range(1, pts.size() - 1):
		tri(pts[0], pts[i], pts[i + 1], nm, cc, cc, cc, Vector3.ZERO, STONE, Vector2.ZERO, both)


## Coloured ground of two roles in drifts, lying on the slope, its rim ragged.
func h_ground(x: float, z: float, rx: float, rz: float, a: String, b: String, tone := 1.0, rings := 6, sides := 40, lift := 0.03) -> void:
	var zzt := Time.get_ticks_usec()
	var at := func(u: float, w: float) -> Vector3:
		var an := TAU * u
		var d := w * (0.88 + 0.16 * h_noise(cos(an) * 1.9 + 9.4, sin(an) * 1.9 + 9.6) + 0.08 * h_noise(cos(an) * 6.0 + 30.3, sin(an) * 6.0 + 30.7))
		return on(x + cos(an) * rx * d, z + sin(an) * rz * d, lift if w < 0.99 else -0.02)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_ground:83")
	var shade := func(q: Vector3) -> Color:
		var cc := col(a, 0.5, tone).lerp(col(b, 0.5, tone), smoothstep(0.35, 0.7, h_noise(q.x * 0.7 + 40.0, q.z * 0.7 + 40.0)))
		var k := 0.92 + 0.16 * h_noise(q.x * 2.1, q.z * 2.1 + 70.0)
		return Color(cc.r * k, cc.g * k, cc.b * k, 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_ground:87")
	for j in rings:
		for i in sides:
			var p: Array[Vector3] = []
			for q: Vector2 in [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				p.append(at.call(float(posmod(int(q.x), sides)) / float(sides), q.y / float(rings)))
			var c0: Color = shade.call(p[0])
			var c1: Color = shade.call(p[1])
			var c2: Color = shade.call(p[2])
			var c3: Color = shade.call(p[3])
			if j > 0:
				tri(p[0], p[1], p[2], Vector3.UP, c0, c1, c2, Vector3.ZERO, STONE, Vector2.ZERO)
			tri(p[0], p[2], p[3], Vector3.UP, c0, c2, c3, Vector3.ZERO, STONE, Vector2.ZERO)


## Shallow water that lies on the ground as it goes, not level: a wet place, not a pond.
func h_puddle(x: float, z: float, rx: float, rz: float, yaw := 0.0, sides := 18) -> void:
	var zzt := Time.get_ticks_usec()
	for i in sides:
		var p: Array[Vector3] = []
		for k in 2:
			var a := TAU * float(posmod(i + k, sides)) / float(sides)
			var d := 0.8 + 0.4 * h_noise(cos(a) * 1.8 + x * 3.0, sin(a) * 1.8 + z * 3.0)
			var q := Vector2(cos(a) * rx * d, sin(a) * rz * d).rotated(yaw)
			p.append(on(x + q.x, z + q.y, 0.045))
		for q: Vector3 in [on(x, z, 0.045), p[0], p[1]]:
			still.append(q.rotated(Vector3.UP, turn_y) + org)


## A small bird that sits: body, head, tail, bill.
func h_bird(o: Vector3, s: float, yaw: float, body: String, wing: String, head: String) -> void:
	var zzt := Time.get_ticks_usec()
	_put(o, yaw, func() -> void:
		mass(Vector3(0, 0.40, 0) * s, Vector3(0.30, 0.31, 0.42) * s, body, 0.08, 1.05, 0.0, 1.0, WOOD)
		mass(Vector3(0, 0.80, 0.24) * s, Vector3(0.21, 0.21, 0.22) * s, head, 0.06, 1.05, 0.0, 1.0, WOOD)
		for k: float in [-1.0, 1.0]:
			leaf(Vector3(0.27 * k, 0.55, 0.22) * s, Vector3(0.05 * k, -0.25, -1.0), 0.85 * s, 0.34 * s, Vector3(k, 0.5, 0), col(wing, 0.1, 0.8), col(wing, 0.6, 1.0), 0.0)
			gem(Vector3(0.17 * k, 0.84, 0.36) * s, 0.035 * s, 0.04 * s, "char", false)
			bough(Vector3(0.1 * k, 0.16, 0.0) * s, Vector3(0.1 * k, 0.0, 0.03) * s, 0.025 * s, 0.02 * s, "char", 3, 0.0, 1)
		leaf(Vector3(0, 0.40, -0.30) * s, Vector3(0, -0.12, -1), 0.6 * s, 0.2 * s, Vector3.UP, col(wing, 0.1, 0.7), col(wing, 0.1, 0.9), 0.0)
		gem(Vector3(0, 0.78, 0.48) * s, 0.05 * s, 0.05 * s, "beak", false))


# ------------------------------------------------------------------ badlands

## The log that would not burn: eleven drums of a tree gone to stone, every cut a painted window.
func _agate_log() -> void:
	var zzt := Time.get_ticks_usec()
	h_ground(-0.6, -2.4, 9.6, 6.4, "grave", "lichen", 0.80, 7, 44)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _agate_log:132")
	for i in 26:                                           # the clay has dried and split
		var a := rr(0.0, TAU)
		var q := Vector2(-0.6 + cos(a) * rr(1.0, 7.4), -2.4 + sin(a) * rr(0.8, 4.8))
		var pts := PackedVector3Array()
		var dir := Vector2.RIGHT.rotated(rr(0.0, TAU))
		for k in 5:
			pts.append(on(q.x, q.y, 0.045))
			dir = dir.rotated(rr(-0.7, 0.7))
			q += dir * rr(0.25, 0.5)
		h_ribbon(pts, 0.05, col("ash", r(), 0.55), Vector3.UP, 0.2)
	# It fell away from him, slantwise, so that every cut end looks his way.
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _agate_log:143")
	var foot := Vector2(4.7, -0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _agate_log:144")
	var line := Vector2(-0.82, -0.572)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _agate_log:145")
	var long: Array[float] = [1.45, 1.15, 0.85, 1.25, 1.0, 0.7, 1.2, 1.0, 0.8, 1.15, 1.25]
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _agate_log:146")
	var turn: Array[float] = [0.42, 0.10, 0.55, 0.0, 0.34, 0.75, 0.08, 0.40, 0.0, 0.30, 0.12]
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _agate_log:147")
	var s := 0.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _agate_log:148")
	for i in long.size():
		var rad := lerpf(0.76, 0.53, float(i) / 10.0)
		var c0 := foot + line * (s + long[i] * 0.5) + Vector2(0.0, 0.10 * sin(float(i) * 2.3))
		s += long[i] + (0.32 if i != 4 else 0.45)
		var yaw := atan2(-line.y, line.x) + PI - turn[i]         # the way its near cut looks
		h_drum(on(c0.x, c0.y, rad * 0.93), Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, rr(0.0, TAU)), long[i], rad, i, rad * 0.30 if i == 0 else 0.0)
		_solid(on(c0.x, c0.y, rad * 0.9), Vector3(long[i], rad * 1.85, rad * 1.7), yaw)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _agate_log:155")
	var st := on(-3.3, -0.75, 0.36)                          # one stands on its end: the stump, and what sits on it
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _agate_log:156")
	h_drum(st, Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.RIGHT, 0.4), 0.78, 0.66, 20, 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _agate_log:157")
	_solid(st, Vector3(1.1, 0.85, 1.1))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _agate_log:158")
	h_lizard(st + Vector3(0.05, 0.42, 0.18), 0.62, 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _agate_log:159")
	for i in 95:                                             # chips, thick under the cuts
		var t := rr(0.0, 14.0)
		var q := foot + line * t + Vector2(rr(-0.5, 0.9), rr(0.55, 2.6) * (0.5 + 0.5 * r()))
		if i > 70:
			q = Vector2(rr(-7.0, 6.0), rr(-6.5, 1.6))
		var z := rr(0.04, 0.12)
		var role: String = ["poppy", "red", "poppy", "amber", "yolk", "violet", "snow", "crystalrose"][posmod(i, 8)]
		mass(on(q.x, q.y, z * 0.5), Vector3(z * rr(0.8, 1.6), z * 0.6, z), role, 0.5, 1.35, 0.0, 1.0, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _agate_log:167")
	for q: Vector3 in [Vector3(-7.4, 0.4, -6.2), Vector3(6.3, 0.35, -5.6), Vector3(-1.6, 0.25, -7.2)]:
		mass(on(q.x, q.z, 0.05), Vector3(q.y * 5.0, q.y * 2.0, q.y * 2.6), "grave", 0.25, 0.85, 0.0, 0.95, STONE, -0.2)


## One drum about the x axis of `b`, both ends cut and polished; `flare` spreads its near end, where the roots were.
func h_drum(o: Vector3, b: Basis, l: float, rad: float, no: int, flare: float) -> void:
	var zzt := Time.get_ticks_usec()
	const SIDES := 24
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_drum:174")
	var ph := float(no) * 1.7
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_drum:175")
	var edge := func(a: float) -> float: return rad * (1.0 + 0.055 * sin(a * 3.0 + ph) + 0.035 * sin(a * 7.0 + ph * 2.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_drum:176")
	h_sheet(func(u: float, w: float) -> Vector3:
		var a := TAU * u
		var rib := 0.045 * rad * (1.0 if posmod(roundi(u * float(SIDES)), 2) == 0 else -1.0)
		var ro: float = edge.call(a)
		var near := pow(w, 3.0) * flare * (0.6 + 0.6 * absf(sin(a * 2.5)))
		return o + b * Vector3((w - 0.5) * l, cos(a) * (ro + rib + near), sin(a) * (ro + rib + near)),
		SIDES, 4, func(u: float, w: float, nm: Vector3) -> Color:
			var cc := h_mix("bark", "clay", 0.15 + 0.55 * h_noise(u * 24.0, w * 2.0 + ph), 1.15 * (0.85 + 0.3 * r()))
			return cc.lerp(col("lichen", r(), 0.9), 0.35 if nm.y > 0.6 and r() < 0.3 else 0.0), 1.0, WOOD)
	# The cut: bark, a white skin, then bands that wander, each drum in its own order, and crystal at the heart.
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_drum:186")
	var bands: Array[String] = ["bark", "snow", "poppy", "red", "poppy", "yolk", "amber", "violet", "snow"]
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_drum:187")
	match posmod(no, 4):
		1: bands = ["bark", "snow", "red", "poppy", "amber", "yolk", "poppy", "crystalrose", "violet"]
		2: bands = ["bark", "yolk", "poppy", "poppy", "violet", "red", "poppy", "amber", "snow"]
		3: bands = ["bark", "snow", "amber", "poppy", "red", "poppy", "violet", "snow", "crystalblue"]
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_drum:191")
	var cuts: Array[float] = [1.0, 0.94, 0.88, 0.79, 0.70, 0.61, 0.52, 0.43, 0.34, 0.25, 0.15]
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_drum:192")
	var heart := Vector2(0.10 * sin(ph), 0.10 * cos(ph)) * rad
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_drum:193")
	for e: float in [-1.0, 1.0]:
		var nm := b * Vector3(e, 0, 0)
		var ring := func(k: int, sx: int) -> Vector3:
			var a := TAU * float(posmod(sx, SIDES)) / float(SIDES)
			var t := cuts[k]
			var wob := 1.0 + (0.0 if k < 2 else 0.62 * (h_noise(cos(a) * 1.7 + 5.3 + float(k) * 0.22 + ph, sin(a) * 1.7 + 5.6 + e) - 0.5) * (1.15 - t))
			var ro := float(edge.call(a)) * t * wob
			if k == 0 and e > 0.0:
				ro += flare * (0.6 + 0.6 * absf(sin(a * 2.5)))
			return o + b * (Vector3(l * 0.5 * e, cos(a) * ro, sin(a) * ro) + Vector3(0, heart.x, heart.y) * (1.0 - t) * 2.0)
		for k in cuts.size():
			for sx in SIDES:
				var a := TAU * float(sx) / float(SIDES)
				var drift := h_noise(cos(a) * 1.8 + float(k) * 0.25 + ph + 30.2, sin(a) * 1.8 + 7.7 + e * 3.0)
				var kk := k if k < 2 else clampi(roundi((float(k) * 0.64 + 1.4) + (drift - 0.5) * 3.0), 2, 8)      # the colours ran into each other
				var cc := col(bands[kk], VoxelVolume.hash3(sx, k, sd + no), (1.7 if k > 0 else 0.9) * (0.80 + 0.36 * VoxelVolume.hash3(sx * 3, k + 5, sd + no)))
				if k > 1 and VoxelVolume.hash3(sx, k + 40, sd + no) < 0.05:
					cc = col("snow", 0.5, 1.4)                         # a vein through the band
				cc.a = 1.0
				var p0: Vector3 = ring.call(k, sx)
				var p1: Vector3 = ring.call(k, sx + 1)
				if k == cuts.size() - 1:
					tri(p0, p1, o + b * (Vector3(l * 0.5 * e, 0, 0) + Vector3(0, heart.x, heart.y) * 2.0), nm, cc, cc, cc, Vector3.ZERO, STONE, Vector2.ZERO)
				else:
					quad(p0, p1, ring.call(k + 1, sx + 1), ring.call(k + 1, sx), nm, cc)
		for k in 7:                                             # loose crystal standing in the heart
			var q := Vector2(heart.x, heart.y) * 2.0 + Vector2.RIGHT.rotated(rr(0.0, TAU)) * rr(0.0, 0.11) * rad
			gem(o + b * Vector3(l * 0.5 * e, q.x, q.y), 0.035, 0.05, "violet" if posmod(k, 2) == 0 else "snow", false)


func h_lizard(o: Vector3, l: float, yaw: float) -> void:
	var zzt := Time.get_ticks_usec()
	_put(o, yaw, func() -> void:
		limb(PackedVector3Array([Vector3(0, 0.035, 0.48) * l, Vector3(0, 0.07, 0.38) * l, Vector3(0, 0.06, 0.26) * l, Vector3(0.02, 0.07, 0.05) * l, Vector3(0, 0.05, -0.12) * l, Vector3(-0.07, 0.03, -0.32) * l, Vector3(0.02, 0.02, -0.55) * l]),
			PackedFloat32Array([0.015 * l, 0.058 * l, 0.045 * l, 0.075 * l, 0.05 * l, 0.024 * l, 0.004 * l]), "clay", 6)
		for k: float in [-1.0, 1.0]:
			for z: float in [0.20, -0.08]:
				limb(PackedVector3Array([Vector3(0.04 * k, 0.05, z) * l, Vector3(0.15 * k, 0.08, z + 0.04) * l, Vector3(0.18 * k, 0.0, z + 0.10) * l]), PackedFloat32Array([0.022 * l, 0.017 * l, 0.010 * l]), "clay", 4)
			gem(Vector3(0.04 * k, 0.10, 0.40) * l, 0.012 * l, 0.014 * l, "char", false))


# ------------------------------------------------------------------ obsidian fields

## The golden hair: threads of glass lying in the lee of black rocks, and streaming from every point. The wind goes to +x.
func _combed_gold() -> void:
	var zzt := Time.get_ticks_usec()
	h_ground(0.0, -2.8, 10.5, 5.6, "cinder", "glassblack", 0.9, 6, 40)
	# x, z, height, reach of the foot, length of the drift behind it, its depth
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _combed_gold:239")
	var rocks: Array[PackedFloat32Array] = [PackedFloat32Array([-7.6, -3.6, 2.7, 0.75, 4.8, 0.95]), PackedFloat32Array([-4.4, -2.5, 1.7, 0.60, 3.9, 0.72]), PackedFloat32Array([-3.4, -5.4, 3.6, 0.95, 5.4, 1.0]),
		PackedFloat32Array([0.4, -3.3, 2.3, 0.72, 4.4, 0.85]), PackedFloat32Array([2.2, -5.6, 3.0, 0.85, 5.0, 0.95]), PackedFloat32Array([4.7, -3.0, 1.9, 0.62, 3.9, 0.70])]
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _combed_gold:241")
	for i in rocks.size():
		var q := rocks[i]
		var o := on(q[0], q[1])
		var lee := on(q[0] + 0.15, q[1])
		h_drift(q[0] + 0.1, q[1], q[4], q[3] * 1.35, q[5], i)
		for k in 6:                                          # a hand of blades, the tallest in the middle
			var a := TAU * float(k) / 5.0 + rr(-0.3, 0.3)
			var out := q[3] * (0.0 if k == 5 else rr(0.55, 0.85))
			var h := q[2] * (1.0 if k == 5 else rr(0.35, 0.72))
			var at_p := on(o.x + cos(a) * out * 0.8, o.z + sin(a) * out)
			var tip := at_p + Vector3(0.28 * h + rr(-0.2, 0.2), h, rr(-0.18, 0.18) * h)
			h_blade(at_p, tip, q[3] * (0.62 if k == 5 else rr(0.34, 0.5)))
			h_stream(tip - (tip - at_p) * 0.06, h * rr(0.55, 0.8) + 0.7, 26 if k == 5 else 13)
		_solid(o + Vector3(0.1, q[2] * 0.4, 0), Vector3(q[3] * 1.7, q[2] * 0.8, q[3] * 1.8))
		h_stream(lee + Vector3(0.2, q[2] * 0.55, 0.1), 1.6, 14)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _combed_gold:256")
	for i in 34:                                             # broken glass between, with a wisp on each
		var x := rr(-9.0, 8.6)
		var z := rr(-7.2, -0.9)
		if absf(x) < 0.9 and z > -1.6:
			continue
		var h := rr(0.12, 0.5)
		h_blade(on(x, z), on(x + h * 0.4, z + rr(-0.1, 0.1), h), h * 0.45)
		h_stream(on(x + h * 0.36, z, h * 0.9), rr(0.4, 1.0), 5)
	# The ledge: a comb, and one glove torn by it.
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _combed_gold:265")
	var g0 := on(1.75, -1.25)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _combed_gold:266")
	_block(g0 + Vector3(0.05, 0.45, -0.02), Vector3(1.30, 0.24, 0.62), 0.12, "glassblack", 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _combed_gold:267")
	_block(g0 + Vector3(0.12, 0.17, -0.10), Vector3(1.05, 0.40, 0.66), -0.12, "cinder", 0.0, 0.05)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _combed_gold:268")
	for q: Array in [[-0.75, 0.10, 0.62, 0.24], [0.86, -0.12, 0.80, 0.26], [0.70, 0.34, 0.34, 0.20], [-0.40, 0.40, 0.26, 0.18]]:
		var bf := g0 + Vector3(float(q[0]), 0, float(q[1]))
		h_blade(bf, bf + Vector3(0.14, float(q[2]), 0.02), float(q[3]))
		h_stream(bf + Vector3(0.13, float(q[2]) * 0.95, 0.02), 0.55, 8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _combed_gold:272")
	_solid(g0 + Vector3(0, 0.26, -0.1), Vector3(1.3, 0.6, 0.7), 0.12)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _combed_gold:273")
	h_comb(g0 + Vector3(-0.26, 0.60, 0.02))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _combed_gold:274")
	h_glove(g0 + Vector3(0.30, 0.59, 0.02))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _combed_gold:275")
	var ne := on(4.95, -2.25)                                  # the bird's nest, lined with hay
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _combed_gold:276")
	h_blade(ne, ne + Vector3(0.05, 0.9, 0), 0.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _combed_gold:277")
	_block(ne + Vector3(0, 0.42, 0.05), Vector3(0.6, 0.5, 0.5), 0.4, "glassblack", 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _combed_gold:278")
	lathe(ne + Vector3(0.05, 0.64, 0.12), PackedVector2Array([Vector2(0.10, 0), Vector2(0.21, 0.07), Vector2(0.22, 0.13), Vector2(0.15, 0.13), Vector2(0.0, 0.05)]), "hay", 9, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _combed_gold:279")
	h_bird(ne + Vector3(0.05, 0.70, 0.14), 0.19, 0.7, "wood", "bark", "capbrown")


## A blade of black glass from its foot to a point: flat sides, one edge catching the sky.
func h_blade(a: Vector3, tip: Vector3, rad: float) -> void:
	var zzt := Time.get_ticks_usec()
	var up := tip - a
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_blade:285")
	var turn := rr(0.0, TAU)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_blade:286")
	var rings: Array[PackedVector3Array] = []
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_blade:287")
	for j in 3:
		var t: float = [0.0, 0.45, 0.80][j]
		var ring := PackedVector3Array()
		for k in 5:
			var an := turn + TAU * float(k) / 5.0
			var d := rad * (1.15 - t) * (0.75 + 0.5 * VoxelVolume.hash3(k, j, sd + int(turn * 900.0)))
			ring.append(a + up * (t + 0.10 * (VoxelVolume.hash3(k, j + 7, sd + int(turn * 700.0)) - 0.5) * float(j)) + Vector3(cos(an) * d, -0.15 if j == 0 else 0.0, sin(an) * d))
		rings.append(ring)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_blade:295")
	for j in 3:
		for k in 5:
			var k2 := posmod(k + 1, 5)
			var p0 := rings[j][k]
			var p1 := rings[j][k2]
			var mid := a + up * 0.4
			for f in (2 if j < 2 else 1):
				var t: Array[Vector3] = [p0, p1, tip]
				if j < 2:
					t = [p0, p1, rings[j + 1][k2]]
					if f == 1:
						t = [p0, rings[j + 1][k2], rings[j + 1][k]]
				var nm := (t[1] - t[0]).cross(t[2] - t[0])
				if nm.length() < 1e-9:
					continue
				nm = nm.normalized()
				var out := (t[0] + t[1] + t[2]) / 3.0 - mid
				if nm.dot(out - up * out.dot(up) / up.length_squared()) < 0.0:
					nm = -nm
				var cc := h_mix("glassblack", GREY, 0.55 if r() < 0.22 else 0.10, 1.4)
				tri(t[0], t[1], t[2], nm, cc, cc, cc, Vector3.ZERO, STONE, Vector2.ZERO)


func h_drift_at(x: float, z: float, l: float, wide: float, deep: float, s: float, t: float) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var bend := 0.30 * sin(s * 2.6 + x) * s
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_drift_at:320")
	var px := x + s * l
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_drift_at:321")
	var pz := z + t * wide * (1.0 - 0.55 * s) + bend
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_drift_at:322")
	var hump := smoothstep(-0.02, 0.13, s) * pow(maxf(1.0 - s, 0.0), 1.15) * 1.1 * (0.80 + 0.20 * cos(s * 9.0 + t * 2.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_drift_at:323")
	return on(px, pz, 0.03 + deep * hump * pow(maxf(1.0 - t * t, 0.0), 0.8) * (1.0 + 0.10 * sin(t * 17.0 + x)))


## One drift: a long soft back with the comb's furrows down it, and loose threads over it that lift at their ends.
func h_drift(x: float, z: float, l: float, wide: float, deep: float, no: int) -> void:
	var zzt := Time.get_ticks_usec()
	h_sheet(func(u: float, w: float) -> Vector3: return h_drift_at(x, z, l, wide, deep, u, w * 2.0 - 1.0), 12, 26,
		func(u: float, w: float, _nm: Vector3) -> Color:
			var lane := VoxelVolume.hash3(int(w * 26.0), no, sd + 303)
			return h_mix(HAIR, "hay", lane, lerpf(0.72, 1.25, VoxelVolume.hash3(int(w * 26.0) + 40, no, sd)) * (0.92 + 0.12 * u)), -1.0, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_drift:332")
	for i in 120:
		var t := rr(-0.97, 0.97)
		var s0 := rr(0.0, 0.6)
		var span := rr(0.25, 0.55)
		var pts := PackedVector3Array()
		var lift := rr(0.0, 0.20) if r() < 0.35 else 0.0
		for k in 5:
			var f := float(k) / 4.0
			pts.append(h_drift_at(x, z, l, wide, deep, s0 + span * f, t + 0.03 * sin(f * 5.0 + float(i))) + Vector3(0, 0.02 + lift * f * f, 0))
		h_ribbon(pts, 0.030, h_mix("hay", "yolk", r(), rr(0.85, 1.45)), Vector3(0, 0.75, 0.66), 0.0, lift > 0.0, false, WOOD)


## A tuft that streams from a point, down the wind.
func h_stream(tip: Vector3, l: float, count: int) -> void:
	var zzt := Time.get_ticks_usec()
	var ph := rr(0.0, TAU)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_stream:347")
	for i in count:
		var ll := l * rr(0.55, 1.15)
		var side := rr(-0.17, 0.17) * l
		var drop := rr(0.12, 0.42) * l
		var from := tip - Vector3(rr(0.0, 0.05), rr(0.0, 0.22) * l * 0.4, 0)
		var pts := PackedVector3Array()
		for k in 6:
			var f := float(k) / 5.0
			pts.append(from + Vector3(ll * f, -drop * f * f + 0.055 * l * sin(f * 6.0 + ph) * f, side * f + 0.04 * l * sin(f * 4.0 + ph) * f))
		h_ribbon(pts, 0.032, h_mix(HAIR, "yolk", r(), rr(0.9, 1.45)), Vector3(0, 0.55, 0.83), 0.15, true, false, WOOD)


func h_comb(o: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	_put(o, 0.35, func() -> void:
		box(Vector3(0, 0.02, -0.06), Vector3(0.42, 0.030, 0.07), "wood", 0.0, 0.0, 0.0, 1.3)
		for k in 15:
			var x := -0.195 + 0.0279 * float(k)
			if k != 9:
				box(Vector3(x, 0.02, 0.05), Vector3(0.013, 0.020, 0.16), "wood", 0.0, 0.0, 0.0, 1.45)
		for k in 9:                                              # three threads stayed in it
			var x := rr(-0.18, 0.18)
			h_ribbon(PackedVector3Array([Vector3(x, 0.045, 0.0), Vector3(x + 0.05, 0.05, 0.1), Vector3(x + 0.18, 0.07, 0.17), Vector3(x + 0.34, 0.05, 0.19)]), 0.010, col("yolk", r(), 1.3), Vector3.UP, 0.2, true))


func h_glove(o: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	_put(o, -0.5, func() -> void:
		mass(Vector3(0, 0.035, 0), Vector3(0.070, 0.036, 0.085), "capbrown", 0.12, 1.25, 0.0, 1.0, WOOD)
		for k in 4:
			var x := -0.048 + 0.032 * float(k)
			var l: float = [0.13, 0.155, 0.145, 0.07][k]           # the little finger is torn off
			limb(PackedVector3Array([Vector3(x, 0.035, 0.06), Vector3(x * 1.25, 0.045, 0.06 + l * 0.6), Vector3(x * 1.35, 0.022, 0.06 + l)]), PackedFloat32Array([0.021, 0.019, 0.012]), "capbrown", 5)
		limb(PackedVector3Array([Vector3(-0.05, 0.035, -0.02), Vector3(-0.115, 0.04, 0.03), Vector3(-0.13, 0.03, 0.085)]), PackedFloat32Array([0.026, 0.022, 0.013]), "capbrown", 5)
		h_sheet(func(u: float, w: float) -> Vector3:
			var a := TAU * u
			var k := 1.0 + 0.45 * w
			return Vector3(cos(a) * 0.055 * k, 0.034 + sin(a) * 0.030 * k, -0.06 - 0.10 * w - (0.045 * w if posmod(roundi(u * 12.0), 2) == 0 else 0.0)), 12, 2,
			func(_u: float, _w: float, _nm: Vector3) -> Color: return h_mix("capbrown", "bark", 0.3, 1.1), 1.0, WOOD, false, true))


# ------------------------------------------------------------------ fen

## The boots that stayed: forty of them, all going the same way (+x), and in flower.
func _flowering_boots() -> void:
	var zzt := Time.get_ticks_usec()
	h_ground(0.0, -2.1, 12.4, 3.7, "tar", "char", 1.15, 6, 52)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _flowering_boots:391")
	var way := func(x: float) -> float: return -2.0 + 0.75 * sin(x * 0.42 + 0.6) + 0.30 * sin(x * 1.15)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _flowering_boots:392")
	for q: Vector3 in [Vector3(-7.4, -3.7, 0.15), Vector3(-3.4, -0.5, -0.1), Vector3(1.6, -3.9, 0.05), Vector3(5.4, -0.9, -0.2), Vector3(8.9, -3.3, 0.2), Vector3(-9.3, -1.3, 0.1), Vector3(-1.0, -3.2, 0.0)]:
		h_puddle(q.x, q.y, rr(1.1, 1.9), rr(0.35, 0.6), q.z)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _flowering_boots:394")
	var x := -10.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _flowering_boots:395")
	var made := 0
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _flowering_boots:396")
	var lone := 0
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _flowering_boots:397")
	while made < 38:                                         # singly and in pairs, by all their owners' strides
		var pair := posmod(lone, 5) != 2 and made < 37
		var s := lerpf(1.02, 1.42, r()) * (0.72 if posmod(lone, 7) == 4 else 1.0)
		var role: String = ["bark", "capbrown", "wood", "char", "needle", "plank", "ash"][posmod(lone * 3, 7)]
		var wide := rr(0.0, 1.0)
		var z := float(way.call(x)) + rr(-0.42, 0.42)
		if absf(x) < 0.7:
			z = minf(z, -1.2)
		var yaw := PI * 0.5 + rr(-0.24, 0.24)
		for k in (2 if pair else 1):
			var step := Vector2(rr(-0.04, 0.34) * float(k), (0.20 + 0.10 * wide) * float(k))
			h_boot(on(x + step.x, z - step.y), yaw + rr(-0.10, 0.10), s, role, -1.0 if k == 0 else 1.0, made)
			made += 1
		x += (20.0 / 23.5) * rr(0.72, 1.28)
		lone += 1
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _flowering_boots:412")
	for k in 2:                                              # the small red pair, side by side, nearest to him
		h_boot(on(0.62 + 0.02 * float(k), -1.0 - 0.17 * float(k)), PI * 0.5, 0.74, "poppy", 1.0 if k == 0 else -1.0, 90 + k)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _flowering_boots:414")
	h_marigolds(on(10.8, -1.7, 0.0), 0.16, 9)                  # and flowers with no boot at all
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _flowering_boots:415")
	tufts(-1.0, -4.9, 10.0, 0.7, 40, "reed", 0.55)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _flowering_boots:416")
	tufts(0.0, 0.7, 11.0, 0.5, 22, "reed", 0.35, "", 3.2)


## One boot, `s` 1 for a foot of 31 cm, its toe to local +z; `hand` -1 left, 1 right.
func h_boot(o: Vector3, yaw: float, s: float, role: String, hand: float, no: int) -> void:
	var zzt := Time.get_ticks_usec()
	var red := no >= 90
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_boot:422")
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, rr(-0.10, 0.10)) * Basis(Vector3.RIGHT, rr(-0.13, 0.02)) * Basis.from_scale(Vector3.ONE * s)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_boot:423")
	var f := o + Vector3(0, 0.030 - (0.0 if red else rr(-0.004, 0.014)) * s, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_boot:424")
	var tall := 0.27 if red else rr(0.29, 0.40)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_boot:425")
	var tone := 1.7 if red else 1.35
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_boot:426")
	var own := r()                                            # one hide, one shade
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_boot:427")
	var hide := func(_u: float, _w: float, nm: Vector3) -> Color:
		var cc := col(role, own, tone * rr(0.95, 1.05) * (0.85 + 0.25 * maxf(nm.y, 0.0)))
		cc.a = 0.92
		return cc
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_boot:431")
	h_sheet(func(u: float, w: float) -> Vector3:              # the leg of it, creased at the ankle
		var a := TAU * u
		var y := lerpf(0.05, tall, w)
		var k := lerpf(0.76, 1.12, smoothstep(0.0, 0.8, w)) + 0.05 * sin(w * 16.0 + float(no)) * (1.0 - w)
		var lip := 0.014 * cos(a) if w > 0.99 else 0.0
		return f + b * Vector3(sin(a) * 0.054 * k, y + lip, cos(a) * 0.066 * k - 0.028 + 0.012 * w), 12, 6, hide, 1.0, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_boot:437")
	h_sheet(func(u: float, w: float) -> Vector3:              # and down inside
		var a := TAU * u
		var k := lerpf(1.14, 0.95, w)
		return f + b * Vector3(sin(a) * 0.047 * k, tall + 0.014 * cos(a) * (1.0 - w) - 0.05 * w, cos(a) * 0.058 * k - 0.016), 12, 1,
		func(_u: float, _w: float, _nm: Vector3) -> Color: return h_mix(role, "char", 0.5, 0.9), -1.0, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_boot:442")
	h_sheet(func(u: float, w: float) -> Vector3:              # the foot: heel, waist, ball, cap
		var a := PI * u
		var z := lerpf(-0.108, 0.245, w)
		var hw := lerpf(0.056, 0.078, smoothstep(0.35, 0.72, w)) * sqrt(maxf(1.0 - pow(absf(w * 2.0 - 1.0), 5.0), 0.0)) * (1.0 - 0.18 * sin(PI * clampf((w - 0.15) / 0.4, 0.0, 1.0)))
		var top := lerpf(0.165, 0.098, smoothstep(0.42, 0.68, w)) * (1.0 - 0.75 * pow(maxf((w - 0.78) / 0.22, 0.0), 3.0)) * minf(w * 12.0, 1.0)
		var bow := hand * -0.016 * sin(PI * w)
		return f + b * Vector3(cos(a) * hw + bow, 0.022 + sin(a) * top, z), 7, 12,
		func(u: float, w: float, nm: Vector3) -> Color:
			var cc: Color = hide.call(u, w, nm)
			return cc.lerp(col("char", 0.4, 1.4), 0.55) if w > 0.80 and not red and posmod(no, 3) == 0 else cc, 1.0, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_boot:452")
	h_sheet(func(u: float, w: float) -> Vector3:              # the welt, proud of the leather
		var a := TAU * u
		var c1 := sin(a)
		var hw := 0.084 - 0.018 * maxf(-c1, 0.0)
		return f + b * Vector3(cos(a) * hw + hand * -0.010 * (1.0 - c1 * c1), lerpf(-0.03, 0.032, w), c1 * 0.194 + 0.070), 16, 1,
		func(_u: float, _w: float, _nm: Vector3) -> Color: return h_mix("ash", "mud", 0.6, 0.62), 1.0, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_boot:458")
	h_fan(h_welt(f, b, hand), (b * Vector3.UP).normalized(), col("ash", 0.4, 0.5))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_boot:459")
	if posmod(no, 3) == 0 and not red:                         # some are turned down at the top
		h_sheet(func(u: float, w: float) -> Vector3:
			var a := TAU * u
			var k := lerpf(1.42, 1.16, w)
			return f + b * Vector3(sin(a) * 0.054 * k, lerpf(tall - 0.085, tall + 0.006, w), cos(a) * 0.066 * k - 0.016), 12, 1,
			func(_u: float, _w: float, _nm: Vector3) -> Color: return h_mix(role, "clay", 0.6, 1.25), 1.0, WOOD, false, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_boot:465")
	var lace := col("linen" if posmod(no, 3) != 1 else "rope", r(), 1.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_boot:466")
	var face := func(y: float, sx: float) -> Vector3: return f + b * Vector3(sx * 0.030, y, 0.050 + 0.012 * y / tall + 0.010 - 0.012 * sx * sx + maxf(0.135 - y, 0.0) * 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_boot:467")
	var fwd := (b * Vector3(0, 0.25, 1)).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_boot:468")
	h_fan(PackedVector3Array([face.call(0.12, -0.9), face.call(tall * 0.98, -1.0), face.call(tall * 1.10, 0.0), face.call(tall * 0.98, 1.0), face.call(0.12, 0.9)]), fwd, h_mix(role, "char", 0.35, tone), true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_boot:469")
	for k in 5:                                              # laced crosswise up the front
		var y0 := lerpf(0.125, tall * 0.86, float(k) / 5.0)
		var y1 := lerpf(0.125, tall * 0.86, float(k + 1) / 5.0)
		for e: float in [-1.0, 1.0]:
			h_ribbon(PackedVector3Array([(face.call(y0, e) as Vector3) + fwd * 0.008 * s, (face.call(y1, -e) as Vector3) + fwd * 0.008 * s]), 0.011 * s, lace, fwd)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_boot:474")
	for e: float in ([-1.0, 1.0] if not red else [1.0]):       # and trailing off into the mud
		var from: Vector3 = face.call(tall * 0.86, e)
		var instep := f + b * Vector3(e * 0.062, 0.115, 0.10)
		var land := f + b * Vector3(e * rr(0.088, 0.115), 0.0, rr(0.08, 0.18))
		land.y = o.y + 0.045
		var run := b * Vector3(e * rr(0.05, 0.12), 0, rr(-0.06, 0.10))
		var bend := Vector3(rr(-0.05, 0.05), 0, rr(-0.05, 0.05))
		run.y = 0.0
		h_ribbon(PackedVector3Array([from + fwd * 0.012, instep + fwd * 0.02, land, land + run * 0.5 + bend, land + run * 0.9 - bend * 0.5, land + run * 1.1 + bend]),
			0.009 * s, lace, (Vector3.UP * 0.6 + b * Vector3(e, 0, 0.6)).normalized(), 1.0, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_boot:484")
	var brim := f + b * Vector3(0, tall - 0.012, -0.018)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_boot:485")
	mass(brim, Vector3(0.052, 0.030, 0.062) * s, "moss", 0.4, 1.1, 0.0, 1.0, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_boot:486")
	if no == 7:                                                # a frog, in a left one
		mass(brim + Vector3(0, 0.05, 0), Vector3(0.045, 0.035, 0.055), "jade", 0.1, 1.5, 0.0, 1.0, WOOD)
		for e: float in [-1.0, 1.0]:
			gem(brim + b * Vector3(0.022 * e, 0.075, 0.035) / s, 0.014, 0.014, "yolk", false)
	elif not red or no == 90:
		h_marigolds(brim, 0.125 * s, 8 + int(r() * 6.0) if not red else 7)


## The top of the sole, on which the leather stands.
func h_welt(f: Vector3, b: Basis, hand: float) -> PackedVector3Array:
	var zzt := Time.get_ticks_usec()
	var out := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_welt:497")
	for k in 16:
		var a := TAU * float(k) / 16.0
		var c1 := sin(a)
		out.append(f + b * Vector3(cos(a) * (0.084 - 0.018 * maxf(-c1, 0.0)) + hand * -0.010 * (1.0 - c1 * c1), 0.032, c1 * 0.194 + 0.070))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_welt:501")
	return out


## A clump of marsh marigolds: round leaves below, open cups above.
func h_marigolds(o: Vector3, wide: float, count: int) -> void:
	var zzt := Time.get_ticks_usec()
	for k in 7:
		var a := TAU * float(k) / 7.0 + r()
		var u := _ring_pt(a, 1.0)
		leaf(o + u * wide * 0.25, u + Vector3(0, rr(0.1, 0.9), 0), wide * rr(0.8, 1.15), wide * 0.95, (Vector3.UP + u * 0.3).normalized(), col("palm", r(), 0.75), col("grass", r(), 1.25), 0.15)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_marigolds:510")
	for k in count:
		var a := GOLDEN * float(k) + 0.4
		var d := wide * 1.05 * sqrt((float(k) + 0.3) / float(count))
		var top := o + _ring_pt(a, d) + Vector3(0, wide * rr(1.1, 1.9) * (1.0 - 0.35 * d / wide), 0)
		h_ribbon(PackedVector3Array([o + _ring_pt(a, d * 0.2), top]), 0.012, col("grass", r(), 1.1), Vector3(0, 0, 1), 0.7, true)
		var up := (Vector3.UP * 1.5 + _ring_pt(a, d / wide) + Vector3(0, 0, 0.55)).normalized()
		var sx := up.cross(Vector3.RIGHT).normalized()
		var sy := up.cross(sx)
		var size := wide * rr(0.40, 0.52)
		for j in 5:
			var an := TAU * float(j) / 5.0 + float(k)
			var dir := (sx * cos(an) + sy * sin(an))
			leaf(top, dir + up * 0.45, size, size * 1.05, up, col("yolk", r(), 1.3), col("yolk", r(), 1.8), 0.1)
		gem(top + up * size * 0.22, size * 0.20, size * 0.16, "amber", false)



# ------------------------------------------------------------------ redrock canyon

## A corner of the painted wall: how far out it stands at (column, row), leaning over him as it climbs.
func h_wall_z(i: int, j: int) -> float:
	var zzt := Time.get_ticks_usec()
	var x := float(i) * WALL_STEP - WALL_HALF
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_wall_z:532")
	var y := float(j) * WALL_STEP
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_wall_z:533")
	return -2.75 + 0.20 * y + 0.26 * (h_noise(x * 0.42 + 3.0, y * 0.5) - 0.5) + 0.05 * (VoxelVolume.hash3(i, j, sd + 91) - 0.5)


## A place on the painted wall, on its very facets, `out` before it.
func h_on_wall(o: Vector3, x: float, y: float, out: float) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var fx := (x + WALL_HALF) / WALL_STEP
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_on_wall:539")
	var fy := maxf(y, 0.0) / WALL_STEP
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_on_wall:540")
	var i := int(fx)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_on_wall:541")
	var j := int(fy)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_on_wall:542")
	var tx := fx - float(i)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_on_wall:543")
	var ty := fy - float(j)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_on_wall:544")
	var z00 := h_wall_z(i, j)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_on_wall:545")
	var z11 := h_wall_z(i + 1, j + 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_on_wall:546")
	var z := 0.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_on_wall:547")
	if tx >= ty:
		var z10 := h_wall_z(i + 1, j)
		z = z00 + (z10 - z00) * tx + (z11 - z10) * ty
	else:
		var z01 := h_wall_z(i, j + 1)
		z = z00 + (z01 - z00) * ty + (z11 - z01) * tx
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_on_wall:553")
	return o + Vector3(x, y, z) + WALL_FACE * out


## The wall of hands, under its overhang.
func _hand_wall() -> void:
	var zzt := Time.get_ticks_usec()
	h_ground(0.0, -0.6, 8.0, 4.4, "sand", "redrock", 0.95, 6, 40)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _hand_wall:559")
	var o := on(0.0, -2.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _hand_wall:560")
	const COLS := 32
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _hand_wall:561")
	const WALL_ROWS := 10
	# Above the painted face: out to the lip, up its brow, back over the top and down behind.
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _hand_wall:563")
	var over: Array[Vector2] = [Vector2(4.35, -1.45), Vector2(4.55, -0.65), Vector2(4.75, 0.05), Vector2(5.35, 0.25), Vector2(6.0, 0.0), Vector2(6.55, -0.9), Vector2(6.75, -2.6), Vector2(6.2, -4.4), Vector2(4.0, -5.5), Vector2(-0.6, -5.9)]
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _hand_wall:564")
	var rows := WALL_ROWS + 1 + over.size()
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _hand_wall:565")
	h_sheet(func(u: float, w: float) -> Vector3:
		var i := roundi(u * float(COLS))
		var j := roundi(w * float(rows)) - 1
		var x := float(i) * WALL_STEP - WALL_HALF
		var q := Vector3(x, -0.9, h_wall_z(i, 0) - 0.1)
		if j >= 0 and j <= WALL_ROWS:
			q = Vector3(x, float(j) * WALL_STEP, h_wall_z(i, j))
		elif j > WALL_ROWS:
			var p := over[j - WALL_ROWS - 1]
			var lump := h_noise(x * 0.55 + 20.0, float(j) * 0.8)
			q = Vector3(x + 0.25 * (VoxelVolume.hash3(i, j, sd + 5) - 0.5), p.x + 0.55 * (lump - 0.5) + 0.35 * (h_noise(x * 0.5, 80.0) - 0.5), p.y + 0.75 * (lump - 0.4) * (1.0 if j < rows - 4 else 0.3))
		var end := smoothstep(4.7, WALL_HALF, absf(x))
		return o + q.lerp(Vector3(x * 1.02, q.y * 0.80, -4.4), end * end), COLS, rows,
		func(u: float, w: float, nm: Vector3) -> Color:
			var j := int(w * float(rows)) - 1
			var y := float(j) * WALL_STEP
			if j > WALL_ROWS:
				y = over[mini(j - WALL_ROWS - 1, over.size() - 1)].x
			var x := u * WALL_HALF * 2.0
			var bed := h_noise(y * 1.7 + 0.5 * h_noise(x * 0.4, 9.0), 3.0)
			var cc := h_mix("redrock", "clayrose" if bed > 0.62 else "orange", 0.30 * bed, 1.05)
			if j > WALL_ROWS + 1:
				cc = cc.lerp(col("cinder", r(), 1.0), 0.45 * smoothstep(0.55, 0.8, h_noise(x * 1.6, 60.0)))      # the rains' black streaks
			elif j <= WALL_ROWS:
				cc = h_mix("redrock", "orange", 0.22 * bed, 1.05)                                                # its face, lit warm from the sand
			var k := 0.92 + 0.16 * r()
			return Color(cc.r * k, cc.g * k, cc.b * k, 0.95 if nm.y > -0.5 else 0.75), 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _hand_wall:592")
	_solid(o + Vector3(0, 2.6, -1.35), Vector3(10.6, 6.6, 2.8))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _hand_wall:593")
	h_all_hands(o)
	# The ledge with the paint.
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _hand_wall:595")
	for q: Array in [[Vector3(2.55, 0.24, 1.05), Vector3(1.9, 0.62, 0.75), 0.06], [Vector3(4.0, 0.12, 1.15), Vector3(1.0, 0.45, 0.8), -0.2], [Vector3(-4.1, 0.16, 1.0), Vector3(1.2, 0.5, 0.8), 0.15]]:
		var ce := o + (q[0] as Vector3)
		_block(ce, q[1], float(q[2]), "redrock", 0.0)
		_solid(ce, q[1], float(q[2]))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _hand_wall:599")
	for k in 4:
		var bo := o + Vector3(1.95 + 0.40 * float(k), 0.54, 1.12 + 0.05 * float(posmod(k, 2)))
		var paint: String = ["chalk", "char", "ochre", "skyblue"][k]
		lathe(bo, PackedVector2Array([Vector2(0.06, 0), Vector2(0.13, 0.05), Vector2(0.155, 0.12), Vector2(0.135, 0.12), Vector2(0.125, 0.085)]), "clay", 11, STONE, false, 1.2)
		lathe(bo, PackedVector2Array([Vector2(0.128, 0.088), Vector2(0.0, 0.092)]), paint, 11, STONE, false, 1.35)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _hand_wall:604")
	for k in 9:                                              # stones the wall has dropped
		var x := rr(1.6, 6.6) * (-1.0 if posmod(k, 2) == 0 else 1.0)
		_stone(on(x, rr(-1.3, 1.8), 0.05), Vector3(rr(0.14, 0.42), rr(0.10, 0.26), rr(0.14, 0.4)), 0.0, false, "redrock")
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _hand_wall:607")
	for k in 5:                                              # swifts, in a hurry
		var at_p := o + Vector3(-4.2 + 2.0 * float(k) + rr(-0.5, 0.5), rr(4.3, 5.8), rr(3.2, 4.4))
		_put(at_p, rr(1.0, 2.0), func() -> void:
			mass(Vector3.ZERO, Vector3(0.035, 0.035, 0.10), "char", 0.1, 1.0, 0.0, 1.0, WOOD)
			for e: float in [-1.0, 1.0]:
				leaf(Vector3(0, 0.02, 0.03), Vector3(e, 0.25, -0.35), 0.30, 0.07, Vector3.UP, col("char", r()), col("char", r()), 0.0))


func h_all_hands(o: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var taken: Array[Vector3] = []
	# The one that comes back: always the left, a crooked thumb, up as he grew, and down again when he was held up.
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_all_hands:618")
	for k in 40:
		var t := float(k) / 39.0
		var x := lerpf(-3.9, 3.7, t) + 0.06 * sin(float(k) * 2.0)
		var y := 0.62 + 2.55 * pow(sin(PI * minf(t * 0.70 + 0.04, 0.62)), 1.5) + 0.05 * sin(float(k) * 1.3)
		var size := lerpf(0.15, 0.27, smoothstep(0.0, 0.42, t))
		h_hand(o, x, y, size, 0.10 * sin(float(k) * 1.9), "skyblue" if k >= 27 and k < 33 else "chalk", true, false, true, 5)
		taken.append(Vector3(x, y, size))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_all_hands:625")
	h_hand(o, 3.93, 2.98, 0.10, -0.1, "poppy", false, false, false, 5)       # beside the last, a very small new one
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_all_hands:626")
	taken.append(Vector3(3.93, 2.98, 0.14))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_all_hands:627")
	var tries := 0
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_all_hands:628")
	var made := 0
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_all_hands:629")
	while made < 262 and tries < 6000:
		tries += 1
		var y := lerpf(0.24, 3.80, pow(r(), 0.95))
		var x := rr(-4.55, 4.55)
		if absf(x) > 4.3 - 0.5 * h_noise(y * 2.0, 5.0) and r() < 0.6:
			continue
		var size := lerpf(0.135, 0.29, clampf(y / 3.0 + rr(-0.12, 0.12), 0.0, 1.0))
		var room := true
		for q in taken:
			if Vector2(x - q.x, y - q.y).length() < (size + q.z) * 0.435:
				room = false
				break
		if not room:
			continue
		taken.append(Vector3(x, y, size))
		var pick := r()
		var role := "chalk" if pick < 0.44 else ("char" if pick < 0.70 else ("ochre" if pick < 0.80 else "yolk"))
		h_hand(o, x, y, size, rr(-0.34, 0.34), role, r() < 0.5, posmod(made, 6) == 0, false, 4 if made == 11 else 5)
		made += 1


## One hand on the wall, `size` from wrist to fingertip. `blown`: the paint blown round it and the rock left bare inside.
func h_hand(o: Vector3, x: float, y: float, size: float, turn: float, role: String, left: bool, blown: bool, crooked: bool, fingers: int) -> void:
	var zzt := Time.get_ticks_usec()
	var flip := -1.0 if left else 1.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_hand:653")
	var spot := func(q: Vector2, out: float) -> Vector3:
		var p := Vector2((q.x) * flip, q.y - 0.45).rotated(turn) * size
		return h_on_wall(o, x + p.x, y + p.y, out)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_hand:656")
	var tone := 1.6 if role != "char" else 0.8
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_hand:657")
	var cc := col(role, r(), tone * rr(0.90, 1.08))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_hand:658")
	cc.a = 1.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_hand:659")
	var out := 0.016
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_hand:660")
	if blown:
		var ring := PackedVector3Array()
		for k in 13:
			var a := TAU * float(k) / 13.0
			var d := 0.66 + 0.13 * r()
			ring.append(spot.call(Vector2(cos(a) * d * 0.86, 0.47 + sin(a) * d), 0.012))
		var mid: Vector3 = spot.call(Vector2(0, 0.45), 0.012)
		for k in 13:
			tri(mid, ring[k], ring[posmod(k + 1, 13)], WALL_FACE, cc, cc, cc, Vector3.ZERO, STONE, Vector2.ZERO)
		cc = col("redrock", r(), 0.95)
		cc.a = 1.0
		out = 0.024
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_hand:672")
	var palm := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_hand:673")
	for q: Vector2 in [Vector2(-0.15, 0.0), Vector2(0.13, 0.0), Vector2(0.21, 0.18), Vector2(0.225, 0.45), Vector2(0.05, 0.52), Vector2(-0.19, 0.50), Vector2(-0.215, 0.22)]:
		palm.append(spot.call(q, out))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_hand:675")
	h_fan(palm, WALL_FACE, cc)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_hand:676")
	for k in 5:
		if k == 3 and fingers < 5:
			continue
		var from := Vector2(-0.145 + 0.108 * float(k), 0.47)
		var an: float = [0.17, 0.03, -0.11, -0.30, 0.86][k]
		var l: float = [0.40, 0.46, 0.42, 0.33, 0.36][k]
		var w := 0.046
		if k == 4:
			from = Vector2(-0.15, 0.20)
			w = 0.055
		var dir := Vector2(0, 1).rotated(an)
		var side := Vector2(dir.y, -dir.x) * w
		var mid := from + dir * l * 0.55
		var tip := from + dir * l
		if crooked and k == 4:
			tip = mid + Vector2(-1.0, -0.15).normalized() * l * 0.55
		var s2 := side * 0.95
		var d2 := (tip - mid).normalized()
		var s3 := Vector2(d2.y, -d2.x) * w * 0.80
		var pts := PackedVector3Array()
		for q: Vector2 in [from - side, from + side, mid + s2, tip - d2 * w * 0.8 + s3, tip, tip - d2 * w * 0.8 - s3, mid - s2]:
			pts.append(spot.call(q, out))
		var hub: Vector3 = spot.call(mid, out)
		for j in 7:
			if j != 0:
				tri(hub, pts[j], pts[posmod(j + 1, 7)], WALL_FACE, cc, cc, cc, Vector3.ZERO, STONE, Vector2.ZERO)
		tri(hub, pts[0], pts[1], WALL_FACE, cc, cc, cc, Vector3.ZERO, STONE, Vector2.ZERO)


# ------------------------------------------------------------------ fungal forest

## The lace's fall: `t` 0 under the cap to 1 at the hem.
func h_lace_at(ce: Vector3, a: float, t: float) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var fold := (0.055 * sin(a * 9.0) + 0.035 * sin(a * 5.0 + 1.0)) * t * t
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_lace_at:710")
	var rad := 0.34 + 1.17 * pow(sin(minf(t, 1.0) * PI * 0.5), 1.35) + fold
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_lace_at:711")
	var lift := 0.30 * exp(-pow((a - PI * 0.5) / 0.42, 2.0)) * smoothstep(0.6, 1.0, t)      # looped up a hand's breadth on his side
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_lace_at:712")
	var x := ce.x + cos(a) * rad
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_lace_at:713")
	var z := ce.z + sin(a) * rad
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_lace_at:714")
	return Vector3(x, lerpf(ce.y + 3.18, gy(x, z) + 0.04, pow(t, 1.12)) + lift, z)


## The lady in lace: a net of open hexagons from under a small cap to the ground.
func _lace_lady() -> void:
	var zzt := Time.get_ticks_usec()
	const CZ := -2.75
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _lace_lady:720")
	var ce := on(0.0, CZ)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _lace_lady:721")
	h_ground(0.0, -2.2, 5.4, 4.2, "cinder", "bark", 0.85, 5, 34)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _lace_lady:722")
	h_sheet(func(u: float, w: float) -> Vector3:                # the stalk, spongy, out of its torn egg
		var a := TAU * u
		var bulge := 0.27 - 0.13 * w + 0.03 * sin(w * 7.0) + 0.018 * sin(a * 4.0 + w * 19.0)
		return ce + Vector3(cos(a) * bulge + 0.10 * sin(w * 2.6), w * 3.35, sin(a) * bulge), 12, 14,
		func(_u: float, _w: float, _nm: Vector3) -> Color: return h_mix("mushstem", "spot", r(), rr(1.15, 1.6)), -1.0, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _lace_lady:727")
	lathe(ce - Vector3(0, 0.05, 0), PackedVector2Array([Vector2(0.34, 0), Vector2(0.44, 0.16), Vector2(0.42, 0.34), Vector2(0.36, 0.30), Vector2(0.28, 0.12)]), "clayrose", 10, STONE, false, 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _lace_lady:728")
	_solid(ce + Vector3(0, 1.7, 0), Vector3(0.62, 3.4, 0.62))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _lace_lady:729")
	var tip := ce + Vector3(0.05, 0, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _lace_lady:730")
	h_sheet(func(u: float, w: float) -> Vector3:                # the cap: a thimble, pitted all over
		var a := TAU * u
		var i := roundi(u * 20.0)
		var j := roundi(w * 9.0)
		var pit := 0.055 if posmod(i + j, 2) == 0 and j > 0 and j < 9 else 0.0
		var rad := lerpf(0.50, 0.17, pow(w, 1.5)) - pit * (1.0 - 0.4 * w)
		return tip + Vector3(cos(a) * rad, 3.02 + 0.84 * w, sin(a) * rad), 20, 9,
		func(_u: float, _w: float, nm: Vector3) -> Color: return h_mix("moss", "capbrown", 0.35 + 0.4 * r(), rr(0.55, 1.0) * (0.9 + 0.4 * maxf(nm.y, 0.0))), -1.0, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _lace_lady:738")
	lathe(tip + Vector3(0, 3.84, 0), PackedVector2Array([Vector2(0.17, 0), Vector2(0.18, 0.05), Vector2(0.10, 0.06), Vector2(0.07, -0.02), Vector2(0.0, -0.05)]), "spot", 10, STONE, false, 1.2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _lace_lady:739")
	lathe(tip, PackedVector2Array([Vector2(0.14, 3.12), Vector2(0.50, 3.02)]), "bark", 14, STONE, false, 0.7, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _lace_lady:740")
	h_lace(ce)
	# What light there is: small bright caps round the foot, and by night the stalk itself.
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _lace_lady:742")
	for k in 13:
		var a := GOLDEN * float(k)
		var d := rr(0.5, 1.05)
		var q := on(cos(a) * d, CZ + sin(a) * d)
		var h := rr(0.12, 0.75)
		_mushroom(q, h, 0.07 + 0.11 * h, "flame" if posmod(k, 3) != 0 else "firefly", false, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _lace_lady:748")
	by_night(func() -> void:
		h_sheet(func(u: float, w: float) -> Vector3:
			var a := TAU * u
			var bulge := 0.285 - 0.13 * w + 0.03 * sin(w * 7.0) + 0.018 * sin(a * 4.0 + w * 19.0)
			return ce + Vector3(cos(a) * bulge + 0.10 * sin(w * 2.6), 0.2 + w * 2.8, sin(a) * bulge), 10, 8,
			func(_u: float, w: float, _nm: Vector3) -> Color: return h_mix("flame", "firefly", r(), lerpf(0.95, 0.35, w) * rr(0.85, 1.0)), -1.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _lace_lady:754")
	for k in 34:                                              # orange cups at the hem
		var a := rr(0.0, TAU)
		var d := rr(1.62, 2.35)
		if sin(a) > 0.85:
			continue
		var s := rr(0.05, 0.13)
		lathe(on(cos(a) * d, CZ + sin(a) * d), PackedVector2Array([Vector2(s * 0.2, 0), Vector2(s * 0.8, s * 0.6), Vector2(s, s * 1.3), Vector2(s * 0.75, s * 1.1), Vector2(0, s * 0.4)]), "orange", 8, STONE, false, 1.4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _lace_lady:761")
	for q: Array in [[-3.6, -3.9, 0.9, 0.42], [-4.2, -2.6, 0.5, 0.26], [3.7, -4.3, 1.15, 0.5], [4.3, -3.1, 0.55, 0.3], [3.1, -5.0, 0.6, 0.3], [-2.8, -5.0, 0.7, 0.34]]:      # the others, well away from her
		_mushroom(on(float(q[0]), float(q[1])), float(q[2]), float(q[3]), "mush")
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _lace_lady:763")
	for k in 16:                                              # flies, in evening dress
		var a := rr(0.0, TAU)
		var d := rr(0.5, 1.9)
		var y := rr(1.6, 4.2)
		var fo := ce + Vector3(cos(a) * d, y, sin(a) * d)
		mass(fo, Vector3(0.022, 0.022, 0.042), "char", 0.1, 1.0, 0.0, 1.0, WOOD)
		for e: float in [-1.0, 1.0]:
			leaf(fo + Vector3(0, 0.015, 0), Vector3(e, 0.55, -0.5), 0.075, 0.035, Vector3.UP, col("silver", r()), col("silver", r(), 1.2), 0.1)  # theme-lint: ok (a colour role's key in scenic_palette.json)


## The net: threads along the sides of hexagons and nothing between them, the meshes wider as they fall.
func h_lace(ce: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	const ROUND := 36
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_lace:776")
	const ROWS := 25
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_lace:777")
	var knot := func(i: int, j: int) -> Vector3:                # corners of a honeycomb: two staggered lines a row
		var row := j >> 1
		var t := (float(row) + (0.0 if (j & 1) == 0 else 0.36)) / float(ROWS)
		t = pow(clampf(t, 0.0, 1.0), 0.86)
		var ii := posmod(i, ROUND)
		var shift := 0.5 if posmod(row + (j & 1), 2) == 1 else 0.0
		var a := TAU * (float(ii) + shift + 0.16 * (VoxelVolume.hash3(ii, j, sd + 71) - 0.5)) / float(ROUND)
		return h_lace_at(ce, a, t + 0.012 * (VoxelVolume.hash3(ii, j, sd + 72) - 0.5) * minf(float(j), 1.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_lace:785")
	for j in ROWS * 2:
		var row := j >> 1
		var w := lerpf(0.019, 0.032, float(row) / float(ROWS))
		for i in ROUND:
			var ends: Array[Vector2i] = []
			if (j & 1) == 0:                                      # the zigzag of one row
				if posmod(row, 2) == 0:
					ends = [Vector2i(i, j + 1), Vector2i(i - 1, j + 1)]
				else:
					ends = [Vector2i(i, j + 1), Vector2i(i + 1, j + 1)]
			else:                                                 # and straight down to the next
				ends = [Vector2i(i, j + 1)]
			for e: Vector2i in ends:
				h_strand(ce, knot.call(i, j), knot.call(e.x, e.y), w)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_lace:799")
	for i in ROUND * 2:                                          # the hem: a heavier thread, and small loops along it
		var a0 := TAU * float(i) / float(ROUND * 2)
		var a1 := TAU * float(i + 1) / float(ROUND * 2)
		var p0 := h_lace_at(ce, a0, 1.0)
		var p1 := h_lace_at(ce, a1, 1.0)
		h_strand(ce, p0, p1, 0.045)
		var low := (p0 + p1) * 0.5 + Vector3(cos(a0), 0, sin(a0)) * 0.07 - Vector3(0, 0.03, 0)
		h_strand(ce, p0, low, 0.022)
		h_strand(ce, low, p1, 0.022)


## A thread of the net: a ridge seen from outside, a flat back within.
func h_strand(ce: Vector3, a: Vector3, b: Vector3, w: float) -> void:
	var zzt := Time.get_ticks_usec()
	var mid := (a + b) * 0.5
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_strand:813")
	var out := Vector3(mid.x - ce.x, 0.35, mid.z - ce.z).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_strand:814")
	var side := (b - a).cross(out)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_strand:815")
	if side.length() < 1e-6:
		return
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_strand:817")
	side = side.normalized() * w * 0.5
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_strand:818")
	var ridge := out * w * 0.45
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_strand:819")
	var c0 := col("snow", r(), rr(1.25, 1.6))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_strand:820")
	c0.a = 1.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_strand:821")
	quad(a - side, b - side, b + ridge, a + ridge, (out - side.normalized() * 0.7).normalized(), c0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_strand:822")
	quad(a + side, b + side, b + ridge, a + ridge, (out + side.normalized() * 0.7).normalized(), c0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_strand:823")
	quad(a - side, b - side, b + side, a + side, -out, col("spot", r(), 1.1))


# ------------------------------------------------------------------ tundra

## The red thread: two dozen pegs ruled across the lichen, and one line of wool.
func _red_thread() -> void:
	var zzt := Time.get_ticks_usec()
	const PEGS := 24
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _red_thread:831")
	const STEP := 1.86
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _red_thread:832")
	var from := Vector2(-1.15, -0.95)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _red_thread:833")
	var dir := Vector2(0.56, -0.8285).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _red_thread:834")
	for i in 12:                                                # grey and rust ground, wide at his feet, narrowing with the line
		var c0 := from + dir * (float(i) * 3.5) + Vector2(rr(-0.8, 0.8), rr(-0.5, 0.5))
		var wide := lerpf(3.9, 2.3, float(i) / 11.0)
		if maxf(c0.x + wide * 1.15, -c0.y + wide) < 43.5:
			h_ground(c0.x, c0.y, wide * 1.1, wide * 0.95, "lichen", "grave", 0.80, 3, 20, 0.02 + 0.0015 * float(i))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _red_thread:839")
	for i in 130:
		var t := pow(r(), 1.4) * 38.0
		var q := from + dir * t + Vector2(-dir.y, dir.x) * rr(-2.6, 2.6)
		var s := rr(0.10, 0.36)
		var role: String = ["orange", "clay", "orange", "featherwhite", "grave", "sulphur"][posmod(i, 6)]
		h_crust(q.x, q.y, s, role, 0.62 if role == "orange" else 0.72)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _red_thread:845")
	var tops: Array[Vector3] = []
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _red_thread:846")
	for i in PEGS:
		var q := from + dir * (STEP * float(i))
		var first := i == 0
		var h := 0.92 if first else 0.56 + rr(-0.01, 0.05)
		var o := on(q.x, q.y)
		var lean := Vector3(rr(-0.05, 0.05), 0, rr(-0.05, 0.05)) * (0.4 if first else 1.0)
		limb(PackedVector3Array([o - Vector3(0, 0.15, 0) - lean, o + Vector3(rr(-0.015, 0.015), h * 0.5, 0), o + lean * 0.3 + Vector3(0, h, 0)]),
			PackedFloat32Array([0.075, 0.062, 0.050] if first else [0.050, 0.043, 0.030]), "dead", 6, 0.35)
		if not first:                                               # a peg may keep the stub of a branch
			var a := rr(0.0, TAU)
			bough(o + Vector3(0, h * 0.62, 0), o + _ring_pt(a, 0.10) + Vector3(0, h * 0.78, 0), 0.020, 0.012, "dead", 4, 0.0, 1)
		tops.append(on(q.x, q.y, 0.50))
		for k in 3:                                                # wound three times round it
			lathe(o + Vector3(0, 0.475 + 0.026 * float(k), 0), PackedVector2Array([Vector2(0.050, -0.016), Vector2(0.068, 0.0), Vector2(0.050, 0.016)]) if not first else PackedVector2Array([Vector2(0.066, -0.016), Vector2(0.086, 0.0), Vector2(0.066, 0.016)]),
				"poppy", 7, WOOD, false, 1.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _red_thread:861")
	var wind := Vector3(0.93, 0.10, 0.36).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _red_thread:862")
	for i in PEGS - 1:
		var a := tops[i]
		var b := tops[i + 1]
		limb(PackedVector3Array([a, a.lerp(b, 0.5) - Vector3(0, 0.008, 0), b]), PackedFloat32Array([0.026, 0.024, 0.026]), "poppy", 5)
		for k in 15:                                               # its nap, and the frayed ends, all blown one way
			var at_p := a.lerp(b, r())
			var l := rr(0.05, 0.12)
			h_ribbon(PackedVector3Array([at_p, at_p + wind * l * 0.5 + Vector3(0, 0.02, 0), at_p + wind * l]), 0.022, col("poppy", r(), rr(1.1, 1.7)), Vector3(0, 0.6, 0.8), 0.0, true, false, WOOD)
		if posmod(i, 2) == 0:
			var kn := a.lerp(b, rr(0.25, 0.75))                       # knots where it was mended
			mass(kn, Vector3(0.050, 0.045, 0.050), "poppy", 0.3, 1.5, 0.0, 1.0, WOOD)
			for k in 4:
				var l := rr(0.22, 0.48)
				var side := Vector3(-wind.z, 0, wind.x) * rr(-0.10, 0.10)
				h_ribbon(PackedVector3Array([kn, kn + wind * l * 0.4 + side * 0.5 + Vector3(0, 0.03, 0), kn + wind * l * 0.75 + side - Vector3(0, 0.02, 0), kn + wind * l + side * 1.3 + Vector3(0, 0.03, 0)]),
					0.036, col("poppy", r(), rr(1.2, 1.6)), Vector3(0, 0.6, 0.8), 0.35, true, false, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _red_thread:878")
	h_bow(tops[0] + Vector3(0, 0.02, 0.085), 0.30, wind)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _red_thread:879")
	_solid(on(from.x, from.y, 0.5), Vector3(0.22, 1.0, 0.22))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _red_thread:880")
	h_wool_basket(on(from.x - 0.80, from.y + 0.32))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd _red_thread:881")
	h_bird(on(from.x + dir.x * STEP * 2.0, from.y + dir.y * STEP * 2.0, 0.585), 0.17, 0.5, "featherwhite", "char", "featherwhite")


## A crust of lichen: a small ragged disc.
func h_crust(x: float, z: float, s: float, role: String, tone: float) -> void:
	var zzt := Time.get_ticks_usec()
	const SIDES := 9
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_crust:887")
	var ph := rr(0.0, 50.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_crust:888")
	var mid := on(x, z, 0.055)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_crust:889")
	for i in SIDES:
		var p: Array[Vector3] = []
		for k in 2:
			var ii := posmod(i + k, SIDES)
			var a := TAU * float(ii) / float(SIDES)
			var d := s * (0.55 + 0.75 * VoxelVolume.hash3(ii, int(ph * 10.0), sd + 13))
			p.append(on(x + cos(a) * d, z + sin(a) * d, 0.050))
		var c0 := h_mix(role, "clay", 0.45, tone * 0.9)
		var c1 := h_mix(role, "lichen", 0.40, tone * 1.05)
		tri(mid, p[0], p[1], Vector3.UP, c0, c1, c1, Vector3.ZERO, STONE, Vector2.ZERO)


## A tied bow facing +z: two loops, a knot, two tails that go with the wind.
func h_bow(o: Vector3, s: float, wind: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	for e: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		var rad := PackedFloat32Array()
		for k in 9:
			var a := TAU * float(k) / 8.0
			var q := Vector3(e * (1.0 - cos(a)) * 0.5, 0.26 * sin(a) + 0.20 * (1.0 - cos(a)) * 0.5, 0.10 * sin(a * 0.5))
			pts.append(o + q * s)
			rad.append(0.024 + 0.012 * sin(a * 0.5))
		limb(pts, rad, "poppy", 5)
		h_ribbon(PackedVector3Array([o, o + Vector3(e * 0.12, -0.35, 0.05) * s + wind * 0.05, o + Vector3(e * 0.15, -0.75, 0.05) * s + wind * 0.16, o + Vector3(e * 0.12, -1.0, 0.05) * s + wind * 0.32]), 0.05, col("poppy", 0.4, 1.5), Vector3(0, 0.25, 1), 0.8, true, false, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_bow:913")
	mass(o + Vector3(0, 0, 0.02), Vector3(0.055, 0.050, 0.045), "poppy", 0.2, 1.6, 0.0, 1.0, WOOD)


func h_wool_basket(o: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	h_sheet(func(u: float, w: float) -> Vector3:                # withies in and out
		var a := TAU * u
		var rad := lerpf(0.23, 0.33, w) + (0.012 if posmod(roundi(u * 20.0) + roundi(w * 6.0), 2) == 0 else -0.012)
		return o + Vector3(cos(a) * rad, w * 0.36, sin(a) * rad), 20, 6, func(_u: float, _w: float, _nm: Vector3) -> Color: return h_mix("straw", "wood", r(), rr(0.7, 1.15)), -1.0, WOOD, false, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_wool_basket:921")
	lathe(o + Vector3(0, 0.36, 0), PackedVector2Array([Vector2(0.31, -0.02), Vector2(0.355, 0.0), Vector2(0.33, 0.035), Vector2(0.295, 0.0)]), "wood", 14, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_wool_basket:922")
	for k in 9:
		var a := GOLDEN * float(k)
		var d := 0.21 if k < 6 else 0.07
		var bo := o + Vector3(cos(a) * d, 0.34 + (0.0 if k < 6 else 0.07), sin(a) * d)
		h_ball(bo, 0.112)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_wool_basket:927")
	h_ball(o + Vector3(0.40, 0.10, 0.22), 0.11)                    # one has rolled out
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_wool_basket:928")
	_put(o + Vector3(-0.08, 0.50, -0.06), 0.4, func() -> void:
		mass(Vector3.ZERO, Vector3(0.30, 0.055, 0.24), "stone", 0.18, 1.0, 0.0, 1.0, STONE))
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_wool_basket:930")
	_solid(o + Vector3(0, 0.25, 0), Vector3(0.62, 0.5, 0.62))


## A ball of wool: a round thing with its thread wound over it.
func h_ball(o: Vector3, rad: float) -> void:
	var zzt := Time.get_ticks_usec()
	mass(o, Vector3.ONE * rad, "poppy", 0.03, 1.35, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_d.gd h_ball:936")
	for k in 5:
		var ax := Vector3(rr(-1, 1), rr(-1, 1), rr(-1, 1)).normalized()
		var s := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized()
		var t := ax.cross(s)
		var cc := col("red" if posmod(k, 2) == 0 else "poppy", r(), 1.6)
		for j in 9:
			var a0 := TAU * float(j) / 9.0
			var a1 := TAU * float(j + 1) / 9.0
			var p0 := (s * cos(a0) + t * sin(a0)) * rad * 1.02
			var p1 := (s * cos(a1) + t * sin(a1)) * rad * 1.02
			quad(o + p0 - ax * 0.010, o + p1 - ax * 0.010, o + p1 + ax * 0.010, o + p0 + ax * 0.010, (p0 + p1).normalized(), cc, WOOD)
