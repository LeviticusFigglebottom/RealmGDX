extends RefCounted
## The mausoleum row: a flagged street between family tombs, each with a face of its own (a pediment on piers, a dome, a
## pyramid, a stepped roof under an obelisk), black dressed trees between them, and at the end of the street the oldest house,
## higher than the rest, with a table for offerings before it. Iron gates; some stand open, and behind one the chamber can be
## entered: shelves for the dead, the chest of stone in the middle. By seed three or four to a side, which are open, which have
## lost their roof. Robbed: that lid lies on the floor. Tended: lamps lit along the street.

const D := preload("res://world/pois/bodies/dg/dg_draw_a.gd")
const Own := preload("res://world/pois/bodies/dg/dg_own_a.gd")
const LANE := 2.0               # half the street
const OPEN_Z := 10.5            # the house one can enter, by the head of the street


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var tended := D.used(spec, "tended")
	var robbed := D.used(spec, "robbed")
	var clean := D.used(spec, "read")
	var side := 1.0 if c.r01() < 0.5 else -1.0
	var per := c.rint(3, 4)
	var step := [7.5, 8.5, 9.5][c.rint(0, 2)] as float if per == 3 else [6.0, 6.5][c.rint(0, 1)] as float
	_street(c)
	var open_at := 0
	for s: float in [-1.0, 1.0]:
		for q in per:
			var z := OPEN_Z - float(q) * step
			var w := snappedf(minf(c.rrange(4.0, 5.2), step - 2.2), 1.0)      # on the grid of the body that stands far off
			var dp := snappedf(c.rrange(4.0, 4.9), 0.5) if not (s == side and q == open_at) else 5.0
			var hv := 3.0 if c.r01() < 0.5 else 3.5
			var is_open := s == side and q == open_at
			var ajar := is_open or c.h(q, int(s) + 2, 41) < 0.25
			var fallen := not is_open and c.h(q, int(s) + 2, 42) < 0.08 + D.wear(spec) * 0.28
			var kind := int(c.h(q, int(s) + 2, 43) * 4.0)
			if not is_open and c.h(q, int(s) + 2, 47) < 0.22:      # a plot nobody built on, or nobody rebuilt
				for g3 in c.rint(1, 3):
					D.grave(c, s * (LANE + 2.2 + float(g3) * 1.5), z, false, 1)
				if q < per - 1:
					_tree(c, s * (LANE + 2.4), z - step * 0.5, c.rrange(5.2, 8.2))
				continue
			_tomb(c, Vector2(s * (LANE + 1.0), snappedf(z, 0.5)), s, w, dp, hv, kind, ajar, is_open, fallen, robbed, clean and is_open)
			if q < per - 1:
				_tree(c, s * (LANE + 2.4), z - step * 0.5, c.rrange(6.2, 8.2))
	match c.rint(0, 2):
		0: _great(c, tended)
		1: _rotunda(c, tended)
		_: _steep(c, tended)
	for s2: float in [-1.0, 1.0]:
		for z2: float in [OPEN_Z - step * 0.5, OPEN_Z - step * 1.5, -9.6]:
			_lamp(c, s2 * (LANE + 0.35), z2, tended or s2 == side and z2 < -9.0)      # one the sexton never lets go out
	# The plot of those who had no house: small stones, and one place left bare between them.
	var pz := 15.4
	var kept := c.rint(0, 2)
	for q2 in kept * 2:
		D.grave(c, side * (5.6 + float(q2 % 4) * 1.5), pz + 0.6 + float(kept - 1) * 0.5, false, 1)
	var oz := OPEN_Z
	Own.pick(c, ["tree", "ring", "head", "lamp", "well", "bell", "cage", "chair"], -side * c.rrange(5.0, 10.0), c.rrange(15.6, 17.4))
	Own.about(c, Vector2.ZERO, Vector2(10.5, 17.0), Vector2(12.6, 18.2), c.rint(2, 7), PackedVector2Array([Vector2(0.0, 19.0), Vector2(0.0, -11.0), Vector2(0.0, 15.0), Vector2(side * 3.9, pz + 0.2)]), 1.8)
	D.crows(c, 0.0, -15.5, 2, 1.8)
	D.weather(c, spec, 0.5)
	D.hook(c, "act:respects", 0.0, -11.0, 0.0, PI)
	D.hook(c, "act:read", side * (LANE + 0.4), oz + 1.5, 0.0, PI * 0.5 * side)
	D.hook(c, "act:rob", side * (LANE + 2.6), oz, 0.375, PI * 0.5 * side)
	D.hook(c, "inside", side * (LANE + 2.6), oz, 0.375)
	D.hook(c, "way", side * (LANE - 0.4), oz)
	D.hook(c, "way", side * (LANE + 1.4), oz, 0.375)
	D.hook(c, "dig", side * 3.9, pz + 0.2)
	D.hook(c, "person:sexton", -side * (LANE - 0.7), 5.0, 0.0, 0.0)
	D.hook(c, "beast:cat", side * 0.9, -7.0, 0.0, 0.6)


