extends RefCounted
## The ruined tower: a broken shaft of coursed stone open to the sky, high on one side and fallen in a tongue of rubble on the
## other, so that the stair inside is seen from outside. The stair winds up the inner wall and holds to the third floor, from
## where one looks out; above that are joist stumps, blind windows and birds. By seed round, square or eight-sided; on a low
## motte, beside the footings of its hall, or behind a stub of curtain wall; a few had an astronomer, whose brass rings
## still hang on the third floor. Somebody slept on the ground floor; `occupied`, he still does.

const D := preload("res://world/pois/bodies/dg/dg_draw_a.gd")
const Own := preload("res://world/pois/bodies/dg/dg_own_a.gd")
const ST := 26                  # voxels a storey
const WALL := 8.0


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var sides: int = [0, 4, 8][c.rint(0, 2)]
	var ro := roundf(c.rrange(28.0, 36.0) * (0.94 if sides == 4 else 1.0))
	var ri := ro - WALL
	var turn := 1.0 if c.r01() < 0.5 else -1.0              # which way the stair winds
	var by := c.rint(0, 3)                                  # motte, hall, curtain, the stump of a second tower
	var hs := 1.0 if c.r01() < 0.5 else -1.0                # ... and to which side
	var ox := 0.0                                          # the door faces the way in
	var oz := -2.4
	var worn := D.wear(spec)
	var live := c.state == "occupied"
	if by == 0:
		var bh := float(c.rint(4, 5)) * 0.25
		var mr := ro * PoiCanvas.S + 1.4
		var sd := c.seed_v
		D.land(c, Rect2(ox - 10.0, oz - 9.0, 20.0, 21.0), func(x: float, z: float) -> float:
			var p := Vector2(x - ox, z - oz)
			var d := p.length() if sides == 0 else c._dist(int(p.x * 8.0), int(p.y * 8.0), sides) / 8.0
			var n := VoxelVolume.value_noise(x * 0.4 + 30.0, z * 0.4 + 30.0, sd) * 0.7
			var y := bh * clampf(1.0 - (d - mr - n) / 2.4, 0.0, 1.0)
			return y if y > 0.06 else 0.0, "ground", "soil", "rubble")
	var ci := c.vi(ox)
	var ck := c.vk(oz)
	var y0 := D.high(c, ox, oz, ro * PoiCanvas.S * (1.3 if sides == 4 else 1.0))
	var a_door := PI * 0.5
	var a_s := a_door + turn * c.rrange(0.5, 1.1)                          # where the stair begins, past the door
	var a_high := PI * 0.5 - turn * 2.75 + c.rrange(-1.7, 1.7)      # the side that stands: any behind which one can look out from the third floor
	var a_low := a_high + PI                                # the side that fell
	var tall := ST * lerpf(4.9, 3.3, clampf(worn * 0.6 + c.r01() * 0.4, 0.0, 1.0))
	var low := ST * c.rrange(1.05, 1.7) + 4.0
	var crown := int(ST * 4.15)
	var sd2 := c.seed_v
	var top := func(a: float) -> int:
		var u := 0.5 + 0.5 * cos(a - a_high)
		var t := lerpf(low, tall, smoothstep(0.12, 0.78, u))
		t += (VoxelVolume.value_noise(a * 3.2 + 20.0, 3.0, sd2 + 9) - 0.5) * 22.0 * clampf(1.0 - absf(u - 0.5) * 1.2, 0.3, 1.0)
		t = clampf(t, low, tall)
		# The second flight keeps the piece of wall it is built into.
		var up := fposmod((a - a_s - turn * PI) * turn, TAU) / PI
		if up < 1.0:
			t = maxf(t, float(ST) * (1.0 + up) + 9.0)
		return (int(t) / 2) * 2
	D.broken_ring(c, ci, ck, ro, ri, y0, top, sides)
	c.ring("stone2", ci, ck, ro + 1.0, ro - 1.0, y0, y0 + 4, sides)
	c.ring("stone2", ci, ck, ro + 2.0, ro - 1.0, y0 - 6, y0 - 1, sides)
	c.ring("stone2", ci, ck, ri, -1.0, y0, y0, sides)
	_openings(c, ci, ck, y0, ro, a_high, sides, turn)
	_crown(c, ci, ck, y0 + crown, ro, top, crown, sides)
	_string(c, ci, ck, y0, ro, top, sides)
	for s in 2:
		_stair(c, ci, ck, y0 + s * ST, ri, a_s + turn * PI * float(s), turn, sides, s == 0)
	# Where one looks out from on the third floor: in line with the door, so that one comes to it straight.
	var va := a_door - turn * 2.75
	var see := Vector2(cos(va), sin(va)) * 13.0
	for f in range(1, 3):
		_floor(c, ci, ck, y0 + f * ST, ri, a_s + turn * PI * float(f - 1), turn, sides, a_high, f, see)
	_stumps(c, ci, ck, y0, ri, a_high, sides, top)
	_door(c, ci, ck, y0, ro, sides, -turn)
	var rm := ro * PoiCanvas.S + 0.4
	D.sink(c, ox - rm, oz - rm, ox + rm, oz + rm, y0 - 6, "stone2")
	D.sink(c, ox - rm, oz - rm, ox + rm, oz + rm, y0, "stone2")
	D.steps(c, Vector2(ox - 0.06, oz + rm - 0.05), Vector2(0.0, 1.0), y0 + 1, 1.3)
	var off := wrapf(a_low - a_door, -PI, PI)               # what fell lies beside the door, never in it
	_fallen(c, ci, ck, ro, a_door + (signf(off) if off != 0.0 else turn) * maxf(absf(off), 1.25), sides)
	if float(c.traits.get("moss", 0.0)) >= 0.3:
		_ivy(c, ci, ck, y0, ro, sides, top)
	match by:
		1: _hall(c, ox + hs * (ro * PoiCanvas.S), oz, hs)
		2: _curtain(c, ox, oz, ro * PoiCanvas.S, turn)
		3: _second(c, hs * 8.4, c.rrange(-7.0, 2.0))
	_life(c, ci, ck, y0, ri, a_door, turn, spec, live)
	# The founder's stone beside the way.
	var sp := Vector2(turn * 1.9, 4.4)
	var i5 := c.vi(sp.x)
	var k5 := c.vk(sp.y)
	var g5 := c.ground_at(i5, k5)
	c.fill("stone2", i5 - 5, g5 - 3, k5 - 1, i5 + 4, g5 + 7, k5 + 1)
	c.fill("stone2", i5 - 5, g5 + 8, k5 - 1, i5 + 1, g5 + 9, k5 + 1)
	D.letters(c, i5 - 4, g5 + 7, k5 + 1, 8, 3, D.used(spec, "read"))
	# Something of its own to tell of, and what grows and lies about.
	var ways := PackedVector2Array([Vector2(0.0, 12.0), Vector2(0.0, 1.0), Vector2(sp.x, sp.y + 0.9)])
	Own.pick(c, ["tree", "bell", "chair", "pyre", "lamp", "cage", "masks", "well", "head"], -turn * c.rrange(6.4, 9.6), c.rrange(4.6, 9.4))
	Own.about(c, Vector2(ox, oz), Vector2(6.6, 6.6), Vector2(10.4, 12.0), c.rint(3, 7), ways)
	var spots: Array[Vector2] = []
	for q in 60:
		var a6 := a_low + turn * 0.7 + float(q) * 2.4
		spots.append(Vector2(ox, oz) + Vector2(cos(a6), sin(a6)) * (ro * PoiCanvas.S + (5.4 if by == 0 else 2.1) + float(q % 5) * 0.8))      # off the motte: a mound is not dug into
	var dp := D.bare(c, spots)
	D.tufts(c, ox, oz, 10.0, 50, "ground", 3, PackedVector2Array([dp, dp]))
	D.weather(c, spec, 0.45)
	var vp := Vector2(ox, oz) + see * PoiCanvas.S
	if D.used(spec, "view"):
		c.stand[c.vi(vp.x) + 4 + c.vk(vp.y) * c.sx] = y0 + ST * 2
		D.been_here(c, float(c.vi(vp.x) + 4 - c.cx) * PoiCanvas.S, vp.y)
	var up := func(kind: String, x: float, y: int, z: float, yaw: float) -> void: c.hook(kind, Vector3(x, float(y - c.gy) * PoiCanvas.S, z), yaw)
	up.call("act:view", vp.x, y0 + ST * 2, vp.y, PI * 0.5 - a_high)
	up.call("act:search", ox, y0 + 1, oz - 0.75, PI)
	D.hook(c, "act:read", sp.x - turn * 0.5, sp.y + 0.9, 0.0, PI)
	D.hook(c, "dig", dp.x, dp.y)
	up.call("way", ox, y0 + 1, oz + ro * PoiCanvas.S + 0.3, 0.0)
	up.call("way", ox, y0 + 1, oz + 1.6, 0.0)
	# The way up, for whoever is walked by hooks: along the middle of the stair, storey by storey.
	for w in range(0, 13):
		var a4 := a_s + turn * (0.12 + float(w) / 12.0 * (TAU - 0.12))
		var rw := (ri - 5.0) * PoiCanvas.S * (1.0 / maxf(absf(cos(a4)), absf(sin(a4))) if sides == 4 else 1.0)
		var h4 := int(float(w) / 12.0 * 2.0 * float(ST))
		up.call("way", ox + cos(a4) * rw, y0 + 1 + h4, oz + sin(a4) * rw, 0.0)
	up.call("inside", vp.x, y0 + ST * 2, vp.y, 0.0)            # the room one comes to is the third floor
	if live:
		up.call("person:squatter", ox + turn * 0.5, y0 + 1, oz - 0.6, 0.0)


