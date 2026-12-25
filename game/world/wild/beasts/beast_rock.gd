extends "res://world/wild/beasts/beast_kit.gd"
## What the beasts' places stand in and under: rock and clay lying in beds, dead trees, thrown trunks, briar, a hole with its lip.
## Which of its plans a place is built by falls by its seed (`_plan`), or is told (`state.plan`: a den whose story names one).

var rests := PackedVector3Array()       # where more of them lie, when there are more
var land := "temperate"                 # what grows and lies on it: temperate, dry, cold, ash
var plan := 0


func _plan(count: int) -> int:
	var told := int(state.get("plan", -1))
	plan = told if told >= 0 and told < count else posmod(int(VoxelVolume.hash3(sd, 17, 5) * 99991.0), count)
	return plan


## What lies on top of raised ground: the land's own.
func _top() -> String:
	return "land" if has("land") else ("turf" if land == "temperate" else _green())


func _green() -> String:
	return {"dry": "drygrass", "cold": "heath", "ash": "ash"}.get(land, "grass")


## Rock or clay in beds, `half` wide and deep about `ce`, turned by `yaw`. `beds` from the ground up: [how thick, role, how far it
## stands out]; a hard one overhangs the soft one under it, and here and there a block has broken out. Its faces are flat and its
## edges sharp. `lean`: how much it draws in, metre for metre of height. `dip`: how far the beds fall towards -x. `cut`: (x, z, height)
## -> where that corner stands instead (a face someone has cut). Two stacks with the same beds lie as one hill.
var drawn := 0.0                       # how far a rock's ends draw in for each metre up: a hill, no pile of slabs
var sunk := NAN                        # the z of a rock's foot: its beds run on from there into the slope behind it, level (NAN: they lie as the land lies)


## The ground a rock stands on at `x`, `z`.
func _foot(x: float, z: float) -> float:
	return gy(x, z) if is_nan(sunk) else minf(gy(x, z), gy(x, sunk))


func stack(ce: Vector2, half: Vector2, yaw: float, beds: Array, salt: int, lean := 0.3, dip := 0.0, cut := Callable(), rag := 0.34, moss := "") -> float:
	var sides := clampi(int(PI * (half.x + half.y) / 1.05), 7, 36)
	var lo := -0.45
	var tops := 0.0
	var ways: Array[Vector2] = []
	var outs := PackedFloat32Array()
	for i in sides:
		var a := TAU * (float(i) + (VoxelVolume.hash3(i, salt, 3) - 0.5) * 0.8) / float(sides)
		var u := Vector2(cos(a), sin(a))
		var sq := 1.0 / pow(pow(absf(u.x), 3.0) + pow(absf(u.y), 3.0), 1.0 / 3.0)
		var p := Vector2(u.x * half.x, u.y * half.y) * sq * (1.0 + (VoxelVolume.hash3(i, salt, 7) - 0.5) * 0.24)
		ways.append(p.normalized())
		outs.append(p.length())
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
				back += drawn * maxf(lo, 0.0) * pow(absf(ring[i].x) / full, 2.0)
				var q := ce + (ring[i] / full * maxf(full - back, full * 0.16)).rotated(-yaw)
				if cut.is_valid():
					q = cut.call(q.x, q.y, (lo + hi) * 0.5)
				if w == rows.size() - 1:
					flat.append(q)
				var fall := dip * q.x + 0.07 * sin(q.x * 0.7 + q.y * 0.4)
				line.append(Vector3(q.x, _foot(q.x, q.y) + lerpf(lo, hi, up) + (fall if k > 0 or w > 0 else 0.0), q.y))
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
		if ids.is_empty():                                         # a rim that crosses itself at a cut: closed from its middle, never left open
			var m_hi := Vector3.ZERO
			var m_lo := Vector3.ZERO
			for i in n:
				m_hi += high[i] / float(n)
				m_lo += low[i] / float(n)
			high.append(m_hi)
			low.append(m_lo)
			for i in n:
				ids.append_array(PackedInt32Array([i, posmod(i + 1, n), n]))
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
	_solid(on(ce.x, ce.y, tops * 0.45), Vector3(half.x * 1.45, tops * 0.9, half.y * 1.45), yaw)
	return tops