## Flags of a pace and a half, some gone to grass, each at its own ground.
static func _street(c: PoiCanvas) -> void:
	for q in 24:
		for p in 3:
			if c.h(q, p, 51) < 0.07:
				continue
			var i := c.cx - 18 + p * 12
			var k := c.vk(-11.4) + q * 10
			if k + 9 > c.sz - 8:
				continue
			var g := c.ground_at(i + 6, k + 5)
			c.fill_id(c.shade("stone", q / 3, p / 2, 5), i, g - 4, k, i + 10, g - 1, k + 8)
			c.fill_id(c.shade("stone", q / 3, p / 2, 5), i, g, k, i + 10, g, k + 8)
			for a in range(i, i + 11):
				for b in range(k, k + 9):
					c.raise(a, b, g + 1)


## One family's house. `at` is the middle of its front, `s` the side of the street: it stretches away from the lane.
static func _tomb(c: PoiCanvas, at: Vector2, s: float, w: float, dp: float, hv: float, kind: int, ajar: bool, is_open: bool, fallen: bool, robbed: bool, clean: bool) -> void:
	var x0 := at.x if s > 0.0 else at.x - dp
	var x1 := x0 + dp
	var z0 := at.y - w * 0.5
	var z1 := at.y + w * 0.5
	var y := D.high(c, (x0 + x1) * 0.5, at.y, maxf(dp, w) * 0.5)
	D.on(c, y, func() -> void:
		D.ashlar(c, x0 - 0.25, 0.0, z0 - 0.25, x1 + 0.25, 0.25, z1 + 0.25, "stone2")
		D.ashlar(c, x0, 0.25, z0, x1, hv, z1, "stone", 7)
		var fx := x0 if s > 0.0 else x1                         # the face to the street
		for e: float in [z0, z1 - 0.5]:
			D.box(c, "stone2", fx - 0.125 - (0.0 if s > 0.0 else 0.125), 0.25, e, fx + 0.25, hv, e + 0.5)
		D.box(c, "stone2", x0 - 0.25, hv, z0 - 0.25, x1 + 0.25, hv + 0.25, z1 + 0.25)
		if fallen:
			D.cut(c, x0 + 0.5, 0.25, z0 + 0.5, x1 - 0.5, hv + 0.25, z1 - 0.5)
			for q in 5:
				var u := c.rrange(0.0, 1.0)
				D.cut(c, lerpf(x0, x1, u) - 0.4, hv - c.rrange(0.3, 1.4), z0 - 0.3, lerpf(x0, x1, u) + 0.6, hv + 0.3, z0 + 0.5 if q % 2 == 0 else z1 + 0.3)
			c.blob("rubble", Vector3(c.vi((x0 + x1) * 0.5), c.gy + 2, c.vk(at.y)), Vector3(dp * 3.2, 9.0, w * 3.0), 0.25, true)
		else:
			_roof(c, x0, z0, x1, z1, hv + 0.25, kind, s)
		_door(c, fx, at.y, s, ajar)
		c.hook("gate", Vector3(fx, 0.25, at.y), -s * PI * 0.5)       # its front, on the sill (the moment of the row goes from gate to gate)
		if is_open:
			_chamber(c, x0, z0, x1, z1, hv, at.y, s, robbed)
		# The name over the door.
		var k := c.vk(at.y)
		var i := c.vi(fx) - (1 if s > 0.0 else 0)
		for q2 in range(-5, 6, 2):
			c.fill("dark" if clean else "stone2", i, c.vy(2.75), k + q2, i, c.vy(2.75) + 1, k + q2))
	D.sink(c, x0 - 0.25, z0 - 0.25, x1 + 0.25, z1 + 0.25, y, "stone2")
	D.steps(c, Vector2(at.x - s * 0.3, at.y), Vector2(-s, 0.0), y + 3, 1.5, "stone2")      # up to the sill, a voxel at a time
	c.take((x0 + x1) * 0.5, at.y, dp * 0.5 + 0.3, w * 0.5 + 0.3)


