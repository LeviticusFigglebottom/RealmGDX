extends "res://world/wild/beasts/beast_kit.gd"
## What the beasts' places stand in and under: rock and clay lying in beds, dead trees, thrown trunks, briar, a hole with its lip.
## Which of its plans a place is built by falls by its seed (`_plan`), or is told (`state.plan`: a den whose story names one).

var rests := PackedVector3Array()       # where more of them lie, when there are more
var land := "temperate"                 # what grows and lies on it: temperate, dry, cold, ash
var plan := 0


func _plan(count: int) -> int:
	var zzt := Time.get_ticks_usec()
	var told := int(state.get("plan", -1))
	zzt = LoadTrace.zz(zzt, "beast_rock.gd _plan:12")
	plan = told if told >= 0 and told < count else posmod(int(VoxelVolume.hash3(sd, 17, 5) * 99991.0), count)
	zzt = LoadTrace.zz(zzt, "beast_rock.gd _plan:13")
	return plan


## What lies on top of raised ground: the land's own.
func _top() -> String:
	var zzt := Time.get_ticks_usec()
	return "land" if has("land") else ("turf" if land == "temperate" else _green())


func _green() -> String:
	var zzt := Time.get_ticks_usec()
	return {"dry": "drygrass", "cold": "heath", "ash": "ash"}.get(land, "grass")