## Slits below and arched windows above, on the side that stands and round it.
static func _openings(c: PoiCanvas, ci: int, ck: int, y0: int, ro: float, a_high: float, sides: int, turn: float) -> void:
	for s in range(1, 5):
		for q: int in [-1, 0, 1]:
			var a := a_high + float(q) * 0.95 + turn * float(s % 2) * 0.3
			if sides == 4:
				a = roundf(a / (PI * 0.5)) * PI * 0.5 + (0.0 if s < 3 else 0.12)
			var f := Vector2(cos(a), sin(a))
			var sd := Vector2(-f.y, f.x)
			var hw := 1 if s < 2 else 3
			var y := y0 + s * ST + 7
			var hv := 9 if s < 2 else 13
			if s >= 4 and q != 0:
				continue
			for w in range(-hw, hw + 1):
				for d in range(int(ro - WALL) - 3, int(ro * (1.42 if sides == 4 else 1.09)) + 3):
					var p := Vector2(ci, ck) + f * float(d) + sd * float(w)
					var cut := hv - (absi(w) * absi(w) / 3 if s >= 2 else 0)
					c.clear(int(roundf(p.x)), y, int(roundf(p.y)), int(roundf(p.x)), y + cut, int(roundf(p.y)))


## What is left of the head: corbels, a walk and merlons where the wall still reaches that high.
static func _crown(c: PoiCanvas, ci: int, ck: int, y: int, ro: float, top: Callable, crown: int, sides: int) -> void:
	var rr := int(ro) + 4
	for dk in range(-rr, rr + 1):
		for di in range(-rr, rr + 1):
			var d := c._dist(di, dk, sides)
			if d > ro + 3.0 or d <= ro - 3.0:
				continue
			var a := atan2(float(dk), float(di))
			if int(top.call(a)) < crown + 2:
				continue
			var arc := int(floor((a + PI) * ro / 4.0))
			if d > ro:
				if arc % 2 == 0:
					c.fill("stone2", ci + di, y - 5 + int(d - ro), ck + dk, ci + di, y - 1, ck + dk)
				c.fill("stone", ci + di, y, ck + dk, ci + di, y + 5, ck + dk)
				if (arc / 2) % 2 == 0 and c.h(arc / 4, 77) < 0.75:
					c.fill("stone", ci + di, y + 6, ck + dk, ci + di, y + 11, ck + dk)


