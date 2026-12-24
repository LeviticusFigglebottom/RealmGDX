extends RefCounted
## The hillfort: rings of earth bank with the ditch between them, a rotted palisade along the inner crest, a gate that does
## not lie in line with the gap before it, and round houses on the level inside. By seed two rings of turf, three close
## ones, or a rampart faced with dry stone; oval, never round. It lies empty (stumps, fallen roofs, one house with half its
## thatch), or somebody uses it again (`occupied`: new stakes in the old line, a watch over the gate, smoke, a banner);
## burnt, its stakes are char.

const D := preload("res://world/pois/bodies/dg/dg_draw_a.gd")
const FLOOR := 1.0              # the level inside, over the ground outside


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var live := D.lived(c, spec)
	var burnt := D.used(spec, "burnt")
	var plan := c.rint(0, 2)
	var side := 1.0 if c.r01() < 0.5 else -1.0
	var cr := Vector2(c.rrange(9.2, 10.8), c.rrange(8.2, 9.2))   # the inner crest: half its length and breadth
	var rc := c.rrange(3.0, 6.0)                            # ... and how round its corners are
	var wide := c.rrange(5.1, 5.6)                          # from the inner crest to the outer
	var mid := Vector2(0.0, 18.4 - wide - cr.y)             # the outer crest always comes to the same line in front
	var h2 := c.rrange(2.6, 3.1)
	var h1 := c.rrange(1.2, 1.7) * (0.8 if live else 1.0)
	var g1 := 0.0                                           # the outer gap, on the way in
	var g2 := -side * c.rrange(1.8, 3.2)                    # the gate
	var sd := c.seed_v
	# How far out of the inner crest a point lies. Long straight sides and round corners: men dug from corner to corner.
	var out_of := func(p: Vector2) -> float:
		var q := (p - mid).abs() - cr + Vector2(rc, rc)
		return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - rc
	var ring_at := func(e: float, a: float) -> Vector2:
		var f := Vector2(cos(a), sin(a))
		var lo := 0.0
		var hi := 40.0
		for _t in 14:
			var m := (lo + hi) * 0.5
			if float(out_of.call(mid + f * m)) < e:
				lo = m
			else:
				hi = m
		return mid + f * lo
	var ga := Vector2(g2, cr.y).angle()
	# In the ditch, clear of the way: a hole somebody began, down to the bare earth.
	var dp: Vector2 = ring_at.call(3.6, ga + side * 0.5)
	# The gate lies on the crest's own line; the way up inside starts beside it.
	var gz0: float = (ring_at.call(0.0, ga) as Vector2).y
	var va := ga + side * -0.75
	var way_a: Vector2 = ring_at.call(-4.4, va)
	var way_b: Vector2 = ring_at.call(-0.7, va - side * 0.42)
	var rule := func(x: float, z: float) -> float:
		var d: float = out_of.call(Vector2(x, z))
		var n := (VoxelVolume.value_noise(floorf(x * 0.25) * 0.7 + 60.0, floorf(z * 0.25) * 0.7 + 60.0, sd + 3) - 0.5) * (0.0 if live else 0.7)          # kept banks are even ones
		var out := FLOOR if d < 0.0 else 0.0
		if plan == 2:
			# A rampart with a sheer stone face outside and a turf slope inside.
			if d < 0.7 and d > -3.2:
				out = maxf(out, h2 + 0.3 + n * 0.8 if d > -0.9 else h2 + 0.3 + (d + 0.9) * 0.85)
		else:
			out = maxf(out, _bank(d, h2 + n * 0.5, 3.3))
		# The way up to the crest inside runs aslant, one foot up for two along.
		var on := Geometry2D.get_closest_point_to_segment(Vector2(x, z), way_a, way_b)
		if on.distance_to(Vector2(x, z)) < 0.85:
			out = lerpf(FLOOR, h2, clampf(way_a.distance_to(on) / (way_a.distance_to(way_b) - 0.7), 0.0, 1.0))
		if z > mid.y:
			out = _gap(out, absf(x - g2), 1.5, clampf((1.8 - d) / 4.5, 0.0, 1.0) * FLOOR if d < 3.0 else 0.0, d)
		var o := _bank(d - wide, h1 + n * 0.5, 2.5)
		if plan == 1:
			o = maxf(o * 0.9, _bank(d - 3.4, h1 * 0.95 + n * 0.4, 1.9))
		if z > mid.y:
			o = _gap(o, absf(x - lerpf(g2, g1, clampf((d - 1.0) / (wide - 1.0), 0.0, 1.0))), 1.6, 0.0, 99.0)
		out = maxf(out, o)
		out = minf(out, maxf(dp.distance_to(Vector2(x, z)) - 0.8, 0.0) * 0.85)
		return out if out > 0.06 else 0.0
	# Round the level: houses where they stood, their doors to the middle, each on a floor of its own.
	var n2 := 2 if live else c.rint(2, 3) + (1 if plan == 0 else 0)
	var a0 := -PI * 0.5 + c.rrange(-0.3, 0.3)
	var homes: Array[Vector2] = []
	var radii: Array[float] = []
	var pads: Array[Vector4] = [Vector4(mid.x, mid.y + 0.6, 2.6, FLOOR)]
	for q2 in n2:
		var a2 := a0 + (float(q2) - float(n2 - 1) * 0.5) * (1.05 if n2 == 4 else 1.25)
		var r := c.rrange(2.1, 2.5) if q2 != 1 else 2.8
		var p: Vector2 = ring_at.call(-3.0 - r, a2)
		homes.append(p)
		radii.append(r)
		pads.append(Vector4(p.x, p.y, r + 0.7, FLOOR))
	# Banks in half-metre steps, too high to run up; the gate and the way up to the crest inside in single voxels.
	D.land(c, Rect2(-c.half.x, -c.half.y, c.half.x * 2.0, c.half.y * 2.0), rule, "ground", "soil", "stone" if plan == 2 else "soil", pads, 4, 4, func(x: float, z: float) -> bool:
		if z > gz0 - 4.0 and z < gz0 + 3.0 and absf(x - g2) < 1.7:
			return true
		var on_way := Geometry2D.get_closest_point_to_segment(Vector2(x, z), way_a, way_b)
		return on_way.distance_to(Vector2(x, z)) < 0.9)
	_palisade(c, ring_at, 0.4 if plan == 2 else 0.0, ga, live, burnt, D.wear(spec))
	# The outer crest keeps only stumps.
	if plan != 1 and not live:
		for q in 40:
			var a3 := float(q) * TAU / 40.0
			var p3: Vector2 = ring_at.call(wide, a3)
			if (p3.y > mid.y and absf(p3.x - g1) < 3.4) or c.h(q, 17) < 0.55:
				continue
			var i3 := c.vi(p3.x)
			var k3 := c.vk(p3.y)
			c.fill("deadwood", i3, c.ground_at(i3, k3) - 1, k3, i3 + 1, c.ground_at(i3, k3) + int(c.h(q, 18) * 6.0), k3 + 1)
	var gz: float = (ring_at.call(0.0, ga) as Vector2).y
	D.on(c, c.ground_m(g2, gz - 1.6) - c.vn(FLOOR), func() -> void: _gate(c, g2, gz, live, burnt, D.wear(spec)))
	D.trail(c, PackedVector2Array([Vector2(g2, gz + 1.4), Vector2(g2, gz - 3.0), mid + Vector2(0.0, 2.0)]), 1.4)
	for q3 in n2:
		var keep := (2 if q3 < 2 else 0) if live else (1 if q3 == 1 else 0)
		D.roundhouse(c, homes[q3].x, homes[q3].y, radii[q3], (mid - homes[q3]).angle(), keep)
		if burnt:
			D.patch(c, "ash", homes[q3].x, homes[q3].y, radii[q3], radii[q3])
	_middle(c, live, mid)
	# The way up the bank inside, for the view over it.
	var vp := way_b
	D.trail(c, PackedVector2Array([mid + Vector2(0.0, 2.0), way_a, vp]), 0.9)
	D.tufts(c, mid.x, mid.y, cr.x + wide, 40, "ground", 3)
	if plan == 2:
		for q4 in 26:
			var a4 := c.rrange(0.0, TAU)
			var p4: Vector2 = ring_at.call(1.3 + c.r01() * 1.2, a4)
			if p4.y < mid.y or absf(p4.x - g2) > 2.6:
				D.stone(c, p4.x, p4.y, c.rrange(0.25, 0.5), c.rrange(0.2, 0.45), "rubble")
	if D.used(spec, "robbed"):
		for h: Vector2 in homes:
			var q5 := mid + ((h - mid) * 0.6).rotated(0.5)
			c.blob("soil", Vector3(c.vi(q5.x), c.ground_m(q5.x, q5.y), c.vk(q5.y)), Vector3(5.0, 3.0, 4.0), 0.3, true)
	# The stone at the gap: whose hill it was, in strokes along its edge.
	var sp := Vector2(-side * 2.3, 21.0)
	var i5 := c.vi(sp.x)
	var k5 := c.vk(sp.y)
	var g5 := c.ground_at(i5, k5)
	c.fill("stone", i5 - 4, g5 - 3, k5 - 2, i5 + 3, g5 + 9, k5 + 1)
	c.fill("stone", i5 - 3, g5 + 10, k5 - 2, i5 + 2, g5 + 13, k5 + 1)
	D.letters(c, i5 - 2, g5 + 11, k5 + 1, 5, 5, D.used(spec, "read"))
	if D.used(spec, "view"):
		D.been_here(c, vp.x + 0.9, vp.y)
	if live:
		D.hook(c, "person:keeper", mid.x + 1.4, mid.y + 2.0, 0.0, 0.0)
		D.on(c, c.ground_m(g2, gz - 1.6), func() -> void: c.hook("person:watch", Vector3(g2, 3.375, gz - 0.7)))
	D.crows(c, g2, gz, 2, 2.0)
	D.weather(c, spec, 0.0 if live else 0.5)
	D.hook(c, "act:search", lerpf(mid.x, homes[1].x, 0.72), lerpf(mid.y, homes[1].y, 0.72))
	D.hook(c, "act:view", vp.x, vp.y, 0.0, atan2(vp.x - mid.x, vp.y - mid.y))
	D.hook(c, "act:read", sp.x + side * 0.9, sp.y + 0.8, 0.0, PI)
	D.hook(c, "dig", dp.x, dp.y)
	D.hook(c, "inside", homes[1].x, homes[1].y)
	for w: float in [0.45, 0.62, 0.8]:
		D.hook(c, "way", lerpf(mid.x, homes[1].x, w), lerpf(mid.y, homes[1].y, w))