## Rock or clay in beds, `half` wide and deep about `ce`, turned by `yaw`. `beds` from the ground up: [how thick, role, how far it
## stands out]; a hard one overhangs the soft one under it, and here and there a block has broken out. Its faces are flat and its
## edges sharp. `lean`: how much it draws in, metre for metre of height. `dip`: how far the beds fall towards -x. `cut`: (x, z, height)
## -> where that corner stands instead (a face someone has cut). Two stacks with the same beds lie as one hill.
func stack(ce: Vector2, half: Vector2, yaw: float, beds: Array, salt: int, lean := 0.3, dip := 0.0, cut := Callable(), rag := 0.34, moss := "") -> float:
	var zzt := Time.get_ticks_usec()
	var sides := clampi(int(PI * (half.x + half.y) / 1.05), 7, 36)
	zzt = LoadTrace.zz(zzt, "beast_rock.gd stack:31")
	var lo := -0.45
	zzt = LoadTrace.zz(zzt, "beast_rock.gd stack:32")
	var tops := 0.0
	zzt = LoadTrace.zz(zzt, "beast_rock.gd stack:33")
	var ways: Array[Vector2] = []
	zzt = LoadTrace.zz(zzt, "beast_rock.gd stack:34")
	var outs := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "beast_rock.gd stack:35")
	for i in sides:
		var a := TAU * (float(i) + (VoxelVolume.hash3(i, salt, 3) - 0.5) * 0.8) / float(sides)
		var u := Vector2(cos(a), sin(a))
		var sq := 1.0 / pow(pow(absf(u.x), 3.0) + pow(absf(u.y), 3.0), 1.0 / 3.0)
		var p := Vector2(u.x * half.x, u.y * half.y) * sq * (1.0 + (VoxelVolume.hash3(i, salt, 7) - 0.5) * 0.24)
		ways.append(p.normalized())
		outs.append(p.length())
	zzt = LoadTrace.zz(zzt, "beast_rock.gd stack:42")
	for k in beds.size():
		var bed: Array = beds[k]
		var hi := (maxf(lo, 0.0) if k == 0 else lo) + float(bed[0])
		# upright joints part it into blocks: each stands forward or back of the next, some have gone, and none is one plane
		var ring := PackedVector2Array()                           # way and reach of each point, a joint is two at one spot
		var set_out := PackedVector2Array()                        # x: how far back its block stands, y: that block's shade
		var here := Vector2.ZERO
		for i in sides + 1:
			var i0 := posmod(i, sides)
			var joint := i == 0 or i == sides or VoxelVolume.hash3(i, k, salt + 13) < 0.48
			if joint and i > 0:
				ring.append(ways[i0].rotated(-0.02 / outs[i0]) * outs[i0])
				set_out.append(here)
			if i == sides:
				break
			if joint:
				var h := VoxelVolume.hash3(i, k, salt + 17)
				here = Vector2((h - 0.5) * rag * 1.1 + (0.45 if h > 0.86 else 0.0), VoxelVolume.hash3(i, k, salt + 29))
			ring.append(ways[i0].rotated(0.02 / outs[i0]) * outs[i0])
			set_out.append(here)
		var n := ring.size()
		var thick := hi - maxf(lo, 0.0)
		var rows: Array = [0.0, 1.0] if lod != NEAR else ([0.0, 0.72, 1.0] if thick < 0.5 else [0.0, 0.46, 0.88, 1.0])
		var course: Array[PackedVector3Array] = []
		var flat := PackedVector2Array()
		for w in rows.size():
			var up := float(rows[w])
			var line := PackedVector3Array()
			for i in n:
				var back := lean * maxf(lo, 0.0) + set_out[i].x - float(bed[2])
				var h := VoxelVolume.hash3(i, k * 5 + w, salt + 11)
				back += 0.05 + 0.13 * h if w == rows.size() - 1 else (h - 0.5) * minf(rag * 0.45, thick * 0.3)
				var full := ring[i].length()
				var q := ce + (ring[i] / full * maxf(full - back, full * 0.16)).rotated(-yaw)
				if cut.is_valid():
					q = cut.call(q.x, q.y, (lo + hi) * 0.5)
				if w == rows.size() - 1:
					flat.append(q)
				var fall := dip * q.x + 0.07 * sin(q.x * 0.7 + q.y * 0.4)
				line.append(on(q.x, q.y, lerpf(lo, hi, up) + (fall if k > 0 or w > 0 else 0.0)))
			course.append(line)
		var low := course[0]
		var high := course[course.size() - 1]
		var role := String(bed[1])
		for w in course.size() - 1:
			for i in n:
				var j := posmod(i + 1, n)
				var p1 := course[w][i]
				var p2 := course[w][j]
				var p3 := course[w + 1][j]
				var p4 := course[w + 1][i]
				# a block's shade; its foot dark with damp, its worn upper edge pale
				var cc := col(role, VoxelVolume.hash3(i / 3, k, salt + 23), (0.88 + 0.2 * set_out[i].y) * (1.10 if w > 0 and w == course.size() - 2 else 1.0) * (0.97 + 0.06 * VoxelVolume.hash3(i, w, salt + 5)))
				var wet := cc * (0.84 if w == 0 else 1.0)
				cc.a = 0.92
				wet.a = 0.62 if w == 0 else 0.9
				for f: Array in [[p1, p2, p3, wet, wet, cc], [p1, p3, p4, wet, cc, cc]]:
					var nm := ((f[2] as Vector3) - (f[0] as Vector3)).cross((f[1] as Vector3) - (f[0] as Vector3))      # the ring runs one way round: outward
					if nm.length() > 1e-6:
						tri(f[0], f[1], f[2], nm.normalized(), f[3], f[4], f[5], Vector3.ZERO, STONE, Vector2(ce.x, ce.y))
		for i in n:
			var j := posmod(i + 1, n)
			_wall3(low[i], low[j], high[j])
			_wall3(low[i], high[j], high[i])
		var last := k == beds.size() - 1
		var turfy := (last and moss != "bare") or (moss != "" and moss != "bare" and VoxelVolume.hash3(k, salt, 31) > 0.45)
		var ids := Geometry2D.triangulate_polygon(flat)
		for t in range(0, ids.size(), 3):
			var a := high[ids[t]]
			var b := high[ids[t + 1]]
			var d := high[ids[t + 2]]
			var h := VoxelVolume.hash3(t, k, salt + 37)
			var cs: Array[Color] = []
			for q: Vector3 in [a, b, d]:
				var cc := col(role, h, 1.05)
				if turfy:
					cc = _land_c(q.x, q.z, h, 0.95 + 0.08 * h) if moss == "" or moss == "land" else cc.lerp(col(moss, h, 0.9), 0.65)
				cc.a = 1.0
				cs.append(cc)
			tri(a, b, d, Vector3.UP, cs[0], cs[1], cs[2], Vector3.ZERO, STONE, Vector2(ce.x, ce.y))
			_wall3(a, b, d)
			if lo > 1.1:                                           # what hangs over is seen from below
				var u := col(role, h, 0.7)
				u.a = 0.35
				tri(low[ids[t]], low[ids[t + 1]], low[ids[t + 2]], Vector3.DOWN, u, u, u, Vector3.ZERO, STONE, Vector2(ce.x, ce.y))
		lo = hi
		tops = hi
	zzt = LoadTrace.zz(zzt, "beast_rock.gd stack:129")
	_solid(on(ce.x, ce.y, tops * 0.45), Vector3(half.x * 1.45, tops * 0.9, half.y * 1.45), yaw)
	zzt = LoadTrace.zz(zzt, "beast_rock.gd stack:130")
	return tops