## A string course at each floor, a voxel proud.
static func _string(c: PoiCanvas, ci: int, ck: int, y0: int, ro: float, top: Callable, sides: int) -> void:
	var rr := int(ro) + 2
	for dk in range(-rr, rr + 1):
		for di in range(-rr, rr + 1):
			var d := c._dist(di, dk, sides)
			if d > ro + 1.0 or d <= ro:
				continue
			var t := int(top.call(atan2(float(dk), float(di))))
			for s in range(1, 4):
				if t > s * ST + 2:
					c.fill("stone2", ci + di, y0 + s * ST - 1, ck + dk, ci + di, y0 + s * ST, ck + dk)


## Half a turn of stone steps against the inner wall, up one storey.
static func _stair(c: PoiCanvas, ci: int, ck: int, y0: int, ri: float, a0: float, turn: float, sides: int, first: bool) -> void:
	var rr := int(ri) + 1
	for dk in range(-rr, rr + 1):
		for di in range(-rr, rr + 1):
			var d := c._dist(di, dk, sides)
			if d > ri or d < ri - 11.0:
				continue
			var u := fposmod((atan2(float(dk), float(di)) - a0) * turn, TAU) / PI
			if u >= 1.0:
				continue
			var st := int(u * float(ST)) + 1
			var lo := 0 if first and u < 0.3 else maxi(st - 5, 0)
			c.fill_id(c.shade("stone", st / 6, 0, 6), ci + di, y0 + lo, ck + dk, ci + di, y0 + st - 1, ck + dk)


