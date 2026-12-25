extends "res://world/wild/beasts/beast_rock.gd"
## Where they live and eat: the wolves' den, the lair, the bone pit. Each has four plans, and a seed falls to one of them: another
## thing to live under, not the same one turned about. What the card and the hours need is the same in all (hooks, ways, rests).

static var _lamp := Color.WHITE              # a flame's light, from the palette file (BeastPlaces.groups)

const PLANS := {"wolf_den": ["root", "earths", "deadfall", "rocks"], "monster_lair": ["slab", "cave", "thicket", "tree"], "bone_pit": ["gully", "cliff", "tree", "dugout"],
	"fossil_bed": ["terrace", "corner", "butte", "two_hills"], "termite_cathedral": ["spire", "twins", "blades"], "mammoth_graveyard": ["round", "file", "bank", "mere"]}      # theme-lint: ok (ids of data/surfacing/bodies/cr.json)


## What visitors did here in the last days, each at its own thing: `dig` a hole with its heap and the spade left in it, `pray`
## a ring of candles with flowers laid in it, `read` a sheet with the rubbing of the marks and the chalk that made it.
func _done(dig: Vector3, pray: Vector3, sheet: Vector3, face: float, lean := 0.0) -> void:
	var zzt := Time.get_ticks_usec()
	if bool(state.get("looted", false)):
		patch(dig.x, dig.z, 0.75, 0.6, "hollow", 0.045, 2, 14, 0.25, 1.0, "soil")
		for i in 9:
			var a := TAU * float(i) / 9.0 + r() * 0.4
			mass(on(dig.x + cos(a) * rr(0.8, 1.0), dig.z + sin(a) * rr(0.65, 0.85), 0.06), Vector3(rr(0.18, 0.34), rr(0.10, 0.20), rr(0.16, 0.30)), "soil", 0.45, 1.0, 0.0, 0.9, STONE)
		var o := on(dig.x + 0.85, dig.z - 0.55, 0.12)
		limb(PackedVector3Array([o, o + Vector3(0.12, 1.15, -0.18)]), PackedFloat32Array([0.022, 0.02]), "wood", 5)
		box(o + Vector3(-0.01, 0.08, 0.01), Vector3(0.17, 0.26, 0.02), "iron", 0.3, 0.0, 0.15, 1.0, STONE)      # theme-lint: ok (a group of the palette file)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _done:22")
	if bool(state.get("tended", false)):
		for i in 6:
			var a := TAU * float(i) / 6.0
			var q := on(pray.x + cos(a) * 0.42, pray.z + sin(a) * 0.34)
			var h := rr(0.10, 0.24)
			limb(PackedVector3Array([q, q + Vector3(0, h, 0)]), PackedFloat32Array([0.035, 0.03]), "candle", 6)
			light(q + Vector3(0, h + 0.05, 0), 0.025)
		for i in 7:
			var a := r() * TAU
			var q := on(pray.x + rr(-0.2, 0.2), pray.z + rr(-0.16, 0.16), 0.05)
			for k in 4:
				leaf(q, Vector3(cos(a + float(k) * 1.57), 0.35, sin(a + float(k) * 1.57)), 0.08, 0.07, Vector3.UP, col("ribbon", r(), 0.9), col("ribbon", r(), 1.2), 0.0)
		lamps.append({"at": pray + Vector3(0, 0.5, 0), "color": _lamp, "range": 5.0, "energy": 1.0})
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _done:35")
	if bool(state.get("read", false)):
		var out := Vector3(sin(face), 0.0, cos(face))
		if face == 0.0:                                        # on a table: it lies
			box(sheet, Vector3(0.46, 0.012, 0.34), "linen", 0.25, 0.0, 0.0, 1.15)
			for k in 4:
				box(sheet + Vector3(0.0, 0.012, -0.11 + 0.07 * float(k)), Vector3(0.32 - 0.05 * float(posmod(k, 2)), 0.006, 0.018), "char", 0.25)
		else:                                                  # against the bone: it hangs
			var hang := Basis(Vector3.UP, face) * Basis(Vector3.RIGHT, lean)
			box(sheet + hang.z * 0.02, Vector3(0.66, 0.86, 0.012), "linen", face, 0.0, lean, 1.15)
			for k in 5:
				box(sheet + hang.z * 0.032 + hang.y * (0.28 - 0.14 * float(k)), Vector3(0.30 - 0.07 * float(posmod(k, 2)), 0.07, 0.008), "char", face, 0.0, lean)
		mass(on(sheet.x + out.x * 0.5, sheet.z + 0.35, 0.03 if face != 0.0 else sheet.y - gy(sheet.x, sheet.z)), Vector3(0.05, 0.03, 0.03), "candle", 0.1, 1.2, 0.0, 1.0, STONE)


# ------------------------------------------------------------------ the wolf den

## What the wolves have dug under: an oak the wind threw, a bank with three holes in it, a storm's deadfall, or a cleft in the rocks. The
## yard before it is trodden to dust by young ones, with what they gnaw; three trails go out from it.
func _wolf_den() -> void:
	var zzt := Time.get_ticks_usec()
	var s := 1.0 if posmod(sd, 2) == 0 else -1.0
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _wolf_den:55")
	match _plan(4):
		0: _den_root(s)
		1: _den_earths(s)
		2: _den_deadfall(s)
		_: _den_rocks(s)


## An old oak the wind threw: its root plate stands on edge like a wall, and under it, where the roots tore the bank open, is the den.
func _den_root(s: float) -> void:
	var zzt := Time.get_ticks_usec()
	var hw := rr(3.9, 5.4)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:65")
	var ox := rr(-1.5, 1.5)                              # it lies more to one hand, and has a tail of earth there
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:66")
	var tail := rr(-0.3, 0.45)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:67")
	var high := rr(1.6, 2.5)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:68")
	var cz := -4.6
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:69")
	var gap := 0.62                                     # half the width of the way in
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:70")
	var end_z := cz + 1.1
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:71")
	var h := func(x: float, z: float) -> float:
		var q := Vector2((x - ox) / (hw * (1.0 + tail * signf(x - ox) * signf(ox + 0.01))), (z - cz) / (3.3 if z < cz else 2.9))
		var d := q.length()
		if d >= 1.0:
			return 0.0
		var y := high * pow(1.0 - d * d, 0.75) * (1.0 + 0.16 * sin(x * 1.7 + float(posmod(sd, 7))) * cos(z * 1.3))
		if z > end_z:                                      # the trench the way in runs through
			var k := smoothstep(gap, gap + 0.55, absf(x))
			y *= k
		return y
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:81")
	bank(maxf(-7.9, ox - hw * 1.5 - 0.4), cz - 3.7, minf(7.9, ox + hw * 1.5 + 0.4), cz + 3.4, 0.42 if lod == NEAR else 0.9, h, _top(), "soil", 0.80)
	# before the hill's own front, which would hide it; earth and turf lie over it
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:83")
	var front := end_z + 0.90
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:84")
	mouth(on(0, front, 0.0), 0.0, 1.40, 1.02, "soil", 0.16, 0.34)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:85")
	mass(on(0, front - 0.42, 1.22), Vector3(1.15, 0.34, 0.52), "soil", 0.30, 0.95, 0.0, 0.85, STONE, -0.8, _top(), 0.70)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:86")
	_solid(on(0, front - 0.50, 0.55), Vector3(1.5, 1.1, 0.5))
	# the root plate, over and behind the mouth, and the trunk going away from it
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:88")
	var pc := on(0.0, end_z - 0.75, 1.75)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:89")
	mass(pc + Vector3(0, 0.15, -0.1), Vector3(2.05, 1.75, 0.42), "soil", 0.42, 0.92, 0.0, 0.75, STONE)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:90")
	_solid(pc + Vector3(0, 0.2, -0.1), Vector3(3.6, 2.6, 0.7))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:91")
	for i in 21:
		var a := TAU * float(i) / 21.0 + rr(-0.12, 0.12)
		var l := rr(1.6, 2.5)
		var down := sin(a) < -0.25
		var e := pc + Vector3(cos(a) * l, sin(a) * l * 0.95, rr(0.15, 0.75))
		if down:                                           # the lower ones come down round the mouth like a grate
			e = on(cos(a) * (1.0 + r() * 1.3), end_z + rr(0.05, 0.75), rr(-0.1, 0.05))
			if absf(e.x) < 0.75:
				e.x = 0.85 * (1.0 if e.x >= 0.0 else -1.0)
		var o := pc + Vector3(cos(a) * 0.45, sin(a) * 0.4, 0.15)
		limb(PackedVector3Array([o, o.lerp(e, 0.4) + Vector3(0, rr(-0.1, 0.2), 0.32), o.lerp(e, 0.78) + Vector3(rr(-0.2, 0.2), rr(-0.15, 0.15), rr(0.05, 0.3)), e]),
			PackedFloat32Array([rr(0.17, 0.26), 0.13, 0.075, 0.02]), "bark", 6, 0.25, 0.4)
		if not down and posmod(i, 2) == 0:                    # rootlets hang from it
			for k in 2:
				var q := o.lerp(e, rr(0.5, 0.95))
				curve(q, q + Vector3(rr(-0.15, 0.15), -rr(0.3, 0.8), rr(0.0, 0.2)), Vector3.ZERO, 0.02, 0.006, "bark", 3, 2)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:107")
	var dir := Vector3(s * rr(0.45, 0.85), 0, -1.0).normalized()
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:108")
	var trunk_pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:109")
	var trunk_r := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:110")
	var length := rr(8.5, 10.5)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:111")
	for i in 8:
		var t := float(i) / 7.0
		var q := pc + dir * length * t
		q.y = gy(q.x, q.z) + lerpf(1.95, 0.55, minf(t * 1.25, 1.0)) + 0.12 * sin(t * 5.0)
		trunk_pts.append(q)
		trunk_r.append(lerpf(0.72, 0.30, t))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:117")
	limb(trunk_pts, trunk_r, "bark", 10, 0.14, 1.5)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:118")
	for i in range(1, 7):
		var q := trunk_pts[i]
		_solid(Vector3(q.x, gy(q.x, q.z) + (q.y - gy(q.x, q.z) + trunk_r[i]) * 0.5, q.z), Vector3(1.2, q.y - gy(q.x, q.z) + trunk_r[i], 1.6), atan2(dir.x, dir.z))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:121")
	for i in 7:                                         # its boughs, bare and broken
		var q := along(trunk_pts, 0.5 + 0.075 * float(i))
		var a := r() * TAU
		var out := (dir.cross(Vector3.UP) * cos(a) + Vector3.UP * absf(sin(a)) * 0.9 + dir * 0.5).normalized()
		var tip := q + out * rr(1.4, 2.8)
		tip.y = maxf(tip.y, gy(tip.x, tip.z) + 0.1)
		var pts := curve(q, tip, Vector3(0, 0.2, 0), 0.17, 0.05, "dead", 6, 4, 0.2)
		for k in 2:
			var w := along(pts, rr(0.4, 0.9))
			curve(w, w + (out + Vector3(rr(-0.8, 0.8), rr(0.0, 0.7), rr(-0.8, 0.8))) * rr(0.4, 0.9), Vector3.ZERO, 0.05, 0.012, "dead", 4, 2)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:131")
	for i in 9:
		_fern(trunk_pts[1 + posmod(i, 5)] + Vector3(rr(-0.3, 0.3), 0.45, rr(-0.3, 0.3)) if i < 4 else on(rr(-4.6, 4.6), cz + rr(-3.4, 1.0), 0.0) + Vector3(0, maxf(float(h.call(0.0, 0.0)), 0.0), 0), rr(0.6, 1.0))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:133")
	var seats := snag(on(-s * rr(4.6, 5.6), rr(-9.6, -7.6)), rr(8.5, 11.0), Vector3(rr(-0.6, 0.6), 0, rr(-0.4, 0.6)))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_root:134")
	_wolf_yard(s, front, Vector3(2.4 * s, float(h.call(2.4 * s, cz + 0.4)), cz + 0.4), seats)