## A triangle one can stand on or run into, its face up or outward as drawn.
func _wall3(a: Vector3, b: Vector3, d: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	for w: Vector3 in [a, d, b] if (b - a).cross(d - a).y > 0.0 else [a, b, d]:
		faces.append(w.rotated(Vector3.UP, turn_y) + org)


## Beds of living rock up to `high`: thick ones with thin ones worn back between them.
func rock_beds(high: float, role := "stone") -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "beast_rock.gd rock_beds:142")
	var y := 0.0
	zzt = LoadTrace.zz(zzt, "beast_rock.gd rock_beds:143")
	var k := posmod(sd, 2)
	zzt = LoadTrace.zz(zzt, "beast_rock.gd rock_beds:144")
	while y < high:
		var t := rr(0.75, 1.35) if posmod(k, 2) == 0 else rr(0.22, 0.42)
		t = minf(t, maxf(high - y, 0.25))
		out.append([t, role if posmod(k, 3) != 1 else "rockdark", rr(0.02, 0.22) if posmod(k, 2) == 0 else rr(-0.32, -0.12)])
		y += t
		k += 1
	zzt = LoadTrace.zz(zzt, "beast_rock.gd rock_beds:150")
	return out


## Blocks that came down from it, about its foot from `a` to `b`.
func fallen(a: Vector2, b: Vector2, count: int, big: float, roles: Array, off := Callable()) -> void:
	var zzt := Time.get_ticks_usec()
	for i in count:
		var q := a.lerp(b, r()) + Vector2(rr(-0.5, 0.5), rr(-0.4, 0.6))
		var k := big * rr(0.25, 1.0) * rr(0.5, 1.0)
		if off.is_valid() and bool(off.call(q)):
			continue
		_block(on(q.x, q.y, k * 0.24), Vector3(k * rr(0.9, 1.5), k * rr(0.55, 0.9), k * rr(0.7, 1.1)), r() * TAU, String(roles[posmod(i, roles.size())]), 0.0, rr(-0.25, 0.25))
		if k > 0.62:
			_solid(on(q.x, q.y, k * 0.3), Vector3(k, k * 0.7, k * 0.8))


