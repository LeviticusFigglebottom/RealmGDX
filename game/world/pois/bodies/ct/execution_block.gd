extends RefCounted
## Scaffold and block: a stage of planks a man's chest high with steps, a rail on three sides hung with cloth, the block
## with its two hollows and the ring beside it, an axe in its rack, a basket, the crier's step, a post for the sentence; and a
## rack of spikes at the back that is used, or not, as content.gore says. Differs by the stage's size, its cloth, its steps.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")
const FY := 10


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var laid := B.done(spec, "laid")
	var hx := c.rint(28, 34)
	var s := -1 if c.r01() < 0.5 else 1
	var z0 := -34
	var z1 := 6
	for x in range(-hx, hx + 1, hx):
		for z: int in [z0, (z0 + z1) / 2, z1 - 1]:
			B.box(c, "timber", clampi(x, -hx, hx - 1), 0, z, clampi(x, -hx, hx - 1) + 1, FY - 1, z + 1)
	B.box(c, "timber", -hx, FY - 2, z1, hx, FY - 1, z1)
	for bz in range(z0, z1 + 1, 3):
		B.box(c, "plank", -hx - 1, FY, bz, hx + 1, FY, mini(bz + 2, z1 + 1))
	B.box(c, "cloth", -hx, 2, z1 + 1, hx, FY - 1, z1 + 1)
	for fx in range(-hx, hx + 1, 6):       # the cloth hangs in folds
		B.box(c, "dark", fx, 2, z1 + 1, fx, FY - 2, z1 + 1)
	var sx := s * (hx - 9)
	B.cut(c, sx - 7, 0, z1 + 1, sx + 7, FY - 1, z1 + 1)
	for t in 5:
		B.box(c, "timber", sx - 7, 0, z1 + 1 + t * 4, sx + 7, FY - 2 - t * 2, z1 + 4 + t * 4)
	for r: Array in [[-hx, z0, hx, z0], [-hx, z0, -hx, z1], [hx, z0, hx, z1]]:
		B.box(c, "timber", r[0], FY + 9, r[1], r[2], FY + 9, r[3])
		B.box(c, "timber", r[0], FY + 5, r[1], r[2], FY + 5, r[3])
		for p: Array in [[r[0], r[1]], [(r[0] + r[2]) / 2, (r[1] + r[3]) / 2], [r[2], r[3]]]:
			B.box(c, "timber", p[0], FY + 1, p[1], p[0], FY + 11, p[1])
	# the block
	B.box(c, "bark", -6, FY + 1, -14, 6, FY + 6, -8)
	B.cut(c, -2, FY + 5, -9, 2, FY + 6, -8)
	B.cut(c, -2, FY + 6, -14, 2, FY + 6, -13)
	B.box(c, "iron", 9, FY + 1, -11, 10, FY + 1, -10)
	c.disc("straw", c.cx, c.cz - 4, 3.6, c.gy + FY + 1, c.gy + FY + 3, 1)       # the basket
	c.disc("canvas", c.cx, c.cz - 4, 2.6, c.gy + FY + 3, c.gy + FY + 3, 1)
	if c.gore != "off" and not laid:
		B.box(c, "stain", -4, FY + 6, -12, 3, FY + 6, -10)
		B.box(c, "stain", -5, FY, -9, 5, FY, -3)
		for q in 9:
			B.box(c, "straw", -10 + q * 2, FY, -18 + (q * 5) % 14, -9 + q * 2, FY, -18 + (q * 5) % 14)
	# the axe in its rack
	var ax := -s * (hx - 5)
	B.box(c, "timber", ax - 3, FY + 1, z0 + 3, ax - 3, FY + 9, z0 + 3)
	B.box(c, "timber", ax + 3, FY + 1, z0 + 3, ax + 3, FY + 9, z0 + 3)
	B.box(c, "timber", ax - 3, FY + 8, z0 + 3, ax + 3, FY + 8, z0 + 3)
	B.box(c, "timber", ax, FY + 1, z0 + 4, ax, FY + 14, z0 + 4)
	B.box(c, "iron", ax - 4, FY + 11, z0 + 4, ax - 1, FY + 15, z0 + 4)
	# spikes on a beam behind the rail
	for px: int in [-14, 14]:
		B.box(c, "timber", px, 0, z0 - 6, px + 1, 27, z0 - 5)
	B.box(c, "timber", -18, 26, z0 - 6, 19, 27, z0 - 5)
	for q2 in 5:
		var x2 := -14 + q2 * 7
		B.box(c, "iron", x2, 28, z0 - 6, x2, 33, z0 - 6)
		if c.gore == "full" and not laid and q2 % 2 == 0:       # sacked: no face
			B.box(c, "canvas", x2 - 1, 31, z0 - 7, x2 + 1, 34, z0 - 5)
			B.box(c, "rope", x2 - 1, 31, z0 - 7, x2 + 1, 31, z0 - 5)
	# the crier's step and the post with the sentence
	B.stones(c, "stone", -s * (hx + 4) - 5, 0, 22, -s * (hx + 4) + 5, 3, 32)
	B.box(c, "timber", -s * 14, 0, 22, -s * 14 + 1, 20, 23)
	B.box(c, "canvas", -s * 14 - 3, 11, 24, -s * 14 + 4, 18, 24)
	for ly: int in [13, 15, 17]:
		B.box(c, "dark", -s * 14 - 2, ly, 25, -s * 14 + 2, ly, 25)
	if laid:
		B.laid_out(c, -16, FY + 1, -20)
	if not B.done(spec, "looted"):
		B.box(c, "door", 20 * s - 2, FY + 1, -28, 20 * s + 1, FY + 2, -26)
	B.at(c, "stand:take", c.cx + 20 * s, c.gy + FY + 1, c.cz - 20)
	B.at(c, "stand:listen", c.cx + 2, c.gy, c.cz + 34)
	B.at(c, "stand:lay", c.cx - 14 if s > 0 else c.cx + 14, c.gy + FY + 1, c.cz - 6)
	B.at(c, "look:sentence", c.cx - s * 14, c.gy, c.cz + 32)
	B.at(c, "ghost:night", c.cx + 12, c.gy + FY + 1, c.cz - 22)
	c.add_struct(c.cx - hx - 2, c.cz + z0 - 2, c.cx + hx + 2, c.cz + z1 + 2, c.gy, c.gy + 20, 0.5)