## Three holes in a long bank of turf, used since before the farms: one for the old ones, the others so that nobody is ever caught in it.
func _den_earths(s: float) -> void:
	var zzt := Time.get_ticks_usec()
	var hw := rr(5.0, 7.2)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_earths:140")
	var high := rr(1.4, 2.5)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_earths:141")
	var back := rr(2.3, 4.6)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_earths:142")
	var cz := -4.8
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_earths:143")
	var end_z := cz + 1.3
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_earths:144")
	var front := end_z + 0.90
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_earths:145")
	var o1 := s * rr(2.7, 3.2)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_earths:146")
	var o2 := -s * rr(3.0, 3.7)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_earths:147")
	var crest := rr(-0.35, 0.35) * hw
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_earths:148")
	var h := func(x: float, z: float) -> float:
		var d := Vector2(x / hw, (z - cz) / (back if z < cz else 3.0)).length()
		if d >= 1.0:
			return 0.0
		var y := high * pow(1.0 - d * d, 0.6) * (1.0 + 0.45 * cos((x - crest) * 0.6)) * (1.0 + 0.10 * sin(x * 1.9 + z))
		if z > end_z:
			y *= minf(smoothstep(0.62, 1.15, absf(x)), minf(smoothstep(0.50, 0.95, absf(x - o1)), smoothstep(0.50, 0.95, absf(x - o2))))
		return y if y > 0.04 else 0.0
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_earths:156")
	bank(-hw - 0.4, cz - back - 0.4, hw + 0.4, cz + 3.4, 0.45 if lod == NEAR else 0.95, h, _top(), "soil", 0.80)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_earths:157")
	hole(0.0, front, 1.40, 1.02)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_earths:158")
	hole(o1, front - 0.12, 0.95, 0.74)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_earths:159")
	hole(o2, front - 0.20, 1.05, 0.80)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_earths:160")
	for x: float in [0.0, o1, o2]:                        # what they threw out of it lies in a fan before it
		mass(on(x + rr(0.5, 0.8) * signf(x + 0.01), front + 0.7, 0.0), Vector3(rr(0.5, 0.8), rr(0.14, 0.24), rr(0.5, 0.8)), "soil", 0.4, 1.05, 0.0, 0.9, STONE, -0.4)
	# the thorn that grows on it, and a pine long dead
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_earths:163")
	var tx := s * rr(4.2, 5.4)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_earths:164")
	var seats := snag(on(tx, cz - 0.9, float(h.call(tx, cz - 0.9))), rr(7.5, 10.0), Vector3(-s * rr(0.4, 1.3), 0, 0.3), 0.36, 9)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_earths:165")
	for i in 3:
		var x := -s * (1.6 + 1.5 * float(i)) + rr(-0.4, 0.4)
		var z := cz - rr(0.6, 1.8)
		briar(on(x, z, float(h.call(x, z)) - 0.1), Vector3(rr(0.7, 1.1), rr(0.8, 1.4), rr(0.6, 0.9)))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_earths:169")
	for i in 7:
		var x := rr(-hw, hw) * 0.8
		mass(on(x, cz + rr(-1.8, 0.8), maxf(float(h.call(x, cz)), 0.0) * 0.9), Vector3(rr(0.25, 0.5), rr(0.2, 0.4), rr(0.25, 0.45)), "stone", 0.4, 0.95, 0.0, 0.9, STONE, -0.6, "moss", 0.6)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_earths:172")
	_wolf_yard(s, front, Vector3(crest * 0.6 + s * 1.5, float(h.call(crest * 0.6 + s * 1.5, cz)), cz), seats)


## A stand the storm laid down, one trunk on another: they go in under it where no man can follow. What it snapped still stands behind.
func _den_deadfall(s: float) -> void:
	var zzt := Time.get_ticks_usec()
	var cz := -5.0
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_deadfall:178")
	var end_z := cz + 1.5
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_deadfall:179")
	var front := end_z + 0.90
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_deadfall:180")
	var high := rr(0.9, 1.3)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_deadfall:181")
	var h := func(x: float, z: float) -> float:
		var d := Vector2(x / 3.3, (z - cz) / 2.9).length()
		if d >= 1.0:
			return 0.0
		var y := high * pow(1.0 - d * d, 0.7)
		return y * (smoothstep(0.62, 1.1, absf(x)) if z > end_z else 1.0)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_deadfall:187")
	bank(-3.7, cz - 3.2, 3.7, cz + 3.2, 0.45 if lod == NEAR else 0.95, h, _top(), "soil", 0.80)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_deadfall:188")
	hole(0.0, front, 1.40, 0.98, "bark")
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_deadfall:189")
	var up := rr(0.0, 0.9)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_deadfall:190")
	var wd := rr(0.70, 1.06)                             # some storms lay them close, some wide
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_deadfall:191")
	var sl := rr(-1.1, 0.9)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_deadfall:192")
	log_down(Vector3(-6.2 * s * wd, 0.55, -5.6 + sl), Vector3(5.6 * s * wd, 1.75 + up, -3.9), 0.56, 0.24)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_deadfall:193")
	log_down(Vector3(6.0 * s * wd, 0.5, -7.2 - sl), Vector3(-4.2 * s * wd, 2.3 + up, -4.2), 0.52, 0.22, 5)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_deadfall:194")
	log_down(Vector3(rr(-5.4, -2.0) * s, 0.45, rr(-13.0, -10.0)), Vector3(1.6 * s, 3.1 + up, -4.6), 0.50, 0.20, 5)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_deadfall:195")
	if r() < 0.65:
		log_down(Vector3(rr(2.2, 5.2) * s, 0.45, rr(-13.0, -10.5)), Vector3(-1.2 * s, 2.7 + up, -4.8), 0.46, 0.20, 5)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_deadfall:197")
	if r() < 0.6:
		log_down(Vector3(rr(-6.5, -5.0) * s, 0.4, -9.4), Vector3(4.6 * s, rr(1.0, 1.7), -8.4), 0.44, 0.22, 4)
	# its root ends, and the ones that did not lie down but broke
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_deadfall:200")
	for q: Vector3 in [Vector3(-6.2 * s * wd, 0.7, -5.6 + sl), Vector3(6.0 * s * wd, 0.6, -7.2 - sl)]:
		var c := on(q.x, q.z, q.y)
		mass(c, Vector3(0.34, 1.05, 1.0), "soil", 0.45, 0.92, 0.0, 0.8, STONE)
		_solid(c, Vector3(0.6, 1.7, 1.6))
		for i in 9:
			var a := TAU * float(i) / 9.0
			curve(c, c + Vector3(signf(q.x) * rr(0.1, 0.5), sin(a) * rr(1.1, 1.7), cos(a) * rr(1.1, 1.6)), Vector3(signf(q.x) * 0.2, 0, 0), 0.10, 0.015, "bark", 5, 3, 0.2)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_deadfall:207")
	var seats := snag(on(s * rr(2.6, 3.8), rr(-9.6, -8.4)), rr(8.0, 11.0), Vector3(rr(-0.8, 0.8), 0, 0.3), 0.40, 6)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_deadfall:208")
	for i in 2 + posmod(sd / 5, 2):
		snag(on(-s * rr(1.0, 5.6) + 2.4 * float(i) * s, rr(-13.0, -9.8)), rr(2.6, 6.0), Vector3(rr(-0.5, 0.5), 0, rr(-0.3, 0.3)), rr(0.30, 0.42), 3)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_deadfall:210")
	for i in 8:
		_fern(on(rr(-5.0, 5.0), cz + rr(-4.5, 1.4)), rr(0.6, 1.1))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_deadfall:212")
	_wolf_yard(s, front, Vector3(1.9 * s, float(h.call(1.9 * s, cz + 0.2)), cz + 0.2), seats)