static func _bank(d: float, hv: float, w: float) -> float:
	var t := clampf(1.0 - absf(d) / w, 0.0, 1.0)
	return hv * minf(t * 1.22, 1.0) if t > 0.0 else 0.0


## A bank cut by a way through: its ends slope down to the way over a metre and a half.
static func _gap(h: float, off: float, hw: float, way: float, d: float) -> float:
	if off <= hw:
		return way if d > -4.0 else maxf(h, way)
	return minf(h, maxf(way, 0.0) + (off - hw) * 1.05 + (FLOOR if d < -1.5 else 0.0)) if off < hw + 3.2 else h


static func _palisade(c: PoiCanvas, ring_at: Callable, r: float, ga: float, live: bool, burnt: bool, worn: float) -> void:
	var pts := PackedVector2Array()
	var free := 0.21
	for q in 73:
		pts.append(ring_at.call(r, ga + free + (TAU - free * 2.0) * float(q) / 72.0))
	var sd := c.seed_v
	var w := 0.12 if live else 0.44 + worn * 0.26
	D.stakes(c, pts, 2.0 if live else 2.3, func(t: float) -> float:
		var n := VoxelVolume.value_noise(t * 26.0, 7.0, sd + 21)
		if live:
			return 1.0 if n > w else 0.0
		if n < w * 0.62:
			return 0.0
		return 1.0 if n > w + 0.22 else 0.25 + VoxelVolume.hash3(int(t * 400.0), sd, 5) * 0.6, "char" if burnt else "timber", 3 if live else 5)