static func _roof(c: PoiCanvas, x0: float, z0: float, x1: float, z1: float, y: float, kind: int, s: float) -> void:
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	var hw := (z1 - z0) * 0.5
	var hd := (x1 - x0) * 0.5
	match kind:
		0:      # a pediment: the ridge runs back from the street
			var n := int(hw / 0.5)
			for t in n:
				var r := hw + 0.25 - float(t) * 0.5
				D.box(c, "stone", x0 - 0.25, y + float(t) * 0.375, cz - r, x1 + 0.25, y + float(t + 1) * 0.375, cz + r)
			var fx := x0 - 0.375 if s > 0.0 else x1 + 0.25
			D.box(c, "stone2", fx, y + 0.375, cz - 0.375, fx + 0.125, y + 0.875, cz + 0.375)
		1:      # a dome on a drum, in quarter-metre rings
			var r2 := minf(hw, hd)
			D.box(c, "stone", cx - r2, y, cz - r2, cx + r2, y + 0.25, cz + r2)
			for t2 in 5:
				var u := float(t2) / 5.0
				c.vol.fill_cone(Vector3(c.vi(cx), c.vy(y + 0.25 + float(t2) * 0.5), c.vk(cz)), 4.0, r2 * 8.0 * sqrt(1.0 - u * u), r2 * 8.0 * sqrt(1.0 - u * u), PackedInt32Array([c.shade("stone2", 1)]), 0.0, 1, false)
			D.box(c, D.IRON, cx, y + 2.6, cz, cx + 0.125, y + 3.75, cz + 0.125)
			D.box(c, D.IRON, cx, y + 3.25, cz - 0.25, cx + 0.125, y + 3.375, cz + 0.375)
		2:      # a steep pyramid
			for t3 in 6:
				var f := 1.0 - float(t3) / 6.0
				D.box(c, "stone", cx - hd * f, y + float(t3) * 0.5, cz - hw * f, cx + hd * f, y + float(t3 + 1) * 0.5, cz + hw * f)
		_:      # steps, and an obelisk on them
			for t4 in 3:
				var f2 := 1.0 - float(t4 + 1) * 0.22
				D.box(c, "stone2", cx - hd * f2, y + float(t4) * 0.25, cz - hw * f2, cx + hd * f2, y + float(t4 + 1) * 0.25, cz + hw * f2)
			D.box(c, "stone", cx - 0.375, y + 0.75, cz - 0.375, cx + 0.375, y + 2.0, cz + 0.375)
			D.box(c, "stone", cx - 0.25, y + 2.0, cz - 0.25, cx + 0.25, y + 3.25, cz + 0.25)
			D.box(c, "stone", cx - 0.125, y + 3.25, cz - 0.125, cx + 0.125, y + 3.5, cz + 0.125)


## The doorway: a dark recess behind bars, or the bars swung out against the wall.
static func _door(c: PoiCanvas, fx: float, z: float, s: float, ajar: bool) -> void:
	var a := fx if s > 0.0 else fx - 0.5
	D.cut(c, a, 0.25, z - 0.625, a + 0.5, 2.5, z + 0.625)
	var back := fx + 0.5 if s > 0.0 else fx - 0.625
	D.box(c, "dark", back, 0.25, z - 0.625, back + 0.125, 2.5, z + 0.625)
	if ajar:
		var g := fx - 0.125 if s > 0.0 else fx
		for q in 5:
			D.box(c, D.IRON, g - s * float(q) * 0.25, 0.25, z + 0.75, g - s * float(q) * 0.25 + 0.125, 2.25, z + 0.875)
		var e := g - s
		D.box(c, D.IRON, minf(g, e), 1.75, z + 0.75, maxf(g, e) + 0.125, 1.875, z + 0.875)
		D.box(c, D.IRON, minf(g, e), 0.5, z + 0.75, maxf(g, e) + 0.125, 0.625, z + 0.875)
	else:
		var m := fx + 0.125 if s > 0.0 else fx - 0.25
		for q2 in 5:
			D.box(c, D.IRON, m, 0.25, z - 0.625 + float(q2) * 0.25 + 0.125, m + 0.125, 2.5, z - 0.5 + float(q2) * 0.25 + 0.125)
		D.box(c, D.IRON, m, 1.75, z - 0.625, m + 0.125, 1.875, z + 0.625)