## A floor of boards on joists with the well of the stair left open; the third keeps only the half on the wall that stands.
static func _floor(c: PoiCanvas, ci: int, ck: int, y: int, ri: float, a0: float, turn: float, sides: int, a_high: float, f: int, see: Vector2) -> void:
	var rr := int(ri) + 1
	for dk in range(-rr, rr + 1):
		for di in range(-rr, rr + 1):
			var d := c._dist(di, dk, sides)
			if d > ri:
				continue
			var a := atan2(float(dk), float(di))
			var u := fposmod((a - a0) * turn, TAU) / PI
			# Over the last part of the flight below there is no floor: headroom.
			if d >= ri - 13.0 and u < 1.0 and u > 0.12:
				continue
			var gone := VoxelVolume.value_noise(float(di) / 8.0 + 40.0, float(dk) / 8.0 + 40.0, c.seed_v + f)
			if d < ri - 11.0 and not _kept(di, dk, a0, turn, ri, see) and gone < (0.24 if f == 1 else 0.2):
				continue
			if f == 2:
				var off := absf(angle_difference(a, a_high))
				if off > 1.95 + (gone - 0.5) * 0.8 and d > 6.0 and not _kept(di, dk, a0, turn, ri, see):
					continue
			c.fill_id(c.shade("plank" if (di / 6 + 50) % 5 != 0 else "deadwood", di / 6, 4), ci + di, y - 1, ck + dk, ci + di, y - 1, ck + dk)
			if posmod(dk, 8) < 2:
				c.fill("timber", ci + di, y - 3, ck + dk, ci + di, y - 2, ck + dk)


## The boards that bear: from the head of the stair to where one looks out, and round it.
static func _kept(di: int, dk: int, a0: float, turn: float, ri: float, see: Vector2) -> bool:
	var a := a0 + turn * (PI + 0.08)
	var p := Vector2(di, dk)
	return Geometry2D.get_closest_point_to_segment(p, Vector2(cos(a), sin(a)) * (ri - 6.0), see).distance_to(p) < 6.0