## A tree dead on its feet, bleached, its top gone: what one sees over the wood from far off. Answers where birds may sit.
func snag(o: Vector3, high: float, lean: Vector3, rad := 0.42, arms := 7, role := "dead") -> PackedVector3Array:
	var zzt := Time.get_ticks_usec()
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "beast_rock.gd snag:168")
	var rs := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "beast_rock.gd snag:169")
	for i in 9:
		var t := float(i) / 8.0
		pts.append(o + Vector3(0.10 * sin(t * 7.0 + high), t * high - 0.3, 0.10 * cos(t * 5.0 + high)) + lean * t * t)
		rs.append(rad * (1.0 - 0.72 * t) * (1.45 if i == 0 else 1.0))
	zzt = LoadTrace.zz(zzt, "beast_rock.gd snag:173")
	limb(pts, rs, role, 9, 0.18)
	zzt = LoadTrace.zz(zzt, "beast_rock.gd snag:174")
	for k in 5:                                                    # it broke off up there, and stands in splinters
		var b := TAU * float(k) / 5.0
		var q := pts[8] + Vector3(cos(b), -0.4, sin(b)) * rs[8] * 0.7
		curve(q, q + Vector3(cos(b) * 0.06, rr(0.4, 1.1), sin(b) * 0.06), Vector3.ZERO, rs[8] * 0.42, 0.012, role, 4, 2)
	zzt = LoadTrace.zz(zzt, "beast_rock.gd snag:178")
	for k in 5:
		var b := TAU * float(k) / 5.0 + 0.4
		curve(o + Vector3(0, 0.45, 0), on(o.x + cos(b) * rad * 3.6, o.z + sin(b) * rad * 3.6, -0.12) + Vector3(0, maxf(o.y - gy(o.x, o.z), 0.0) * 0.6, 0), Vector3(0, 0.12, 0), rad * 0.55, 0.07, role, 5, 4, 0.2)
	zzt = LoadTrace.zz(zzt, "beast_rock.gd snag:181")
	var out := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "beast_rock.gd snag:182")
	for i in arms:
		var q := along(pts, lerpf(0.42, 0.94, float(i) / float(maxi(arms - 1, 1))))
		var b := float(i) * 2.4 + r()
		var l := rr(1.3, 2.6) * lerpf(1.2, 0.6, float(i) / float(arms))
		var e := q + Vector3(cos(b), rr(0.25, 0.75), sin(b)) * l
		var arm := curve(q, e, Vector3(0, -0.16 * l, 0), rad * 0.34, 0.03, role, 5, 4, 0.2)
		for k in 2:
			var w := along(arm, rr(0.4, 0.85))
			curve(w, w + Vector3(rr(-0.8, 0.8), rr(0.1, 0.8), rr(-0.8, 0.8)), Vector3.ZERO, 0.045, 0.012, role, 4, 2)
		out.append(e)
	zzt = LoadTrace.zz(zzt, "beast_rock.gd snag:192")
	_solid(o + Vector3(0, 1.3, 0), Vector3(rad * 2.0, 2.8, rad * 2.0))
	zzt = LoadTrace.zz(zzt, "beast_rock.gd snag:193")
	return out


## Ravens that keep to a den, for what the hunters leave: by day they wheel over it, at night they sit in the dead tree.
func wheel(seats: PackedVector3Array, count: int, above: Vector3, wide: float, k := 1.3) -> void:
	var zzt := Time.get_ticks_usec()
	for i in mini(count, seats.size()):
		var q := seats[seats.size() - 1 - i]
		beast("crow", Vector3(q.x, q.y - gy(q.x, q.z), q.z), r() * TAU, "perch", "wheel", k * rr(0.92, 1.08))
		beasts[beasts.size() - 1]["round"] = [above + Vector3(rr(-1.0, 1.0), 1.5 * float(i) + rr(-0.3, 0.3), rr(-1.0, 1.0)), wide * rr(0.75, 1.15)]


