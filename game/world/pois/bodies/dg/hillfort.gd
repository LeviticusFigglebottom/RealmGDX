extends RefCounted
## The hillfort: rings of earth bank with the ditch between them, a rotted palisade along the inner crest, a gate that does
## not lie in line with the gap before it, and round houses on the level inside. By seed two rings of turf, three close
## ones, or a rampart faced with dry stone; oval, never round. It lies empty (stumps, fallen roofs, one house with half its
## thatch), or somebody uses it again (`occupied`: new stakes in the old line, a watch over the gate, smoke, a banner);
## burnt, its stakes are char.

const D := preload("res://world/pois/bodies/dg/dg_draw_a.gd")
const FLOOR := 1.25             # the level inside, over the ground outside


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var live := D.lived(c)
	var burnt := D.used(spec, "burnt")
	var plan := c.rint(0, 2)
	var side := 1.0 if c.r01() < 0.5 else -1.0
	var ph := c.rrange(0.0, TAU)
	var oval := c.rrange(0.06, 0.12)
	var r2 := c.rrange(12.6, 14.2)                          # the inner crest
	var r1 := r2 + c.rrange(6.2, 6.9)                       # the outer crest
	var h2 := c.rrange(2.7, 3.3)
	var h1 := c.rrange(1.5, 2.0)
	var g1 := side * c.rrange(1.4, 2.4)                     # the outer gap
	var g2 := -side * c.rrange(1.8, 3.2)                    # the gate
	var sd := c.seed_v
	var shape := func(p: Vector2) -> float:
		var a := p.angle()
		return p.length() / (1.0 + oval * (cos(2.0 * a + ph) + 0.4 * cos(3.0 * a + ph * 2.0)))
	var ring_at := func(rad: float, a: float) -> Vector2:
		return Vector2(cos(a), sin(a)) * rad * (1.0 + oval * (cos(2.0 * a + ph) + 0.4 * cos(3.0 * a + ph * 2.0)))
	var ga := Vector2(g2, r2).angle()
	# In the ditch, clear of the way: a hole somebody began, down to the bare earth.
	var dp: Vector2 = ring_at.call(r2 + 3.5 if plan != 1 else r1 - 1.8, ga + side * 0.42)
	var rule := func(x: float, z: float) -> float:
		var d: float = shape.call(Vector2(x, z))
		var n := (VoxelVolume.value_noise(x * 0.3 + 60.0, z * 0.3 + 60.0, sd + 3) - 0.5) * 0.7
		var out := 0.0
		if d < r2:
			out = FLOOR
		if plan == 2:
			# A rampart with a sheer stone face outside and a turf slope inside.
			if d < r2 + 0.7 and d > r2 - 3.2:
				out = maxf(out, minf(h2 + 0.3 + n * 0.8, h2 + 0.3 - (r2 - 0.9 - d) * 0.85 if d < r2 - 0.9 else 99.0))
		else:
			out = maxf(out, _bank(d - r2, h2 + n * 0.5, 3.3))
		if z > 0.0:
			out = _gap(out, absf(x - g2), 1.5, clampf((r2 + 1.8 - d) / 4.5, 0.0, 1.0) * FLOOR if d < r2 + 3.0 else 0.0, d, r2)
		var o := _bank(d - r1, h1 + n * 0.5, 2.5)
		if plan == 1:
			o = maxf(o * 0.9, _bank(d - r2 - 3.4, h1 * 0.95 + n * 0.4, 1.9))
		if z > 0.0:
			var gx := lerpf(g2, g1, clampf((d - r2 - 1.0) / (r1 - r2 - 1.0), 0.0, 1.0))
			o = _gap(o, absf(x - gx), 1.6, 0.0, 99.0, 0.0)
		out = maxf(out, o)
		out = minf(out, maxf(dp.distance_to(Vector2(x, z)) - 0.8, 0.0) * 0.85)
		return out if out > 0.06 else 0.0
	D.land(c, Rect2(-c.half.x, -c.half.y, c.half.x * 2.0, c.half.y * 2.0), rule, "ground", "soil", "stone" if plan == 2 else "soil")
	_palisade(c, ring_at, r2 - (0.4 if plan == 2 else 0.0), ga, live, burnt)
	# The outer crest keeps only stumps.
	if plan != 1:
		for q in 60:
			var a3 := float(q) * TAU / 60.0
			var p3: Vector2 = ring_at.call(r1, a3)
			if (p3.y > 0.0 and absf(p3.x - g1) < 2.4) or c.h(q, 17) < 0.55:
				continue
			var i3 := c.vi(p3.x)
			var k3 := c.vk(p3.y)
			c.fill("deadwood", i3, c.ground_at(i3, k3) - 1, k3, i3 + 1, c.ground_at(i3, k3) + int(c.h(q, 18) * 6.0), k3 + 1)
	var gz: float = (ring_at.call(r2, ga) as Vector2).y
	_gate(c, g2, gz, live, burnt)
	D.trail(c, PackedVector2Array([Vector2(g2, gz + 1.4), Vector2(g2, gz - 3.0), Vector2(0.0, 2.0)]), 1.7)
	# Round the level: houses where they stood, their doors to the middle.
	var n2 := c.rint(3, 4)
	var a0 := -PI * 0.5 + c.rrange(-0.3, 0.3)
	var homes: Array[Vector2] = []
	for q2 in n2:
		var a2 := a0 + (float(q2) - float(n2 - 1) * 0.5) * (1.05 if n2 == 4 else 1.25)
		var r := c.rrange(2.3, 2.9) if q2 != 1 else 3.1
		var p := Vector2(cos(a2), sin(a2)) * (r2 - 3.6 - r)
		var keep := (2 if q2 < 2 else 0) if live else (1 if q2 == 1 else 0)
		D.roundhouse(c, p.x, p.y, r, (-p).angle(), keep)
		homes.append(p)
		if burnt:
			D.patch(c, "ash", p.x, p.y, r, r)
	_middle(c, live)
	# The way up the bank inside, for the view over it.
	var va := ga + side * -0.85
	var vp: Vector2 = ring_at.call(r2 - 1.0, va)
	D.trail(c, PackedVector2Array([Vector2(0.0, 2.0), ring_at.call(r2 - 4.2, va), vp]), 0.9)
	D.tufts(c, 0.0, 0.0, r1 + 1.0, 700, "ground", 3)
	if plan == 2:
		for q4 in 26:
			var a4 := c.rrange(0.0, TAU)
			var p4: Vector2 = ring_at.call(r2 + 1.3 + c.r01() * 1.2, a4)
			if p4.y < 0.0 or absf(p4.x - g2) > 2.6:
				D.stone(c, p4.x, p4.y, c.rrange(0.25, 0.5), c.rrange(0.2, 0.45), "rubble")
	if D.used(spec, "robbed"):
		for h: Vector2 in homes:
			var q5 := (h * 0.6).rotated(0.5)
			c.blob("soil", Vector3(c.vi(q5.x), c.ground_m(q5.x, q5.y), c.vk(q5.y)), Vector3(5.0, 3.0, 4.0), 0.3, true)
	c.hook("search", Vector3(homes[1].x * 0.6, FLOOR, homes[1].y * 0.6))
	c.hook("view", Vector3(vp.x, D.top_m(c, vp.x, vp.y), vp.y))
	c.hook("read", Vector3(g2, D.top_m(c, g2, gz + 1.2), gz + 1.2))
	c.hook("dig", Vector3(dp.x, 0.0, dp.y))
	c.hook("inside", Vector3(homes[1].x, FLOOR, homes[1].y))
	if live:
		c.hook("keeper", Vector3(1.4, FLOOR, 1.6))
		c.hook("watch", Vector3(g2, FLOOR + 3.4, gz - 0.6))
	else:
		D.crows(c, g2, gz, 3, 2.5)


