extends RefCounted
## What makes one of the country's bridges a troll's: at each end two leaning stones with a lintel of whole trunks, hung
## with what travellers left; under the near end, down the bank, its den: boulders heaped into a mouth, a bed of turf and
## hides, a pot a man could sit in, bones in a neat pile, the tolls it could not eat (a wheel, a shield, one boot, coins).
## The road runs along Z through the middle; +Z is the side travellers come from. `cleared`: the den is cold and open.
## With no bridge from worldgen it brings a humped one, and the den lies beside it on the bank.

const D := preload("res://world/pois/bodies/w/w_draw.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var span := D.span_half(spec)
	var lane := D.measure(spec, "lane_half", 1.75, 1.25, 2.75)
	var drop := 0.0 if is_nan(D.water(spec)) else clampf(-D.water(spec), 0.0, 3.25)
	if is_nan(D.water(spec)):
		D.hump(c, lane, span, lerpf(0.75, 1.5, D.of_seed(spec, 43)), 11.0)
	var side := 1.0 if c.r01() < 0.5 else -1.0
	# A gate at each end, at the near one alone, or the near one and a cairn of heads at the far.
	var gates := int(D.of_seed(spec, 41) * 2.999)
	_gate(c, lane, span + 2.2, true, spec)
	if gates == 0:
		_gate(c, lane, -span - 2.2, false, spec)
	elif gates == 1:
		for s0: float in [-1.0, 1.0]:
			var hx := s0 * (lane + 1.6)
			for t0 in 4:
				c.blob("stone", Vector3(c.vi(hx), c.gy + 2 + t0 * 4, c.vk(-span - 2.4)), Vector3(8.0 - float(t0) * 1.6, 3.4, 7.4 - float(t0) * 1.5), 0.3)
			c.fill("bone", c.vi(hx) - 2, c.gy + 16, c.vk(-span - 2.4) - 2, c.vi(hx) + 1, c.gy + 19, c.vk(-span - 2.4) + 1)
	_den(c, spec, side * (lane + c.rrange(4.1, 5.0)), span + c.rrange(-0.9, 1.4), side, drop)
	_warning(c, -side * (lane + c.rrange(1.4, 4.0)), D.within(c, span + c.rrange(4.6, 7.6), 0.6))
	for q in 4:
		var z := span + 4.5 + float(q) * minf(1.9, (c.half.y - 1.0 - span - 4.5) / 3.0)
		_print(c, side * (lane + 0.9) * (1.0 if q % 2 == 0 else 0.7), z)
	for q0 in c.rint(0, 3):                                  # dead wood on the other bank, somebody's cart, a fallen stone
		var tx := -side * c.rrange(lane + 3.4, 8.6)
		var tz := D.within(c, span + c.rrange(2.6, 7.4), 1.2) * (1.0 if q0 != 1 else -1.0)
		if c.is_free(tx, tz, 1.0, 1.0):
			D.put(c, "deadtree", tx, tz)
	if D.of_seed(spec, 42) < 0.5:
		D.put(c, D.CART, -side * (lane + 4.6), -span - 5.0, 0, {"broken": true})
	else:
		c.blob("stone2", Vector3(c.vi(-side * (lane + 4.4)), c.gy + 4, c.vk(-span - 4.4)), Vector3(18.0, 7.0, 9.0), 0.35)
		c.take(-side * (lane + 4.4), -span - 4.4, 2.4, 1.3)
	D.own_thing(c, spec, [Vector2(-side * 8.8, span + 3.0), Vector2(side * 8.6, -span - 4.0), Vector2(-side * 8.8, D.within(c, -span - 7.6, 1.8)), Vector2(side * 7.4, D.within(c, span + 8.4, 1.8))])
	c.hook("voice", Vector3(side * (lane + 2.0), -drop * 0.5, span - 0.6))
	D.act(c, "toll", side * 1.3, span + 4.2, side * 0.6)
	# The flat stone what is owed is laid on.
	D.box(c, "stone", side * 2.3 - 0.4, 0.0, span + 3.5, side * 2.3 + 0.4, 0.375, span + 4.2)
	if D.did(spec, "toll"):
		D.box(c, "straw", side * 2.3 - 0.25, 0.375, span + 3.7, side * 2.3 + 0.125, 0.625, span + 4.0)
		D.box(c, D.BRIGHT, side * 2.3 + 0.2, 0.375, span + 3.7, side * 2.3 + 0.325, 0.5, span + 3.825)
	if is_nan(D.water(spec)):                                # over the country's bridge the way in is the road itself
		D.way(c, spec)


## Two rough pillars that lean on each other's trunk; hung with charms, skulls and a bell without a tongue.
static func _gate(c: PoiCanvas, lane: float, z: float, near: bool, spec: Dictionary) -> void:
	var tops: Array = []
	for s: float in [-1.0, 1.0]:
		var hv := c.rrange(3.8, 5.8)
		var foot := Vector3(c.vi(s * (lane + 1.3)), c.gy - 3, c.vk(z + c.rrange(-0.3, 0.3)))
		var head := foot + Vector3(-s * 3.0 + c.rrange(-2.0, 2.0), hv * 8.0, c.rrange(-3.0, 3.0))
		c.taper("stone", foot, foot.lerp(head, 0.55), 6.5, 5.6)
		c.taper("stone2", foot.lerp(head, 0.5), head, 5.6, 4.0)
		for q in 5:
			c.blob("moss", foot.lerp(head, c.r01()) + Vector3(0.0, 0.0, 4.0), Vector3(3.0, 2.0, 2.4), 0.5, true)
		tops.append(head)
	if c.state == "ruined":
		return
	var a: Vector3 = tops[0]
	var b: Vector3 = tops[1]
	var out := (b - a).normalized() * 9.0
	c.taper("bark", a - out + Vector3(0, 1, 0), b + out + Vector3(0, 1, 0), 2.6, 2.2)
	c.taper("bark", a - out * 0.7 + Vector3(0, 4, 2), b + out * 0.8 + Vector3(0, 4, -1), 2.0, 2.3)
	var n := 6 if near else 3
	for q2 in n:
		var p := a.lerp(b, (float(q2) + 0.5) / float(n))
		var i := int(p.x)
		var k := int(p.z) + 1
		var y1 := int(p.y)
		var ln := c.rint(4, 11)
		c.fill("rope", i, y1 - ln, k, i, y1, k)
		match (q2 + int(near)) % 4:
			0:
				c.fill("bone", i - 1, y1 - ln - 3, k - 1, i + 1, y1 - ln - 1, k + 1)
				c.fill("dark", i - 1, y1 - ln - 2, k + 1, i - 1, y1 - ln - 2, k + 1)
				c.fill("dark", i + 1, y1 - ln - 2, k + 1, i + 1, y1 - ln - 2, k + 1)
			1:
				c.fill(D.METAL, i - 1, y1 - ln - 3, k - 1, i + 1, y1 - ln - 1, k + 1)
			2:
				c.fill("cloth", i, y1 - ln - 4, k, i + 2, y1 - ln - 1, k)
			_:
				c.fill("feather", i - 1, y1 - ln - 3, k, i + 1, y1 - ln - 1, k)
	# The antlers of something large in the middle.
	if near and not PoiBody.marked(spec, "cleared"):
		var m := a.lerp(b, 0.5) + Vector3(0, 6, 0)
		for s2: float in [-1.0, 1.0]:
			c.beam("bone", m, m + Vector3(s2 * 7.0, 5.0, 0.0), 1)
			c.beam("bone", m + Vector3(s2 * 4.0, 3.0, 0.0), m + Vector3(s2 * 4.0, 9.0, 0.0), 1)
			c.beam("bone", m + Vector3(s2 * 7.0, 5.0, 0.0), m + Vector3(s2 * 9.0, 10.0, 0.0), 1)


static func _den(c: PoiCanvas, spec: Dictionary, x: float, z: float, side: float, drop: float) -> void:
	var y := -drop
	# Boulders heaped against the bank round a mouth that opens to the water.
	for q in 11:
		var a := lerpf(-0.35, PI + 0.35, float(q) / 10.0)
		var p := Vector3(c.vi(x + cos(a) * 3.1), c.vy(y + 0.5), c.vk(z + 1.6 + sin(a) * 2.6))
		var r := c.rrange(6.5, 9.5)
		c.blob("stone" if q % 3 != 0 else "stone2", p, Vector3(r, r * 0.95, r), 0.3)
		c.blob("stone", p + Vector3(-cos(a) * 5.0, 9.0, -sin(a) * 3.0), Vector3(r * 0.9, r * 0.75, r * 0.9), 0.3)
	c.blob("stone2", Vector3(c.vi(x), c.vy(y + 2.9), c.vk(z + 2.2)), Vector3(19.0, 5.0, 15.0), 0.35)
	c.blob("ground", Vector3(c.vi(x), c.vy(y + 3.5), c.vk(z + 2.6)), Vector3(17.0, 3.0, 13.0), 0.3, true)
	c.vol.fill_blob(Vector3(c.vi(x), c.vy(y + 1.0), c.vk(z + 0.6)), Vector3(15.0, 13.0, 15.0), PackedInt32Array([0]), 0.15, c.seed_v, false)
	D.box(c, "soil", x - 2.4, y - 0.25, z - 1.4, x + 2.4, y, z + 3.0)
	# Its goods: the bed, the pot over ashes, the tidy bones, the tolls.
	D.box(c, "straw", x - 1.4, y, z + 0.8, x + 0.6, y + 0.375, z + 2.2)
	D.box(c, "hide", x - 1.2, y + 0.375, z + 0.9, x + 0.4, y + 0.5, z + 2.0)
	var pi := c.vi(x + 1.3)
	var pk := c.vk(z - 0.3)
	c.disc("char", pi, pk, 6.0, c.vy(y), c.vy(y), 1)
	c.ring(D.METAL, pi, pk, 4.6, 3.2, c.vy(y) + 2, c.vy(y) + 7)
	c.disc(D.METAL, pi, pk, 4.0, c.vy(y) + 1, c.vy(y) + 1, 1)
	c.disc("moss", pi, pk, 3.3, c.vy(y) + 5, c.vy(y) + 5, 1)
	if D.alive(c) and not PoiBody.marked(spec, "cleared"):
		c.fill("ember", pi - 1, c.vy(y), pk + 5, pi + 1, c.vy(y), pk + 5)
		D.glow(c, Vector3(x + 1.3, y + 0.8, z + 0.5), "ember", 1.3, 6.5)
		c.hook("smoke", Vector3(x + 1.3, y + 1.4, z - 0.3))
	for q2 in 9:
		D.rod(c, "bone", Vector3(x - 2.0 + float(q2 % 3) * 0.2, y + float(q2 / 3) * 0.125, z - 0.9), Vector3(x - 2.0 + float(q2 % 3) * 0.2, y + float(q2 / 3) * 0.125, z), 1)
	if not D.looted(spec):
		for t in 8:
			var a2 := float(t) * TAU / 8.0
			D.box(c, "plank", x - side * 1.9 + cos(a2) * 0.45, y + 0.5 + sin(a2) * 0.45, z + 0.3, x - side * 1.9 + cos(a2) * 0.45 + 0.125, y + 0.625 + sin(a2) * 0.45, z + 0.425)
		D.box(c, "timber", x - side * 1.9, y, z + 0.3, x - side * 1.9 + 0.125, y + 1.0, z + 0.425)
		D.box(c, D.BRIGHT, x - 0.4, y, z - 0.8, x + 0.1, y + 0.125, z - 0.4)
		c.hook("hoard", Vector3(x - 0.2, y, z - 0.6))
	D.beast(c, "troll", x, z - 0.2, PI)  # theme-lint: ok (hook name)
	c.hook("mouth", Vector3(x, y, z - 1.8))
	c.take(x, z + 1.6, 4.0, 3.4)


## Somebody's warning to the next: a board on a stake, a helmet on top.
static func _warning(c: PoiCanvas, x: float, z: float) -> void:
	D.rod(c, "timber", Vector3(x, 0.0, z), Vector3(x, 2.25, z), 1)
	if c.state == "ruined":
		return
	D.box(c, "plank", x - 0.625, 1.25, z + 0.125, x + 0.75, 1.875, z + 0.25)
	for q in 4:
		D.box(c, "stain", x - 0.45 + float(q) * 0.275, 1.375 + 0.125 * float(q % 2), z + 0.25, x - 0.35 + float(q) * 0.275, 1.75, z + 0.375)
	D.box(c, "rust", x - 0.125, 2.25, z - 0.125, x + 0.25, 2.5, z + 0.25)
	c.take(x, z, 0.8, 0.3)


static func _print(c: PoiCanvas, x: float, z: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	c.disc("soil", i, k, 3.2, c.gy, c.gy, 1)
	for q in 3:
		c.fill("soil", i - 3 + q * 3, c.gy, k - 5, i - 2 + q * 3, c.gy, k - 3)