static func _chamber(c: PoiCanvas, x0: float, z0: float, x1: float, z1: float, hv: float, z: float, s: float, robbed: bool) -> void:
	var a := x0 + (0.0 if s > 0.0 else 0.5)
	var b := x1 - (0.5 if s > 0.0 else 0.0)
	D.cut(c, x0 + 0.5, 0.375, z0 + 0.5, x1 - 0.5, hv - 0.25, z1 - 0.5)
	D.cut(c, a if s > 0.0 else b - 0.5, 0.375, z - 0.625, a + 0.75 if s > 0.0 else b + 0.25, 2.5, z + 0.625)
	D.box(c, "stone2", x0 + 0.5, 0.25, z0 + 0.5, x1 - 0.5, 0.375, z1 - 0.5)
	D.box(c, "stone2", a if s > 0.0 else b - 0.25, 0.25, z - 0.625, a + 0.75 if s > 0.0 else b + 0.25, 0.375, z + 0.625)
	var bx := x1 - 1.5 if s > 0.0 else x0 + 0.5               # against the back wall: the chest of stone
	D.box(c, "stone", bx, 0.375, z - 0.75, bx + 1.0, 1.125, z + 0.75)
	D.cut(c, bx + 0.125, 0.625, z - 0.625, bx + 0.875, 1.125, z + 0.625)
	D.skeleton(c, bx + 0.5, z, 0.625) if c.gore != "off" else D.shroud(c, bx + 0.5, z, false, 0.625)
	if robbed:
		D.box(c, "stone", bx - s * 0.5, 0.375, z - 1.0, bx - s * 0.5 + 1.0, 0.5, z - 0.75)
		D.cut(c, bx - s * 0.6, 0.5, z - 0.6, bx - s * 0.1, 1.0, z + 0.6) if false else D.pot(c, bx + 0.5, z + 1.05, "rust", false, 0.375)
	else:
		D.box(c, "stone2", bx - 0.125, 1.125, z - 0.875, bx + 1.125, 1.375, z + 0.875)
	# Shelves with those who came later.
	for e: float in [z0 + 0.5, z1 - 1.0]:
		var sx := x0 + 1.3 if s > 0.0 else x0 + 1.0
		if e > z and s > 0.0 or e < z and s < 0.0:
			for q in 2:
				D.box(c, "stone2", sx, 1.0 + float(q), e, sx + 1.4, 1.125 + float(q), e + 0.5)
				for u in 3:
					D.box(c, "bone" if c.gore != "off" else "rust", sx + 0.1 + float(u) * 0.45, 1.125 + float(q), e + 0.125, sx + 0.35 + float(u) * 0.45, 1.375 + float(q), e + 0.375)


