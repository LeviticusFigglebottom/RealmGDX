extends RefCounted
## A ring of felt tents round a cook fire: each a low drum of lattice and felt under a shallow cone with a smoke ring, its
## painted door to the fire, its hearth, beds and chests inside; horse lines, a cart with its shafts down, hides to dry, a
## horsetail standard. Differs by the number and size of tents, their bands, which one is the elder's.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")
const Y := preload("res://world/pois/bodies/ct/ct_yard.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var n := c.rint(3, 5)
	var ph := c.rrange(-0.3, 0.3)
	var span := c.rrange(0.8, 1.0)
	var far := Vector2(c.rrange(62.0, 82.0), c.rrange(52.0, 72.0))
	var elder := c.rint(1, maxi(n - 2, 1))
	for q in n:
		var a := -PI * 0.5 + (float(q) / float(n - 1) - 0.5) * PI * 1.24 * span + ph     # a horseshoe open to the way in
		var r := c.rint(22, 26) if q == elder else c.rint(15, 21)
		var x := int(cos(a) * far.x)
		var z := int(sin(a) * far.y) + 10
		_tent(c, x, z, r, atan2(-float(z - 4), -float(x)), q == elder, spec)
	# the fire: a pot on three irons, trodden earth, felts to sit on
	c.disc("soil", c.cx, c.cz + 8, 19.0, c.gy, c.gy, 1)
	c.ring("rubble", c.cx, c.cz + 8, 6.4, 4.6, c.gy, c.gy + 1)
	for a2 in 3:
		B.rod(c, PoiCanvas.METAL, Vector3(cos(a2 * TAU / 3.0) * 6.0, 0, 8 + sin(a2 * TAU / 3.0) * 6.0), Vector3(0, 17, 8))
	c.disc(PoiCanvas.METAL, c.cx, c.cz + 8, 3.0, c.gy + 6, c.gy + 9, 1)
	B.box(c, PoiCanvas.METAL, 0, 9, 8, 0, 17, 8)
	if B.lived_in(c):
		c.disc("ember", c.cx, c.cz + 8, 3.0, c.gy, c.gy + 1, 1)
		c.flame(c.at_m(c.cx, c.gy + 2, c.cz + 8), 0.8)
		B.lit(c, c.at_m(c.cx, c.gy + 8, c.cz + 8), "fire2", 1.8, 11.0)
	else:
		c.disc("ash", c.cx, c.cz + 8, 4.0, c.gy, c.gy, 1)
	for q2 in 5:
		var a3 := q2 * TAU / 5.0 + 0.3
		B.box(c, "cloth" if q2 % 2 else "hide", int(cos(a3) * 14.0) - 3, 0, 8 + int(sin(a3) * 14.0) - 2, int(cos(a3) * 14.0) + 3, 1, 8 + int(sin(a3) * 14.0) + 2)
	B.at(c, "stand:talk", c.cx + 3, c.gy + 1, c.cz + 24)
	B.at(c, "person:day", c.cx - 12, c.gy + 1, c.cz + 14)
	B.at(c, "person:day2", c.cx + 13, c.gy + 1, c.cz + 4)
	var s := -1 if c.r01() < 0.5 else 1
	_lines(c, s * 74, 72, s, B.done(spec, "herd"))
	var ct := Y.spot_for(c, spec, 29, 9, 30)
	if ct.x < 900:
		_cart(c, ct.x - 8, ct.y)
	var sd := Y.spot_for(c, spec, 4, 4, -20)
	if sd.x > 900:
		sd = Vector2i(30, 44)
	# the standard: a pole, a ring, three tails
	var sh := c.rint(26, 50)
	B.box(c, "timber", sd.x, 0, sd.y, sd.x, sh, sd.y)
	B.box(c, PoiCanvas.BRIGHT, sd.x - 2, sh, sd.y, sd.x + 2, sh + 1, sd.y)
	var m := B.mover(c, "tails", c.at_m(c.cx + sd.x, c.gy + sh - 1, c.cz + sd.y + 1), Vector2(0.6, 0.6), 2.0, B.swing(c, 9.0))
	var t := B.hang_top(m)
	m.fill("timber", m.cx - 3, t, m.cz, m.cx + 3, t, m.cz)
	for q3: int in [-3, 0, 3]:
		m.fill("dark" if q3 else "canvas", m.cx + q3, t - 11 - absi(q3) / 3, m.cz, m.cx + q3, t - 1, m.cz)
	Y.about(c, spec, c.rint(2, 5), ["hurdles", "rack", "hayrick", "pole", "woodpile", "line", "boulder", "stones", "bench", "shed"])


static func _tent(c: PoiCanvas, x: int, z: int, r: int, face: float, elder: bool, spec: Dictionary) -> void:
	var ci := c.cx + x
	var ck := c.cz + z
	var hv := 15
	c.disc("hide", ci, ck, float(r) - 1.5, c.gy, c.gy, 1)
	PoiRound.told(c, ci, ck, float(r) + 0.15, float(r) + 0.15, 0.0, c.gy, c.gy + hv + 1, 0)
	var high := int((float(r) - 3.0) * 0.52)
	PoiRound.told(c, ci, ck, float(r), float(r) - float(high) / 0.52, 0.0, c.gy + hv + 2, c.gy + hv + 2 + high, 0)
	for k in range(-r - 1, r + 2):
		for i in range(-r - 1, r + 2):
			var d := sqrt(float(i * i + k * k))
			if d > r + 0.4:
				continue
			var a := wrapf(atan2(float(k), float(i)) - face, -PI, PI)
			var door := absf(a) * r < 6.0 and d > r * 0.6
			if d > r - 1.6:
				if not door:
					c.fill("canvas", ci + i, c.gy, ck + k, ci + i, c.gy + hv, ck + k)
					c.fill("cloth", ci + i, c.gy + 11, ck + k, ci + i, c.gy + 12, ck + k)
					c.fill("rope", ci + i, c.gy + 5, ck + k, ci + i, c.gy + 5, ck + k)
				elif absf(a) * r >= 5.0:
					c.fill("door", ci + i, c.gy, ck + k, ci + i, c.gy + 18, ck + k)
				else:
					c.fill("door", ci + i, c.gy + 17, ck + k, ci + i, c.gy + 19, ck + k)
			# the cone, two felts thick, a ring open to the sky
			if d > 3.0:
				var y := hv + 1 + int((r - d) * 0.52)
				if door:
					y = maxi(y, 18)
				c.fill("canvas" if d < r * 0.55 or int(a * 5.0) % 2 else "hide", ci + i, c.gy + y, ck + k, ci + i, c.gy + y + 1, ck + k)
	c.ring("timber", ci, ck, 4.0, 2.4, c.gy + hv + int(r * 0.52) - 1, c.gy + hv + int(r * 0.52) + 1)
	var out := Vector2(cos(face), sin(face))
	var side := Vector2(-out.y, out.x)
	# hearth in the middle, beds and chests round the wall
	c.ring("rubble", ci, ck, 3.6, 2.0, c.gy + 1, c.gy + 1)
	if B.lived_in(c):
		c.disc("ember", ci, ck, 1.8, c.gy + 1, c.gy + 1, 1)
		B.lit(c, c.at_m(ci, c.gy + 7, ck), "fire3", 0.9, 4.5)
	for sd: float in [-1.0, 1.0]:
		var p := side * sd * (r - 6.5) - out * 3.0
		B.box(c, "cloth" if sd > 0 else "hide", x + int(p.x) - 4, 1, z + int(p.y) - 4, x + int(p.x) + 3, 2, z + int(p.y) + 4)
	var back := -out * (r - 5.5)
	B.box(c, "door", x + int(back.x) - 3, 1, z + int(back.y) - 2, x + int(back.x) + 3, 4, z + int(back.y) + 2)
	B.box(c, PoiCanvas.BRIGHT if elder else PoiCanvas.METAL, x + int(back.x) - 3, 3, z + int(back.y) - 2, x + int(back.x) + 3, 3, z + int(back.y) + 2)
	B.at(c, "enter", ci + int(out.x * r), c.gy, ck + int(out.y * r))
	if elder:                                                        # past the cook fire, not through it, then in at the door
		B.way_in(c, [Vector3i(23 if x >= 0 else -23, 0, 12), Vector3i(x + int(out.x * (r + 9)), 0, z + int(out.y * (r + 9))), Vector3i(x + int(out.x * r), 0, z + int(out.y * r)), Vector3i(x + int(out.x * 8.0), 1, z + int(out.y * 8.0))])
		B.at(c, "person:night", ci + int(out.x * 6.0), c.gy + 1, ck + int(out.y * 6.0))
		B.at(c, "act:gift", ci + int(out.x * (r + 6)), c.gy, ck + int(out.y * (r + 6)))
		if B.done(spec, "gift"):
			B.box(c, "straw", x + int(back.x) - 1, 5, z + int(back.y) - 1, x + int(back.x) + 1, 5, z + int(back.y) + 1)
	c.take(x / B.INV, z / B.INV, r / B.INV + 0.5, r / B.INV + 0.5)


## Horse lines: a rope between posts, hay, a trough.
static func _lines(c: PoiCanvas, x: int, z: int, s: int, watered: bool) -> void:
	B.at(c, "act:herd", c.cx + x - s * 30, c.gy, c.cz + z)
	B.box(c, "timber", x - 20, 0, z - 16, x + 20, 4, z - 10)
	B.cut(c, x - 19, 2, z - 15, x + 19, 4, z - 11)
	if watered:
		B.box(c, "water", x - 19, 2, z - 15, x + 19, 3, z - 11)
	for q in 4:
		B.box(c, "timber", x - 24 + q * 16, 0, z, x - 23 + q * 16, 10, z + 1)
	B.box(c, "rope", x - 24, 9, z, x + 24, 9, z)
	for q2 in 3:
		B.at(c, ["beast:horse", "beast:horse2", "beast:horse3"][q2], c.cx + x - 16 + q2 * 16, c.gy, c.cz + z + 9)      # theme-lint: ok (hook names of its row)
		B.lump(c, "straw", Vector3(x - 16 + q2 * 16, 0, z - 4), Vector3(3, 2, 2), 0.3)


static func _cart(c: PoiCanvas, x: int, z: int) -> void:
	B.bands(c, "plank", x - 11, 6, z - 6, x + 11, 6, z + 6, 1)
	for e: int in [-6, 6]:
		B.box(c, "timber", x - 11, 7, z + e, x + 11, 9, z + e)
		B.wheel(c, "timber", x, 6, z + (7 if e > 0 else -8), 6, "z")
		B.rod(c, "timber", Vector3(x + 11, 6, z + e / 2), Vector3(x + 27, 0, z + e / 2), 2)
	B.lump(c, "hide", Vector3(x - 3, 8, z), Vector3(6, 3, 4), 0.25)


static func parts(spec: Dictionary) -> Array:
	return B.parts_of(draw, spec)


static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	B.part_of(draw, id, c, spec)