## Rocks as high as a house with a cleft between them, worn smooth at the height of a wolf's shoulder; one keeps watch from a ledge.
func _den_rocks(s: float) -> void:
	var zzt := Time.get_ticks_usec()
	var front := -2.65
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_rocks:218")
	var high := rr(3.6, 6.2)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_rocks:219")
	var a := stack(Vector2(s * rr(2.9, 3.4), -6.2), Vector2(rr(2.5, 3.3), rr(3.0, 3.6)), rr(-0.15, 0.15), rock_beds(high), 41 + sd, 0.10, 0.03 * s, Callable(), 0.4, "land")
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_rocks:220")
	stack(Vector2(-s * rr(3.0, 3.5), -5.9), Vector2(rr(2.4, 3.1), rr(2.6, 3.2)), rr(-0.15, 0.15), rock_beds(high * rr(0.45, 0.72)), 83 + sd, 0.12, 0.03 * s, Callable(), 0.4, "land")
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_rocks:221")
	if r() < 0.6:                                          # a third behind, sometimes the highest
		stack(Vector2(rr(-1.5, 1.5), -10.6), Vector2(rr(2.4, 3.6), rr(1.8, 2.4)), rr(-0.3, 0.3), rock_beds(high * rr(0.7, 1.15)), 127 + sd, 0.14, 0.03 * s, Callable(), 0.4, "land")
	# the lintel between them, with earth under it
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_rocks:224")
	mass(on(0, -3.9, 0.9), Vector3(1.6, 1.1, 1.0), "soil", 0.3, 0.9, 0.0, 0.7, STONE, -0.9)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_rocks:225")
	mass(on(0.1 * s, front - 0.55, 1.66), Vector3(1.75, 0.44, 0.92), "stone", 0.26, 1.02, 0.0, 0.9, STONE, -0.7, _top(), 0.75)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_rocks:226")
	hole(0.0, front, 1.35, 1.0, "rockdark")
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_rocks:227")
	fallen(Vector2(-6.4, -2.2), Vector2(-2.6, -1.9), 5, 0.9, ["stone", "rockdark"])
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_rocks:228")
	fallen(Vector2(2.6, -2.0), Vector2(6.4, -2.2), 5, 0.9, ["stone", "rockdark"])
	# the flat stone they watch from
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_rocks:230")
	var q := Vector2(s * 4.6, -1.3)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_rocks:231")
	stack(q, Vector2(1.2, 0.95), 0.3 * s, [[0.36, "rockdark", 0.10], [0.53, "stone", 0.0]], 151 + sd, 0.05, 0.0, Callable(), 0.22, "bare")
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_rocks:232")
	var seats := snag(on(-s * rr(2.6, 3.8), rr(-10.6, -9.4)), rr(8.0, 10.5), Vector3(s * rr(0.2, 1.0), 0, 0.6), 0.36, 8)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_rocks:233")
	for i in 7:
		_fern(on(rr(-6.0, 6.0), rr(-3.4, -2.2)), rr(0.5, 0.9))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _den_rocks:235")
	if a > 0.0:
		_wolf_yard(s, front, Vector3(q.x, 0.89, q.y), seats)


## Their yard and they themselves, the same before every den.
func _wolf_yard(s: float, front: float, watch: Vector3, seats: PackedVector3Array) -> void:
	# the yard
	var zzt := Time.get_ticks_usec()
	patch(0.0, -0.3, 3.3, 2.7, "trodden", 0.03, 4, 28, 0.25)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _wolf_yard:243")
	path(on(0.4 * s, 1.4), on(5.5 * s, 9.5), 0.5, "trodden", 1.0, 0.11)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _wolf_yard:244")
	path(on(-1.8, 0.0), on(-9.5, 3.5), 0.42, "trodden", 1.2, 0.10)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _wolf_yard:245")
	path(on(1.8, -0.4), on(9.0, -3.5), 0.38, "trodden", 0.8, 0.10)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _wolf_yard:246")
	litter(0.2, -0.2, 2.8, 2.1, 17, 0.42, "freshbone")
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _wolf_yard:247")
	litter(1.6 * s, -1.3, 0.7, 0.5, 6, 0.5, "oldbone")
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _wolf_yard:248")
	skull(on(-1.35 * s, -1.55), 0.5 * s, 0.75, "freshbone", 0.55)
	# last night's deer, what is left of it: ribs with something still on them
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _wolf_yard:250")
	_put(on(rr(1.7, 2.5) * s, rr(0.3, 1.1)), rr(0.0, 1.2) * s, func() -> void:
		var sp := curve(Vector3(-0.55, 0.16, 0), Vector3(0.55, 0.13, 0), Vector3(0, 0.06, 0), 0.045, 0.035, "freshbone", 5, 5)
		for i in 6:
			var o := along(sp, 0.12 + 0.14 * float(i))
			curve(o, o + Vector3(0.05, rr(0.28, 0.36), 0.20), Vector3(0, 0.02, 0.14), 0.020, 0.012, "freshbone", 4, 4)
			curve(o, o + Vector3(0.03, -0.10, 0.36), Vector3(0, 0.05, 0.05), 0.020, 0.012, "gnawed", 4, 3)
		mass(Vector3(-0.1, 0.10, 0.10), Vector3(0.42, 0.10, 0.20), "gnawed", 0.5, 0.9, 0.0, 0.8, STONE)
		patch(0, 0.1, 0.8, 0.5, "gnawed", 0.035, 2, 12, 0.25, 0.8, "trodden"))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _wolf_yard:258")
	if land == "cold":
		tufts(0, -2, 9, 8, 60, "heath", 0.3, "", 3.4)
	else:
		tufts(0, -1.5, 9.0, 8.5, 170, _green(), 0.38, "", 3.5)
	# the family: the old she-wolf lies by the way in, one keeps watch on the bank, the young play at killing
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _wolf_yard:263")
	if not bool(state.get("cleared", false)):
		beast("wolf", Vector3(-1.9 * s, 0, -1.3), 0.7 * s, "crouch", "old", 1.0)
		beast("wolf", watch, 0.2 * s, "alert", "watch", 1.05)
		if bool(state.get("young", true)):
			beast("wolf", Vector3(0.7 * s, 0, 0.5), 2.3 * s, "crouch", "young", 0.42)
			beast("wolf", Vector3(1.25 * s, 0, 0.05), -0.9 * s, "lunge", "young", 0.45)
			beast("wolf", Vector3(-0.5 * s, 0, -2.3), 0.1, "stand", "young", 0.40)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _wolf_yard:270")
	rests = PackedVector3Array([Vector3(-3.1 * s, 0, 0.6), Vector3(3.0 * s, 0, -0.9), Vector3(-2.6 * s, 0, 2.0), Vector3(2.7 * s, 0, 1.7), Vector3(-4.5 * s, 0, 1.5), Vector3(4.4 * s, 0, 0.8)])
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _wolf_yard:271")
	hooks["use"] = Vector3(0, 0, 2.6)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _wolf_yard:272")
	hooks["mouth"] = on(0, front + 0.35)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _wolf_yard:273")
	if not bool(state.get("cleared", false)):              # ravens keep to a pack; where it is gone they go
		wheel(seats, 3, Vector3(0, rr(12.5, 14.5), -5.0), 5.5)


# ------------------------------------------------------------------ the monster lair

## A hole big enough for a boar the size of a cart: under a slab, in a rock wall, in briar, or among the roots of a giant. The ground before
## it nothing grows on any more. Whose it is, is told by who stands there (`state.species`).
func _monster_lair() -> void:
	var zzt := Time.get_ticks_usec()
	var s := 1.0 if posmod(sd, 2) == 0 else -1.0
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _monster_lair:283")
	match _plan(4):
		0: _lair_slab(s)
		1: _lair_cave(s)
		2: _lair_thicket(s)
		_: _lair_tree(s)


