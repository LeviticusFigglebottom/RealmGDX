extends RefCounted
## Scaffold and block: a stage of planks a man's chest high with steps, a rail on three sides hung with cloth, the block
## with its two hollows and the ring beside it, an axe in its rack, a basket, the crier's step, a post for the sentence; and a
## rack of spikes at the back that is used, or not, as content.gore says. Differs by the stage's size, its cloth, its steps.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")
const Y := preload("res://world/pois/bodies/ct/ct_yard.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var ox := c.rint(-14, 14)
	var oz := c.rint(-8, 6)
	var size: Array[int] = [0, 0]
	B.shifted(c, ox, oz, func() -> void: size.assign(_stage(c, spec)))
	# the post with the sentence, the crier's step: where there is room to read and to hear
	var p := Y.spot_for(c, spec, 5, 4, 0)
	if p.x > 900:
		p = Vector2i(-50, 46)
	B.box(c, "timber", p.x, 0, p.y, p.x + 1, 20, p.y + 1)
	B.box(c, "canvas", p.x - 3, 11, p.y + 2, p.x + 4, 18, p.y + 2)
	for ly: int in [13, 15, 17]:
		B.box(c, "dark", p.x - 2, ly, p.y + 3, p.x + 2, ly, p.y + 3)
	B.at(c, "look:sentence", c.cx + p.x, c.gy, c.cz + p.y + 9)
	B.at(c, "stand:listen", c.cx, c.gy, c.cz + 40)
	var k := Y.spot_for(c, spec, 6, 6)
	if k.x < 900:
		B.stones(c, "stone", k.x - 5, 0, k.y - 5, k.x + 5, 3, k.y + 5)
	Y.about(c, spec, c.rint(1, 4), ["well", "bench", "stones", "wreck", "butt", "pole", "hurdles", "trough", "corner", "crowpole", "woodpile", "stump"])
	_trodden(c, c.cx + ox, size[0] + 9, c.cz + oz + size[1] - 5, c.vk(6.6))


## The square itself, trodden bare round the stage and before it to where they stand and listen: one floor, so that on falling land the
## steps end on the ground and not over a hollow.
static func _trodden(c: PoiCanvas, x: int, w: int, z0: int, z1: int) -> void:
	var mid := (z0 + z1) * 0.5
	var deep := (z1 - z0) * 0.5
	for k in range(maxi(z0, PoiCanvas.BORDER), mini(z1, c.sz - 1 - PoiCanvas.BORDER) + 1):
		for i in range(maxi(x - w, PoiCanvas.BORDER), mini(x + w, c.sx - 1 - PoiCanvas.BORDER) + 1):
			var d := pow(absf(float(i - x)) / w, 4.0) + pow(absf(k - mid) / deep, 4.0)
			var way := absi(i - x) < 9 + PoiBody.FRAY and k < c.cz + 45 + PoiBody.FRAY      # where everybody walks, from the steps to the listeners
			if (way or d + (VoxelVolume.value_noise(float(i) / 7.0, float(k) / 7.0, c.seed_v + 17) - 0.5) * 0.5 < 0.85) and c.vol.get_voxel(i, c.gy, k) == 0:
				c.fill("soil", i, c.gy, k, i, c.gy, k)      # (a people's paving, blue and white, ran into water here)


## Draws it; gives back its half width and where its back is.
static func _stage(c: PoiCanvas, spec: Dictionary) -> Array[int]:
	var laid := B.done(spec, "laid")
	var hx := c.rint(20, 36)
	var FY := c.rint(5, 13)
	var stone := c.r01() < 0.4
	var s := -1 if c.r01() < 0.5 else 1
	var z0 := -c.rint(26, 44)
	var z1 := 6
	for x in range(-hx, hx + 1, hx):
		for z: int in [z0, (z0 + z1) / 2, z1 - 1]:
			B.box(c, "timber", clampi(x, -hx, hx - 1), 0, z, clampi(x, -hx, hx - 1) + 1, FY - 1, z + 1)
	if stone:                             # a platform of the town's own stone, kept for it
		B.stones(c, "stone", -hx, 0, z0, hx, FY - 1, z1)
	B.box(c, "timber", -hx, FY - 2, z1, hx, FY - 1, z1)
	for bz in range(z0, z1 + 1, 3):
		B.box(c, "plank", -hx - 1, FY, bz, hx + 1, FY, mini(bz + 2, z1 + 1))
	if not stone:
		B.box(c, "cloth", -hx, 2, z1 + 1, hx, FY - 1, z1 + 1)
	for fx in (range(-hx, hx + 1, 6) if not stone else []):       # the cloth hangs in folds
		B.box(c, "dark", fx, 2, z1 + 1, fx, FY - 2, z1 + 1)
	var sx := 0
	B.cut(c, sx - 11, 0, z1 + 1, sx + 11, FY - 1, z1 + 1)
	for t in FY:
		B.box(c, "timber", sx - 11, 0, z1 + 1 + t * 2, sx + 11, FY - 1 - t, z1 + 2 + t * 2)
	for r: Array in [[-hx, z0, hx, z0], [-hx, z0, -hx, z1], [hx, z0, hx, z1]]:
		B.box(c, "timber", r[0], FY + 9, r[1], r[2], FY + 9, r[3])
		B.box(c, "timber", r[0], FY + 5, r[1], r[2], FY + 5, r[3])
		for p: Array in [[r[0], r[1]], [(r[0] + r[2]) / 2, (r[1] + r[3]) / 2], [r[2], r[3]]]:
			B.box(c, "timber", p[0], FY + 1, p[1], p[0], FY + 11, p[1])
	# the block
	B.box(c, "bark", -6, FY + 1, -14, 6, FY + 6, -8)
	B.cut(c, -2, FY + 5, -9, 2, FY + 6, -8)
	B.cut(c, -2, FY + 6, -14, 2, FY + 6, -13)
	B.box(c, PoiCanvas.METAL, 9, FY + 1, -11, 10, FY + 1, -10)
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
	B.box(c, PoiCanvas.METAL, ax - 4, FY + 11, z0 + 4, ax - 1, FY + 15, z0 + 4)
	match c.rint(0, 3):
		0, 1: _spikes(c, z0, laid)
		2: _seat(c, s, hx, z0, FY)
		3: _pillory(c, -s * (hx - 9), FY, z0 + 12)
	if laid:
		B.laid_out(c, -s * 17, FY + 1, -10)
	if not B.done(spec, "looted"):
		B.box(c, "door", s * 13 - 1, FY + 1, -4, s * 13 + 2, FY + 2, -2)
	B.at(c, "act:take", c.cx + s * 8, c.gy + FY + 1, c.cz + 1)
	B.at(c, "act:lay", c.cx - s * 8, c.gy + FY + 1, c.cz + 1)
	# three places where feet have hollowed the boards: he who knelt, he who judged, he who held the rail (cloud Y)
	for w: Array in [["worn:block", 0, -19], ["worn:judge", s * (hx - 9), z0 + 15], ["worn:rail", -s * (hx - 4), -3]]:
		var wx: int = w[1]
		var wz: int = w[2]
		for q3 in 14:
			var dx := c.rint(-3, 3)
			var dz := c.rint(-2, 2)
			if c.vol.get_voxel(c.cx + wx + dx, c.gy + FY + 1, c.cz + wz + dz) == 0:
				B.box(c, "deadwood", wx + dx, FY, wz + dz, wx + dx + 1, FY, wz + dz)
		B.at(c, String(w[0]), c.cx + wx, c.gy + FY + 1, c.cz + wz)
	B.at(c, "ghost:night", c.cx + 12, c.gy + FY + 1, c.cz - 22)
	c.add_struct(c.cx - hx - 2, c.cz + z0 - 2, c.cx + hx + 2, c.cz + z1 + 2, c.gy, c.gy + 20, 0.5)
	return [hx, z0]


static func _spikes(c: PoiCanvas, z0: int, laid: bool) -> void:
	# spikes on a beam behind the rail
	for px: int in [-14, 14]:
		B.box(c, "timber", px, 0, z0 - 6, px + 1, 27, z0 - 5)
	B.box(c, "timber", -18, 26, z0 - 6, 19, 27, z0 - 5)
	for q2 in 5:
		var x2 := -14 + q2 * 7
		B.box(c, PoiCanvas.METAL, x2, 28, z0 - 6, x2, 33, z0 - 6)
		if c.gore == "full" and not laid and q2 % 2 == 0:       # sacked: no face
			B.box(c, "canvas", x2 - 1, 31, z0 - 7, x2 + 1, 34, z0 - 5)
			B.box(c, "rope", x2 - 1, 31, z0 - 7, x2 + 1, 31, z0 - 5)


## A judge's chair, raised, under a canopy.
static func _seat(c: PoiCanvas, s: int, hx: int, z0: int, fy: int) -> void:
	var x := s * (hx - 9)
	B.box(c, "timber", x - 6, fy + 1, z0 + 2, x + 6, fy + 5, z0 + 11)
	B.box(c, "cloth", x - 3, fy + 6, z0 + 4, x + 3, fy + 9, z0 + 8)
	B.box(c, "timber", x - 4, fy + 6, z0 + 3, x + 4, fy + 20, z0 + 3)
	for e: int in [-7, 7]:
		B.box(c, "timber", x + e, fy + 1, z0 + 2, x + e, fy + 27, z0 + 2)
		B.box(c, "timber", x + e, fy + 1, z0 + 11, x + e, fy + 27, z0 + 11)
	B.box(c, "cloth", x - 8, fy + 28, z0 + 1, x + 8, fy + 29, z0 + 12)


static func _pillory(c: PoiCanvas, x: int, fy: int, z: int) -> void:
	B.box(c, "timber", x, fy + 1, z, x + 1, fy + 12, z + 1)
	B.box(c, "plank", x - 6, fy + 11, z, x + 7, fy + 15, z + 1)
	for e: int in [-4, 0, 5]:
		B.cut(c, x + e, fy + 13, z, x + e + (1 if e == 0 else 0), fy + 13, z + 1)