## Joist stumps of the lost floors, a nest or two on them.
static func _stumps(c: PoiCanvas, ci: int, ck: int, y0: int, ri: float, a_high: float, sides: int, top: Callable) -> void:
	for s: int in [3, 4]:
		for q in range(-3, 4):
			var a := a_high + float(q) * 0.36
			if int(top.call(a)) < s * ST + 6 or c.h(q + 9, s, 5) < 0.2:
				continue
			var f := Vector2(cos(a), sin(a))
			var reach := ri * (1.0 / maxf(absf(f.x), absf(f.y)) if sides == 4 else (1.04 if sides == 8 else 1.0))
			var ln := 4.0 + c.h(q + 9, s, 6) * 9.0
			var p := Vector2(ci, ck) + f * (reach + 2.0)
			var e := Vector2(ci, ck) + f * (reach - ln)
			D.line(c, "deadwood", Vector3(p.x, y0 + s * ST - 3, p.y), Vector3(e.x, y0 + s * ST - 3 - int(ln * 0.12), e.y), 2)
			if s == 3 and (q == 0 or q == 2):
				var n := Vector2(ci, ck) + f * (reach - 3.0)
				c.disc("straw", int(n.x), int(n.y), 3.0, y0 + s * ST - 1, y0 + s * ST - 1, 1)
				c.ring("deadwood", int(n.x), int(n.y), 3.4, 1.8, y0 + s * ST, y0 + s * ST)
				c.fill("dark", int(n.x), y0 + s * ST, int(n.y), int(n.x) + 1, y0 + s * ST + 1, int(n.y))
				c.hook("beast:crow", c.at_m(int(n.x), y0 + s * ST + 2, int(n.y)), a_high)


## The door: an arched way through the wall with a stone surround, a hinge and half a leaf inside.
static func _door(c: PoiCanvas, ci: int, ck: int, y0: int, ro: float, sides: int, hinge: float) -> void:
	var kf := ck + int(ro)
	for w in range(-7, 8):
		var t := 20 - (absi(w) * absi(w)) / 6
		c.fill("stone2", ci + w, y0, kf - 1, ci + w, y0 + t, kf + 1)
	for w2 in range(-5, 5):
		var t2 := 17 - int(pow(absf(float(w2) + 0.5), 2.0) / 5.0)
		c.clear(ci + w2, y0 + 1, kf - int(WALL) - 2, ci + w2, y0 + t2, kf + 2)
		c.fill("stone2", ci + w2, y0, kf - int(WALL) - 1, ci + w2, y0, kf + 2)
	var hi := ci - 6 if hinge > 0.0 else ci + 5           # half a leaf, on the side where the stair does not begin
	c.fill("door", hi, y0 + 1, kf - int(WALL) - 6, hi, y0 + 12, kf - int(WALL) - 1)
	c.fill("rust", hi, y0 + 9, kf - int(WALL) - 6, hi, y0 + 9, kf - int(WALL) - 1)


## The side that fell: a tongue of rubble outward, and one piece of the crown lying whole in the grass.
static func _fallen(c: PoiCanvas, ci: int, ck: int, ro: float, a_low: float, sides: int) -> void:
	var f := Vector2(cos(a_low), sin(a_low))
	var m := Vector2(float(ci - c.cx), float(ck - c.cz)) * PoiCanvas.S
	var r := ro * PoiCanvas.S * (1.15 if sides == 4 else 1.0)
	D.tongue(c, m + f * (r + 0.4), m + f * (r + 5.0), 1.7, 1.6, 6)
	var p := m + f.rotated(0.5) * (r + 3.4)
	p = p.clamp(-c.half + Vector2(2.0, 2.0), c.half - Vector2(2.0, 2.0))
	var i := c.vi(p.x)
	var k := c.vk(p.y)
	var g := c.ground_at(i, k)
	c.courses("stone", i - 7, g - 1, k - 3, i + 6, g + 4, k + 2)
	for q in 3:
		c.courses("stone", i - 7 + q * 5, g + 5, k - 3, i - 5 + q * 5, g + 8, k + 2)