## A hill with a cut in it: turf over all of it, and in the bite of the cut the beds it is made of, which run on into the ground at both
## its ends. `m`: (x, z) -> how high it stands over its foot, falling to nothing all round `ce`. `foot`: the foot of the cut, from its end
## at +x to its end at -x, both where the hill runs out. `clean`: (x) -> how far the face there is dressed flat (0..1): the beds stand in
## and out of it by a hand, no more. `beds` as for `stack`.
const SOD_M := 0.32

func cut_hill(ce: Vector2, m: Callable, foot: PackedVector2Array, clean: Callable, beds: Array, salt: int, dip := 0.0) -> void:
	var gap := 0.5 if lod == NEAR else 1.1
	var line := PackedVector2Array([foot[0]])
	for i in foot.size() - 1:
		var parts := maxi(1, roundi(foot[i].distance_to(foot[i + 1]) / gap))
		for k in parts:
			line.append(foot[i].lerp(foot[i + 1], float(k + 1) / float(parts)))
	var n := line.size()
	var outw := PackedVector2Array()                              # which way the face looks at each point
	for i in n:
		var d := (line[mini(i + 1, n - 1)] - line[maxi(i - 1, 0)]).normalized()
		outw.append(Vector2(d.y, -d.x))
	# the profile of the face at each point, from under the ground to the edge of the turf: the same count of points everywhere
	var face: Array[PackedVector3Array] = []
	var tint: Array[PackedColorArray] = []
	for i in n:
		var q := line[i]
		var base := _foot(q.x, q.y)
		var top := maxf(float(m.call(q.x, q.y)), 0.0)
		var rock := top - SOD_M * smoothstep(0.0, 0.9, top)
		var flat := clampf(float(clean.call(q.x)), 0.0, 1.0)
		var prof := PackedVector3Array()
		var cols := PackedColorArray()
		var y := -0.5
		var off := 0.0
		for k in beds.size():
			var bed: Array = beds[k]
			var hi := (maxf(y, 0.0) if k == 0 else y) + float(bed[0])
			var lo_y := y + dip * q.x * (0.0 if k == 0 else 1.0)
			var hi_y := hi + dip * q.x + 0.05 * sin(q.x * 0.8)
			if lo_y < rock:                                          # what lies over the hill's own height is not there
				var block := VoxelVolume.hash3(int(floorf((float(i) + float(k) * 1.7) / 2.6)), k, salt)
				var rough := clampf(float(bed[2]), -0.10, 0.08) + (block - 0.5) * 0.26 - 0.10 * maxf(y, 0.0)
				off = lerpf(rough, 0.0 if y < 2.7 else -0.22 - 0.06 * (y - 2.7) + clampf(float(bed[2]), -0.05, 0.05), flat)
			var role := String(bed[1])
			for e in 2:
				var yy := minf(lo_y if e == 0 else hi_y, rock)
				prof.append(Vector3(q.x + outw[i].x * off, base + yy, q.y + outw[i].y * off))
				var cc := col(role, VoxelVolume.hash3(i / 2, k, salt + 23), (0.90 if e == 0 else 1.06) + 0.05 * (VoxelVolume.hash3(i, k, salt + 5) - 0.5))
				cc.a = 0.72 if e == 0 else 0.95
				cols.append(cc)
			y = hi
		var lip := off + 0.10 * smoothstep(0.3, 1.2, top)
		for e in 2:                                              # the earth under the turf, and the turf's edge
			prof.append(Vector3(q.x + outw[i].x * lip, base + (rock if e == 0 else top) - (0.10 if top <= 0.02 else 0.0), q.y + outw[i].y * lip))
			var cc := col("soil", VoxelVolume.hash3(i, 3, salt), 0.95 if e == 0 else 1.1)
			cc.a = 0.7
			cols.append(cc)
		face.append(prof)
		tint.append(cols)
	var rows := face[0].size()
	for i in n - 1:
		for k in rows - 1:
			var a := face[i][k]
			var b := face[i + 1][k]
			var c2 := face[i + 1][k + 1]
			var d := face[i][k + 1]
			for t: Array in [[a, b, c2, tint[i][k], tint[i + 1][k], tint[i + 1][k + 1]], [a, c2, d, tint[i][k], tint[i + 1][k + 1], tint[i][k + 1]]]:
				var nm := ((t[2] as Vector3) - (t[0] as Vector3)).cross((t[1] as Vector3) - (t[0] as Vector3))
				if nm.length() < 1e-5:
					continue
				tri(t[0], t[1], t[2], nm.normalized(), t[3], t[4], t[5], Vector3.ZERO, STONE, Vector2(ce.x, ce.y))
		var up := face[i][rows - 1]
		var up2 := face[i + 1][rows - 1]
		if up.y - face[i][0].y > 0.6 or up2.y - face[i + 1][0].y > 0.6:
			_wall3(face[i][0], face[i + 1][0], up2)
			_wall3(face[i][0], up2, up)
	# the turf, from the edge of the cut back over the brow and down to where the hill runs out
	var a0 := (line[0] - ce).angle()
	var a1 := (line[n - 1] - ce).angle() - TAU
	var deep := 11 if lod == NEAR else 5
	var sheet: Array[PackedVector3Array] = []
	for i in n:
		var way := Vector2.from_angle(lerpf(a0, a1, float(i) / float(n - 1)))
		var end := ce + way * reach(m, ce, way)
		var from := face[i][rows - 1]
		var row := PackedVector3Array([from])
		for k in range(1, deep + 1):
			var q := Vector2(from.x, from.z).lerp(end, pow(float(k) / float(deep), 1.25))
			var up := maxf(float(m.call(q.x, q.y)), 0.0)
			row.append(Vector3(q.x, _foot(q.x, q.y) + (up if k < deep else -0.12), q.y))
		sheet.append(row)
	var green := _top()
	for i in n - 1:
		for k in deep:
			for t: Array in [[sheet[i][k], sheet[i + 1][k], sheet[i + 1][k + 1]], [sheet[i][k], sheet[i + 1][k + 1], sheet[i][k + 1]]]:
				var a: Vector3 = t[0]
				var b: Vector3 = t[1]
				var d: Vector3 = t[2]
				var nm := (b - a).cross(d - a)
				if nm.length() < 1e-5:
					continue
				nm = nm.normalized() * signf(nm.y if absf(nm.y) > 1e-6 else 1.0)
				var h := VoxelVolume.hash3(i, k * 3, salt + 41)
				var mid := (a + b + d) / 3.0
				var cc := _land_c(mid.x, mid.z, h, 0.96 + 0.07 * h) if green == "land" else col(green, h)
				cc = cc.lerp(col("trodden", h), smoothstep(0.56, 0.30, nm.y) * smoothstep(0.35, 0.75, VoxelVolume.hash3(i / 2, k / 2, salt + 43)))      # on a steep flank it holds in patches
				cc.a = 1.0
				tri(a, b, d, nm, cc, cc, cc, Vector3.ZERO, STONE, Vector2(mid.x, mid.z))
				_wall3(a, b, d)
	var brow := maxf(float(m.call(ce.x, ce.y)), 0.0)
	_solid(Vector3(ce.x, _foot(ce.x, ce.y) + brow * 0.45, ce.y), Vector3(2.4, brow * 0.88, 1.6))