## A trunk the storm laid down, from `a` to `b` (heights over the ground), with what is left of its boughs.
func log_down(a: Vector3, b: Vector3, r0: float, r1: float, boughs := 4, role := "bark") -> PackedVector3Array:
	var zzt := Time.get_ticks_usec()
	var pts := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "beast_rock.gd log_down:207")
	var rs := PackedFloat32Array()
	zzt = LoadTrace.zz(zzt, "beast_rock.gd log_down:208")
	for i in 6:
		var t := float(i) / 5.0
		var q := a.lerp(b, t)
		pts.append(on(q.x, q.z, q.y + 0.10 * sin(t * 6.0 + a.x)))
		rs.append(lerpf(r0, r1, t))
	zzt = LoadTrace.zz(zzt, "beast_rock.gd log_down:213")
	limb(pts, rs, role, 9, 0.16, 1.0)
	zzt = LoadTrace.zz(zzt, "beast_rock.gd log_down:214")
	var d := b - a
	zzt = LoadTrace.zz(zzt, "beast_rock.gd log_down:215")
	for i in 5:
		var q := (pts[i] + pts[i + 1]) * 0.5
		var up := q.y - gy(q.x, q.z)
		if up - rs[i] < 1.7:
			_solid(Vector3(q.x, gy(q.x, q.z) + (up + rs[i]) * 0.5, q.z), Vector3(rs[i] * 1.9, up + rs[i], Vector2(d.x, d.z).length() / 5.0 + 0.1), atan2(d.x, d.z))
	zzt = LoadTrace.zz(zzt, "beast_rock.gd log_down:220")
	for i in boughs:
		var q := along(pts, lerpf(0.45, 0.97, float(i) / float(maxi(boughs - 1, 1))))
		var out := Vector3(rr(-1.0, 1.0), rr(0.2, 1.0), rr(-1.0, 1.0)).normalized()
		var e := q + out * rr(0.8, 1.9)
		e.y = maxf(e.y, gy(e.x, e.z) + 0.1)
		var got := curve(q, e, Vector3(0, 0.12, 0), r1 * 0.45, 0.03, "dead", 5, 3, 0.2)
		curve(along(got, 0.6), along(got, 0.6) + Vector3(rr(-0.6, 0.6), rr(0.1, 0.5), rr(-0.6, 0.6)), Vector3.ZERO, 0.04, 0.01, "dead", 4, 2)
	zzt = LoadTrace.zz(zzt, "beast_rock.gd log_down:227")
	return pts


## A hole with earth and turf over it, looking to +z.
func hole(x: float, front: float, w: float, high: float, rim := "soil") -> void:
	var zzt := Time.get_ticks_usec()
	mouth(on(x, front), 0.0, w, high, rim, 0.16, 0.34)
	zzt = LoadTrace.zz(zzt, "beast_rock.gd hole:233")
	mass(on(x, front - 0.42, high * 1.2), Vector3(w * 0.82, high * 0.33, 0.52), rim, 0.30, 0.95, 0.0, 0.85, STONE, -0.8, _top(), 0.70)
	zzt = LoadTrace.zz(zzt, "beast_rock.gd hole:234")
	_solid(on(x, front - 0.50, high * 0.55), Vector3(w + 0.1, high * 1.1, 0.5))


## Briar as high as a man and higher: a dark heart, canes that arch out of it and root again, thorns, small leaves.
func briar(o: Vector3, rad: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	mass(o + Vector3(0, rad.y * 0.42, 0), Vector3(rad.x * 0.84, rad.y * 0.60, rad.z * 0.84), "briardark", 0.42, 0.75, 0.0, 0.55, LEAF, -0.7)
	zzt = LoadTrace.zz(zzt, "beast_rock.gd briar:240")
	for i in 4:
		var b := TAU * (float(i) + r()) / 4.0
		var a := o + Vector3(cos(b), 0, sin(b)) * rad * 0.25
		var e := o + Vector3(cos(b) * rad.x * rr(0.95, 1.2), 0, sin(b) * rad.z * rr(0.95, 1.2))
		e.y = gy(e.x, e.z) + 0.05
		var cane := curve(a, e, Vector3(0, rad.y * rr(0.85, 1.1), 0), 0.055, 0.02, "thorn", 4, 6, 0.1)
		for k in 3:
			var q := along(cane, rr(0.25, 0.8))
			curve(q, q + Vector3(rr(-0.2, 0.2), rr(0.0, 0.25), rr(-0.2, 0.2)), Vector3.ZERO, 0.02, 0.003, "thorn", 3, 1)
	zzt = LoadTrace.zz(zzt, "beast_rock.gd briar:249")
	crown(o + Vector3(0, rad.y * 0.52, 0), rad * Vector3(1.0, 0.62, 1.0), "briar", 2.2, 0.42, 0.1, 0.6, 0.35)
	zzt = LoadTrace.zz(zzt, "beast_rock.gd briar:250")
	_solid(o + Vector3(0, rad.y * 0.45, 0), Vector3(rad.x * 1.3, rad.y * 0.95, rad.z * 1.3))