## The oldest house across the end of the street: steps, two piers, a deep porch, a high roof with a broken wing on it.
static func _great(c: PoiCanvas, tended: bool) -> void:
	var h := snappedf(c.rrange(4.5, 5.5), 0.125)               # its height to the eaves
	var bz := -18.9 + float(c.rint(0, 5)) * 0.25            # ... and how deep it goes
	var y := D.high(c, 0.0, -15.6, 3.2)
	D.on(c, y, func() -> void:
		D.ashlar(c, -3.9, 0.0, bz, 3.9, 0.25, -12.4, "stone2")
		D.ashlar(c, -3.5, 0.25, bz + 0.25, 3.5, h, -14.2, "stone", 8)
		for x: float in [-3.3, -1.5, 0.75, 2.55]:
			D.box(c, "stone", x, 0.25, -13.4, x + 0.75, h - 0.5, -12.65)
			D.box(c, "stone2", x - 0.125, 0.25, -13.5, x + 0.875, 0.625, -12.55)
			D.box(c, "stone2", x - 0.125, h - 0.75, -13.5, x + 0.875, h - 0.5, -12.55)
		D.box(c, "stone2", -3.9, h - 0.5, bz, 3.9, h, -12.4)
		for t in 7:
			D.box(c, "stone", -3.9 + float(t) * 0.5, h + float(t) * 0.375, bz, 3.9 - float(t) * 0.5, h + 0.375 + float(t) * 0.375, -12.4)
		D.box(c, "stone2", -0.75, h + 0.375, -12.375, 0.75, h + 1.375, -12.25)
		# A winged stone on the gable, one wing gone.
		D.box(c, "stone2", -0.25, h + 2.3, -12.9, 0.25, h + 3.75, -12.5)
		D.box(c, "stone2", -0.125, h + 3.75, -12.9, 0.25, h + 4.125, -12.5)
		for w in 6:
			D.box(c, "stone2", 0.25 + float(w) * 0.125, h + 3.0 + float(w) * 0.125, -12.8, 0.375 + float(w) * 0.125, h + 3.75 + float(w) * 0.125, -12.625)
		D.cut(c, -0.75, 0.25, -14.7, 0.75, 3.25, -14.2)
		D.box(c, "dark", -0.75, 0.25, -14.85, 0.75, 3.25, -14.7)
		for q in 6:
			D.box(c, D.IRON, -0.625 + float(q) * 0.25, 0.25, -14.5, -0.5 + float(q) * 0.25, 3.25, -14.375)
		for y2: float in [0.75, 2.25]:
			D.box(c, D.IRON, -0.75, y2, -14.5, 0.75, y2 + 0.125, -14.375))
	D.sink(c, -3.9, bz, 3.9, -12.4, y, "stone2")
	D.steps(c, Vector2(0.0, -12.45), Vector2(0.0, 1.0), y + 2, 2.4)
	_table(c, tended)


## The table for offerings, before whichever house closes the street.
static func _table(c: PoiCanvas, tended: bool) -> void:
	var g := c.ground_m(0.0, -11.9)
	var i := c.cx
	var k := c.vk(-11.95) - 1
	c.fill("stone", i - 6, g - 3, k - 2, i + 5, g + 5, k + 1)
	c.fill("stone2", i - 7, g + 6, k - 3, i + 6, g + 6, k + 2)
	if tended:
		var ty := float(g + 7 - c.gy) / 8.0
		D.posy(c, -0.4, -12.05, 7, ty)
		D.candle(c, 0.35, -12.0, ty)
		D.candle(c, 0.6, -11.95, ty)


## ... or a drum under a high dome, a lantern on it that is never lit.
static func _rotunda(c: PoiCanvas, tended: bool) -> void:
	var r := c.rrange(2.6, 3.3)
	var h := snappedf(c.rrange(3.5, 5.0), 0.5)
	var z := -12.7 - r
	var y := D.high(c, 0.0, z, r)
	D.on(c, y, func() -> void:
		var i := c.cx
		var k := c.vk(z)
		var v := r * 8.0
		c.vol.fill_cone(Vector3(i, c.vy(0.0), k), 2.0, v + 4.0, v + 4.0, PackedInt32Array([c.shade("stone2", 1)]), 0.0, 1, false)
		for t in int(h * 2.0):                              # the drum in courses of half a metre
			c.vol.fill_cone(Vector3(i, c.vy(0.25 + float(t) * 0.5), k), 4.0, v, v, PackedInt32Array([c.shade("stone", t, 2)]), 0.0, 1, false)
		c.vol.fill_cone(Vector3(i, c.vy(h + 0.25), k), 2.0, v + 2.0, v + 2.0, PackedInt32Array([c.shade("stone2", 2)]), 0.0, 1, false)
		for t2 in 6:
			var u := float(t2) / 6.0
			c.vol.fill_cone(Vector3(i, c.vy(h + 0.5 + float(t2) * 0.5), k), 4.0, v * sqrt(1.0 - u * u), v * sqrt(1.0 - u * u), PackedInt32Array([c.shade("stone2", 3)]), 0.0, 1, false)
		D.box(c, "stone", -0.5, h + 3.25, z - 0.5, 0.5, h + 4.25, z + 0.5)
		D.box(c, "dark", -0.25, h + 3.5, z + 0.5, 0.25, h + 4.0, z + 0.55)
		D.box(c, "stone2", -0.75, h + 4.25, z - 0.75, 0.75, h + 4.5, z + 0.75)
		for q in 4:                                         # blind windows round it
			var a := float(q) * PI / 3.0
			D.cut(c, cos(a) * r - 0.25, 1.75, z + sin(a) * r - 0.25, cos(a) * r + 0.25, 3.0, z + sin(a) * r + 0.25)
		D.cut(c, -0.75, 0.25, z + r - 0.5, 0.75, 3.0, z + r + 0.2)
		D.box(c, "dark", -0.75, 0.25, z + r - 0.65, 0.75, 3.0, z + r - 0.5)
		for q2 in 6:
			D.box(c, D.IRON, -0.625 + float(q2) * 0.25, 0.25, z + r - 0.35, -0.5 + float(q2) * 0.25, 3.0, z + r - 0.25))
	D.sink(c, -r - 0.6, z - r - 0.6, r + 0.6, z + r + 0.6, y, "stone2")
	_table(c, tended)