## Ivy down the outside from the broken edge, thinning to the ground.
static func _ivy(c: PoiCanvas, ci: int, ck: int, y0: int, ro: float, sides: int, top: Callable) -> void:
	var rr := int(ro) + 2
	for dk in range(-rr, rr + 1):
		for di in range(-rr, rr + 1):
			var d := c._dist(di, dk, sides)
			if d > ro + 1.0 or d <= ro:
				continue
			var a := atan2(float(dk), float(di))
			var n := VoxelVolume.value_noise(a * 2.6 + 30.0, 8.0, c.seed_v + 31)
			if n < 0.56 or absf(angle_difference(a, PI * 0.5)) < 0.35:
				continue
			var t := int(top.call(a))
			var hv := int(float(t) * clampf((n - 0.5) * 2.6, 0.1, 0.95)) + int(c.h((di + 60) / 3, (dk + 60) / 3, 3) * 9.0)
			# In clumps of three: a strand of single leaves costs more than the wall it hangs on.
			for y in range(0, mini(hv, t - 3), 3):
				if c.h((di + 60) / 3, y0 + y, (dk + 60) / 3) < 0.75 - 0.35 * float(y) / float(hv):
					c.fill_id(c.shade("leaf", (di + 60) / 3, y, (dk + 60) / 3), ci + di, y0 + y, ck + dk, ci + di, y0 + y + 2, ck + dk)


## The footings of the hall that leaned on the tower: one gable end with its window, the rest knee high.
static func _hall(c: PoiCanvas, x: float, z: float, turn: float) -> void:
	var x1 := x + turn * 6.2
	x1 = clampf(x1, -c.half.x + 0.6, c.half.x - 0.6)
	var sd := c.seed_v
	for e: Array in [[x + turn * -0.3, z - 2.6, x1, z - 2.1], [x + turn * -0.3, z + 2.1, x1, z + 2.6]]:
		var i0 := c.vi(minf(e[0], e[2]))
		var i1 := c.vi(maxf(e[0], e[2]))
		for i in range(i0, i1 + 1):
			var t := 3 + int(VoxelVolume.value_noise(float(i) / 6.0, e[1], sd) * 12.0)
			if e[1] > z and absi(i - (i0 + i1) / 2) < 6:
				continue
			var g := c.ground_at(i, c.vk(e[1]))
			for y in range(-4, t, 2):
				c.fill_id(c.shade("stone", (i + (y & 2) * 2) / 5, y, 2), i, g + y, c.vk(e[1]), i, g + y + 1, c.vk(e[3]))
	var gx := c.vi(x1)
	var gb := D.high(c, x1, z, 2.4)
	for k in range(c.vk(z - 2.6), c.vk(z + 2.6)):
		var d := absf(float(k - c.vk(z))) * PoiCanvas.S
		var t2 := int((5.2 - d * 1.1) * 8.0) - int(VoxelVolume.value_noise(float(k) / 5.0, 4.0, sd + 2) * 9.0) - (12 if k > c.vk(z + 1.2) else 0)
		for y in range(mini(c.ground_at(gx, k) - gb - 4, 0) & ~1, t2, 2):
			if d < 0.55 and y > 13 and y < 30 - int(d * 8.0):
				continue
			c.fill_id(c.shade("stone", (k + (y & 2) * 2) / 5, y, 4), gx - 3, gb + y, k, gx, gb + y + 1, k)


## The stump of a second tower, fallen long before this one, waist to head high.
static func _second(c: PoiCanvas, x: float, z: float) -> void:
	var y := D.high(c, x, z, 2.4)
	var sd := c.seed_v
	var r := c.rrange(17.0, 22.0)
	D.broken_ring(c, c.vi(x), c.vk(z), r, r - 6.0, y, func(a: float) -> int: return 4 + int(VoxelVolume.value_noise(a * 1.7 + 9.0, 2.0, sd + 44) * 22.0), 0)
	D.sink(c, x - 2.9, z - 2.9, x + 2.9, z + 2.9, y, "stone2")
	D.tongue(c, Vector2(x, z), Vector2(x + signf(x) * -1.6, z + 2.2), 1.0, 0.7, 4)
	c.take(x, z, 2.9, 2.9)