func _lair_slab(s: float) -> void:
	var zzt := Time.get_ticks_usec()
	var hw := rr(5.0, 5.8)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_slab:292")
	var high := rr(2.5, 3.8)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_slab:293")
	var cz := -6.4
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_slab:294")
	var end_z := -4.6
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_slab:295")
	var h := func(x: float, z: float) -> float:
		var d := Vector2(x / hw, (z - cz) / (3.3 if z < cz else 3.5)).length()
		if d >= 1.0:
			return 0.0
		var y := high * pow(1.0 - d * d, 0.7) * (1.0 + 0.12 * sin(x * 1.3 + float(posmod(sd, 7))) * cos(z * 1.1))
		if z > end_z:
			y *= smoothstep(1.35, 2.15, absf(x))
		return y
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_slab:303")
	bank(-hw - 0.4, cz - 3.7, hw + 0.4, cz + 4.0, 0.5 if lod == NEAR else 1.0, h, _top(), "soil", 0.80)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_slab:304")
	var front := end_z + 1.05
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_slab:305")
	mouth(on(0, front), 0.0, 2.9, 2.05, "stone", 0.22, 0.40)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_slab:306")
	mass(on(0, front - 0.75, 2.30), Vector3(2.3, 0.62, 0.95), "soil", 0.25, 0.95, 0.0, 0.85, STONE, -0.8, _top(), 0.70)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_slab:307")
	_solid(on(0, front - 0.65, 1.1), Vector3(3.0, 2.2, 0.6))
	# the slab that makes the roof, on two that hold it
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_slab:309")
	for e: float in [-1.0, 1.0]:
		mass(on(e * rr(1.95, 2.2), end_z + 0.55, 1.15), Vector3(0.66, 1.75, 0.95), "stone", 0.34, 0.95, 0.0, 0.9, STONE, -0.9, "moss", 0.62)
		_solid(on(e * 2.05, end_z + 0.35, 1.0), Vector3(1.0, 2.2, 1.4))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_slab:312")
	_put(on(0.1 * s, end_z + 0.35, 2.62), 0.06 * s, func() -> void:
		mass(Vector3(0, 0.05, 0), Vector3(3.0, 0.66, 1.75), "stone", 0.30, 0.95, 0.0, 0.95, STONE, -0.5, "moss", 0.80)
		mass(Vector3(-1.5 * s, -0.12, 0.5), Vector3(1.3, 0.46, 1.1), "stone", 0.34, 0.88, 0.0, 0.9, STONE, -0.6, "moss", 0.85))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_slab:315")
	for i in 9:
		var a := rr(0.0, TAU)
		var q := Vector3(cos(a) * rr(3.6, 5.6), 0, cz + 1.0 + sin(a) * 3.4)
		mass(on(q.x, q.z, float(h.call(q.x, q.z)) + 0.15), Vector3(rr(0.35, 0.8), rr(0.3, 0.65), rr(0.35, 0.7)), "stone", 0.4, 0.95, 0.0, 0.9, STONE, -0.6, "moss", 0.6)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_slab:319")
	var seats := snag(on(-s * rr(5.6, 7.0), rr(-10.5, -8.5)), rr(8.5, 11.5), Vector3(s * rr(0.2, 1.2), 0, 0.4), 0.46, 7)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_slab:320")
	_lair_yard(s, front, seats)


## A rock wall with a black hole at its foot, its lip rubbed to a shine, the turf hanging over its brow.
func _lair_cave(s: float) -> void:
	var zzt := Time.get_ticks_usec()
	var front := -3.55
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_cave:326")
	var high := rr(4.4, 7.2)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_cave:327")
	var cut := func(x: float, z: float, y: float) -> Vector2:      # over the hole the rock stands back flat
		if absf(x) < 1.62 and y < 2.2:                         # and behind its mouth it is hollow
			return Vector2(x, minf(z, front - 1.7))
		return Vector2(x, minf(z, front - 0.28)) if absf(x) < 2.6 and y < 2.9 else Vector2(x, z)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_cave:331")
	stack(Vector2(s * rr(0.4, 1.4), -7.9), Vector2(rr(5.0, 6.4), 4.3), rr(-0.08, 0.08), rock_beds(high), 41 + sd, 0.10, 0.025 * s, cut, 0.45, "land")
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_cave:332")
	stack(Vector2(-s * rr(5.2, 6.4), -7.4), Vector2(rr(2.4, 3.2), rr(2.6, 3.4)), rr(-0.2, 0.2), rock_beds(high * rr(0.35, 0.6)), 83 + sd, 0.14, 0.025 * s, Callable(), 0.45, "land")
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_cave:333")
	if r() < 0.55:                                          # a needle that came away from the wall
		stack(Vector2(s * rr(7.2, 8.0), -4.0), Vector2(1.25, 1.2), r(), rock_beds(high * rr(0.5, 0.8)), 127 + sd, 0.06, 0.025 * s, Callable(), 0.25, "land")
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_cave:335")
	mouth(on(0, front), 0.0, 3.0, 2.15, "rockdark", 0.26, 0.45)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_cave:336")
	for e: float in [-1.0, 1.0]:
		mass(on(e * 1.98, front + 0.02, 0.95), Vector3(0.58, 1.35, 0.60), "stone", 0.30, rr(0.92, 1.04), 0.0, 0.9, STONE)
		_solid(on(e * 1.95, front + 0.05, 1.0), Vector3(0.9, 2.1, 0.9))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_cave:339")
	mass(on(0.1 * s, front + 0.02, 2.60), Vector3(2.65, 0.52, 0.74), "stone", 0.26, 1.02, 0.0, 0.9, STONE, -0.7, _top(), 0.75)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_cave:340")
	_solid(on(0, front - 0.65, 1.1), Vector3(3.0, 2.2, 0.6))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_cave:341")
	fallen(Vector2(-7.0, -3.2), Vector2(-3.2, -3.0), 6, 1.1, ["stone", "rockdark"])
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_cave:342")
	fallen(Vector2(3.2, -3.0), Vector2(7.0, -3.2), 6, 1.1, ["stone", "rockdark"])
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_cave:343")
	var seats := snag(on(-s * rr(3.6, 4.6), -11.6), rr(8.5, 11.0), Vector3(s * rr(0.6, 1.6), 0, 0.8), 0.40, 8)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_cave:344")
	for i in 6:                                            # turf and roots over the brow
		var q := on(rr(-3.6, 3.6), front + 0.1, rr(2.9, 3.3))
		curve(q, q + Vector3(rr(-0.3, 0.3), -rr(0.5, 1.2), 0.15), Vector3(0, 0, 0.2), 0.035, 0.008, "bark", 4, 3)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_cave:347")
	_lair_yard(s, front, seats)


## Briar higher than a rider, grown together for a hundred years, and tunnels in it at the height of a man's chest: nobody has seen its middle.
func _lair_thicket(s: float) -> void:
	var zzt := Time.get_ticks_usec()
	var front := -3.55
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_thicket:353")
	var wide := rr(5.2, 6.6)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_thicket:354")
	var ph := r() * TAU
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_thicket:355")
	for i in 13:                                           # a ring, open where they come out
		var a := PI * 0.5 + 0.62 + (TAU - 1.24) * float(i) / 12.0
		var k := 1.0 + 0.18 * sin(a * 3.0 + ph)
		var tall := rr(1.7, 2.6) * (1.25 if sin(a) < -0.2 else 1.0)
		briar(on(cos(a) * (wide - 1.2) * k, -7.4 + sin(a) * 4.0 * k), Vector3(rr(1.3, 1.8), tall, rr(1.3, 1.7)))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_thicket:360")
	briar(on(rr(-1.0, 1.0), -7.6), Vector3(2.6, rr(2.8, 4.0), 2.3))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_thicket:361")
	briar(on(-2.6, -4.6), Vector3(1.35, rr(1.9, 2.5), 1.2))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_thicket:362")
	briar(on(2.6, -4.6), Vector3(1.35, rr(1.9, 2.5), 1.2))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_thicket:363")
	for j in 4:                                            # the tunnel: hoops of old canes, polished within
		var z := front + 0.25 - 0.55 * float(j)
		for k in 3:
			var x := 1.5 + rr(-0.12, 0.16)
			curve(on(-x, z + rr(-0.2, 0.2), -0.1), on(x, z + rr(-0.2, 0.2), -0.1), Vector3(rr(-0.2, 0.2), rr(2.0, 2.4), 0), 0.07, 0.05, "thorn", 5, 9, 0.15)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_thicket:368")
	crown(on(0, front - 0.7, 2.45), Vector3(2.0, 0.55, 1.2), "briar", 3.0, 0.40, 0.15, 0.6, 0.3)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_thicket:369")
	mouth(on(0, front - 0.9), 0.0, 2.7, 2.0, "thorn", 0.14, 0.5)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_thicket:370")
	_solid(on(0, front - 1.1, 1.1), Vector3(3.0, 2.2, 0.6))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_thicket:371")
	for e: float in [-1.0, 1.0]:                          # two more, that the young ones use
		mouth(on(e * (wide - 0.6), -6.2), e * 1.25, 1.1, 0.85, "thorn", 0.08, 0.4)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_thicket:373")
	for i in 14:                                           # bristles and wool on the thorns
		var q := on(rr(-3.2, 3.2), front + rr(0.0, 0.5), rr(0.6, 1.5))
		mass(q, Vector3(0.05, 0.08, 0.04), "white" if posmod(i, 3) == 0 else "bark", 0.5, 1.0, 0.3, 1.0, LEAF)
	# an old may tree stands in the middle of it, dead at the top
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_thicket:377")
	var seats := snag(on(s * rr(0.6, 2.4), -8.6), rr(7.5, 10.5), Vector3(s * rr(0.4, 1.4), 0, 0.2), 0.44, 9)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_thicket:378")
	for i in 3:
		crown(seats[i] + Vector3(0, -0.1, 0), Vector3(1.3, 0.8, 1.2), "leaf", 4.0, 0.30)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_thicket:380")
	_lair_yard(s, front, seats)


