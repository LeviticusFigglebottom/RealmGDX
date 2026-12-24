extends RefCounted
## The seer's cave: a face of rock with a cut mouth between two weathered pillars, a passage that turns once, and a round
## chamber where a cleft breathes under a three-legged seat; offerings in bowls, a hundred names scratched by those who
## asked, one light from above. Differs by the side the passage turns to, the chamber, the pillars, what was left there.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var s := -1 if c.r01() < 0.5 else 1
	var top := c.rint(46, 58)
	# the rock: a hill of stone behind a broken face
	var ph := c.rrange(0.0, TAU)
	for x in range(-74, 75, 2):
		for z in range(-84, 3, 2):
			var ex := pow(absf(x) / (66.0 + 5.0 * sin(z * 0.09 + ph)), 2.6)
			var ez := pow(absf(z + 40.0) / (41.0 + 3.0 * sin(x * 0.11 + ph)), 5.0 if z > -40 else 2.4)
			var f := 1.0 - ex - ez
			if f <= 0.0:
				continue
			var ledge := (c.h(int(x) / 9 + 40, int(z) / 9 + 40, 2) - 0.5) * 9.0 + 4.0 * sin(x * 0.13 + ph) * cos(z * 0.12)
			var y := int((pow(f, 0.42) * (26.0 + (top - 26.0) * exp(-pow((x - s * 14.0) / 34.0, 2.0) - pow((z + 50.0) / 24.0, 2.0))) + ledge) / 3.0) * 3
			if y < 2:
				continue
			for t in range(0, y, 6):         # bedded, as rock lies
				c.fill("stone2" if c.h(t / 6, x / 24, 7) > 0.8 else "rubble", c.cx + x, c.gy + t, c.cz + z, c.cx + x + 1, c.gy + mini(t + 5, y - 1), c.cz + z + 1)
	for q2 in 9:                          # the face is not a wall: buttresses and falls of stone
		var bx := -60 + q2 * 15 + c.rint(-3, 3)
		if absi(bx) > 20:
			B.lump(c, "rubble", Vector3(bx, c.rint(2, 12), -2 - absi(bx) / 5), Vector3(c.rrange(6, 10), c.rrange(8, 16), c.rrange(4, 8)), 0.4)
	# carve: the mouth, the passage, the turn, the chamber
	var cx := s * 18
	var cz := -52
	_hall(c, 0, 14, 0, -22, 8, 20)
	_hall(c, 0, -20, cx, -34, 8, 20)
	for y in 26:
		var r := 25.0 * sqrt(maxf(0.0, 1.0 - pow(maxf(0.0, y - 8.0) / 19.0, 2.0)))
		for k in range(-int(r), int(r) + 1):
			var w := int(sqrt(maxf(0.0, r * r - k * k)))
			c.clear(c.cx + cx - w, c.gy + 1 + y, c.cz + cz + k, c.cx + cx + w, c.gy + 1 + y, c.cz + cz + k)
	c.disc("stone2", c.cx + cx, c.cz + cz, 25.0, c.gy, c.gy, 1)
	for y2 in range(22, top + 20):        # light from above
		c.clear(c.cx + cx - 3, c.gy + y2, c.cz + cz - 6, c.cx + cx + 2, c.gy + y2, c.cz + cz - 1)
	c.light(c.at_m(c.cx + cx, c.gy + 22, c.cz + cz - 3), Color(0.75, 0.85, 1.0), 1.0, 7.0)
	# the mouth's pillars and its lintel, cut from the rock by somebody long gone
	for px: int in [-13, 13]:
		c.disc("stone", c.cx + px, c.cz + 9, 3.6, c.gy, c.gy + 25, 3)
		B.stones(c, "stone", px - 5, 0, 4, px + 5, 2, 14)
		B.stones(c, "stone", px - 5, 24, 4, px + 5, 27, 14)
	B.stones(c, "stone", -19, 28, 4, 19, 33, 14)
	for q3 in 5:
		B.box(c, "dark", -13 + q3 * 6, 30, 14, -11 + q3 * 6, 31, 14)
	# the seat over the cleft
	for k2 in range(-9, 10):
		B.box(c, "dark", cx - 1 + int(2.0 * sin(k2 * 0.6)), 0, cz + k2, cx + 1 + int(2.0 * sin(k2 * 0.6)), 0, cz + k2)
		if absi(k2) < 7 and k2 % 2 == 0:
			B.box(c, "glow", cx + int(2.0 * sin(k2 * 0.6)), 0, cz + k2, cx + int(2.0 * sin(k2 * 0.6)), 0, cz + k2)
	for a in 3:
		B.rod(c, "gold", Vector3(cx + cos(a * TAU / 3.0 + 0.5) * 5.0, 1, cz + sin(a * TAU / 3.0 + 0.5) * 5.0), Vector3(cx + cos(a * TAU / 3.0 + 0.5) * 2.5, 9, cz + sin(a * TAU / 3.0 + 0.5) * 2.5))
	c.disc("gold", c.cx + cx, c.cz + cz, 3.4, c.gy + 9, c.gy + 9, 1)
	c.light(c.at_m(c.cx + cx, c.gy + 3, c.cz + cz + 5), Color(0.6, 1.0, 0.85), 1.2, 7.0)
	# bowls and candles along the wall, names on the stone
	var gifts := c.rint(5, 8) + (3 if B.done(spec, "gift") else 0)
	for q4 in gifts:
		var a2 := PI * 0.95 + q4 * 0.34
		var bx := cx + int(cos(a2) * 19.0)
		var bz := cz + int(sin(a2) * 19.0)
		c.disc("door" if q4 % 2 else "stone", c.cx + bx, c.cz + bz, 1.8, c.gy + 1, c.gy + 1, 1)
		B.box(c, ["gold", "accent", "straw", "bone"][q4 % 4], bx, 2, bz, bx, 2, bz)
		if B.lived_in(c) and q4 % 2 == 0:
			B.candle(c, bx + 3, 1, bz + 1)
	if B.lived_in(c):
		c.light(c.at_m(c.cx + cx, c.gy + 8, c.cz + cz - 14), Color(1.0, 0.76, 0.46), 0.9, 6.0)
	B.way_in(c, [Vector3i(0, 1, 20), Vector3i(0, 1, 0), Vector3i(0, 1, -21), Vector3i(cx, 1, -34), Vector3i(cx, 1, cz + 13)])
	for q5 in 7:                          # names on the pillar's foot, the last of them his
		B.box(c, "dark", 9 + q5 % 3 * 3, 1 + q5 % 2, 14, 10 + q5 % 3 * 3, 1 + q5 % 2, 14)
	if B.done(spec, "name"):
		B.box(c, "bone", 9, 2, 14, 17, 2, 14)
	B.at(c, "act:name", c.cx + 13, c.gy, c.cz + 21)
	B.at(c, "enter", c.cx, c.gy, c.cz + 10)
	B.at(c, "stand:talk", c.cx + cx, c.gy + 1, c.cz + cz + 13)
	B.at(c, "act:gift", c.cx + cx - 8, c.gy + 1, c.cz + cz - 10)
	B.at(c, "person:day", c.cx + cx - 7, c.gy + 1, c.cz + cz + 2)
	B.at(c, "person:night", c.cx + cx - 7, c.gy + 1, c.cz + cz + 2)
	# the way up to it: worn steps, two small cairns
	B.path(c, spec, 0, 7, 15, 86, "stone2", 6, 1)
	for px2: int in [-18, 18]:
		for t in 5:
			c.disc("rubble", c.cx + px2, c.cz + 42, 4.5 - t * 0.8, c.gy + t * 2, c.gy + t * 2 + 1, 2)


## A passage from (x0, z0) to (x1, z1): half width w, arched to `hv`.
static func _hall(c: PoiCanvas, x0: int, z0: int, x1: int, z1: int, w: int, hv: int) -> void:
	var n := maxi(absi(x1 - x0), absi(z1 - z0))
	for t in n + 1:
		var x := int(lerpf(x0, x1, float(t) / n))
		var z := int(lerpf(z0, z1, float(t) / n))
		B.cut(c, x - w, 1, z - 2, x + w, hv - 4, z + 2)
		B.cut(c, x - w + 2, hv - 3, z - 2, x + w - 2, hv, z + 2)
		B.box(c, "stone2", x - w, 0, z - 2, x + w, 0, z + 2)
