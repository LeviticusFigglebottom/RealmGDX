extends "res://world/wild/places/scenic_forms_b.gd"
## The scenic places of the three lands that stand only in data/world/region_biomes (scenic_forms.gd says how; 2026-12-23): the cactus
## that points, the long race; the harp that drinks the cloud, the forty umbrellas; the wheel that ran away, the shade at noon.


## `on` for a piece that is turned or moved (_put): the ground under the piece's own (x, z), in the piece's own metres.
func under(x: float, z: float, up := 0.0) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var w := org + Vector3(x, 0.0, z).rotated(Vector3.UP, turn_y)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd under:9")
	return Vector3(x, gy(w.x, w.z) - org.y + up, z)


## A knocked block by its half sizes, without moss unless asked.
func _hewn(ce: Vector3, half: Vector3, yaw: float, role: String, moss := 0.0) -> void:
	var zzt := Time.get_ticks_usec()
	_block(ce, half * 2.0, yaw, role, moss)


## A trodden strip `wide` metres across along `line` (x, z), lying on the ground; its edges ragged.
func _strip(line: PackedVector2Array, wide: float, role: String, tone := 1.0) -> void:
	var zzt := Time.get_ticks_usec()
	var a := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _strip:20")
	var b := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _strip:21")
	for i in line.size():
		var d := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal() * wide * 0.5
		var p := line[i] + d * rr(0.86, 1.12)
		var q := line[i] - d * rr(0.86, 1.12)
		a.append(on(p.x, p.y, 0.03))
		b.append(on(q.x, q.y, 0.03))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _strip:27")
	for i in line.size() - 1:
		var cc := col(role, 0.3, tone * rr(0.98, 1.03))
		quad(a[i], b[i], b[i + 1], a[i + 1], Vector3.UP, cc, cc, STONE)


# ------------------------------------------------------------------ the cactus that points

## A fluted green limb: `ribs` ridges run its length, darker between, a pale thorn at every step of each ridge.
func _fluted(pts: PackedVector3Array, rad: PackedFloat32Array, ribs: int, thorn := 0.05) -> void:
	var zzt := Time.get_ticks_usec()
	var rings: Array[PackedVector3Array] = []
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _fluted:37")
	var ways: Array[PackedVector3Array] = []
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _fluted:38")
	var side := Vector3.RIGHT
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _fluted:39")
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		side = side - d * side.dot(d)
		if side.length() < 0.05:
			side = d.cross(Vector3.BACK)
		side = side.normalized()
		var up := d.cross(side).normalized()
		var ring := PackedVector3Array()
		var way := PackedVector3Array()
		for s in ribs * 2:
			var a := TAU * float(s) / float(ribs * 2)
			var u := side * cos(a) + up * sin(a)
			way.append(u)
			ring.append(pts[i] + u * rad[i] * (1.0 if posmod(s, 2) == 0 else 0.80))
		rings.append(ring)
		ways.append(way)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _fluted:55")
	for i in pts.size() - 1:
		for s in ribs * 2:
			var s2 := posmod(s + 1, ribs * 2)
			var a := rings[i][s]
			var b := rings[i][s2]
			var e := rings[i + 1][s2]
			var f := rings[i + 1][s]
			var nm := (b - a).cross(f - a) + (f - e).cross(b - e)
			if nm.length() < 1e-9:
				continue
			nm = nm.normalized()
			if nm.dot(ways[i][s] + ways[i][s2]) < 0.0:
				nm = -nm
			var hi := col("saguaro", VoxelVolume.hash3(s, 7, sd + _stream), 1.45 + 0.12 * nm.y)
			var lo := col("saguaro", VoxelVolume.hash3(s2, 7, sd + _stream), 0.68)
			var ca := hi if posmod(s, 2) == 0 else lo
			var cb := lo if posmod(s, 2) == 0 else hi
			tri(a, b, e, nm, ca, cb, cb, Vector3.ZERO, WOOD, Vector2(a.x, a.z))
			tri(a, e, f, nm, ca, cb, ca, Vector3.ZERO, WOOD, Vector2(a.x, a.z))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _fluted:74")
	for i in range(1, pts.size() - 1):
		for s in ribs:
			for q in 2:
				var t := 0.5 * float(q)
				var o := rings[i][s * 2].lerp(rings[i + 1][s * 2], t)
				var u := ways[i][s * 2]
				for w: float in [-0.7, 0.7]:
					leaf(o, u + (ways[i][posmod(s * 2 + 1, ribs * 2)] - u) * w * 2.0 + Vector3(0, 0.25, 0), thorn, 0.007, u, col("told_cut", r()), col("told_cut", r(), 1.1), 0.0)