static func _bank(d: float, hv: float, w: float) -> float:
	var t := clampf(1.0 - absf(d) / w, 0.0, 1.0)
	return hv * minf(t * 1.22, 1.0) if t > 0.0 else 0.0


## A bank cut by a way through: its ends slope down to the way over a metre and a half.
static func _gap(h: float, off: float, hw: float, way: float, d: float, r2: float) -> float:
	if off <= hw:
		return way if d > r2 - 4.0 else maxf(h, way)
	return minf(h, maxf(way, 0.0) + (off - hw) * 1.05 + (FLOOR if d < r2 - 1.5 else 0.0)) if off < hw + 3.2 else h


static func _palisade(c: PoiCanvas, ring_at: Callable, r: float, ga: float, live: bool, burnt: bool) -> void:
	var pts := PackedVector2Array()
	var free := 1.9 / r
	for q in 73:
		pts.append(ring_at.call(r, ga + free + (TAU - free * 2.0) * float(q) / 72.0))
	var sd := c.seed_v
	var worn := {"occupied": 0.2, "intact": 0.0, "abandoned": 0.52, "ruined": 0.72}
	var w: float = worn.get(c.state, 0.5)
	D.stakes(c, pts, 2.3, func(t: float) -> float:
		var n := VoxelVolume.value_noise(t * 26.0, 7.0, sd + 21)
		if live:
			return 1.0 if n > w else 0.0
		if n < w * 0.62:
			return 0.0
		return 1.0 if n > w + 0.22 else 0.25 + VoxelVolume.hash3(int(t * 400.0), sd, 5) * 0.6, "char" if burnt else "timber", live)


## The gate: two pairs of great posts and what is left of its leaves; a watch over it where somebody keeps it.
static func _gate(c: PoiCanvas, x: float, z: float, live: bool, burnt: bool) -> void:
	var role := "char" if burnt else ("timber" if live else "deadwood")
	var tops := {}
	for sx: float in [-1.75, 1.5]:
		for sz: float in [-1.75, 0.25]:
			var i := c.vi(x + sx)
			var k := c.vk(z + sz)
			var g := c.ground_at(i, k)
			var t := c.vy(FLOOR + (4.6 if live else (3.3 if sz > 0.0 or c.h(i, k, 4) < 0.5 else 1.4)))
			c.fill(role, i, g - 3, k, i + 2, t, k + 2)
			tops[Vector2(sx, sz)] = t
	var yb := FLOOR + 3.0
	if c.state != "ruined":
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
static func _middle(c: PoiCanvas, live: bool) -> void:
	D.put(c, "fire", 0.0, 0.4, 0, {"r": 0.7})
	D.stone(c, -1.6, -0.4, 0.45, 0.4)
	D.stone(c, 1.5, -0.6, 0.4, 0.4)
	var i := c.vi(-0.2)
	var k := c.vk(-2.2)
	var g := c.ground_at(i, k)
	var t := c.rint(17, 23)
	for y in t:
		var w := 3 if y < t * 2 / 3 else 2
		c.fill_id(c.shade("stone", y / 5, 3), i - w, g + y, k - 1, i + w - 1, g + y, k + 1)
	if live:
		for q in 2:
			D.put(c, "tent", (5.0 if q == 0 else -5.2), 2.4 + float(q), 1 if q == 0 else 3, {})
		D.put(c, "crates", 2.6, -2.6)
		D.put(c, "barrels", -2.8, -2.4)
		D.put(c, "weapons", 2.3, 1.9)