## The roots of a tree nobody could reach round: it died standing, the rain took the earth from under it, and something moved in.
func _lair_tree(s: float) -> void:
	var zzt := Time.get_ticks_usec()
	var front := -3.55
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_tree:386")
	var o := on(0, -6.6)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_tree:387")
	var high := rr(8.0, 12.0)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_tree:388")
	var fat := rr(1.45, 1.95)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_tree:389")
	var lean := Vector3(rr(-0.9, 0.9), 0, rr(-0.3, 0.6))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_tree:390")
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_tree:391")
	var rs := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_tree:392")
	for i in 10:
		var t := float(i) / 9.0
		pts.append(o + Vector3(0.18 * sin(t * 6.0), 1.5 + t * (high - 1.5), 0.15 * cos(t * 5.0)) + lean * t * t)
		rs.append(fat * (1.12 if i == 0 else 1.0) * (1.0 - 0.58 * t))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_tree:396")
	limb(pts, rs, "bark", 14, 0.16, 1.2)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_tree:397")
	for k in 9:                                            # its broken crown
		var b := TAU * float(k) / 9.0
		var q := pts[9] + Vector3(cos(b), -0.3, sin(b)) * rs[9] * 0.75
		curve(q, q + Vector3(cos(b) * 0.2, rr(0.5, 1.9), sin(b) * 0.2), Vector3.ZERO, 0.22, 0.015, "dead", 4, 2)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_tree:401")
	for i in 11:                                           # the roots stand like the ribs of a tent; two frame the way in
		var b := PI * 0.5 + 0.52 + (TAU - 1.04) * float(i) / 10.0
		var far := rr(2.7, 4.2)
		if i == 0 or i == 10:
			far = 3.1
		var foot := on(o.x + cos(b) * far, o.z + sin(b) * far, -0.2)
		var knee := Vector3(o.x + cos(b) * far * 0.62, o.y + rr(1.5, 2.1), o.z + sin(b) * far * 0.62)
		limb(PackedVector3Array([pts[1] + Vector3(cos(b), -0.5, sin(b)) * fat * 0.55, pts[0] + Vector3(cos(b), 0.25, sin(b)) * fat * 0.9, knee, foot.lerp(knee, 0.35) + Vector3(cos(b), 0, sin(b)) * 0.25, foot]),
			PackedFloat32Array([0.55, 0.52, 0.42, 0.34, 0.16]), "bark", 7, 0.2, 1.0)
		_solid(Vector3(knee.x, gy(knee.x, knee.z) + 0.9, knee.z), Vector3(0.7, 1.8, 0.7))
		if i < 10:
			mass(on(o.x + cos(b + 0.27) * 2.0, o.z + sin(b + 0.27) * 2.0, 0.5), Vector3(0.95, rr(0.7, 1.3), 0.95), "soil", 0.4, 0.8, 0.0, 0.7, STONE, -0.6, "moss", 0.6)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_tree:413")
	_solid(o + Vector3(0, 1.6, -0.2), Vector3(fat * 2.2, 3.2, fat * 2.2))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_tree:414")
	mouth(on(0, front - 0.35), 0.0, 2.9, 2.05, "bark", 0.24, 0.5)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_tree:415")
	_solid(on(0, front - 1.0, 1.1), Vector3(2.8, 2.2, 0.6))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_tree:416")
	var seats := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_tree:417")
	for i in 7:
		var q := along(pts, 0.45 + 0.08 * float(i))
		var b := float(i) * 2.4 + r()
		var e := q + Vector3(cos(b), rr(0.3, 0.8), sin(b)) * rr(2.0, 3.6)
		var arm := curve(q, e, Vector3(0, -0.3, 0), 0.34, 0.06, "bark" if i < 3 else "dead", 7, 5, 0.2)
		for k in 3:
			var w := along(arm, rr(0.4, 0.95))
			curve(w, w + Vector3(rr(-1.0, 1.0), rr(0.1, 1.0), rr(-1.0, 1.0)), Vector3.ZERO, 0.07, 0.015, "dead", 4, 2)
		if i < 2 and land != "ash":                        # one side of it is still green
			crown(e, Vector3(1.6, 1.0, 1.5), "leaf", 4.5, 0.34)
		seats.append(e)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_tree:428")
	for i in 5:                                            # brackets of fungus up its side
		var b := rr(0.2, PI - 0.2)
		var q := along(pts, rr(0.05, 0.3))
		mass(q + Vector3(cos(b), 0, sin(b)) * fat * 0.95, Vector3(0.36, 0.09, 0.30), "capbrown", 0.2, 1.1, 0.0, 1.0, STONE)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_tree:432")
	_lair_yard(s, front, seats)


## Bark below and above, bare bright wood between, with the marks of tusks in it.
func _rubbed(o: Vector3, snapped: bool, ph: float) -> void:
	var zzt := Time.get_ticks_usec()
	var top := rr(3.0, 3.8) if snapped else rr(6.2, 8.6)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _rubbed:438")
	var lean := Vector3(rr(-0.4, 0.4), 0, rr(-0.4, 0.4))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _rubbed:439")
	var up := func(y: float) -> Vector3: return o + Vector3(0, y, 0) + lean * pow(y / top, 1.4) + Vector3(0.07 * sin(y * 2.1 + ph), 0, 0.07 * cos(y * 1.7))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _rubbed:440")
	limb(PackedVector3Array([o, up.call(0.25), up.call(0.6)]), PackedFloat32Array([0.44, 0.30, 0.26]), "bark", 9, 0.22, 0.8)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _rubbed:441")
	limb(PackedVector3Array([up.call(0.55), up.call(0.95), up.call(1.4), up.call(1.8), up.call(2.05)]), PackedFloat32Array([0.225, 0.19, 0.175, 0.195, 0.215]), "wood", 9, 0.10)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _rubbed:442")
	if snapped:                                            # leaned on once too often
		limb(PackedVector3Array([up.call(2.0), up.call(2.6), up.call(top)]), PackedFloat32Array([0.25, 0.23, 0.19]), "bark", 9, 0.2, 0.4)
		for k in 7:
			var b := TAU * float(k) / 7.0
			var q: Vector3 = up.call(top) + Vector3(cos(b), 0, sin(b)) * 0.12
			curve(q - Vector3(0, 0.1, 0), q + Vector3(cos(b) * 0.05, rr(0.2, 0.6), sin(b) * 0.05), Vector3.ZERO, 0.06, 0.008, "wood", 4, 2)
		var fell: Vector3 = up.call(top - 0.1)
		var tip := on(o.x + 1.6 * signf(o.x), o.z - 2.4, 0.22)
		limb(PackedVector3Array([fell, fell.lerp(tip, 0.5) + Vector3(0, 0.1, 0), tip]), PackedFloat32Array([0.18, 0.13, 0.05]), "bark", 7, 0.2)
		for k in 5:
			var q := fell.lerp(tip, 0.45 + 0.11 * float(k))
			curve(q, q + Vector3(rr(-0.8, 0.8), rr(0.1, 0.8), rr(-0.6, 0.3)), Vector3.ZERO, 0.05, 0.01, "dead", 4, 2)
	else:
		limb(PackedVector3Array([up.call(2.0), up.call(3.2), up.call(4.6), up.call(top)]), PackedFloat32Array([0.25, 0.20, 0.13, 0.05]), "bark", 9, 0.16, 0.4)
		for k in 5:
			var y := lerpf(0.52, 0.86, float(k) / 4.0) * top
			var b := TAU * float(k) * 0.38 + r()
			var e: Vector3 = up.call(y) + Vector3(cos(b), 0.55, sin(b)) * rr(0.9, 1.5)
			bough(up.call(y), e, 0.08, 0.025, "bark", 5, -0.1, 3)
			crown(e, Vector3(1.0, 0.72, 1.0) * rr(0.9, 1.2), "leaf" if land != "cold" else "needlegreen" if has("needlegreen") else "leaf", 5.0, 0.30)
		crown(up.call(top - 0.3), Vector3(1.35, 1.0, 1.35), "leaf", 5.0, 0.30)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _rubbed:463")
	for k in 9:                                            # what their tusks did to it
		var b := r() * TAU
		var y := rr(0.75, 1.85)
		box((up.call(y) as Vector3) + Vector3(cos(b), 0, sin(b)) * 0.185, Vector3(0.03, rr(0.2, 0.45), 0.03), "gnawed", -b, rr(-0.3, 0.3))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _rubbed:467")
	_solid(o + Vector3(0, 1.4, 0), Vector3(0.5, 2.8, 0.5))