## The gate: two pairs of great posts and what is left of its leaves; a watch over it where somebody keeps it.
static func _gate(c: PoiCanvas, x: float, z: float, live: bool, burnt: bool, worn: float) -> void:
	var role := "char" if burnt else ("timber" if live else "deadwood")
	var tops := {}
	for sx: float in [-1.75, 1.5]:
		for sz: float in [-1.75, 0.25]:
			var i := c.vi(x + sx)
			var k := c.vk(z + sz)
			var g := mini(c.ground_at(i, k), c.vy(FLOOR))
			var t := c.vy(FLOOR + (4.6 if live else (3.3 if sz > 0.0 or c.h(i, k, 4) < 0.5 else 1.4)))
			c.fill(role, i, g - 3, k, i + 2, t, k + 2)
			tops[Vector2(sx, sz)] = t
	var yb := FLOOR + 3.0
	if worn < 0.9:
		D.box(c, role, x - 2.1, yb, z + 0.25, x + 2.1, yb + 0.375, z + 0.625, "bands")
		# A bull's skull on the lintel, or a carved one.
		var y := c.vy(yb) + 1
		var s := "bone" if c.gore != "off" else "timber"
		var kz := c.vk(z + 0.625)
		c.fill(s, c.vi(x) - 1, y - 3, kz, c.vi(x), y + 1, kz)
		c.fill(s, c.vi(x) - 4, y + 2, kz, c.vi(x) + 3, y + 2, kz)
		c.fill(s, c.vi(x) - 5, y + 3, kz, c.vi(x) - 5, y + 4, kz)
		c.fill(s, c.vi(x) + 4, y + 3, kz, c.vi(x) + 4, y + 4, kz)
	if live:
		D.box(c, "plank", x - 1.875, yb + 0.25, z - 1.875, x + 1.875, yb + 0.375, z + 0.75)
		for e: float in [-1.875, 1.75]:
			D.box(c, "timber", x + e, yb + 1.125, z - 1.75, x + e + 0.125, yb + 1.25, z + 0.625)
		D.box(c, "timber", x - 1.875, yb + 1.125, z + 0.5, x + 1.875, yb + 1.25, z + 0.625)
		for t2 in 9:
			var hw := 2.25 - float(t2) * 0.25
			D.box(c, "roof", x - hw, FLOOR + 4.6 + float(t2) * 0.125, z - 2.1, x + hw, FLOOR + 4.85 + float(t2) * 0.125, z + 1.0)
		D.put(c, "banner", x + 2.4, z - 0.6, 0, {"h": 6.0})
		# Up to the watch by a ladder at the back.
		for r in 11:
			D.box(c, "timber", x + 0.9, FLOOR + 0.25 + float(r) * 0.25, z - 2.0, x + 1.5, FLOOR + 0.375 + float(r) * 0.25, z - 1.875)
		for e2: float in [0.875, 1.5]:
			D.box(c, "timber", x + e2, FLOOR, z - 2.0, x + e2 + 0.125, FLOOR + 3.6, z - 1.875)
	else:
		# One leaf of the gate still leans on its post; the other lies grown over beside the way.
		var i2 := c.vi(x - 1.5)
		var g2 := c.ground_at(i2, c.vk(z - 0.4))
		for q in 5:
			c.fill(role, i2 - 1, g2, c.vk(z - 1.4) + q * 2, i2 - 1, g2 + 13 - c.rint(0, 6), c.vk(z - 1.4) + q * 2 + (1 if q < 4 else 0))
	c.take(x, z, 2.2, 2.2)


## The middle of the level: a fire where somebody lives, a hearth gone cold where not, and the chief's stone.
static func _middle(c: PoiCanvas, live: bool, m: Vector2) -> void:
	D.put(c, "fire", m.x, m.y + 0.4, 0, {"r": 0.7})
	D.stone(c, m.x - 1.6, m.y - 0.4, 0.45, 0.4)
	D.stone(c, m.x + 1.5, m.y - 0.6, 0.4, 0.4)
	var i := c.vi(m.x - 0.2)
	var k := c.vk(m.y - 2.2)
	var g := c.ground_at(i, k)
	var t := c.rint(17, 23)
	for y in t:
		var w := 3 if y < t * 2 / 3 else 2
		c.fill_id(c.shade("stone", y / 5, 3), i - w, g + y, k - 1, i + w - 1, g + y, k + 1)
	if live:
		for q in 1:
			D.put(c, "tent", m.x + (5.0 if q == 0 else -5.2), m.y + 2.0 + float(q), 1 if q == 0 else 3, {})
		D.put(c, "crates", m.x + 2.6, m.y - 2.6)
		D.put(c, "weapons", m.x + 2.3, m.y + 1.9)
