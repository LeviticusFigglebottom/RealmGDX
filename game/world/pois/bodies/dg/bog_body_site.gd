extends RefCounted
## The body in the bog: a bay cut into black peat, its walls in spade-wide courses, turves stacked to dry, boards laid to where the
## cutters stopped: on a shelf of peat he lies on his side as if asleep, tanned like a saddle, a plaited cord at his throat. A
## strip of canvas on poles keeps the rain off him. Along the edge of the cutting stand the old ones who were in the bog with
## him: forked branches with a face of two cuts. By seed the bay is square, long or stepped, and there are three to five of
## them, one half out of the peat. Tended: he is covered and there is a light. Robbed: holes round him, the cord is cut.

const D := preload("res://world/pois/bodies/dg/dg_draw_a.gd")
const Own := preload("res://world/pois/bodies/dg/dg_own_a.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var side := 1.0 if c.r01() < 0.5 else -1.0
	var plan := c.rint(0, 2)
	var hw := c.rrange(2.8, 4.0) if plan != 1 else c.rrange(4.2, 5.6)
	var back := c.rrange(-5.0, -3.6) if plan != 1 else c.rrange(-3.8, -2.8)
	var hv := 1.0 if c.r01() < 0.4 else 1.5
	var sd := c.seed_v
	var rimw := Vector4(c.rrange(0.6, 1.0), c.rrange(0.6, 1.0), c.rrange(6.2, 8.4), c.rrange(1.6, 5.6))      # how far the bank reaches: left, right, back, front
	D.land(c, Rect2(-9.5, -8.5, 19.0, 15.0), func(x: float, z: float) -> float:
		var out := maxf(absf(x) - hw, back - z)                # how far into the bank
		if out <= 0.0:
			return 0.0
		var n := (VoxelVolume.value_noise(x * 0.4 + 20.0, z * 0.4 + 20.0, sd) - 0.5) * 1.6
		var rim := minf(minf(9.2 * (rimw.x if x < 0.0 else rimw.y) - absf(x) + n, z + rimw.z + n), rimw.w - z + n)
		var y := hv
		if plan == 2 and x * side > 0.0 and out < 1.5:
			y = 0.5
		return clampf(rim * 0.7, 0.0, y), "ground", "soil", "soil", [], 4, 4)
	# Black water stands where they dug deepest.
	D.churn(c, "water", side * (hw - 1.2), back + 1.4, 1.2, 1.3, 0.3)
	D.churn(c, "soil", 0.0, 0.6, hw * 0.9, 3.4, 0.7)
	_boards(c, back)
	var at := Vector2(-side * 0.9, back + 1.7)
	var i := c.vi(at.x)
	var k := c.vk(at.y)
	var g := c.ground_at(i, k)
	c.fill("soil", i - 9, g - 2, k - 6, i + 9, g + 1, k + 6)
	_man(c, i, k, g + 2, D.used(spec, "tended"), D.used(spec, "robbed"))
	_awning(c, at)
	# The old ones along the rim.
	var n2 := c.rint(3, 6)
	for q in n2:
		var x2 := (float(q) - float(n2 - 1) * 0.5) * (2.0 * hw + 2.4) / float(n2 - 1)
		var z2 := back - 1.1 - c.rrange(0.0, 0.8) if absf(x2) < hw else back + c.rrange(0.4, 1.6)
		_idol(c, x2, z2, c.rrange(2.3, 3.4) * (0.55 if q == 0 else 1.0), q, D.used(spec, "read"))
	for q2 in c.rint(1, 6):
		var sd2 := side if c.h(q2, 81) < 0.6 else -side
		var sp2 := Vector2(sd2 * (hw + 1.4 + c.r01() * 2.2), c.rrange(-1.5, 4.4))
		if c.is_free(sp2.x, sp2.y, 0.8, 0.8):
			_stack(c, sp2.x, sp2.y)
			c.take(sp2.x, sp2.y, 0.8, 0.8)
	# Two spades, one stuck upright where the digger let go of it.
	var sx := c.vi(side * 1.5)
	var sk := c.vk(back + 2.9)
	var sg := c.ground_at(sx, sk)
	c.fill("timber", sx, sg - 2, sk, sx, sg + 10, sk)
	c.fill("timber", sx - 1, sg + 11, sk, sx + 1, sg + 11, sk)
	c.fill(D.IRON, sx - 1, sg - 2, sk, sx + 1, sg + 1, sk)
	if D.used(spec, "robbed"):
		for q3 in 3:
			var h := at + Vector2(1.9 - float(q3) * 1.7, 1.5 + float(q3 % 2) * 0.5)
			c.blob("soil", Vector3(c.vi(h.x), c.ground_m(h.x, h.y), c.vk(h.y)), Vector3(4.0, 3.0, 3.0), 0.3, true)
	D.weather(c, spec, 0.15)
	D.hook(c, "act:respects", at.x + side * 0.4, at.y + 1.25, 0.0, PI)
	D.hook(c, "act:rob", side * 1.4, back + 3.7, 0.0, PI)
	D.hook(c, "dig", side * 2.0, 5.6)
	D.hook(c, "act:read", -side * 1.4, 3.0, 0.0, -PI * 0.5 * side)
	_idol(c, -side * 2.4, 3.2, 2.5, 9, D.used(spec, "read"))
	Own.pick(c, ["masks", "wheel", "lamp", "ring", "cage", "bell", "tree"], (side if c.r01() < 0.5 else -side) * c.rrange(5.4, 8.0), c.rrange(5.6, 7.2))
	Own.about(c, Vector2.ZERO, Vector2(7.0, 6.0), Vector2(8.6, 7.8), c.rint(1, 5), PackedVector2Array([Vector2(0.0, 9.0), Vector2(0.0, 0.0), Vector2(side * 2.0, 5.6), Vector2(-side * 1.4, 3.0)]), 1.5)
	D.crows(c, 0.0, back - 1.2, 1, hw)


static func _boards(c: PoiCanvas, back: float) -> void:
	var k := c.vk(6.6)
	var q := 0
	while k > c.vk(back + 2.9):
		var g := c.ground_at(c.cx, k)
		var off := c.rint(-1, 1)
		c.fill_id(c.shade("plank" if c.h(q, 4) < 0.6 else "deadwood", q), c.cx - 5 + off, g, k - 2, c.cx + 5 + off, g, k)
		k -= 4
		q += 1


## He lies on his left side, knees drawn up, face to the light.
static func _man(c: PoiCanvas, i: int, k: int, y: int, covered: bool, robbed: bool) -> void:
	if c.gore == "off":
		c.fill("bark", i - 6, y, k - 2, i + 6, y + 1, k + 2)         # a shape in the peat, no more
		c.fill("bark", i - 4, y + 2, k - 1, i + 4, y + 2, k + 1)
	else:
		c.fill("hide", i - 8, y, k - 2, i - 5, y + 2, k + 1)         # the head, its cap
		c.fill("dark", i - 9, y, k - 2, i - 8, y + 3, k + 1)
		c.fill("dark", i - 6, y + 1, k + 2, i - 6, y + 1, k + 2)
		c.fill("bark", i - 4, y, k - 3, i + 3, y + 2, k + 1)
		c.fill("bark", i - 3, y, k + 2, i - 1, y + 1, k + 4)          # an arm before the breast
		c.fill("bark", i + 3, y, k + 1, i + 5, y + 1, k + 5)          # knees
		c.fill("bark", i + 6, y, k - 1, i + 9, y + 1, k + 4)
		if not robbed:
			c.fill("rope", i - 5, y, k - 3, i - 5, y + 3, k + 2)
			c.fill("rope", i - 5, y, k + 3, i - 4, y, k + 6)
		else:
			c.fill("rope", i - 5, y - 1, k + 7, i - 2, y - 1, k + 7)
		if c.gore == "full":
			c.fill("stain", i - 5, y + 1, k + 2, i - 4, y + 2, k + 2)
			c.fill("blood", i - 5, y, k + 3, i - 3, y, k + 3)
	if covered:
		c.fill("canvas", i - 4, y + 2, k - 3, i + 9, y + 3, k + 5)
		c.fill("accent", i - 2, y + 4, k, i, y + 4, k + 1)
		D.candle(c, float(i - 7 - c.cx) / 8.0, float(k + 5 - c.cz) / 8.0, float(y - c.gy) / 8.0)


static func _awning(c: PoiCanvas, at: Vector2) -> void:
	var tops: Array[Vector3] = []
	# The diggers' lantern, on the front pole.
	var li := c.vi(at.x + 1.9)
	var lk := c.vk(at.y + 1.1) + 1
	c.fill("lamp", li, c.ground_m(at.x, at.y) + 13, lk, li + 1, c.ground_m(at.x, at.y) + 15, lk + 1)
	c.lamp_light("lamp", c.at_m(li, c.ground_m(at.x, at.y) + 14, lk + 4), 0.9, 7.0)
	for e: Vector2 in [Vector2(-1.9, -1.0), Vector2(1.9, -1.0), Vector2(1.9, 1.1), Vector2(-1.9, 1.1)]:
		var i := c.vi(at.x + e.x)
		var k := c.vk(at.y + e.y)
		var g := c.ground_m(at.x, at.y)
		var t := g + (21 if e.y > 0.0 else 17)
		c.fill("timber", i, c.ground_at(i, k) - 3, k, i, t + 1, k)
		tops.append(Vector3(i, t, k))
	for k2 in range(int(tops[0].z), int(tops[2].z) + 1):
		var u := float(k2 - int(tops[0].z)) / maxf(tops[2].z - tops[0].z, 1.0)
		var y := int(lerpf(tops[0].y, tops[2].y, u))
		for h in range(int(tops[0].x), int(tops[1].x) + 1, 4):
			var sag := int(sin(float(h - int(tops[0].x)) / (tops[1].x - tops[0].x) * PI) * 2.0)
			c.fill_id(c.shade("canvas", (h + 400) / 12), h, y - sag - 1, k2, mini(h + 3, int(tops[1].x)), y - sag, k2)
	c.fill("cloth", int(tops[2].x), int(tops[2].y) - 8, int(tops[2].z) + 1, int(tops[2].x), int(tops[2].y), int(tops[2].z) + 3)


## One of the old ones: a forked trunk for legs, a post for a body, two cuts and a slit for a face, a peg for his sex or an arm.
static func _idol(c: PoiCanvas, x: float, z: float, hv: float, q: int, clean: bool) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.ground_at(i, k)
	var n := c.vn(hv)
	var lean := c.rint(-3, 3)
	var fork := int(float(n) * 0.42)
	for s: int in [-1, 1]:
		D.line(c, "bark", Vector3(i + s * 4, g - 3, k), Vector3(i, g + fork, k), 2)
	var pts := Vector3(i + lean, g + n - 7, k)
	D.line(c, "bark", Vector3(i - 1, g + fork - 1, k), pts, 3)
	var hx := int(pts.x)
	var hy := int(pts.y)
	c.disc("bark", hx + 1, k + 1, 2.0, hy, hy + 8, 9)              # a round trunk's end for a head, hewn to a point
	c.cone("bark", hx + 1, k + 1, hy + 9, 4, 1.9, 0.5)
	var eye := "bone" if clean else "deadwood"
	c.fill(eye, hx, hy + 5, k + 3, hx, hy + 5, k + 3)
	c.fill(eye, hx + 2, hy + 5, k + 3, hx + 2, hy + 5, k + 3)
	c.fill("dark", hx, hy + 2, k + 3, hx + 2, hy + 2, k + 3)
	if q % 2 == 0:
		D.line(c, "bark", Vector3(i + lean * 0.6, g + fork + 5, k + 1), Vector3(i + lean * 0.6 + 7, g + fork + 9, k + 1), 1)
	else:
		c.fill("bark", i, g + fork + 1, k + 2, i, g + fork + 1, k + 4)
	c.take(x, z, 0.6, 0.4)


## Turves set up to dry like cards, four and one.
static func _stack(c: PoiCanvas, x: float, z: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.ground_at(i, k)
	for t in 4:
		var r := 5 - t
		c.fill_id(c.shade("soil", t, i), i - r, g + t * 3, k - r + (t % 2), i + r - 1, g + t * 3 + 1, k + r - 1 - (t % 2))
		c.fill("bark", i - r + 1, g + t * 3 + 2, k - r + 1, i + r - 2, g + t * 3 + 2, k + r - 2)