## ... or a steep pyramid with a porch let into it.
static func _steep(c: PoiCanvas, tended: bool) -> void:
	var hw := snappedf(c.rrange(2.75, 3.75), 0.5)
	var n := c.rint(14, 18)
	var z := -12.8 - hw
	var y := D.high(c, 0.0, z, hw)
	D.on(c, y, func() -> void:
		for t in n:
			var f := hw * (1.0 - float(t) / float(n))
			D.box(c, "stone", -f, float(t) * 0.5, z - f, f, float(t + 1) * 0.5, z + f)
		D.box(c, "stone2", -1.5, 0.0, z + hw - 1.6, 1.5, 3.5, z + hw + 0.1)
		for t2 in 4:
			D.box(c, "stone2", -1.5 + float(t2) * 0.375, 3.5 + float(t2) * 0.25, z + hw - 1.6, 1.5 - float(t2) * 0.375, 3.75 + float(t2) * 0.25, z + hw + 0.1)
		D.cut(c, -0.75, 0.25, z + hw - 0.5, 0.75, 2.75, z + hw + 0.2)
		D.box(c, "dark", -0.75, 0.25, z + hw - 0.65, 0.75, 2.75, z + hw - 0.5)
		for q in 6:
			D.box(c, D.IRON, -0.625 + float(q) * 0.25, 0.25, z + hw - 0.35, -0.5 + float(q) * 0.25, 2.75, z + hw - 0.25))
	D.sink(c, -hw, z - hw, hw, z + hw + 0.1, y, "stone2")
	_table(c, tended)


## A dressed yew, black and narrow, in half-metre clumps.
static func _tree(c: PoiCanvas, x: float, z: float, hv: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.ground_at(i, k)
	c.fill("bark", i - 1, g - 3, k - 1, i, g + 7, k)
	var n := int(hv)
	for t in n:                                             # clumps a metre high, widest a third of the way up
		var u := float(t) / float(n)
		var r := [5, 6, 6, 5, 4, 4, 3, 2, 1][mini(int(u * 9.0), 8)] as int
		c.fill_id(c.shade("leaf", t / 3, i), i - r, g + 4 + t * 8, k - r, i + r - 1, g + 11 + t * 8, k + r - 1)
	c.take(x, z, 0.8, 0.8)


static func _lamp(c: PoiCanvas, x: float, z: float, lit: bool) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.ground_at(i, k)
	c.fill("stone2", i - 2, g - 3, k - 2, i + 1, g + 1, k + 1)
	c.fill("stone", i - 1, g + 2, k - 1, i, g + 8, k)
	c.fill("stone2", i - 2, g + 9, k - 2, i + 1, g + 9, k + 1)
	c.fill("lamp" if lit else "dark", i - 1, g + 10, k - 1, i, g + 11, k)
	c.fill(D.IRON, i - 2, g + 12, k - 2, i + 1, g + 12, k + 1)
	c.fill(D.IRON, i - 1, g + 13, k - 1, i, g + 14, k)
	if lit:
		c.lamp_light("lamp", c.at_m(i, g + 11, k), 0.9, 7.0)