## The cart that did not get past.
func _lost_cart(at_p: Vector3, yaw: float) -> void:
	var zzt := Time.get_ticks_usec()
	_put(at_p, yaw, func() -> void:
		for k in 4:
			box(Vector3(-0.42 + 0.28 * float(k), 0.42 + 0.05 * float(k), 0), Vector3(0.24, 0.05, 1.9 - 0.3 * float(posmod(k, 2))), "plank", rr(-0.06, 0.06), 0.30)
		for q: Vector3 in [Vector3(0.62, 0.52, 0.5), Vector3(-0.75, 0.10, -0.7)]:
			var flat := q.y < 0.3
			for j in 12:
				var a := TAU * float(j) / 12.0
				var b := TAU * float(j + 1) / 12.0
				if j == 4 and flat:
					continue
				var u0 := Vector3(0.0, sin(a), cos(a)) if not flat else Vector3(cos(a), 0.05, sin(a))
				var u1 := Vector3(0.0, sin(b), cos(b)) if not flat else Vector3(cos(b), 0.05, sin(b))
				bough(q + u0 * 0.5, q + u1 * 0.5, 0.045, 0.045, "wood", 4)
				if posmod(j, 2) == 0:
					bough(q, q + u0 * 0.5, 0.026, 0.024, "wood", 4)
		cloth(Vector3(-0.3, 0.75, -0.8), Vector3(0.5, 0.85, -0.7), Vector3(0.9, 0.06, -1.3), Vector3(-0.3, 0.05, -1.5), "linen", 0.08, 5, 0.06)
		_solid(Vector3(0, 0.4, 0), Vector3(1.3, 0.8, 1.9)))


## What was a hunter's camp: the tent down and torn, his pot, his spear in the ground.
func _lost_camp(at_p: Vector3, yaw: float) -> void:
	var zzt := Time.get_ticks_usec()
	_put(at_p, yaw, func() -> void:
		limb(PackedVector3Array([Vector3(-0.9, 0.05, 0.4), Vector3(0.1, 0.75, 0), Vector3(0.9, 1.35, -0.2)]), PackedFloat32Array([0.045, 0.04, 0.035]), "wood", 5)
		cloth(Vector3(0.75, 1.25, -0.15), Vector3(-0.7, 0.18, 0.35), Vector3(-0.9, 0.04, 1.5), Vector3(0.9, 0.05, 1.4), "clothgreen", 0.18, 6, 0.08)
		cloth(Vector3(-0.7, 0.18, 0.35), Vector3(0.75, 1.25, -0.15), Vector3(1.1, 0.05, -1.2), Vector3(-0.6, 0.04, -0.9), "clothgreen", 0.16, 6, 0.08)
		limb(PackedVector3Array([Vector3(1.6, -0.1, 0.6), Vector3(1.9, 1.9, 0.9)]), PackedFloat32Array([0.026, 0.02]), "wood", 5)
		patch(-1.4, -0.9, 0.5, 0.45, "ash", 0.04, 2, 12, 0.2, 1.0, "trodden")
		mass(Vector3(-1.2, 0.14, -0.7), Vector3(0.20, 0.16, 0.20), "cinder", 0.1, 1.0, 0.0, 1.0, STONE)
		_solid(Vector3(0, 0.4, 0.2), Vector3(1.5, 0.8, 1.8)))


## A cow that strayed: the whole of her, picked clean where she lay down.
func _lost_cow(at_p: Vector3, yaw: float) -> void:
	var zzt := Time.get_ticks_usec()
	_put(at_p, yaw, func() -> void:
		var sp := curve(Vector3(-1.1, 0.34, 0), Vector3(0.75, 0.42, 0), Vector3(0, 0.12, 0), 0.075, 0.06, "oldbone", 6, 8, 0.25)
		for i in 9:
			var o := along(sp, 0.25 + 0.075 * float(i))
			for e: float in [-1.0, 1.0]:
				if posmod(i * 5 + int(e) + sd, 7) != 3:
					curve(o, Vector3(o.x + 0.10, 0.02, e * rr(0.42, 0.58)), Vector3(0, 0.36, e * 0.24), 0.034, 0.018, "oldbone", 4, 5)
		mass(Vector3(-1.15, 0.30, 0), Vector3(0.30, 0.22, 0.34), "oldbone", 0.3, 1.0, 0.0, 1.0, STONE)
		for q: Vector3 in [Vector3(-1.1, 0.1, 0.9), Vector3(-1.4, 0.1, -0.7), Vector3(0.7, 0.1, 0.9), Vector3(0.9, 0.1, -0.8)]:
			bone(Vector3(q.x * 0.9, 0.18, q.z * 0.35), q, 0.045, "oldbone", 5)
		skull(Vector3(1.35, 0.0, 0.25), 1.2, 1.0, "oldbone", 0.4)
		_solid(Vector3(-0.1, 0.3, 0), Vector3(2.0, 0.6, 0.8)))


## The ground before a lair: a wallow, trees rubbed to the wood, what was lost there, and whoever it belongs to.
func _lair_yard(s: float, front: float, seats: PackedVector3Array) -> void:
	var zzt := Time.get_ticks_usec()
	var side := 1.0 if posmod(sd / 2, 2) == 0 else -1.0      # which hand the wallow lies on is its own chance
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:522")
	var wx := -rr(3.2, 4.2) * side
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:523")
	var wz := rr(0.4, 1.8)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:524")
	var wr := rr(0.85, 1.3)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:525")
	patch(0.0, 0.2, 5.6, 4.6, "trodden", 0.03, 5, 34, 0.25)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:526")
	patch(wx, wz, 1.9 * wr, 1.4 * wr, "mud", 0.045, 4, 24, 0.2, 1.0, "trodden")
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:527")
	pool(on(wx, wz + 0.05, 0.062), 1.05 * wr, 0.70 * wr, 0.2, 18)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:528")
	for i in 10:
		var a := TAU * float(i) / 10.0
		mass(on(wx + cos(a) * 1.85 * wr, wz + sin(a) * 1.35 * wr, 0.03), Vector3(rr(0.25, 0.5), rr(0.08, 0.17), rr(0.2, 0.4)), "mud", 0.5, 1.0, 0.0, 0.85, STONE)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:531")
	var stands: Array = [[Vector2(5.9 * side, 1.6), false], [Vector2(-5.7 * side, -0.9), true], [Vector2(6.6 * side, -1.6), false], [Vector2(-6.4 * side, 2.9), false], [Vector2(3.4 * side, 3.9), true]]
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:532")
	var from := posmod(sd / 3, 5)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:533")
	for i in 2 + posmod(sd / 7, 3):
		var t: Array = stands[posmod(from + i, 5)]
		var q: Vector2 = t[0]
		_rubbed(on(q.x + rr(-0.5, 0.5), q.y + rr(-0.3, 0.3), -0.15), bool(t[1]), float(i))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:537")
	var lost := on(rr(3.9, 4.6) * side, 2.4)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:538")
	match posmod(sd / 11, 3):
		0: _lost_cart(lost, 0.9 * side + rr(-0.6, 0.6))
		1: _lost_camp(lost, rr(-0.6, 0.6))
		_: _lost_cow(lost, rr(0.6, 2.4) * side)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:542")
	litter(0.0, -0.6, 4.4, 3.2, 20, 0.55, "oldbone")
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:543")
	skull(on(1.5 * s, -2.5), -0.4 * s, 0.9, "oldbone", 0.0)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:544")
	path(on(0.6, 2.8), on(4.0 * s, 12.0), 0.95, "trodden", 1.2, 0.20)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:545")
	path(on(-3.0 * s, 2.6), on(-12.0 * s, 6.5), 0.7, "trodden", 1.2, 0.18)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:546")
	tufts(0.0, -2.0, 11.0, 10.0, 170, _green(), 0.40, "", 5.6)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:547")
	if not bool(state.get("cleared", false)):
		var sp := String(state.get("species", "dire_boar"))
		beast(sp, Vector3(0.5 * s, 0, -2.0), 0.25 * s, "notice", "old", 1.0)
		if bool(state.get("young", true)):
			for i in 4:
				beast(sp, Vector3((1.6 + 0.55 * float(i)) * s, 0, -0.5 + 0.35 * float(posmod(i, 3))), 0.6 * s + 0.4 * float(i), ["feed", "walk", "stand", "feed"][i], "young", rr(0.26, 0.32))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:553")
	rests = PackedVector3Array([Vector3(-1.9 * s, 0, -1.4), Vector3(3.4 * s, 0, -1.8), Vector3(-1.2 * s, 0, 2.2), Vector3(3.0 * s, 0, 0.6), Vector3(0.9 * s, 0, 3.4), Vector3(-3.2 * s, 0, 1.2)])
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:554")
	hooks["use"] = Vector3(0, 0, 2.4)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:555")
	hooks["mouth"] = on(0, front + 0.35)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _lair_yard:556")
	if not bool(state.get("cleared", false)):
		wheel(seats, 3, Vector3(0, rr(13.0, 15.0), -4.0), 6.5, 1.45)


# ------------------------------------------------------------------ the bone pit

## Where whatever hunts here brings what it has killed: a gully out of the wind, the foot of a cliff, a dead tree, a dugout some army left. The
## bottom of the heap is brown and sunk, the middle grey, the top white, and the newest is not bare yet. It is never without birds.
func _bone_pit() -> void:
	var zzt := Time.get_ticks_usec()
	var s := 1.0 if posmod(sd, 2) == 0 else -1.0
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _bone_pit:566")
	match _plan(4):
		0: _pit_gully(s)
		1: _pit_cliff(s)
		2: _pit_tree(s)
		_: _pit_dugout(s)