## Straight up from `o` to `top`, its head rounded; blossoms on the crown.
func _cactus_arm(o: Vector3, out: Vector3, top: float, rad: float) -> void:
	var zzt := Time.get_ticks_usec()
	var pts := PackedVector3Array([o])
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _cactus_arm:87")
	var rs := PackedFloat32Array([rad * 0.72])
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _cactus_arm:88")
	var elbow := o + out
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _cactus_arm:89")
	for k in 5:                                       # the elbow
		var a := PI * 0.5 * float(k + 1) / 5.0
		pts.append(Vector3(o.x + out.x * (0.35 + 0.65 * sin(a)), o.y + out.length() * 0.55 * (1.0 - cos(a)), o.z + out.z * (0.35 + 0.65 * sin(a))))
		rs.append(rad * lerpf(0.82, 1.0, float(k) / 4.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _cactus_arm:93")
	var y0 := pts[pts.size() - 1].y
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _cactus_arm:94")
	for k in 5:
		var t := float(k + 1) / 5.0
		pts.append(Vector3(elbow.x + rr(-0.03, 0.03), lerpf(y0, top, t), elbow.z + rr(-0.03, 0.03)))
		rs.append(rad * lerpf(1.04, 0.92, t))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _cactus_arm:98")
	_dome(pts, rs)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _cactus_arm:99")
	_fluted(pts, rs, 11)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _cactus_arm:100")
	_blooms(pts[pts.size() - 1], rad * 0.8, 7)


## Rounds off the end of a limb.
func _dome(pts: PackedVector3Array, rs: PackedFloat32Array) -> void:
	var zzt := Time.get_ticks_usec()
	var tip := pts[pts.size() - 1]
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _dome:106")
	var d := (tip - pts[pts.size() - 2]).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _dome:107")
	var q := rs[rs.size() - 1]
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _dome:108")
	for a: float in [0.5, 0.95, 1.3, 1.52]:
		pts.append(tip + d * sin(a) * q * 0.9)
		rs.append(maxf(cos(a) * q, 0.01))


func _blooms(o: Vector3, rad: float, count: int) -> void:
	var zzt := Time.get_ticks_usec()
	for k in count:
		var a := TAU * float(k) / float(count) + r()
		var f := o + Vector3(cos(a) * rad * 0.7, -0.05, sin(a) * rad * 0.7)
		var role: String = ["cactusrose", "cactusgold"][posmod(k, 2)]
		for q in 7:
			var b := TAU * float(q) / 7.0
			leaf(f, Vector3(cos(b) * 0.9 + cos(a) * 0.4, 0.75, sin(b) * 0.9 + sin(a) * 0.4), 0.13, 0.065, Vector3.UP, col(role, r(), 0.8), col(role, r(), 1.15), 0.05)
		gem(f + Vector3(0, 0.05, 0), 0.028, 0.03, "sunheart", false)


## A rosette of stiff blue blades.
func _agave(x: float, z: float, s: float) -> void:
	var zzt := Time.get_ticks_usec()
	var o := on(x, z, 0.02)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _agave:127")
	for ring in 3:
		var n0 := 11 - ring * 2
		for k in n0:
			var a := TAU * (float(k) + 0.5 * float(ring)) / float(n0) + r() * 0.1
			var d := Vector3(cos(a), 0.45 + 0.65 * float(ring), sin(a))
			leaf(o, d, s * (1.0 - 0.13 * float(ring)) * rr(0.9, 1.08), s * 0.24, Vector3.UP, col("agave", r(), 0.72), col("agave", r(), 1.15), 0.0, 1.0, false, 0.30)


## A well head: a ring of dressed blocks. `lid`: dry, with planks over it and a stick notched for the year.
func _well(x: float, z: float, rad: float, high: float, lid: bool, notches := 0) -> void:
	var zzt := Time.get_ticks_usec()
	for row in 2:
		for k in 9:
			var a := TAU * (float(k) + 0.5 * float(row)) / 9.0
			_hewn(on(x + cos(a) * rad, z + sin(a) * rad, high * (0.25 + 0.5 * float(row))), Vector3(rad * 0.37, high * 0.26, 0.12), -a + PI * 0.5, "told_wall")
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _well:141")
	_solid(on(x, z, high * 0.5), Vector3(rad * 1.9, high, rad * 1.9))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _well:142")
	if not lid:
		return
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _well:144")
	var y := high + 0.03
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _well:145")
	for k in 4:
		var d := (float(k) - 1.5) * rad * 0.46
		plank(on(x + d, z - rad * 1.0, y), on(x + d + rr(-0.03, 0.03), z + rad * 1.0, y), rad * 0.42, 0.04, "driftwood")
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _well:148")
	var foot := on(x + rad * 1.35, z)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _well:149")
	limb(PackedVector3Array([foot - Vector3(0, 0.1, 0), foot + Vector3(0.03, 0.62, 0.0)]), PackedFloat32Array([0.028, 0.022]), "driftwood", 5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _well:150")
	for k in notches:
		plank(foot + Vector3(-0.02, 0.16 + 0.048 * float(k), 0.028), foot + Vector3(0.05, 0.16 + 0.048 * float(k), 0.028), 0.014, 0.008, "ink", Vector3.BACK)


func _f_pointing_arm() -> void:
	var zzt := Time.get_ticks_usec()
	const TX := -3.4
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:156")
	const TZ := -2.6
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:157")
	const H := 9.9
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:158")
	const AIM := 0.10                                  # the way it points, from +x towards the road
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:159")
	patch(0.6, -0.4, 7.2, 5.4, "caliche", 0.02, 1.0, 22)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:160")
	var foot := on(TX, TZ)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:161")
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:162")
	var rs := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:163")
	for i in 11:
		var t := float(i) / 10.0
		pts.append(foot + Vector3(0.10 * sin(t * 2.6), -0.3 if i == 0 else H * t, 0.06 * sin(t * 2.0)))
		rs.append(lerpf(0.42, 0.47, sin(PI * t)) * (0.92 if i == 0 else 1.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:167")
	_dome(pts, rs)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:168")
	_fluted(pts, rs, 17, 0.06)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:169")
	_blooms(pts[pts.size() - 1], 0.36, 9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:170")
	_solid(foot + Vector3(0, 2.0, 0), Vector3(0.85, 4.0, 0.85))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:171")
	stream(1100)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:172")
	_cactus_arm(along(pts, 0.36) + Vector3(-0.3, 0, 0.0), Vector3(-1.15, 0, 0.15), foot.y + 7.4, 0.27)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:173")
	_cactus_arm(along(pts, 0.44) + Vector3(0.1, 0, -0.35), Vector3(0.45, 0, -1.05), foot.y + 8.3, 0.25)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:174")
	_cactus_arm(along(pts, 0.52) + Vector3(-0.1, 0, 0.3), Vector3(-0.35, 0, 0.85), foot.y + 7.9, 0.22)
	# The one that points: level, a little weary in the middle, and bound to its pole.
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:176")
	stream(1200)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:177")
	var way := Vector3(cos(AIM), 0.0, sin(AIM))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:178")
	var sh := along(pts, 0.25) + way * 0.30
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:179")
	var arm := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:180")
	var ar := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:181")
	for i in 9:
		var t := float(i) / 8.0
		arm.append(sh + way * 4.1 * t + Vector3(0, -0.10 * sin(PI * t) + 0.05 * t, 0))
		ar.append(lerpf(0.25, 0.19, t))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:185")
	_dome(arm, ar)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:186")
	_fluted(arm, ar, 10)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:187")
	_blooms(arm[arm.size() - 1] - way * 0.12 + Vector3(0, 0.12, 0), 0.12, 3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:188")
	var low := Vector3(0, -0.31, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:189")
	limb(PackedVector3Array([sh + low - way * 0.1, sh + way * 2.2 + low + Vector3(0, -0.04, 0), sh + way * 4.4 + low]), PackedFloat32Array([0.05, 0.05, 0.045]), "driftwood", 6, 0.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:190")
	for t: float in [0.18, 0.42, 0.66, 0.90]:            # the lashings
		var o := sh + way * 4.1 * t + Vector3(0, -0.10 * sin(PI * t), 0)
		var tied := PackedVector3Array()
		var tr := PackedFloat32Array()
		var cross := way.cross(Vector3.UP)
		for k in 13:
			var a := TAU * float(k) / 12.0
			tied.append(o + Vector3(0, -0.10, 0) + cross * cos(a) * 0.27 + Vector3.UP * sin(a) * 0.29)
			tr.append(0.018)
		limb(tied, tr, "ropered", 4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:200")
	for t: float in [0.45, 0.97]:                         # two forked props
		var top := sh + way * 4.3 * t + low
		var gx := top.x + 0.10
		limb(PackedVector3Array([on(gx, top.z + 0.05, -0.1), top - Vector3(0, 0.05, 0)]), PackedFloat32Array([0.055, 0.045]), "driftwood", 6, 0.15)
		for s: float in [-1.0, 1.0]:
			limb(PackedVector3Array([top - Vector3(0, 0.10, 0), top + Vector3(0, 0.12, s * 0.12)]), PackedFloat32Array([0.035, 0.025]), "driftwood", 5)
	# Nine years that were wrong, one after the other, and the one that was not.
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:207")
	stream(1300)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:208")
	for k in 9:
		var a := lerpf(2.25, 0.42, float(k) / 8.0)
		var d := 5.0 + 0.45 * sin(float(k) * 1.9)
		_well(TX + cos(a) * d, TZ + sin(a) * d, 0.42, 0.34, true, k + 1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:212")
	var wx := TX + cos(AIM) * 7.3
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:213")
	var wz := TZ + sin(AIM) * 7.3
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:214")
	_well(wx, wz, 0.72, 0.72, false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:215")
	still_water(wx, wz, 0.56, 0.56, 0.42, 16)
	# The sweep: a forked post, a long beam with a stone on its tail, and the bucket.
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:217")
	var post := on(wx + 0.25, wz - 1.75)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:218")
	limb(PackedVector3Array([post - Vector3(0, 0.2, 0), post + Vector3(0, 2.5, 0)]), PackedFloat32Array([0.10, 0.075]), "driftwood", 7, 0.15)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:219")
	_solid(post + Vector3(0, 1.2, 0), Vector3(0.25, 2.4, 0.25))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:220")
	var head := on(wx, wz, 3.35)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:221")
	var tail := post + Vector3(0.22, 1.45, -1.55)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:222")
	limb(PackedVector3Array([tail, post + Vector3(0, 2.45, 0), head]), PackedFloat32Array([0.075, 0.065, 0.035]), "driftwood", 6, 0.12)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:223")
	mass(tail - Vector3(0, 0.12, 0), Vector3(0.24, 0.20, 0.22), "rustrock", 0.3, 1.0, 0.0, 0.95, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:224")
	rope(head, on(wx, wz, 1.05), 0.014, 0.0, "rope", 2)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:225")
	turned(on(wx, wz, 0.72), PackedVector2Array([Vector2(0.0, 0.13), Vector2(0.28, 0.17)]), 10, "wood", WOOD, 1.0, 1.0, false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:226")
	stream(1400)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:227")
	for q: Array in [[4.9, 2.6, 0.75], [-6.6, -0.6, 0.85], [-1.0, -5.0, 0.95], [6.0, -3.4, 0.7], [-5.6, 3.6, 0.6], [1.2, 4.3, 0.5]]:
		_agave(float(q[0]), float(q[1]), float(q[2]))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:229")
	for k in 16:
		var a := r() * TAU
		mass(on(cos(a) * rr(2.0, 6.5), sin(a) * rr(2.0, 5.0), 0.03), Vector3(rr(0.06, 0.16), 0.06, rr(0.06, 0.16)), "rustrock", 0.4, 1.0, 0.0, 0.95, STONE, -0.4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_pointing_arm:232")
	beast("songbird", along(pts, 0.44) + Vector3(0.12, 0.52, 0.45), 0.4, "stand")


# ------------------------------------------------------------------ the long race

## A tortoise: a plated dome, four feet, a head. `yaw` 0 faces +x. `out`: awake.
func _tortoise(x: float, z: float, yaw: float, s: float, role: String, strokes: int, out: bool) -> void:
	var zzt := Time.get_ticks_usec()
	_put(on(x, z), yaw, func() -> void:
		ball(Vector3(0, 0.10 * s, 0), 0.30 * s, 9, "shell", STONE, func(d: Vector3) -> float: return 0.0 if d.y < -0.25 else (0.62 if posmod(int((d.x + 1.0) * 5.0) + int((d.z + 1.0) * 5.0), 2) == 0 else 1.15))
		for k in 14:                                    # the rim's plates
			var a := TAU * float(k) / 14.0
			box(Vector3(cos(a) * 0.31 * s, 0.09 * s, sin(a) * 0.31 * s), Vector3(0.05, 0.05, 0.13) * s, Basis(Vector3.UP, -a), "shellrim", STONE, 1.0)
		for k in 5:
			var a := TAU * float(k) / 5.0
			gem(Vector3(cos(a) * 0.15 * s, 0.355 * s, sin(a) * 0.15 * s), 0.055 * s, 0.035 * s, "shellrim", false)
		for q: Vector2 in [Vector2(0.21, 0.21), Vector2(0.21, -0.21), Vector2(-0.21, 0.21), Vector2(-0.21, -0.21)]:
			mass(Vector3(q.x * s, 0.045 * s, q.y * s), Vector3(0.09, 0.07, 0.07) * s, "hide", 0.2, 1.0, 0.0, 0.95, STONE, -0.6)
		# The number, painted on a plate strapped to the shell so that the benches can read it.
		box(Vector3(0.0, 0.34 * s, 0.17 * s), Vector3(0.24, 0.17, 0.02) * s, Basis(Vector3.RIGHT, -0.75), role, STONE, 1.1)
		for k in strokes:
			var u := Basis(Vector3.RIGHT, -0.75)
			box(Vector3(0.0, 0.34 * s, 0.17 * s) + u * Vector3((float(k) - 0.5 * float(strokes - 1)) * 0.07 * s, 0.0, 0.016 * s), Vector3(0.025, 0.12, 0.01) * s, u, "white", STONE, 1.1)
		if out:
			limb(PackedVector3Array([Vector3(0.24, 0.10, 0) * s, Vector3(0.36, 0.17, 0) * s, Vector3(0.43, 0.23, 0) * s]), PackedFloat32Array([0.055 * s, 0.045 * s, 0.05 * s]), "hide", 7)
			mass(Vector3(0.46, 0.24, 0) * s, Vector3(0.075, 0.055, 0.055) * s, "hide", 0.1, 1.05, 0.0, 0.95, STONE)
			for w: float in [-1.0, 1.0]:
				gem(Vector3(0.485, 0.262, 0.045 * w) * s, 0.012 * s, 0.012 * s, "ink", false)
		else:
			mass(Vector3(0.31, 0.08, 0) * s, Vector3(0.06, 0.045, 0.05) * s, "hide", 0.1, 0.8, 0.0, 0.95, STONE))


## Flat green pads set one on the other's edge, with fruit.
func _prickly(x: float, z: float, s: float) -> void:
	var zzt := Time.get_ticks_usec()
	for k in 4:
		var yaw := r() * PI
		var u := Vector3(cos(yaw), 0, sin(yaw))
		var o := on(x + rr(-0.3, 0.3) * s, z + rr(-0.3, 0.3) * s)
		for q in 3:
			var h := (0.26 - 0.03 * float(q)) * s
			var ce := o + Vector3(0, h * 0.9, 0)
			for e in 1:
				turned(ce, PackedVector2Array([Vector2(-h, h * 0.25), Vector2(-h * 0.55, h * 0.66), Vector2(0.1 * h, h * 0.86), Vector2(h * 0.7, h * 0.62), Vector2(h, h * 0.1)]), 10, "saguaro", WOOD, rr(0.85, 1.1), 0.22)
			if q == 2 or r() < 0.4:
				for f: float in [-0.5, 0.1, 0.55]:
					gem(ce + Vector3(h * 0.7 * f, h * (1.02 - absf(f) * 0.35), 0), 0.035 * s, 0.055 * s, "cactusrose", false)
			o = ce + Vector3(u.x, 0, u.z * 0.3) * h * rr(0.5, 0.9) * (1.0 if r() < 0.5 else -1.0) + Vector3(0, h * 0.55, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _prickly:278")
	_solid(on(x, z, 0.45 * s), Vector3(0.8 * s, 0.9 * s, 0.8 * s))


func _f_long_race() -> void:
	var zzt := Time.get_ticks_usec()
	const L := 7.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:283")
	var course := PackedVector2Array()                  # trodden by thirty-one years of nearly nothing
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:284")
	for k in 17:
		course.append(Vector2(-7.4 + 0.925 * float(k), 0.55))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:286")
	_strip(course, 3.3, "caliche")
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:287")
	stream(1100)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:288")
	for lane: float in [-0.75, 0.55, 1.85]:
		for k in 29:
			mass(on(-L + 0.5 * float(k) + rr(-0.05, 0.05), lane + rr(-0.04, 0.04), 0.04), Vector3(rr(0.07, 0.11), 0.06, rr(0.07, 0.11)), "white", 0.3, rr(0.8, 0.95), 0.0, 0.95, STONE, -0.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:291")
	for s: float in [-1.0, 1.0]:                            # posts: a white start, a painted end with its ribbon
		for z: float in [-0.95, 2.05]:
			var foot := on(L * s, z)
			for k in 5:
				box(foot + Vector3(0, 0.17 + 0.32 * float(k), 0), Vector3(0.11, 0.32, 0.11), Basis.IDENTITY, "white" if posmod(k, 2) == 0 or s < 0.0 else "awning_red", WOOD, 0.85)
			gem(foot + Vector3(0, 1.74, 0), 0.09, 0.10, "metal_yellow" if s > 0.0 else "white", false, METAL)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:297")
	var ra := on(L, -0.95, 0.55)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:298")
	var rb := on(L, 2.05, 0.55)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:299")
	for k in 8:
		var a := ra.lerp(rb, float(k) / 8.0) - Vector3(0, 0.13 * sin(PI * float(k) / 8.0), 0)
		var b := ra.lerp(rb, float(k + 1) / 8.0) - Vector3(0, 0.13 * sin(PI * float(k + 1) / 8.0), 0)
		sheet(a, b, b - Vector3(0, 0.12, 0), a - Vector3(0, 0.12, 0), 1, 1, "awning_red", 1.1, 0.4)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:303")
	stream(1200)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:304")
	_tortoise(3.3, -0.12, 0.06, 1.25, "awning_red", 1, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:305")
	_tortoise(-0.4, 1.25, -0.25, 1.25, "ropeblue", 2, false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:306")
	for k in 14:                                       # what grew round the blue one meanwhile
		var a := TAU * float(k) / 14.0
		var o := on(-0.4 + cos(a) * rr(0.50, 0.75), 1.25 + sin(a) * rr(0.42, 0.55))
		leaf(o, Vector3(rr(-0.3, 0.3), 1.0, rr(-0.3, 0.3)), rr(0.16, 0.30), 0.03, Vector3.UP, col("bean", r(), 0.8), col("bean", r()), 0.4)
		gem(o + Vector3(0, rr(0.17, 0.27), 0), 0.04, 0.03, ["yolk", "cactusrose", "white"][posmod(k, 3)], false)
	# The stand: three benches, one above the other, under a striped cloth.
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:312")
	stream(1300)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:313")
	const BZ := -2.6
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:314")
	for row in 3:
		var y := 0.42 + 0.36 * float(row)
		var z := BZ - 0.75 * float(row)
		for k in 2:
			plank(on(-3.0, z - 0.11 + 0.22 * float(k), y), on(3.0, z - 0.11 + 0.22 * float(k), y), 0.20, 0.05, "plank", Vector3.UP, WOOD, 1.1)
		for x: float in [-2.8, -0.95, 0.95, 2.8]:
			var f := on(x, z)
			plank(f - Vector3(0, 0.1, 0), f + Vector3(0, y - 0.03, 0), 0.30, 0.06, "wood", Vector3.RIGHT)
		_solid(on(0, z, y * 0.5), Vector3(6.0, y, 0.5))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:323")
	var front := 2.65
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:324")
	var back := 3.35
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:325")
	for x: float in [-3.35, 3.35]:
		for z: float in [BZ + 0.55, BZ - 2.1]:
			var foot := on(x, z)
			var top := (front if z > BZ else back) - 0.02
			limb(PackedVector3Array([foot - Vector3(0, 0.15, 0), foot + Vector3(0, top, 0)]), PackedFloat32Array([0.06, 0.05]), "wood", 7)
			_solid(foot + Vector3(0, 1.2, 0), Vector3(0.18, 2.4, 0.18))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:331")
	for k in 14:
		var x0 := -3.5 + 0.5 * float(k)
		var role := "awning_red" if posmod(k, 2) == 0 else "awning_white"
		var a := on(0, BZ - 2.25, back) + Vector3(x0, 0, 0)
		var f := on(0, BZ + 0.75, front) + Vector3(x0, 0, 0)
		var w := Vector3(0.5, 0, 0)
		for q in 4:
			var t0 := float(q) / 4.0
			var t1 := float(q + 1) / 4.0
			var p0 := a.lerp(f, t0) - Vector3(0, 0.22 * sin(PI * t0), 0)
			var p1 := a.lerp(f, t1) - Vector3(0, 0.22 * sin(PI * t1), 0)
			sheet(p0, p0 + w, p1 + w, p1, 2, 1, role, 1.0, 0.10)
		var fl := f + Vector3(0, 0, 0.01)
		var tip := fl + w * 0.5 - Vector3(0, 0.36, 0)                  # the scallops
		sheet(fl, fl + w, tip + Vector3(0.12, 0, 0), tip - Vector3(0.12, 0, 0), 1, 2, role, 0.95, 0.6)
	# A hat that keeps a seat; the slate; the jar on its stool.
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:347")
	stream(1400)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:348")
	turned(on(1.35, BZ - 0.75, 0.81), PackedVector2Array([Vector2(0.0, 0.24), Vector2(0.03, 0.22), Vector2(0.04, 0.12), Vector2(0.16, 0.10)]), 12, "hatstraw", CLOTH)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:349")
	var sl := on(-4.55, -0.75 - 0.85)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:350")
	for x: float in [-0.42, 0.42]:
		plank(sl + Vector3(x, 0, 0.16), sl + Vector3(x * 0.8, 1.55, 0), 0.06, 0.05, "wood")
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:352")
	plank(sl + Vector3(0, 0, -0.55), sl + Vector3(0, 1.45, 0), 0.06, 0.05, "wood")
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:353")
	box(sl + Vector3(0, 1.02, 0.085), Vector3(0.92, 0.80, 0.04), Basis(Vector3.RIGHT, -0.10), "slate", STONE, 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:354")
	for ln in 6:
		for c2 in 2:
			var x := -0.36 + 0.42 * float(c2)
			box(sl + Vector3(x + rr(0.08, 0.14), 1.32 - 0.115 * float(ln), 0.118 + 0.004 * float(ln)), Vector3(rr(0.14, 0.28), 0.028, 0.008), Basis(Vector3.RIGHT, -0.10), "white", STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:358")
	_solid(sl + Vector3(0, 0.8, 0), Vector3(1.0, 1.6, 0.5))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:359")
	var st := on(4.35, -1.75)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:360")
	turned(st + Vector3(0, 0.44, 0), PackedVector2Array([Vector2(0.0, 0.23), Vector2(0.05, 0.23)]), 12, "wood", WOOD, 1.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:361")
	for k in 3:
		var a := TAU * float(k) / 3.0
		plank(st + Vector3(cos(a) * 0.22, 0, sin(a) * 0.22), st + Vector3(cos(a) * 0.12, 0.45, sin(a) * 0.12), 0.045, 0.045, "wood")
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:364")
	turned(st + Vector3(0, 0.49, 0), PackedVector2Array([Vector2(0.0, 0.10), Vector2(0.12, 0.17), Vector2(0.28, 0.15), Vector2(0.34, 0.09), Vector2(0.38, 0.11)]), 14, "claypot", STONE, 1.0, 1.0, false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:365")
	for k in 7:
		gem(st + Vector3(rr(-0.07, 0.07), 0.80 + 0.02 * float(posmod(k, 3)), rr(-0.07, 0.07)), 0.025, 0.012, "metal_yellow", false, METAL)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:367")
	_solid(st + Vector3(0, 0.45, 0), Vector3(0.5, 0.9, 0.5))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:368")
	stream(1500)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:369")
	_prickly(-5.4, -3.1, 1.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:370")
	_prickly(5.6, -3.6, 1.3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:371")
	_agave(-6.6, 3.1, 0.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_long_race:372")
	_agave(6.2, 3.2, 0.7)


# ------------------------------------------------------------------ the harp that drinks the cloud

func _f_fog_harp() -> void:
	var zzt := Time.get_ticks_usec()
	patch(0.4, 0.2, 5.2, 3.1, "moss", 0.02, 1.15, 20)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:379")
	var base := on(-3.0, -0.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:380")
	var pillar := PackedVector3Array([base - Vector3(0, 0.4, 0), base + Vector3(-0.10, 2.2, 0), base + Vector3(-0.16, 4.6, 0), base + Vector3(-0.05, 6.9, 0), base + Vector3(0.22, 8.45, 0)])
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:381")
	limb(pillar, PackedFloat32Array([0.40, 0.30, 0.25, 0.23, 0.26]), "laurelbark", 11, 0.12, 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:382")
	_put(base, 0.0, func() -> void: roots(6, 1.1, 0.34, 0.30, "laurelbark", 0.5))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:383")
	_solid(base + Vector3(0, 1.8, 0), Vector3(0.7, 3.6, 0.7))
	# The neck, in the curve every harp has; its end rolled in like a fern.
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:385")
	var neck := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:386")
	var nr := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:387")
	for q: Vector2 in [Vector2(-2.85, 8.35), Vector2(-2.1, 8.50), Vector2(-1.2, 8.05), Vector2(-0.2, 7.55), Vector2(0.9, 7.55), Vector2(1.9, 7.55), Vector2(2.75, 7.0), Vector2(3.35, 6.05)]:
		neck.append(on(q.x, -0.6, 0.0) * Vector3(1, 0, 1) + Vector3(0, base.y + q.y, 0))
		nr.append(0.21)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:390")
	limb(neck, nr, "laurelbark", 10, 0.12, 0.7)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:391")
	var curl := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:392")
	var cr := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:393")
	for k in 14:
		var a := 1.9 + 0.42 * float(k)
		var q := 0.66 - 0.042 * float(k)
		curl.append(Vector3(-3.12 + cos(a) * q, base.y + 8.62 + sin(a) * q, -0.6))
		cr.append(lerpf(0.17, 0.07, float(k) / 13.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:398")
	limb(curl, cr, "laurelbark", 8, 0.08)
	# The slanting foot, hollowed: it carries the water down to the jars; a leaning trunk holds it up.
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:400")
	var s0 := Vector3(-2.75, base.y + 0.95, -0.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:401")
	var s1 := Vector3(3.40, base.y + 5.95, -0.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:402")
	limb(PackedVector3Array([s0, s0.lerp(s1, 0.33) - Vector3(0, 0.05, 0), s0.lerp(s1, 0.66) - Vector3(0, 0.05, 0), s1]), PackedFloat32Array([0.30, 0.27, 0.24, 0.22]), "laurelbark", 9, 0.10, 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:403")
	var strut := on(3.75, -0.95)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:404")
	limb(PackedVector3Array([strut - Vector3(0, 0.3, 0), strut + Vector3(-0.10, 3.0, 0.15), s1 + Vector3(0.05, 0.25, 0)]), PackedFloat32Array([0.30, 0.22, 0.18]), "laurelbark", 10, 0.12, 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:405")
	_solid(strut + Vector3(0, 1.8, 0), Vector3(0.6, 3.6, 0.6))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:406")
	stream(1200)
	# Forty strings, each with its drops; wisps of the cloud caught in them.
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:408")
	for k in 40:
		var t := (float(k) + 0.6) / 40.6
		var foot := s0.lerp(s1, t) + Vector3(0, 0.26, 0)
		var top := along(neck, clampf((foot.x + 2.85) / 6.2, 0.0, 1.0))
		top.x = foot.x
		if top.y - foot.y < 0.12:
			continue
		limb(PackedVector3Array([foot, top]), PackedFloat32Array([0.016, 0.016]), "harpstring", 3, 0.0, 0.0, 1.0)
		var l := top.y - foot.y
		for q in int(l / 0.42):
			gem(foot + Vector3(0, l * (float(q) + r()) / maxf(l / 0.42, 1.0), 0.012), 0.024, 0.036, "glass_clear", false, GLASS)
		if posmod(k, 5) == 2 and l > 1.6:
			var y := foot.y + l * rr(0.35, 0.6)
			sheet(Vector3(foot.x - 0.12, y + 0.8, -0.58), Vector3(foot.x + 0.14, y + 0.9, -0.62), Vector3(foot.x + 0.30, y, -0.56), Vector3(foot.x - 0.02, y - 0.15, -0.60), 2, 4, "harpstring", 0.9, 0.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:422")
	for k in 34:                                       # bearded moss along the neck
		var o := along(neck, (float(k) + r()) / 34.0) + Vector3(0, -0.12, rr(-0.16, 0.16))
		leaf(o, Vector3(rr(-0.15, 0.15), -1.0, rr(-0.1, 0.1)), rr(0.35, 0.95), 0.11, Vector3(0, 0.2, 1), col("beardmoss", r(), 0.8), col("beardmoss", r(), 1.1), 0.9)
	# The spout, the basin, the seven jars from a cup to a barrel.
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:426")
	stream(1300)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:427")
	plank(s0 + Vector3(-0.05, -0.02, 0.10), Vector3(-1.95, base.y + 0.86, 0.75), 0.20, 0.05, "laurelbark")
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:428")
	for k in 7:
		var q := 0.26 + 0.105 * float(k)
		var x := 3.1 - 0.02 * float(k) - 0.80 * float(k) + 0.030 * float(k * k)
		var z := 1.05 + 0.10 * sin(float(k) * 1.7)
		var o := on(x, z)
		turned(o - Vector3(0, 0.05, 0), PackedVector2Array([Vector2(0.0, q * 0.30), Vector2(q * 0.45, q * 0.50), Vector2(q * 0.95, q * 0.52), Vector2(q * 1.35, q * 0.33), Vector2(q * 1.45, q * 0.30), Vector2(q * 1.55, q * 0.37)]), 16, "claypot", STONE, rr(0.86, 1.08), 1.0, false)
		turned(o + Vector3(0, q * 0.80, 0), PackedVector2Array([Vector2(0.0, q * 0.545), Vector2(q * 0.10, q * 0.545)]), 16, ["white", "ropeblue"][posmod(k, 2)], STONE, 0.9, 1.0, false)
		still_water(x, z, q * 0.30, q * 0.30, q * 1.42, 12)
		if q > 0.5:
			_solid(o + Vector3(0, q * 0.7, 0), Vector3(q, q * 1.4, q))
		rope(Vector3(x, base.y + 0.95 + (x + 2.75) / 6.15 * 5.0 - 0.28, -0.5), o + Vector3(0, q * 1.5, 0), 0.011, 0.05, "harpstring", 3)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:439")
	for k in 13:
		var a := TAU * float(k) / 13.0
		_hewn(on(-1.95 + cos(a) * 0.72, 0.95 + sin(a) * 0.55, 0.16), Vector3(0.19, 0.20, 0.10), -a + PI * 0.5, "cloudstone", 0.7)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:442")
	still_water(-1.95, 0.95, 0.66, 0.49, 0.27, 20)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:443")
	_solid(on(-1.95, 0.95, 0.15), Vector3(1.4, 0.3, 1.1))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:444")
	stream(1400)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:445")
	for q: Array in [[-5.0, -1.9, 1.7], [-4.6, 1.4, 1.3], [5.1, 0.6, 1.5], [1.5, -2.7, 1.8], [-1.4, -2.9, 1.4], [5.4, -2.2, 1.2], [4.6, 2.3, 0.9]]:
		_fern(on(float(q[0]), float(q[1])), float(q[2]))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_fog_harp:447")
	for q: Array in [[-4.0, 2.4, 0.5], [2.6, -2.0, 0.7], [-3.4, -2.4, 0.8], [6.0, -0.9, 0.55]]:
		_stone(on(float(q[0]), float(q[1]), 0.12), Vector3(float(q[2]), float(q[2]) * 0.6, float(q[2]) * 0.8), 0.9, true, "cloudstone")


# ------------------------------------------------------------------ the forty umbrellas

## One umbrella, its handle in the ground at `o`. `lean` where its tip goes.
func _parasol(o: Vector3, h: float, rad: float, role: String, lean: Vector3, patched := false) -> void:
	var zzt := Time.get_ticks_usec()
	var up := (Vector3.UP + lean).normalized()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _parasol:456")
	var b := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, r() * TAU)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _parasol:457")
	var ce := o + up * h
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _parasol:458")
	limb(PackedVector3Array([o - up * 0.12, ce + up * rad * 0.46]), PackedFloat32Array([0.022, 0.016]), "wood", 5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _parasol:459")
	gem(ce + up * rad * 0.50, 0.026, 0.05, "metal_yellow", false, METAL)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _parasol:460")
	const GORES := 10
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _parasol:461")
	var tone := rr(0.88, 1.08)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _parasol:462")
	for s in GORES:
		var a0 := TAU * float(s) / float(GORES)
		var a1 := TAU * float(s + 1) / float(GORES)
		var d0 := b * Vector3(cos(a0), 0, sin(a0))
		var d1 := b * Vector3(cos(a1), 0, sin(a1))
		var dm := (d0 + d1).normalized()
		var tip := ce + up * rad * 0.40
		var m0 := ce + d0 * rad * 0.58 + up * rad * 0.29
		var m1 := ce + d1 * rad * 0.58 + up * rad * 0.29
		var e0 := ce + d0 * rad + up * 0.0
		var e1 := ce + d1 * rad + up * 0.0
		var em := ce + dm * rad * 0.90 + up * rad * 0.05                # the hem draws in between two ribs
		var nm := (dm * 0.55 + up).normalized()
		var own := "yolk" if patched and s == 3 else role
		var cc := col(own, 0.4, tone * (1.0 if posmod(s, 2) == 0 else 0.90))
		var dk := Color(cc.r * 0.8, cc.g * 0.8, cc.b * 0.8, 0.9)
		var mid := Vector2(ce.x, ce.z)
		tri(tip, m0, m1, nm, cc, cc, cc, Vector3.ZERO, STONE, mid, true)
		tri(m0, e0, em, nm, cc, dk, dk, Vector3.ZERO, STONE, mid, true)
		tri(m0, em, m1, nm, cc, dk, cc, Vector3.ZERO, STONE, mid, true)
		tri(m1, em, e1, nm, cc, dk, dk, Vector3.ZERO, STONE, mid, true)
		limb(PackedVector3Array([ce + up * rad * 0.36, m0 - up * 0.015, e0 - up * 0.01]), PackedFloat32Array([0.007, 0.007, 0.006]), "wood", 3)
		plank(o + up * h * 0.72, m0 - up * 0.02, 0.010, 0.008, "wood")


func _f_forty_parasols() -> void:
	var zzt := Time.get_ticks_usec()
	const SHADES: Array[String] = ["awning_red", "yolk", "ropeblue", "plum", "awning_white"]
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_forty_parasols:489")
	patch(0.0, -0.6, 6.4, 5.4, "moss", 0.02, 1.15, 22)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_forty_parasols:490")
	stream(1100)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_forty_parasols:491")
	var made := 0
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_forty_parasols:492")
	for ring in 3:
		var n0: int = [8, 14, 18][ring]
		var d: float = [1.75, 3.2, 4.8][ring]
		for k in n0:
			if made >= 40:
				break
			var a := PI * 0.5 + (0.42 + (TAU - 0.84) * (float(k) + 0.5) / float(n0))           # the gap lies towards the road
			var q := d * rr(0.92, 1.08)
			var o := on(cos(a) * q, sin(a) * q * 0.92 - 0.6)
			var role := SHADES[posmod(made * 3 + ring + int(r() * 2.0), SHADES.size())]
			made += 1
			if made in [6, 17, 25, 38]:                                # blown over, on its rim
				_parasol(o + Vector3(0, 0.52, 0), 0.75, 0.66, role, Vector3(cos(a) * 2.4, -0.9, sin(a) * 2.4))
				continue
			var h := lerpf(0.85, 1.55, r()) + 0.12 * float(ring)
			_parasol(o, h, rr(0.52, 0.74), role, Vector3(rr(-0.16, 0.16), 0, rr(-0.16, 0.16)), posmod(made, 7) == 1)
			if h > 1.2:
				_solid(o + Vector3(0, 0.6, 0), Vector3(0.12, 1.2, 0.12))
	# The stone, with an open umbrella cut in it.
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_forty_parasols:511")
	stream(1200)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_forty_parasols:512")
	var st := on(0.0, -0.6)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_forty_parasols:513")
	mass(st + Vector3(0, 0.24, 0), Vector3(0.40, 0.42, 0.17), "cloudstone", 0.14, 2.4, 0.0, 0.95, STONE, -0.8, "moss", 0.8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_forty_parasols:514")
	_solid(st + Vector3(0, 0.3, 0), Vector3(0.7, 0.6, 0.3))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_forty_parasols:515")
	var face := st + Vector3(0, 0.33, 0.165)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_forty_parasols:516")
	for k in 6:
		var a0 := PI * float(k) / 6.0
		var a1 := PI * float(k + 1) / 6.0
		plank(face + Vector3(cos(a0) * 0.19, sin(a0) * 0.12, 0), face + Vector3(cos(a1) * 0.19, sin(a1) * 0.12, 0), 0.02, 0.02, "white", Vector3.BACK, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_forty_parasols:520")
	plank(face + Vector3(-0.19, 0, 0), face + Vector3(0.19, 0, 0), 0.02, 0.02, "white", Vector3.BACK, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_forty_parasols:521")
	plank(face, face - Vector3(0, 0.17, 0), 0.02, 0.02, "white", Vector3.BACK, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_forty_parasols:522")
	plank(face - Vector3(0, 0.17, 0), face + Vector3(0.05, -0.17, 0), 0.02, 0.02, "white", Vector3.BACK, STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_forty_parasols:523")
	stream(1300)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_forty_parasols:524")
	for k in 22:                                       # camellias, fallen whole
		var a := r() * TAU
		var q := sqrt(r()) * 5.6
		var o := on(cos(a) * q, sin(a) * q * 0.9 - 0.6, 0.05)
		for p in 6:
			var b := TAU * float(p) / 6.0
			leaf(o, Vector3(cos(b), 0.55, sin(b)), 0.085, 0.07, Vector3.UP, col("camellia", 0.1, 0.8), col("camellia", 0.1, 1.15), 0.0)
		gem(o + Vector3(0, 0.03, 0), 0.02, 0.02, "yolk", false)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_forty_parasols:532")
	for q: Array in [[-6.0, -2.2, 1.2], [5.9, 0.6, 1.3], [4.4, -4.6, 1.5], [-3.6, -5.3, 1.4], [-5.6, 2.2, 1.0]]:
		_fern(on(float(q[0]), float(q[1])), float(q[2]))


# ------------------------------------------------------------------ the wheel that ran away

## An olive: a short trunk wrung like a cloth, splitting low, silver leaves in loose heads with sky between them.
func _olive(o: Vector3, k: float, heads := 4, girth := 0.17) -> void:
	var zzt := Time.get_ticks_usec()
	var turn := r() * TAU
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _olive:541")
	var fork := o + Vector3(cos(turn) * 0.28 * k, 1.15 * k, sin(turn) * 0.28 * k)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _olive:542")
	for s in 3:                                       # strands, wound about each other
		var pts := PackedVector3Array()
		var rad := PackedFloat32Array()
		for i in 6:
			var t := float(i) / 5.0
			var a := turn + TAU * float(s) / 3.0 + t * 2.3
			var q := girth * k * lerpf(0.95, 0.55, t)
			pts.append(o.lerp(fork, t) + Vector3(cos(a) * q, -0.12 if i == 0 else 0.0, sin(a) * q))
			rad.append(girth * k * lerpf(0.95, 0.55, t))
		limb(pts, rad, "olivebark", 7, 0.25)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _olive:552")
	for h in heads:
		var a := turn + TAU * (float(h) + rr(-0.15, 0.15)) / float(heads)
		var ce := fork + Vector3(cos(a) * rr(0.6, 0.85) * k, rr(0.65, 1.15) * k, sin(a) * rr(0.6, 0.85) * k)
		bough(fork, ce, girth * 0.52 * k, 0.03 * k, "olivebark", 5, 0.08, 3)
		crown(ce, Vector3(0.62, 0.42, 0.62) * k, "oliveleaf", 26.0 / k, 0.20 * k, 0.05, 0.26, 0.35, 1.4)


func _f_runaway_wheel() -> void:
	var zzt := Time.get_ticks_usec()
	const TURN := -0.75                                # the hill lies back and to the right, the house to the left: wheel, gap and door are all seen from the road
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_runaway_wheel:561")
	const RISE := 0.82
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_runaway_wheel:562")
	const RUN := 2.35
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_runaway_wheel:563")
	const W := 7.4
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_runaway_wheel:564")
	const GAP := 0.85
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_runaway_wheel:565")
	const HILL := Vector3(-3.0, 0.0, 5.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_runaway_wheel:566")
	_put(HILL, TURN, func() -> void:
		stream(1100)
		for k in 5:
			var z0 := -1.7 - RUN * float(k)
			var h := RISE * float(k + 1)
			var w := W - 0.35 * float(k)
			for s: float in [-1.0, 1.0]:
				var x0 := GAP if s > 0.0 else -w
				var x1 := w - 1.6 if s > 0.0 else -GAP
				var mid := (x0 + x1) * 0.5
				var wide := x1 - x0
				# The earth behind the wall: its top, its two ends.
				var steps := 5
				var lawn := col("terraceturf", r(), 1.2)
				for i in steps:
					var xa := lerpf(x0, x1, float(i) / float(steps))
					var xb := lerpf(x0, x1, float(i + 1) / float(steps))
					var zb := z0 - RUN
					var cc := lawn * rr(0.97, 1.03)
					quad(under(xa, z0, h), under(xb, z0, h), under(xb, zb, h), under(xa, zb, h), Vector3.UP, cc, cc, STONE)
				for x: float in [x0, x1]:
					var e := col("redearth", r(), 0.95)
					var nm := Vector3(-1.0 if x == x0 else 1.0, 0, 0)
					quad(under(x, z0, -0.4), under(x, z0 - RUN, -0.4), under(x, z0 - RUN, h), under(x, z0, h), nm, e, e, STONE)
				# The outer end is walled like the front, from the ground up.
				var xe := w - 1.6 if s > 0.0 else -w
				var rows := int((h + 0.3) / 0.215)
				for row in rows:
					for c5 in 5:
						_hewn(under(xe - 0.05 * s, z0 - RUN * (float(c5) + 0.5 + rr(-0.1, 0.1)) / 5.0, h - 0.10 - 0.215 * float(row)), Vector3(0.14, 0.115, RUN * 0.105), 0.0, "drystone")
				if k == 4:
					var e2 := col("redearth", r(), 0.9)
					quad(under(x0, z0 - RUN, -0.4), under(x1, z0 - RUN, -0.4), under(x1, z0 - RUN, h), under(x0, z0 - RUN, h), Vector3(0, 0, -1), e2, e2, STONE)
				# Dry stones, course on course, from the terrace below up to this one; ragged at the gap.
				for row in 4:
					var x := x0
					while x < x1 - 0.08:
						var l := minf(rr(0.34, 0.62), x1 - x)
						var torn := absf(x + l * 0.5) < GAP + 0.42 and row == 3
						if not torn:
							_hewn(under(x + l * 0.5, z0 + 0.06 + rr(-0.03, 0.03), h - RISE + 0.11 + 0.215 * float(row)), Vector3(l * 0.5, 0.115, 0.17), rr(-0.05, 0.05), "drystone", 0.0)
						x += l
				# What stands on the ground there; and walls for whoever climbs.
				_solid(under(mid, z0 - RUN * 0.5, h * 0.5), Vector3(wide, h, RUN))
			# The rut between them, bare red, and the stones where they fell.
			var ru := col("redearth", 0.5, 0.9)
			for i in 3:
				var za := z0 - RUN * float(i) / 3.0
				var zb2 := z0 - RUN * float(i + 1) / 3.0
				var ha := RISE * (float(k) + 0.15 + float(i) / 3.0)
				var hb := RISE * (float(k) + 0.15 + float(i + 1) / 3.0)
				quad(under(-GAP, za, ha), under(GAP, za, ha), under(GAP, zb2, hb), under(-GAP, zb2, hb), Vector3(0, 1, 0.35).normalized(), ru, ru, STONE)
			_solid(under(0, z0 - RUN * 0.5, RISE * (float(k) + 0.6) * 0.5), Vector3(GAP * 2.0, RISE * (float(k) + 0.6), RUN))
			for i in 6:
				var q := Vector3(rr(0.14, 0.26), rr(0.08, 0.13), rr(0.12, 0.18))
				_hewn(under(rr(-1.0, 1.0), z0 + rr(0.35, 1.1), RISE * float(k) + (0.10 if k == 0 else 0.02) + q.y * 0.6), q, r() * PI, "drystone", 0.0)
		stream(1200)
		for q: Array in [[-3.6, 0, 1.25], [4.3, 1, 1.15], [-5.3, 2, 1.1], [3.0, 3, 1.2], [-2.7, 4, 1.35], [3.2, 4, 1.0]]:
			var lv := int(q[1])
			_olive(under(float(q[0]), -1.7 - RUN * (float(lv) + 0.6), RISE * float(lv + 1)), float(q[2]))
		# The wheel, on edge across the slope, dressed in rays, its eye square.
		stream(1300)
		_wheel(under(0.0, 0.55, 1.02), 1.07, 0.21)
		for s: float in [-1.0, 1.0]:
			_stone(under(s * 0.30, 0.62 + 0.62 * s, 0.05), Vector3(0.22, 0.13, 0.18), 0.0, false, "drystone")
		_solid(under(0.0, 0.55, 1.0), Vector3(0.48, 2.1, 2.0))
		_house_white(1.72))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_runaway_wheel:633")
	stream(1400)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_runaway_wheel:634")
	for q: Vector2 in [Vector2(2.6, 9.6), Vector2(-7.6, 5.6), Vector2(-5.2, 1.4), Vector2(-2.4, 10.6)]:
		tufts(q.x, q.y, 0.7, 16, 0.32, 0.03, "terraceturf", "terraceturf")
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_runaway_wheel:636")
	beast("cat", HILL + Vector3(0.0, 0.0, 0.55).rotated(Vector3.UP, TURN) + Vector3(0, gy(HILL.x, HILL.z) + 2.09, 0), 0.8, "sit")


## A millstone on edge: its flat faces look along x.
func _wheel(ce: Vector3, rad: float, half: float) -> void:
	var zzt := Time.get_ticks_usec()
	const N0 := 32
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _wheel:642")
	for s in N0:
		var a0 := TAU * float(s) / float(N0)
		var a1 := TAU * float(s + 1) / float(N0)
		var d0 := Vector3(0, cos(a0), sin(a0))
		var d1 := Vector3(0, cos(a1), sin(a1))
		var dm := (d0 + d1).normalized()
		var x := Vector3(half, 0, 0)
		var rough := rr(0.985, 1.0)
		var cc := col("millstone", r(), 0.95 + 0.10 * dm.y)
		quad(ce - x + d0 * rad * rough, ce + x + d0 * rad * rough, ce + x + d1 * rad * rough, ce - x + d1 * rad * rough, dm, cc, cc, STONE)
		for f: float in [-1.0, 1.0]:
			var nx := Vector3(f, 0, 0)
			var o := ce + x * f
			var c1 := col("millstone", r(), 1.02)
			quad(o + d0 * rad * 0.94, o + d1 * rad * 0.94, o + d1 * rad * 0.30, o + d0 * rad * 0.30, nx, c1, c1, STONE)
			quad(o + d0 * rad * rough, o + d1 * rad * rough, o + d1 * rad * 0.94, o + d0 * rad * 0.94, nx, cc, c1, STONE)
			quad(o + d0 * rad * 0.30, o + d1 * rad * 0.30, o - nx * 0.10 + d1 * rad * 0.18, o - nx * 0.10 + d0 * rad * 0.18, nx, cc, cc, STONE)
			tri(o - nx * 0.10 + d0 * rad * 0.18, o - nx * 0.10 + d1 * rad * 0.18, o - nx * 0.10, nx, col("ink", 0.5), col("ink", 0.5), col("ink", 0.5), Vector3.ZERO, STONE, Vector2(o.x, o.z))
			if posmod(s, 2) == 0:                             # the furrows it ground with
				var p0 := o + nx * 0.006 + d0 * rad * 0.34
				var p1 := o + nx * 0.006 + (d0 + (d1 - d0) * 1.6).normalized() * rad * 0.92
				plank(p0, p1, 0.035, 0.012, "millfurrow", nx, STONE)


## A small white house whose blue door stands at (0, z0) and looks up the hill.
func _house_white(z0: float) -> void:
	var zzt := Time.get_ticks_usec()
	const W := 1.9
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:669")
	const D := 3.0
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:670")
	const H := 2.35
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:671")
	var o := under(0.0, z0 + D * 0.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:672")
	var low := minf(under(-W, z0).y, under(W, z0 + D).y) - 0.3
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:673")
	var ce := Vector3(0, (o.y + H + low) * 0.5, z0 + D * 0.5)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:674")
	box(ce, Vector3(W * 2.0, o.y + H - low, D), Basis.IDENTITY, "whitewash", STONE, 1.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:675")
	_solid(ce, Vector3(W * 2.0, o.y + H - low, D))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:676")
	var y := o.y
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:677")
	box(Vector3(0, y + 0.95, z0 - 0.015), Vector3(0.92, 1.90, 0.05), Basis.IDENTITY, "door_blue", WOOD, 0.85)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:678")
	for k in 4:
		box(Vector3(-0.33 + 0.22 * float(k), y + 0.95, z0 - 0.045), Vector3(0.20, 1.82, 0.02), Basis.IDENTITY, "door_blue", WOOD, 0.95)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:680")
	gem(Vector3(0.32, y + 1.0, z0 - 0.09), 0.035, 0.035, "metal_yellow", false, METAL)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:681")
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * 0.54, y + 0.99, z0 - 0.02), Vector3(0.14, 1.98, 0.08), Basis.IDENTITY, "drystone", STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:683")
	box(Vector3(0, y + 2.02, z0 - 0.02), Vector3(1.30, 0.16, 0.08), Basis.IDENTITY, "drystone", STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:684")
	box(under(0, z0 - 0.22, 0.06), Vector3(1.10, 0.12, 0.34), Basis.IDENTITY, "drystone", STONE)
	# On the road's side: two small windows with shutters, a bench, a pot of red flowers.
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:686")
	var zf := z0 + D
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:687")
	for s: float in [-1.0, 1.0]:
		var x := s * 0.95
		box(Vector3(x, y + 1.35, zf + 0.01), Vector3(0.52, 0.66, 0.04), Basis.IDENTITY, "door_dark", WOOD, 0.6)
		for w: float in [-1.0, 1.0]:
			box(Vector3(x + w * 0.40, y + 1.35, zf + 0.035), Vector3(0.27, 0.68, 0.035), Basis.IDENTITY, "door_blue", WOOD, 0.9)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:692")
	plank(Vector3(-0.7, y + 0.42, zf + 0.30), Vector3(0.7, y + 0.42, zf + 0.30), 0.34, 0.06, "driftwood")
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:693")
	for x: float in [-0.55, 0.55]:
		_hewn(Vector3(x, y + 0.18, zf + 0.30), Vector3(0.12, 0.22, 0.15), 0.0, "drystone", 0.0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:695")
	var pot := Vector3(1.45, y, zf + 0.32)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:696")
	turned(pot, PackedVector2Array([Vector2(0.0, 0.14), Vector2(0.30, 0.20), Vector2(0.34, 0.22)]), 12, "claypot", STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:697")
	for k in 16:
		var a := TAU * float(k) / 16.0
		var tip := pot + Vector3(cos(a) * rr(0.08, 0.24), rr(0.48, 0.68), sin(a) * rr(0.08, 0.24))
		leaf(pot + Vector3(0, 0.34, 0), tip - pot - Vector3(0, 0.34, 0), 0.30, 0.09, Vector3.UP, col("bean", r(), 0.8), col("bean", r()), 0.3)
		gem(tip, 0.045, 0.035, "camellia", false)
	# The roof: rows of round tiles to either side of a ridge that runs with the hill.
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:703")
	var ridge := y + H + 0.72
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:704")
	for s: float in [-1.0, 1.0]:
		var ea := Vector3(s * (W + 0.22), y + H - 0.02, 0)
		var ri := Vector3(0, ridge, 0)
		var nm := Vector3(s * 0.72, W + 0.22, 0).normalized()
		var base := col("rooftile", 0.5, 0.6)
		quad(Vector3(ea.x, ea.y, z0 - 0.2), Vector3(ea.x, ea.y, zf + 0.2), Vector3(0, ri.y, zf + 0.2), Vector3(0, ri.y, z0 - 0.2), nm, base, base, STONE, true)
		for k in 14:
			var z := z0 - 0.12 + (D + 0.24) * float(k) / 13.0
			var pts := PackedVector3Array()
			var rad := PackedFloat32Array()
			for i in 6:
				pts.append(Vector3(ea.x, ea.y, z).lerp(Vector3(0, ri.y, z), float(i) / 5.0) + nm * 0.02)
				rad.append(0.105 if posmod(i, 2) == 0 else 0.092)
			limb(pts, rad, "rooftile", 6, 0.06)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:718")
	limb(PackedVector3Array([Vector3(0, ridge + 0.03, z0 - 0.24), Vector3(0, ridge + 0.03, zf + 0.24)]), PackedFloat32Array([0.13, 0.13]), "rooftile", 8)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _house_white:719")
	for z: float in [z0, zf]:                                  # the gables
		var g := col("whitewash", 0.4, 0.98)
		tri(Vector3(-W, y + H, z), Vector3(W, y + H, z), Vector3(0, ridge - 0.02, z), Vector3(0, 0, -1.0 if z == z0 else 1.0), g, g, g, Vector3.ZERO, STONE, Vector2(0, z))


# ------------------------------------------------------------------ the tax collector's shade

func _f_noon_awning() -> void:
	# The ring that nine villages wore into the ground, walking the shade round.
	var zzt := Time.get_ticks_usec()
	var worn := PackedVector2Array()
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:729")
	for k in 41:
		var a := TAU * float(k) / 40.0
		worn.append(Vector2(cos(a) * 4.3, sin(a) * 4.05))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:732")
	_strip(worn, 1.7, "redearth", 1.25)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:733")
	stream(1100)
	# The tree: hollow, wrung like a cloth, as wide as a cart.
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:735")
	var foot := on(0, 0)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:736")
	for s in 9:
		var pts := PackedVector3Array()
		var rad := PackedFloat32Array()
		for i in 8:
			var t := float(i) / 7.0
			var a := TAU * float(s) / 9.0 + t * 1.5
			var q := lerpf(1.02, 0.52, pow(t, 0.6)) + 0.10 * sin(t * 9.0 + float(s))
			pts.append(foot + Vector3(cos(a) * q, -0.25 if i == 0 else 2.6 * t, sin(a) * q))
			rad.append(lerpf(0.36, 0.22, t) * (1.25 if i == 0 else 1.0) * rr(0.85, 1.15))
		limb(pts, rad, "olivebark", 7, 0.35)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:746")
	mass(foot + Vector3(0, 1.1, 0), Vector3(0.72, 1.5, 0.72), "ink", 0.1, 0.9, 0.0, 0.5, WOOD)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:747")
	_solid(foot + Vector3(0, 1.5, 0), Vector3(2.0, 3.0, 2.0))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:748")
	stream(1200)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:749")
	for h in 9:
		var a := TAU * (float(h) + rr(-0.2, 0.2)) / 9.0
		var d := 2.1 if h < 6 else 0.9
		var ce := foot + Vector3(cos(a) * d * rr(0.9, 1.15), rr(3.5, 4.3) + (0.8 if h >= 6 else 0.0), sin(a) * d * rr(0.9, 1.15))
		bough(foot + Vector3(cos(a) * 0.4, 2.45, sin(a) * 0.4), ce, 0.20, 0.05, "olivebark", 6, 0.10, 4)
		crown(ce, Vector3(1.12, 0.62, 1.12), "oliveleaf", 13.0, 0.26, 0.05, 0.27, 0.35, 1.4)
	# The bench round it, limewashed every year.
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:756")
	stream(1300)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:757")
	const BR := 1.72
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:758")
	for k in 20:
		var a := TAU * (float(k) + 0.5) / 20.0
		if absf(wrapf(a - PI * 1.5, -PI, PI)) < 0.2:
			continue
		var b := Basis(Vector3.UP, -a + PI * 0.5)
		var o := on(cos(a) * BR, sin(a) * BR)
		box(o + Vector3(0, 0.19, 0), Vector3(0.56, 0.48, 0.44), b, "whitewash", STONE, 0.95)
		box(o + Vector3(0, 0.455, 0), Vector3(0.60, 0.07, 0.54), b, "whitewash", STONE, 1.04)
		_solid(o + Vector3(0, 0.24, 0), Vector3(0.6, 0.48, 0.5), -a + PI * 0.5)
	# The pillow, its card; a striped blanket.
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:768")
	var pl := on(-0.78, 1.55, 0.58)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:769")
	mass(pl, Vector3(0.27, 0.10, 0.18), "ropeblue", 0.12, 1.1, 0.0, 0.95, CLOTH)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:770")
	box(pl + Vector3(0.05, 0.115, 0.03), Vector3(0.12, 0.008, 0.08), Basis(Vector3.UP, 0.3), "white", STONE)
	# The awning, where it was last set down: canvas on four long poles, two men to a pole.
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:772")
	stream(1400)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:773")
	var cx := 3.7
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:774")
	var cz := -0.9
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:775")
	var tops: Array[Vector3] = []
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:776")
	for q: Vector2 in [Vector2(-2.5, -2.4), Vector2(2.5, -2.4), Vector2(2.5, 2.4), Vector2(-2.5, 2.4)]:
		var f := on(cx + q.x, cz + q.y)
		var h := 5.5 if q.y < 0.0 else 4.7
		var top := f + Vector3(-q.x * 0.03, h, -q.y * 0.03)
		limb(PackedVector3Array([f - Vector3(0, 0.05, 0), f.lerp(top, 0.5) + Vector3(0.03, 0, 0), top + Vector3(0, 0.3, 0)]), PackedFloat32Array([0.06, 0.055, 0.04]), "driftwood", 7)
		gem(top + Vector3(0, 0.34, 0), 0.06, 0.07, "awning_red", false)
		_solid(f + Vector3(0, 1.5, 0), Vector3(0.15, 3.0, 0.15))
		for g0: float in [1.05, 1.45]:                       # the grips, worn dark
			turned(f + Vector3(0, g0, 0), PackedVector2Array([Vector2(0.0, 0.068), Vector2(0.16, 0.068)]), 8, "ropered", CLOTH, 0.8, 1.0, false)
		tops.append(top)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:786")
	const NN := 10
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:787")
	for j in NN:
		for i in NN:
			var p4: Array[Vector3] = []
			for q: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var u := float(q.x) / float(NN)
				var w := float(q.y) / float(NN)
				var edge := 0.16 * (4.0 * u * (1.0 - u)) * (1.0 if w < 0.5 else -1.0) * absf(w - 0.5) * 2.0      # its sides draw in between the poles
				var pt := tops[0].lerp(tops[1], u).lerp(tops[3].lerp(tops[2], u), w)
				p4.append(pt + Vector3(0, -0.62 * sin(PI * u) * sin(PI * w), edge))
			var nm := (p4[1] - p4[0]).cross(p4[3] - p4[0]).normalized()
			if nm.y < 0.0:
				nm = -nm
			var cc := col("awning_white", 0.4 if posmod(i, 5) != 2 else 0.9, 1.0 if posmod(i, 5) != 2 else 0.92)
			var mid := Vector2(cx, cz)
			tri(p4[0], p4[1], p4[2], nm, cc, cc, cc, Vector3(0.06, 0.06, 0.06), CLOTH, mid, true)
			tri(p4[0], p4[2], p4[3], nm, cc, cc, cc, Vector3(0.06, 0.06, 0.06), CLOTH, mid, true)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:803")
	for k in 9:                                       # nine villages' sandals
		var o := on(1.55 + 0.36 * float(k), 3.15 + rr(-0.05, 0.05), 0.03)
		for s: float in [-0.055, 0.055]:
			box(o + Vector3(s, 0, rr(-0.03, 0.03)), Vector3(0.085, 0.03, 0.25), Basis(Vector3.UP, rr(-0.15, 0.15)), "leather", WOOD, 1.1)
			plank(o + Vector3(s - 0.04, 0.02, -0.05), o + Vector3(s + 0.04, 0.045, -0.05), 0.03, 0.012, ["ropered", "ropeblue", "yolk"][posmod(k, 3)])
	# The desk with its ledger.
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:809")
	stream(1500)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:810")
	var dk := on(2.5, 0.75)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:811")
	for s: float in [-1.0, 1.0]:
		plank(dk + Vector3(s * 0.42, 0, -0.24), dk + Vector3(s * 0.42, 0.74, 0.22), 0.05, 0.04, "wood")
		plank(dk + Vector3(s * 0.42, 0, 0.24), dk + Vector3(s * 0.42, 0.74, -0.22), 0.05, 0.04, "wood")
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:814")
	box(dk + Vector3(0, 0.77, 0), Vector3(1.05, 0.045, 0.62), Basis.IDENTITY, "plank", WOOD, 1.15)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:815")
	for s: float in [-1.0, 1.0]:
		box(dk + Vector3(s * 0.165, 0.82, 0.0), Vector3(0.32, 0.045, 0.42), Basis(Vector3.BACK, s * 0.07), "white", STONE, 0.93)
		for ln in 8:
			box(dk + Vector3(s * 0.165 - 0.02, 0.848 + 0.0, -0.16 + 0.042 * float(ln)), Vector3(rr(0.14, 0.25), 0.006, 0.012), Basis(Vector3.BACK, s * 0.07), "ink", STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:819")
	turned(dk + Vector3(0.42, 0.79, -0.14), PackedVector2Array([Vector2(0.0, 0.045), Vector2(0.05, 0.05), Vector2(0.07, 0.03)]), 8, "ink", GLASS)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:820")
	leaf(dk + Vector3(0.42, 0.85, -0.14), Vector3(0.35, 1.0, 0.1), 0.26, 0.05, Vector3.BACK, col("white", r(), 0.9), col("white", r()), 0.1)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:821")
	_solid(dk + Vector3(0, 0.4, 0), Vector3(1.05, 0.8, 0.62))
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:822")
	turned(on(1.4, 1.95), PackedVector2Array([Vector2(0.0, 0.10), Vector2(0.16, 0.16), Vector2(0.30, 0.13), Vector2(0.36, 0.06), Vector2(0.44, 0.07)]), 12, "claypot", STONE)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:823")
	stream(1600)
	zzt = LoadTrace.zz(zzt, "scenic_forms_c.gd _f_noon_awning:824")
	for q: Vector2 in [Vector2(-5.4, 1.8), Vector2(-4.4, -3.6), Vector2(0.4, -5.6), Vector2(-2.2, 5.4)]:
		tufts(q.x, q.y, 0.8, 18, 0.32, 0.03, "terraceturf", "terraceturf")
