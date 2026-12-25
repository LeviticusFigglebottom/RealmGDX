extends RefCounted
## The giant's grave: a cairn thirty paces long in the shape of the one under it, shoulders, waist and feet, kerbed with slabs, and
## at one end a knucklebone the size of a cart wheel come through the stones. By seed there stands at its head a stone taller than
## a house, the giant's own rusted sword driven in to half its length, or the cairn has slumped and shows his ribs. One can climb
## it from the feet and walk along him. Robbed: a hole in the stones by the hand, spoil below. Tended: a bowl, a fire of twigs,
## white pebbles in a ring.

const D := preload("res://world/pois/bodies/dg/dg_draw_a.gd")
const Own := preload("res://world/pois/bodies/dg/dg_own_a.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var plan := c.rint(0, 2)
	var side := 1.0 if c.r01() < 0.5 else -1.0              # where his head lies
	var ln := c.rrange(12.0, 13.6)                          # half his length
	var hv := c.rrange(2.5, 3.3)
	var broad := c.rrange(3.4, 4.4)
	var robbed := D.used(spec, "robbed")
	var sd := c.seed_v
	var zc := -1.6
	var bend := c.rrange(-1.6, 1.6)                         # how he lies: legs drawn to one side, an arm thrown out
	var arm := Vector3(c.rrange(0.22, 0.5), c.rrange(2.0, 4.2), c.rrange(-0.6, 0.6)) if c.r01() < 0.6 else Vector3.ZERO
	var apart := c.rrange(0.0, 1.0) if c.r01() < 0.5 else 0.0
	var hand := Vector2(side * ln * 0.18, zc + broad + 0.9)
	D.land(c, Rect2(-17.0, -8.5, 34.0, 17.0), func(x: float, z: float) -> float:
		var u := x * side / ln                                   # -1 the feet, 1 the crown of the head
		var reach := 0.0
		if arm.y > 0.0:                                          # the arm, a low ridge away from the way in
			var on := Geometry2D.get_closest_point_to_segment(Vector2(x, z), Vector2(side * ln * arm.x, zc - 1.5), Vector2(side * ln * arm.x + arm.z * 3.0, zc - broad - arm.y))
			reach = 1.3 - on.distance_to(Vector2(x, z)) * 0.95
		if absf(u) > 1.0:
			return reach if reach > 0.1 else 0.0
		var zm := zc + bend * pow(maxf(-u - 0.1, 0.0), 1.5)      # his back is not straight
		# Feet, legs, the breast, the neck, the head.
		var w := broad * (0.62 + 0.38 * smoothstep(-0.5, 0.25, u))
		var h := hv * (0.52 + 0.48 * smoothstep(-0.55, 0.15, u))
		if u < -0.78:
			w = broad * 0.72
		if u > 0.55:
			w = lerpf(broad, broad * 0.5, smoothstep(0.55, 0.68, u))
			h *= lerpf(1.0, 0.72, smoothstep(0.55, 0.68, u))
		if u > 0.72:
			w = broad * 0.62
			h = hv * 0.95
		if u < -0.35 and apart > 0.0:                            # his legs lie apart
			w *= 0.62
			zm += signf(z - zm) * apart * (-u) * 1.7
		var e := Vector2((z - zm) / w, maxf(absf(u) - 0.86, 0.0) / 0.14).length()
		var n := (VoxelVolume.value_noise(x * 0.8 + 50.0, z * 0.8 + 50.0, sd) - 0.5) * 0.55
		var y := h * minf((1.0 - e) * 1.7, 1.0) + (n if e < 0.95 else 0.0)
		if plan == 2:
			y = minf(y, hv * 0.45 + maxf(absf(u - 0.28) - 0.2, 0.0) * ln)   # the breast has fallen in
		if robbed:
			y = minf(y, maxf(Vector2(x - hand.x, z - hand.y + 0.8).length() - 0.9, 0.0) * 1.2)
		if absf(z - zc) < 1.0 and (plan != 2 or u < 0.0) and reach <= 0.0:       # a way up from the feet and along him, one up for two along
			y = minf(h, maxf((u + 1.0) * ln - 0.6, 0.0) * 0.42)
		y = maxf(y, reach)
		return y if y > 0.06 else 0.0, "rubble", "rubble", "stone", [], 4, 2, func(x2: float, z2: float) -> bool: return x2 * side < ln * 0.3 and absf(z2 - zc) < 1.0)
	# The kerb: slabs on edge along both sides.
	for q in 40:
		var x3 := -ln + (float(q % 20) + 0.5) * ln * 0.1
		var zs := 1.0 if q < 20 else -1.0
		if c.h(q, 5) < 0.2 + D.wear(spec) * 0.3 or absf(x3 - hand.x) < 2.0 and zs > 0.0 or absf(x3) < 1.4 and zs > 0.0:
			continue
		var k := c.vk(zc + zs * (broad * (0.72 + 0.3 * smoothstep(-0.5, 0.25, x3 * side / ln)) + 0.2))
		var i := c.vi(x3)
		var g := c.ground_at(i, k)
		var t := c.rint(5, 9)
		c.fill("stone2", i - 4, g - 3, k - 1, i + 3, g + t, k)
	_knuckle(c, Vector2(side * (ln + 0.55), zc), side, c.gore)
	match plan:
		0: _headstone(c, side * (ln - 1.5), zc, spec)
		1: _sword(c, side * ln * 0.42, zc, spec)
		_: _ribs(c, side, ln, zc, broad)
	# The slab before his breast, where things are left; and the stone that tells of him.
	var os := Vector2(0.0, zc + broad + 1.2)
	var g2 := c.ground_m(os.x, os.y)
	c.fill("stone", c.cx - 8, g2 - 3, c.vk(os.y) - 4, c.cx + 7, g2 + 3, c.vk(os.y) + 3)
	c.fill("stone2", c.cx - 5, g2 - 3, c.vk(os.y) - 7, c.cx + 4, g2 + 11, c.vk(os.y) - 5)
	D.letters(c, c.cx - 4, g2 + 10, c.vk(os.y) - 5, 9, 3, D.used(spec, "read"))
	if D.used(spec, "tended"):
		var ty := float(g2 + 4 - c.gy) / 8.0
		c.disc(D.GILT, c.cx - 4, c.vk(os.y), 1.6, g2 + 4, g2 + 4, 1)
		D.candle(c, 0.4, os.y, ty)
		D.posy(c, 0.0, os.y + 0.2, 6, ty)
		for q2 in 14:
			var a := float(q2) * PI / 13.0
			var p := Vector2(cos(a) * 2.2, os.y + 0.2 + sin(a) * 1.7)
			c.fill("bone", c.vi(p.x), c.ground_m(p.x, p.y), c.vk(p.y), c.vi(p.x) + 1, c.ground_m(p.x, p.y), c.vk(p.y) + 1)
	if robbed:
		D.stone(c, hand.x + side * 1.9, hand.y + 0.7, 0.8, 0.6, "rubble")
		D.stone(c, hand.x - side * 1.8, hand.y + 0.9, 0.6, 0.5, "rubble")
		if c.gore != "off":
			_finger(c, hand.x - 0.4, hand.y - 0.9)
	var ways := PackedVector2Array([Vector2(0.0, 11.0), Vector2(0.0, 5.6), Vector2(os.x + 0.9, os.y + 1.0), Vector2(os.x - 0.7, os.y + 1.0), Vector2(0.0, 5.6), Vector2(hand.x, hand.y + 0.4), Vector2(0.0, 7.0), Vector2(-side * 14.5, 5.0), Vector2(-side * 14.5, zc)])
	Own.pick(c, ["casque", "tree", "ring", "lamp", "wheel", "chair", "pyre", "masks"], (side if c.r01() < 0.5 else -side) * c.rrange(5.0, 12.0), c.rrange(6.6, 9.2))
	Own.about(c, Vector2.ZERO, Vector2(8.0, 7.6), Vector2(14.4, 9.6), c.rint(3, 8), ways, 1.6)
	D.crows(c, side * (ln - 1.5), zc, 2, 1.0)
	D.weather(c, spec, 0.35)
	D.hook(c, "act:respects", os.x + 0.9, os.y + 1.0, 0.0, PI)
	D.hook(c, "act:read", os.x - 0.7, os.y + 1.0, 0.0, PI)
	D.hook(c, "act:rob", hand.x, hand.y + 0.4, 0.0, PI)
	D.hook(c, "dig", hand.x, hand.y + 0.4)
	D.hook(c, "view", -side * ln * 0.1, zc)


## The knucklebone: two worn lobes on a neck, sticking out of the stones at the head of the grave.
static func _knuckle(c: PoiCanvas, at: Vector2, side: float, gore: String) -> void:
	var i := c.vi(at.x)
	var k := c.vk(at.y)
	var g := c.ground_at(i, k)
	var y := float(g) + 9.0
	c.vol.fill_taper(Vector3(i - side * 14.0, y - 3.0, k), Vector3(i, y, k), 3.2, 3.6, PackedInt32Array([c.shade("bone", 1)]), 1, false)
	for e: int in [-1, 1]:
		c.vol.fill_blob(Vector3(i + side * 1.0, y + 0.5, k + e * 4.0), Vector3(5.0, 6.2, 4.6), PackedInt32Array([c.shade("bone", 2)]), 0.0, 1, false)
	c.vol.fill_blob(Vector3(i + side * 4.6, y + 0.5, k), Vector3(1.6, 5.0, 1.0), PackedInt32Array([0]), 0.0, 1, false)
	c.fill("rubble", i - 4, g - 2, k - 4, i + 3, g + 3, k + 4)
	if gore == "full":
		c.fill("flesh", i - int(side) * 8, int(y) + 3, k - 3, i - int(side) * 4, int(y) + 4, k + 2)
		c.fill("hide", i - int(side) * 10, int(y) - 2, k + 3, i - int(side) * 5, int(y) + 2, k + 4)


static func _finger(c: PoiCanvas, x: float, z: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.ground_at(i, k)
	for q in 3:
		c.vol.fill_taper(Vector3(i + q * 7, g + 3 - q, k + q * 2), Vector3(i + q * 7 + 5, g + 2 - q, k + q * 2 + 1), 2.0, 1.8, PackedInt32Array([c.shade("bone", q)]), 1, false)


## The stone at his head, leaning, a ring cut round it at the height a man reaches.
static func _headstone(c: PoiCanvas, x: float, z: float, spec: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.ground_at(i, k)
	var n := c.rint(36, 44)
	var lean := c.rint(-4, 4)
	for t in range(-6, n, 4):
		var u := maxf(float(t) / float(n), 0.0)
		var w := int(lerpf(9.0, 4.0, u * u))
		var off := int(float(lean) * u)
		c.fill_id(c.shade("stone", t / 12, 3), i - w + off - (2 if t > n / 2 else 0), g + t, k - w / 2 - 1, i + w - 1 + off, g + t + 3, k + w / 2)
	c.fill("stone2", i - 9, g + 13, k - 5, i + 8, g + 14, k + 4)


## The giant's sword, its point in his breast: the hilt a beam, the blade a door's breadth, eaten by rust.
static func _sword(c: PoiCanvas, x: float, z: float, spec: Dictionary) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.ground_at(i, k)
	var n := c.rint(26, 32)
	for t in range(-4, n):
		var off := t / 9
		var bite := 1 if c.h(t / 2, 6) < 0.3 else 0
		c.fill("rust" if c.h(t / 5, 7) < 0.7 else D.IRON, i - 4 + bite + off, g + t, k - 1, i + 3 + off, g + t, k)
	var top := g + n
	var o := n / 9
	c.fill(D.IRON, i - 13 + o, top, k - 2, i + 12 + o, top + 2, k + 1)
	c.fill("rust", i - 14 + o, top - 2, k - 2, i - 12 + o, top + 2, k + 1)
	c.fill("rust", i + 11 + o, top - 2, k - 2, i + 13 + o, top + 2, k + 1)
	c.fill("hide", i - 2 + o, top + 3, k - 2, i + 1 + o, top + 14, k + 1)
	c.fill(D.IRON, i - 3 + o, top + 15, k - 3, i + 2 + o, top + 19, k + 2)


## Where the breast has fallen in: his ribs, bowed over the hollow, some snapped.
static func _ribs(c: PoiCanvas, side: float, ln: float, z: float, broad: float) -> void:
	var role := "bone" if c.gore != "off" else "stone"
	for q in 5:
		var x := side * ln * (0.14 + float(q) * 0.08)
		for e: float in [-1.0, 1.0]:
			var reach := 1.0 if c.h(q, int(e) + 2, 8) < 0.65 else 0.55
			var last := Vector3.ZERO
			for t in 13:
				var a := float(t) / 12.0 * PI * 0.5 * reach
				var p := Vector3(x + float(t) * 0.03 * side, 0.3 + sin(a) * 3.9, z + e * (broad * 0.8) * cos(a))
				var v := Vector3(c.vi(p.x), c.ground_m(x, z + e * (broad + 0.6)) + int(p.y * 8.0), c.vk(p.z))
				if t > 0:
					D.line(c, role, last, v, 2)
				last = v