## A stub of the curtain wall to each side, ending in broken courses, and the gate post.
static func _curtain(c: PoiCanvas, x: float, z: float, r: float, turn: float) -> void:
	var sd := c.seed_v
	for s: float in [-1.0, 1.0]:
		var ln := c.rrange(1.6, 6.4)
		for q in int(ln * 8.0):
			var i := c.vi(x + s * (r - 0.4)) + int(s) * q
			if absi(i - c.cx) > int(c.half.x * 8.0) - 2:
				break
			var k := c.vk(z) + q / 5
			var t := int(lerpf(26.0, 5.0, float(q) / (ln * 8.0)) + (VoxelVolume.value_noise(float(q) / 7.0, s + 5.0, sd) - 0.5) * 12.0)
			var g := c.ground_at(i, k)
			for y in range(-4, maxi(t, 2), 2):
				c.fill_id(c.shade("stone", (q + (y & 2) * 2) / 5, y, int(s)), i, g + y, k - 3, i, g + y + 1, k + 2)
			if q % 11 < 6 and t > 18:
				c.fill("stone", i, g + t, k + 1, i, g + t + 3, k + 2)
		D.tongue(c, Vector2(x + s * (r + ln * 0.6), z + 1.6), Vector2(x + s * (r + ln), z + 2.2), 0.7, 0.7, 3)


## Who slept here: a bed of straw, a cold fire, a chest broken open; and the astronomer's rings, where there was one.
static func _life(c: PoiCanvas, ci: int, ck: int, y0: int, ri: float, a_door: float, turn: float, spec: Dictionary, live: bool) -> void:
	for dk in range(-int(ri) + 2, int(ri) - 1):
		for di in range(-int(ri) + 2, int(ri) - 1):
			c.stand[ci + di + (ck + dk) * c.sx] = y0 + 1
	var x := float(ci - c.cx) * PoiCanvas.S
	var z := float(ck - c.cz) * PoiCanvas.S
	D.put(c, "bedroll", x - turn * 1.6, z - 0.6, 0, {})
	D.on(c, y0 + 1, func() -> void:
		D.box(c, "straw", x - 1.0, 0.0, z - 2.3, x + 0.4, 0.125, z - 1.5)
		if D.used(spec, "robbed"):
			D.box(c, "plank", x - 0.4, 0.0, z - 2.0, x + 0.4, 0.125, z - 1.6)
			D.stone(c, x - turn * 0.6, z - 2.4, 0.3, 0.3))
	D.put(c, "fire", x + turn * 1.5, z - 0.6, 0, {"r": 0.45})
	if not D.used(spec, "robbed"):
		D.put(c, "chest", x + turn * 0.9, z - 2.3, 0, {})
	if live:
		D.put(c, "banner", x + turn * 1.9, z + ri * PoiCanvas.S + 2.2, 0, {"h": 2.6})
	if c.h(3, 14, 15) < 0.4:
		# The rings: three hoops of brass about a stone that still gives a little light.
		var a := a_door - turn * 1.1
		var p := Vector2(ci, ck) + Vector2(cos(a), sin(a)) * (ri * 0.42)
		var y := y0 + ST * 2
		var i := int(p.x)
		var k := int(p.y)
		c.fill("rust", i, y, k, i, y + 5, k)
		c.disc("rust", i, k, 2.0, y, y, 1)
		for q in 40:
			var b := float(q) * TAU / 40.0
			c.fill(D.GILT, i + int(roundf(cos(b) * 6.0)), y + 11 + int(roundf(sin(b) * 6.0)), k, i + int(roundf(cos(b) * 6.0)), y + 11 + int(roundf(sin(b) * 6.0)), k)
			c.fill(D.GILT, i, y + 11 + int(roundf(sin(b) * 5.0)), k + int(roundf(cos(b) * 5.0)), i, y + 11 + int(roundf(sin(b) * 5.0)), k + int(roundf(cos(b) * 5.0)))
		c.fill("rust", i, y + 5, k, i, y + 10, k)
		c.fill("crystal", i - 1, y + 10, k - 1, i + 1, y + 12, k + 1)
		c.lamp_light("crystal", c.at_m(i, y + 13, k), 1.0, 7.0)