## How far a hill `m` reaches from `ce` along `way`.
func reach(m: Callable, ce: Vector2, way: Vector2) -> float:
	var out := 16.0
	while out > 0.4 and float(m.call(ce.x + way.x * out, ce.y + way.y * out)) <= 0.0:
		out -= 0.25
	return out + 0.12


## The foot of a cut `half` wide about `cx` at `face` in the hill `m`, running out at `ends` metres past it on the +x and the -x hand,
## `fore` metres before the face there.
func cut_foot(m: Callable, ce: Vector2, cx: float, half: float, face: float, ends: Vector2, fore: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for e in 2:
		var u := 1.0 if e == 0 else -1.0
		var aim := (Vector2(cx + u * (half + ends[e]), face + fore[e]) - ce).normalized()
		var tip := ce + aim * reach(m, ce, aim)
		var edge := Vector2(cx + u * (half + 0.5), face)
		var turn := Vector2(edge.x + u * 1.0, face)
		var arm := PackedVector2Array()
		for i in 7:
			var t := float(i) / 6.0
			arm.append(tip.lerp(turn, t).lerp(turn.lerp(edge, t), t))
		if e == 1:
			arm.reverse()
		out.append_array(arm)
	return out

## A triangle one can stand on or run into, its face up or outward as drawn.
func _wall3(a: Vector3, b: Vector3, d: Vector3) -> void:
	for w: Vector3 in [a, d, b] if (b - a).cross(d - a).y > 0.0 else [a, b, d]:
		faces.append(w.rotated(Vector3.UP, turn_y) + org)


## Beds of living rock up to `high`: thick ones with thin ones worn back between them.
func rock_beds(high: float, role := "stone") -> Array:
	var out: Array = []
	var y := 0.0
	var k := posmod(sd, 2)
	while y < high:
		var t := rr(0.75, 1.35) if posmod(k, 2) == 0 else rr(0.22, 0.42)
		t = minf(t, maxf(high - y, 0.25))
		out.append([t, role if posmod(k, 3) != 1 else "rockdark", rr(0.02, 0.22) if posmod(k, 2) == 0 else rr(-0.32, -0.12)])
		y += t
		k += 1
	return out


## Blocks that came down from it, about its foot from `a` to `b`.
func fallen(a: Vector2, b: Vector2, count: int, big: float, roles: Array, off := Callable()) -> void:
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
	var pts := PackedVector3Array()
	var rs := PackedFloat32Array()
	for i in 9:
		var t := float(i) / 8.0
		pts.append(o + Vector3(0.10 * sin(t * 7.0 + high), t * high - 0.3, 0.10 * cos(t * 5.0 + high)) + lean * t * t)
		rs.append(rad * (1.0 - 0.72 * t) * (1.45 if i == 0 else 1.0))
	limb(pts, rs, role, 9, 0.18)
	for k in 5:                                                    # it broke off up there, and stands in splinters
		var b := TAU * float(k) / 5.0
		var q := pts[8] + Vector3(cos(b), -0.4, sin(b)) * rs[8] * 0.7
		curve(q, q + Vector3(cos(b) * 0.06, rr(0.4, 1.1), sin(b) * 0.06), Vector3.ZERO, rs[8] * 0.42, 0.012, role, 4, 2)
	for k in 5:
		var b := TAU * float(k) / 5.0 + 0.4
		curve(o + Vector3(0, 0.45, 0), on(o.x + cos(b) * rad * 3.6, o.z + sin(b) * rad * 3.6, -0.12) + Vector3(0, maxf(o.y - gy(o.x, o.z), 0.0) * 0.6, 0), Vector3(0, 0.12, 0), rad * 0.55, 0.07, role, 5, 4, 0.2)
	var out := PackedVector3Array()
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
	_solid(o + Vector3(0, 1.3, 0), Vector3(rad * 2.0, 2.8, rad * 2.0))
	return out


## Ravens that keep to a den, for what the hunters leave: by day they wheel over it, at night they sit in the dead tree.
func wheel(seats: PackedVector3Array, count: int, above: Vector3, wide: float, k := 1.3) -> void:
	for i in mini(count, seats.size()):
		var q := seats[seats.size() - 1 - i]
		beast("crow", Vector3(q.x, q.y - gy(q.x, q.z), q.z), r() * TAU, "perch", "wheel", k * rr(0.92, 1.08))
		beasts[beasts.size() - 1]["round"] = [above + Vector3(rr(-1.0, 1.0), 1.5 * float(i) + rr(-0.3, 0.3), rr(-1.0, 1.0)), wide * rr(0.75, 1.15)]


## A trunk the storm laid down, from `a` to `b` (heights over the ground), with what is left of its boughs.
func log_down(a: Vector3, b: Vector3, r0: float, r1: float, boughs := 4, role := "bark") -> PackedVector3Array:
	var pts := PackedVector3Array()
	var rs := PackedFloat32Array()
	for i in 6:
		var t := float(i) / 5.0
		var q := a.lerp(b, t)
		pts.append(on(q.x, q.z, q.y + 0.10 * sin(t * 6.0 + a.x)))
		rs.append(lerpf(r0, r1, t))
	limb(pts, rs, role, 9, 0.16, 1.0)
	var d := b - a
	for i in 5:
		var q := (pts[i] + pts[i + 1]) * 0.5
		var up := q.y - gy(q.x, q.z)
		if up - rs[i] < 1.7:
			_solid(Vector3(q.x, gy(q.x, q.z) + (up + rs[i]) * 0.5, q.z), Vector3(rs[i] * 1.9, up + rs[i], Vector2(d.x, d.z).length() / 5.0 + 0.1), atan2(d.x, d.z))
	for i in boughs:
		var q := along(pts, lerpf(0.45, 0.97, float(i) / float(maxi(boughs - 1, 1))))
		var out := Vector3(rr(-1.0, 1.0), rr(0.2, 1.0), rr(-1.0, 1.0)).normalized()
		var e := q + out * rr(0.8, 1.9)
		e.y = maxf(e.y, gy(e.x, e.z) + 0.1)
		var got := curve(q, e, Vector3(0, 0.12, 0), r1 * 0.45, 0.03, "dead", 5, 3, 0.2)
		curve(along(got, 0.6), along(got, 0.6) + Vector3(rr(-0.6, 0.6), rr(0.1, 0.5), rr(-0.6, 0.6)), Vector3.ZERO, 0.04, 0.01, "dead", 4, 2)
	return pts


## A hole with earth and turf over it, looking to +z.
func hole(x: float, front: float, w: float, high: float, rim := "soil") -> void:
	mouth(on(x, front), 0.0, w, high, rim, 0.16, 0.34)
	mass(on(x, front - 0.42, high * 1.2), Vector3(w * 0.82, high * 0.33, 0.52), rim, 0.30, 0.95, 0.0, 0.85, STONE, -0.8, _top(), 0.70)
	_solid(on(x, front - 0.50, high * 0.55), Vector3(w + 0.1, high * 1.1, 0.5))


## Briar as high as a man and higher: a dark heart, canes that arch out of it and root again, thorns, small leaves.
func briar(o: Vector3, rad: Vector3) -> void:
	mass(o + Vector3(0, rad.y * 0.42, 0), Vector3(rad.x * 0.84, rad.y * 0.60, rad.z * 0.84), "briardark", 0.42, 0.75, 0.0, 0.55, LEAF, -0.7)
	for i in 4:
		var b := TAU * (float(i) + r()) / 4.0
		var a := o + Vector3(cos(b), 0, sin(b)) * rad * 0.25
		var e := o + Vector3(cos(b) * rad.x * rr(0.95, 1.2), 0, sin(b) * rad.z * rr(0.95, 1.2))
		e.y = gy(e.x, e.z) + 0.05
		var cane := curve(a, e, Vector3(0, rad.y * rr(0.85, 1.1), 0), 0.055, 0.02, "thorn", 4, 6, 0.1)
		for k in 3:
			var q := along(cane, rr(0.25, 0.8))
			curve(q, q + Vector3(rr(-0.2, 0.2), rr(0.0, 0.25), rr(-0.2, 0.2)), Vector3.ZERO, 0.02, 0.003, "thorn", 3, 1)
	crown(o + Vector3(0, rad.y * 0.52, 0), rad * Vector3(1.0, 0.62, 1.0), "briar", 2.2, 0.42, 0.1, 0.6, 0.35)
	_solid(o + Vector3(0, rad.y * 0.45, 0), Vector3(rad.x * 1.3, rad.y * 0.95, rad.z * 1.3))