func _pit_gully(s: float) -> void:
	var zzt := Time.get_ticks_usec()
	var high := rr(1.7, 3.3)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_gully:575")
	var wide := rr(0.86, 1.20)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_gully:576")
	var far := rr(4.3, 5.4)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_gully:577")
	var aim := rr(-0.40, 0.40)                          # which way it opens, a little to one hand
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_gully:578")
	var reach := [rr(0.40, 2.1), rr(0.40, 2.1)]         # how far round each arm still comes: whole, trodden down, or gone but for the back
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_gully:579")
	var h := func(x: float, z: float) -> float:            # a horseshoe of banks open to +z
		var q := Vector2(x / wide, z + 5.0)
		var a := wrapf(atan2(q.x, q.y) - aim, -PI, PI)
		var d := q.length()
		var from := float(reach[0 if a < 0.0 else 1])
		var open := smoothstep(from, from + 0.75, absf(a) + 0.10 * sin(x * 2.0))
		var y := high * open * pow(maxf(0.0, 1.0 - pow((d - far) / 2.1, 2.0)), 0.75) * (0.86 + 0.18 * sin(a * 3.0 + float(posmod(sd, 7))))
		return y if y > 0.04 else 0.0
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_gully:587")
	bank(-8.4, -12.6, 8.4, 3.4, 0.5 if lod == NEAR else 1.0, h, _top(), "soil", 0.84)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_gully:588")
	_heap(Vector2(rr(-0.4, 0.4), -5.6), Vector2(1.0, 1.0), rr(0.85, 1.25))
	# the dead tree that hangs over, and who sits in it
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_gully:590")
	var tx := s * wide * far * 0.92
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_gully:591")
	var tz := -6.0
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_gully:592")
	var ty := float(h.call(tx, tz))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_gully:593")
	var foot := on(tx, tz, ty - 0.3)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_gully:594")
	var tr := curve(foot, foot + Vector3(-1.9 * s, rr(4.0, 6.0), 0.9), Vector3(-0.5 * s, 0.2, 0), 0.34, 0.09, "dead", 8, 7, 0.2)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_gully:595")
	_solid(foot + Vector3(0.1 * s, 1.0, 0.1), Vector3(0.6, 2.0, 0.6))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_gully:596")
	for i in 6:
		var q := along(tr, 0.42 + 0.10 * float(i))
		var a := r() * TAU
		var e := q + Vector3(cos(a) * 1.0 + 0.7 * s, rr(0.2, 1.0), sin(a)) * rr(0.8, 1.5)
		var b := curve(q, e, Vector3(0, -0.1, 0), 0.11, 0.025, "dead", 5, 4, 0.2)
		for k in 2:
			var w := along(b, rr(0.4, 0.85))
			curve(w, w + Vector3(rr(-0.6, 0.6), rr(0.1, 0.6), rr(-0.6, 0.6)), Vector3.ZERO, 0.035, 0.010, "dead", 4, 2)
		if i < 4:
			beast("crow", Vector3(e.x, e.y - gy(e.x, e.z), e.z), r() * TAU, "perch", "bird", rr(0.95, 1.15))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_gully:606")
	_pit_life(s, PackedVector3Array(), 0)


## They bring it to the foot of a rock wall; what falls from the brow, falls to them. Whitewash of birds runs down it.
func _pit_cliff(s: float) -> void:
	var zzt := Time.get_ticks_usec()
	var high := rr(3.8, 6.4)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_cliff:612")
	var off := rr(-1.6, 1.6)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_cliff:613")
	stack(Vector2(off, -9.7), Vector2(rr(4.0, 6.0), rr(1.7, 2.1)), rr(-0.10, 0.10), rock_beds(high), 41 + sd, 0.05, 0.03 * s, Callable(), 0.5, "land")
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_cliff:614")
	if r() < 0.7:
		stack(Vector2(-s * rr(5.0, 5.6), rr(-6.8, -5.4)), Vector2(rr(1.4, 2.0), rr(2.0, 2.9)), rr(-0.2, 0.2), rock_beds(high * rr(0.4, 0.75)), 83 + sd, 0.10, 0.03 * s, Callable(), 0.4, "land")
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_cliff:616")
	for i in 9:                                            # what the birds have left on it
		var x := off + rr(-4.2, 4.2)
		var y := rr(high * 0.45, high * 0.85)
		quad(on(x, -7.47, y), on(x + rr(0.12, 0.3), -7.47, y), on(x + 0.16, -7.42, y - rr(0.7, 1.8)), on(x + 0.06, -7.42, y - rr(0.7, 1.8)), Vector3.BACK, col("white", 0.5, 0.82))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_cliff:620")
	fallen(Vector2(-4.6, -7.0), Vector2(5.0, -6.8), 9, 1.0, ["stone", "rockdark"])
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_cliff:621")
	_heap(Vector2(off * 0.4, -5.5), Vector2(1.45, 0.72), rr(0.8, 1.2))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_cliff:622")
	var ledge := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_cliff:623")
	for i in 6:
		ledge.append(on(off - 3.6 + 1.35 * float(i) + rr(-0.3, 0.3), -9.0 + rr(-0.6, 0.6), high + 0.02))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_cliff:625")
	for i in 3:
		beast("crow", Vector3(ledge[i].x, high + 0.02, ledge[i].z), r() * TAU, "perch", "bird", rr(0.95, 1.15))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_cliff:627")
	_pit_life(s, ledge, 3)


## No bank, no wall: one dead tree in the open, and everything that was ever killed here about its foot and hung in its boughs.
func _pit_tree(s: float) -> void:
	var zzt := Time.get_ticks_usec()
	var o := on(rr(-1.9, 1.9), rr(-7.6, -5.9))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_tree:633")
	var seats := snag(o, rr(6.8, 9.6), Vector3(rr(-1.2, 1.2), 0, rr(-0.4, 0.9)), rr(0.55, 0.75), 10)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_tree:634")
	for i in 6:                                            # skulls and long bones caught in it: who put them there?
		var q := seats[i]
		if posmod(i, 2) == 0:
			skull(q + Vector3(0, -0.45, 0), r() * TAU, rr(0.5, 0.8), "oldbone", 0.4)
		else:
			bone(q + Vector3(0, -0.05, 0), q + Vector3(rr(-0.2, 0.2), -rr(0.5, 0.9), rr(-0.2, 0.2)), 0.04, "freshbone", 5)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_tree:640")
	_heap(Vector2(o.x * 0.75, o.z + rr(0.3, 0.9)), Vector2(rr(0.8, 1.35), rr(0.85, 1.3)), rr(0.8, 1.6))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_tree:641")
	var ring := 3 + posmod(sd / 5, 6)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_tree:642")
	for i in ring:                                         # stones about it that were a ring once
		var a := PI * 0.5 + 0.7 + (TAU - 1.4) * float(i) / float(ring - 1) + rr(-0.1, 0.1)
		var q := on(cos(a) * rr(4.6, 5.6), -5.2 + sin(a) * rr(4.4, 5.2), 0.5)
		var tall := rr(0.8, 2.5)
		var bow := Vector3(rr(-0.2, 0.2), 0, rr(-0.2, 0.2)) * tall      # rough-hewn, sunk askew
		limb(PackedVector3Array([q - Vector3(0, 0.75, 0), q + Vector3(0, tall * 0.1, 0) + bow * 0.3, q + Vector3(0, tall * 0.42, 0) + bow * 0.7, q + Vector3(0, tall * 0.62, 0) + bow]), PackedFloat32Array([rr(0.44, 0.52), rr(0.46, 0.56), rr(0.36, 0.44), rr(0.12, 0.24)]), "stone", 6, 0.22, 0.1)
		_solid(q, Vector3(0.8, tall, 0.8))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_tree:649")
	for i in 4:
		beast("crow", Vector3(seats[i].x, seats[i].y - gy(seats[i].x, seats[i].z), seats[i].z), r() * TAU, "perch", "bird", rr(0.95, 1.15))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_tree:651")
	_pit_life(s, seats, 3)


## A dugout of some old siege: a trench between two walls of thrown earth, its timbers chewed, stakes before it that still point at a castle
## nobody holds. The army left; those who followed it for its dead stayed.
func _pit_dugout(s: float) -> void:
	var zzt := Time.get_ticks_usec()
	var high := rr(1.5, 2.3)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:658")
	var gap := rr(2.5, 3.3)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:659")
	var ph := float(posmod(sd, 7))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:660")
	var arm := [rr(-8.6, -0.2), rr(-4.6, 0.2)]             # how far each wall still comes out: shells took the rest
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:661")
	if s > 0.0:
		arm.reverse()
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:663")
	var deep := rr(0.45, 1.0)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:664")
	var hit := Vector3(rr(4.2, 5.2) * (-1.0 if float(arm[0]) < float(arm[1]) else 1.0), minf(float(arm[0]), float(arm[1])) + rr(2.6, 3.4), rr(1.2, 1.8))      # where the shell fell that took it: x, z, how wide
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:665")
	var behind := rr(0.25, 1.0)                          # the wall at its back, as much as stands of it
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:666")
	var h := func(x: float, z: float) -> float:
		var u := absf(x) - gap
		if u < 0.0 and z > -9.0:
			return 0.0
		var side_y := smoothstep(0.0, 0.5, u) * (1.0 - smoothstep(1.7 * deep, 4.4 * deep, u)) if z > -9.2 else 0.0
		var back := smoothstep(-8.6, -9.1, z) * (1.0 - smoothstep(-10.2, -11.8, z)) * (1.0 - smoothstep(4.6, 7.2, absf(x))) * behind
		var to := float(arm[0 if x < 0.0 else 1])
		var ends := 1.0 - smoothstep(to - 1.4, to, z)
		var rim := 0.42 * maxf(0.0, 1.0 - pow((Vector2(x - hit.x, z - hit.y).length() - hit.z) / 0.85, 2.0)) if hit.y < -1.6 and u > 0.2 else 0.0
		var y := high * maxf(maxf(side_y * ends, back), rim) * (0.88 + 0.16 * sin(x * 1.1 + z * 0.9 + ph))
		return y if y > 0.05 else 0.0
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:677")
	bank(-7.6, -11.9, 7.6, 0.3, 0.5 if lod == NEAR else 1.0, h, _top(), "soil", 0.80)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:678")
	for e: float in [-1.0, 1.0]:                          # the revetment: posts, and boards behind them
		for i in 5:
			var z := -8.6 + 1.7 * float(i) + rr(-0.15, 0.15)
			var tall := high * rr(0.7, 1.15)
			if z > float(arm[0 if e < 0.0 else 1]) - 0.4:
				break
			limb(PackedVector3Array([on(e * (gap - 0.02), z, -0.2), on(e * (gap + rr(0.0, 0.12)), z, tall)]), PackedFloat32Array([0.10, 0.08]), "tar" if posmod(i, 2) == 0 else "wood", 6, 0.12)
			for k in 3:
				if i < 4 and posmod(i * 3 + k + sd, 5) != 0:
					box(on(e * (gap + 0.10), z + 0.85, 0.22 + 0.42 * float(k)), Vector3(0.05, 0.34, 1.62), "plank", 0.0, 0.0, rr(-0.05, 0.05))
			_solid(on(e * (gap + 0.25), z + 0.8, high * 0.4), Vector3(0.4, high * 0.8, 1.8))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:689")
	for i in 4:                                            # what is left of its roof
		var z := -8.7 + 0.75 * float(i)
		log_down(Vector3(-gap - 0.6, high * 0.95, z), Vector3(gap + 0.6, high * (0.95 if i < 2 else 0.5), z + rr(-0.3, 0.3)), 0.13, 0.11, 0, "tar")
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:692")
	bank(-2.6, -9.0, 2.6, -7.0, 0.5, func(x: float, z: float) -> float: return (high + 0.32) if absf(x) < 2.4 and z < -7.2 else 0.0, _top(), "soil", 0.80, true)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:693")
	mouth(on(0, -6.85), 0.0, 2.5, high * 0.86, "tar", 0.10, 0.5)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:694")
	_solid(on(0, -7.5, high * 0.5), Vector3(gap * 2.0, high, 0.8))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:695")
	for i in 7:                                            # stakes, and one of their banners
		var x := lerpf(-7.0, 7.0, float(i) / 6.0)
		if absf(x) > 3.4:
			for k in 2:
				var q := on(x + rr(-0.4, 0.4), rr(0.4, 1.0))
				limb(PackedVector3Array([q - Vector3(0, 0.2, 0), q + Vector3(rr(-0.2, 0.2), rr(1.0, 1.5), rr(0.6, 1.0))]), PackedFloat32Array([0.075, 0.012]), "wood", 5, 0.1)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:701")
	var pole := on(s * 5.2, -7.6, high * 0.6)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:702")
	var tip := pole + Vector3(s * 0.7, rr(5.2, 7.6), 0.5)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:703")
	limb(PackedVector3Array([pole, tip]), PackedFloat32Array([0.075, 0.04]), "wood", 6)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:704")
	cloth(tip + Vector3(0, -0.1, 0), tip + Vector3(-s * 0.1, -1.7, -0.05), tip + Vector3(s * 0.55, -2.6, 0.2), tip + Vector3(s * 1.25, -0.5, 0.1), "cloth", 0.12, 7, 0.5)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:705")
	_solid(pole + Vector3(0, 0.6, 0), Vector3(0.3, 2.4, 0.3))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:706")
	_heap(Vector2(rr(-0.4, 0.4), rr(-5.9, -4.6)), Vector2(rr(0.7, 0.92), rr(0.7, 1.05)), rr(0.7, 1.15))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:707")
	for i in 3:                                            # a shield and two spear shafts among it
		var q := on(rr(-2.0, 2.0), rr(-4.2, -2.2), 0.05)
		limb(PackedVector3Array([q, q + Vector3(rr(-1.2, 1.2), rr(0.0, 0.3), rr(-0.8, 0.8))]), PackedFloat32Array([0.025, 0.02]), "wood", 4)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:710")
	var seats := PackedVector3Array([tip])
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:711")
	for i in 5:
		var e := -1.0 if posmod(i, 2) == 0 else 1.0
		seats.append(on(e * (gap + 0.7), -8.0 + 1.5 * float(i), float(h.call(e * (gap + 0.7), -8.0 + 1.5 * float(i))) + 0.02))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:714")
	for i in 4:
		beast("crow", Vector3(seats[i].x, seats[i].y - gy(seats[i].x, seats[i].z), seats[i].z), r() * TAU, "perch", "bird", rr(0.95, 1.15))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_dugout:716")
	_pit_life(s, seats, 2)


## Three ages of bones about `ce`.
func _heap(ce: Vector2, wide: Vector2, tall: float) -> void:
	var zzt := Time.get_ticks_usec()
	patch(0.0, -3.6, 3.7, 3.9, "trodden", 0.03, 5, 30, 0.2)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _heap:722")
	patch(ce.x, ce.y + 0.4, 2.5 * wide.x, 2.0 * wide.y, "soil", 0.045, 4, 24, 0.25, 0.7, "trodden")
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _heap:723")
	for ring: Array in [["bonedeep", 34, 2.7, 0.05, 0.9], ["oldbone", 40, 2.0, 0.30, 0.8], ["freshbone", 26, 1.2, 0.58, 0.7]]:
		for i in int(ring[1]):
			var a := r() * TAU
			var d := sqrt(r()) * float(ring[2])
			var y := float(ring[3]) + 0.42 * maxf(0.0, 1.0 - d / 2.4) * (0.4 + r())
			var o := on(ce.x + cos(a) * d * 1.15 * wide.x, ce.y + sin(a) * d * 0.85 * wide.y, y * tall)
			var yaw := r() * TAU
			var l := float(ring[4]) * rr(0.5, 1.15)
			var e := o + Vector3(cos(yaw), rr(-0.35, 0.35), sin(yaw)) * l
			e.y = maxf(e.y, gy(e.x, e.z) + 0.04)
			if posmod(i, 3) == 0:
				curve(o, e, Vector3(0, l * 0.28, 0), 0.036, 0.018, String(ring[0]), 4, 4)
			else:
				bone(o, e, rr(0.030, 0.052), String(ring[0]), 5)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _heap:737")
	mass(on(ce.x, ce.y, 0.05), Vector3(2.5 * wide.x, 0.52 * tall, 1.9 * wide.y), "bonedeep", 0.4, 0.8, 0.0, 0.7, STONE, -0.2)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _heap:738")
	_solid(on(ce.x, ce.y, 0.4 * tall), Vector3(3.2 * wide.x, 0.8 * tall, 2.4 * wide.y))
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _heap:739")
	for i in 6:
		var a := r() * TAU
		skull(on(ce.x + cos(a) * rr(0.6, 2.4) * wide.x, ce.y + sin(a) * 1.7 * wide.y, rr(0.35, 0.6) * tall), r() * TAU, rr(0.55, 1.0), "freshbone" if posmod(i, 2) == 0 else "oldbone", 0.45 if posmod(i, 3) != 1 else 0.0)


func _pit_life(s: float, seats: PackedVector3Array, flying: int) -> void:
	var zzt := Time.get_ticks_usec()
	path(on(0.0, -1.0), on(2.5 * s, 10.5), 0.75, "trodden", 1.0, 0.13)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_life:746")
	path(on(2.0, 1.0), on(-9.0 * s, 8.5), 0.5, "trodden", 1.4, 0.12)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_life:747")
	litter(0.0, -0.8, 2.4, 2.6, 16, 0.5, "freshbone")
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_life:748")
	tufts(0.0, -4.0, 11.0, 10.0, 150, _green(), 0.36, "", 6.2)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_life:749")
	if not bool(state.get("cleared", false)):
		var sp := String(state.get("species", "carrion_hound"))
		beast(sp, Vector3(1.9 * s, 0, -3.5), PI - 0.5 * s, "feed", "old", 1.0)
		beast(sp, Vector3(-2.3 * s, 0, -2.9), 0.5 * s, "notice", "watch", 1.0)
		beast(sp, Vector3(-0.8 * s, 0, -3.2), 2.8, "feed", "old", 0.9)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_life:754")
	rests = PackedVector3Array([Vector3(-2.6 * s, 0, -0.9), Vector3(2.7 * s, 0, -1.2), Vector3(-1.5 * s, 0, 1.6), Vector3(3.0 * s, 0, 1.5), Vector3(-3.5 * s, 0, 2.8), Vector3(1.0 * s, 0, 3.6)])
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_life:755")
	hooks["use"] = Vector3(0, 0, 0.6)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_life:756")
	hooks["mouth"] = on(0, -2.6)
	zzt = LoadTrace.zz(zzt, "beast_dens.gd _pit_life:757")
	if flying > 0:
		wheel(seats, flying, Vector3(0, rr(10.5, 13.0), -5.0), 6.0, 1.3)
