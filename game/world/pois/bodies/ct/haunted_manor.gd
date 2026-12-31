extends RefCounted
## A lord's house whose line is gone: two storeys of stone with a square tower at one end, one wing open to the sky, a hall
## one can stand in with its stair, its long table still laid and the portrait nobody took; gate piers with their urns, an
## avenue of dead yews, a dry basin. By night one window is lit. Differs by the fallen wing, the tower's head, the gable steps.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")
const Y := preload("res://world/pois/bodies/ct/ct_yard.gd")
const F2 := 26                          # the upper floor


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var s := -1 if c.r01() < 0.5 else 1
	var long := c.rint(64, 70)          # the side the stair goes up on
	var short := c.rint(42, 68)
	var x0 := -long if s > 0 else -short
	var x1 := short if s > 0 else long
	var z0 := -84
	var z1 := -34
	var hv := 50
	# the shell
	for r: Array in [[x0, z0, x1, z0 + 3], [x0, z1 - 3, x1, z1], [x0, z0, x0 + 3, z1], [x1 - 3, z0, x1, z1]]:
		B.stones(c, "stone", r[0], 0, r[1], r[2], hv - 1, r[3])
	for y: int in [F2 - 1]:      # string courses
		B.box(c, "stone2", x0 - 1, y, z1 + 1, x1 + 1, y, z1 + 1)
	B.box(c, "stone2", x0 + 4, 0, z0 + 4, x1 - 4, 0, z1 - 4)
	for i in range(x0 + 4, x1 - 4, 8):   # a chequered floor
		for k in range(z0 + 4, z1 - 4, 8):
			if ((i - x0) / 8 + (k - z0) / 8) % 2 == 0:
				B.box(c, "stone", i, 0, k, mini(i + 7, x1 - 4), 0, mini(k + 7, z1 - 4))
	# the upper floor stands over the back half: a gallery looks down into the hall
	B.box(c, "plank", x0 + 4, F2, z0 + 4, x1 - 4, F2 + 1, z0 + 24)
	for bx: int in [-63, -45, -27, -10, 9, 27, 45, 63]:
		if bx < x0 + 8 or bx > x1 - 8:
			continue
		B.box(c, "timber", bx, F2 - 2, z0 + 4, bx + 1, F2 - 1, z0 + 24)
		B.box(c, "timber", bx, 1, z0 + 23, bx + 1, F2 - 1, z0 + 24)
	for rx in range(x0 + 4, x1 - 3, 14):
		B.box(c, "timber", rx, F2 + 2, z0 + 24, rx, F2 + 8, z0 + 24)
	B.box(c, "timber", x0 + 4, F2 + 9, z0 + 24, x1 - 4, F2 + 9, z0 + 24)
	# windows, two rows, tall; the glass long gone, one lit by night
	var bays := (x1 - x0 - 20) / 18
	for q in bays:
		var wx := x0 + 14 + q * (x1 - x0 - 28) / (bays - 1)
		if absi(wx) > 11:
			_tall(c, wx, 8, z1)
		_tall(c, wx, F2 + 8, z1)
		_tall(c, wx, F2 + 8, z0 + 3)
	# the door, under a stone hood
	B.cut(c, -7, 1, z1 - 3, 7, 20, z1)
	B.box(c, "stone2", -7, 0, z1 - 3, 7, 0, z1 + 10)
	for px: int in [-11, 9]:
		B.stones(c, "stone", px, 0, z1 + 1, px + 2, 22, z1 + 8)
	for t in 7:
		B.box(c, "stone2", -14 + t, 23 + t, z1 + 1, 14 - t, 23 + t, z1 + 9)
	B.box(c, "door", -7, 1, z1 - 14, -7, 18, z1 - 4)
	B.rod(c, "door", Vector3(8, 1, z1 - 6), Vector3(11, 16, z1 - 9), 2)      # the other leaf hangs
	_stair(c, x0, z0, s)
	_hall(c, z0, z1, s, spec, x1 if s > 0 else -x0)
	_roof(c, x0, z0, x1, z1, hv, s)
	# what later lords added, or what fell of it: wings to the front, a tower at one corner or another
	var wings := 0
	for e: int in [-1, 1]:
		var wall := x1 if e > 0 else -x0
		if c.r01() < 0.42:
			wings += 1
			_wing(c, e, wall, z1, c.rint(24, 34), c.rint(26, 46), e == s)
	var tw := c.rint(0, 3) if wings < 2 else 3
	var far := x1 if s < 0 else -x0
	var lit := not B.done(spec, "mo_one")      # its moment: whoever was to be named has been, and the last window is dark
	if tw == 0:
		_tower(c, -s * mini(far + 14, 110), -72, s, lit)
	elif tw == 1:
		_tower(c, s * mini((x1 if s > 0 else -x0) + 14, 110), -72, s, lit)
	elif tw == 2:
		_tower(c, -s * mini(far + 14, 110), -44, s, lit)
	B.way_in(c, [Vector3i(0, 1, -26), Vector3i(0, 1, -35), Vector3i(0, 1, -43), Vector3i(-s * 10, 1, z0 + 30), Vector3i(-s * 58, F2 + 2, z0 + 30), Vector3i(-s * 55, F2 + 2, z0 + 14)])
	B.at(c, "enter", c.cx, c.gy + 1, c.cz + z1)
	B.at(c, "stand:listen", c.cx, c.gy + 1, c.cz - 43)
	B.at(c, "act:lay", c.cx + s * 4, c.gy + 1, c.cz - 45)
	B.at(c, "look:gallery", c.cx - s * 20, c.gy + F2 + 2, c.cz + z0 + 14)
	B.at(c, "ghost:night", c.cx + s * 20, c.gy + F2 + 2, c.cz + z0 + 14)
	if tw == 3 and lit:                    # no tower: it burns under the roof that stands
		_one_light(c, -s * 30, F2 + 9, z1 - 2)
	_grounds(c, spec, s)
	B.weather(c)
	c.add_struct(c.cx + x0 - 2, c.cz + z0 - 2, c.cx + x1 + 2, c.cz + z1 + 2, c.gy, c.gy + hv + 20, 0.35)


## A wing of two floors, its windows blind: shut up when the money went. The one on the ruined side has lost its roof.
static func _wing(c: PoiCanvas, e: int, wall: int, z1: int, w: int, d: int, open: bool) -> void:
	var xa := e * wall - (w if e > 0 else 0)
	var hv := c.rint(34, 46)
	B.bands(c, "stone", xa, 0, z1 + 1, xa + w, hv - 1, z1 + d, 4)
	B.box(c, "stone2", xa - 1, F2 - 1, z1 + d + 1, xa + w + 1, F2 - 1, z1 + d + 1)
	for y: int in [8, F2 + 6]:
		for q in 2:
			var x := xa + w / 3 + q * w / 3
			B.box(c, "dark", x - 2, y, z1 + d, x + 2, y + 9, z1 + d)
	if open:
		B.cut(c, xa + 3, 12, z1 + 4, xa + w - 3, hv, z1 + d - 3)
		for i in range(xa, xa + w, 4):
			B.cut(c, i, hv - c.rint(1, 14), z1 + 1, i + 3, hv, z1 + d)
	else:
		for t in range(0, w / 2 + 3, 2):
			B.box(c, "roof", xa - 2 + t, hv + t, z1 + 1, xa + w + 2 - t, hv + t + 1, z1 + d + 2)


static func _tall(c: PoiCanvas, x: int, y: int, z: int) -> void:
	B.cut(c, x - 3, y, z - 3, x + 3, y + 11, z)
	B.cut(c, x - 1, y + 12, z - 3, x + 1, y + 12, z)
	B.box(c, "stone2", x - 4, y - 1, z, x + 4, y - 1, z + 1)
	B.box(c, "stone2", x, y, z - 1, x, y + 12, z - 1)
	B.box(c, "stone2", x - 3, y + 6, z - 1, x + 3, y + 6, z - 1)


## One flight along the gallery's edge up to its landing by the wall: 28 up in 42, a voxel at a time.
static func _stair(c: PoiCanvas, x0: int, z0: int, s: int) -> void:
	var za := z0 + 25
	for t in 42:
		B.stones(c, "stone", -s * (15 + t), 0, za, -s * (15 + t), int((t + 2) * 0.64), za + 10)
	B.stones(c, "stone", mini(-s * 57, -s * 60), 0, za, maxi(-s * 57, -s * 60), F2 + 1, za + 10)
	B.cut(c, mini(-s * 50, -s * 60), F2 + 2, z0 + 24, maxi(-s * 50, -s * 60), F2 + 9, z0 + 24)


static func _hall(c: PoiCanvas, z0: int, z1: int, s: int, spec: Dictionary, side: int) -> void:
	# the long table, still laid for nine
	var long := clampi(side - 20, 20, 41)
	var tx := 13 if s > 0 else -13 - long
	B.table(c, tx, -61, long, 9)
	for q in long / 8:
		B.stool(c, tx + 2 + q * 8, -66)
		if q != 2:
			B.stool(c, tx + 2 + q * 8, -50)
		B.box(c, PoiCanvas.METAL, tx + 3 + q * 8, 7, -58, tx + 4 + q * 8, 7, -57)
	for q2 in 3:
		B.candle(c, tx + 4 + q2 * (long / 3), 7, -56, B.done(spec, "laid"))
	# the great hearth, cold, and the portrait over it, on the gallery's posts' wall
	var hx := s * (side - 18)
	B.stones(c, "stone", hx - 9, 1, z0 + 4, hx + 9, 16, z0 + 9)
	B.cut(c, hx - 6, 1, z0 + 6, hx + 6, 11, z0 + 9)
	B.box(c, "ash", hx - 4, 1, z0 + 6, hx + 4, 1, z0 + 8)
	B.box(c, PoiCanvas.BRIGHT, hx - 5, 17, z0 + 4, hx + 5, 24, z0 + 5)
	B.box(c, "dark", hx - 4, 18, z0 + 6, hx + 4, 23, z0 + 6)
	B.box(c, "cloth", hx - 2, 18, z0 + 7, hx + 2, 20, z0 + 7)
	B.box(c, "bone", hx - 1, 21, z0 + 7, hx + 1, 22, z0 + 7)
	B.chest(c, s * 2 - 4, z0 + 6, B.done(spec, "looted"))
	B.at(c, "act:take", c.cx + s * 2, c.gy + 1, c.cz + z0 + 14)
	for w in 3:                            # webs in the corners
		B.box(c, "web", -38 + w * 14, F2 - 3, z0 + 22, -35 + w * 14, F2 - 3, z0 + 22)
	if B.done(spec, "laid"):
		B.laid_out(c, s * 14, 1, -46)
	else:
		B.lit(c, c.at_m(c.cx + s * 20, c.gy + F2 + 10, c.cz + z0 + 12), "moon", 0.9, 6.5)


## A steep roof over the half that stands; ribs over the half that does not.
static func _roof(c: PoiCanvas, x0: int, z0: int, x1: int, z1: int, y: int, s: int) -> void:
	var mz := (z0 + z1) / 2
	var hz := (z1 - z0) / 2 + 3
	var rise := c.rint(11, 21) * 2
	for t in range(0, rise, 2):
		var h := int(hz * (1.0 - t / float(rise)))
		for i in range(x0 - 2, x1 + 3):
			var ruin := float(i * s) / float(maxi(x1, -x0)) + (c.h(i / 8, t / 6, 4) - 0.5) * 0.35       # -1 whole .. 1 gone
			var rib := posmod(i, 13) < 2
			if ruin > 0.12 and not (rib and t < rise - 4 - int(ruin * 14.0)):
				continue
			if ruin <= 0.12:                 # whole: a ceiling under it, no loft to look into
				B.box(c, "roof", i, y + t, mz - h, i, y + t + 1, mz + h)
				continue
			for sg: int in [-1, 1]:
				B.box(c, "timber", i, y + t, mz + sg * h, i, y + t + 2, mz + sg * maxi(h - 3, 0))
			if i == x0 or i == x0 + 1 or i == x1 or i == x1 - 1:
				if t < 12:
					B.box(c, "stone", i, y + t, mz - maxi(h - 1, 0), i, y + t + 1, mz + maxi(h - 1, 0))
	for q in 3:                            # what fell
		B.lump(c, "rubble" if q % 3 else "roof", Vector3(s * c.rint(18, 54), 1, z1 + c.rint(3, 12) if q < 6 else z0 - c.rint(3, 9)), Vector3(c.rrange(2, 5), c.rrange(1, 3), c.rrange(2, 5)), 0.4)
	B.cut(c, s * 34 - 16, y - 11, z1 - 3, s * 34 + 15, y + 2, z1 + 1)      # the wall has gone with it
	for i2 in range(-16, 16, 3):
		B.cut(c, s * 34 + i2, y - 11 - c.rint(0, 7), z1 - 3, s * 34 + i2 + 2, y - 10, z1 + 1)


static func _tower(c: PoiCanvas, x: int, z: int, _s: int, lit := true) -> void:
	var r := 15
	var th := c.rint(46, 78)
	var cap := c.rint(22, 34)
	for q: Array in [[-r, -r, r, -r + 3], [-r, r - 3, r, r], [-r, -r, -r + 3, r], [r - 3, -r, r, r]]:
		B.stones(c, "stone", x + q[0], 0, z + q[1], x + q[2], th - 1, z + q[3])
	for y: int in [20, th - 20]:
		for wz: int in [r]:
			B.cut(c, x - 2, y, z + wz - 3, x + 2, y + 8, z + wz)
			B.box(c, "stone2", x - 3, y - 1, z + wz, x + 3, y - 1, z + wz + 1)
	B.box(c, "stone2", x - r - 1, th, z - r - 1, x + r + 1, th + 1, z + r + 1)
	if c.r01() < 0.5:
		for t in range(0, cap, 2):
			var h := int((r + 2) * (1.0 - t / float(cap)))
			B.box(c, "roof", x - h, th + 2 + t, z - h, x + h, th + 3 + t, z + h)
		B.box(c, PoiCanvas.METAL, x, th + cap, z, x, th + cap + 5, z)
	else:
		for q2 in 4:
			for e: int in [-r, r - 4]:
				B.stones(c, "stone", x - r + q2 * 9, th + 2, z + e, x - r + q2 * 9 + 4, th + 6 - c.rint(0, 3), z + e + 4)
	if lit:
		_one_light(c, x, th - 20, z + r - 3)


## The one window that is lit, and nobody lit it.
static func _one_light(c: PoiCanvas, x: int, y: int, z: int) -> void:
	B.box(c, "lamp", x - 2, y, z, x + 2, y + 8, z)
	B.box(c, "stone2", x, y, z + 1, x, y + 8, z + 1)
	B.box(c, "stone2", x - 2, y + 4, z + 1, x + 2, y + 4, z + 1)
	B.lit(c, c.at_m(c.cx + x, c.gy + y + 4, c.cz + z + 6), "candle2", 1.1, 9.0)


static func _grounds(c: PoiCanvas, spec: Dictionary, s: int) -> void:
	B.path(c, spec, 0, 9, -23, 92, "path", 15, 1)
	var b := Y.spot_for(c, spec, 17, 17, -20)
	if b.x < 900 and c.r01() < 0.6:       # a dry basin with its headless figure
		c.ring("stone", c.cx + b.x, c.cz + b.y, 16.0, 13.0, c.gy, c.gy + 4)
		c.disc("dark", c.cx + b.x, c.cz + b.y, 13.0, c.gy, c.gy, 1)
		B.stones(c, "stone", b.x - 3, 0, b.y - 3, b.x + 3, 6, b.y + 3)
		B.box(c, "stone2", b.x - 2, 7, b.y - 1, b.x + 2, 17, b.y + 1)
		B.box(c, "stone2", b.x - 4, 12, b.y, b.x + 4, 16, b.y)
	for q in c.rint(0, 2):                # yews
		var y0 := Y.spot_for(c, spec, 6, 6, -10)
		if y0.x > 900:
			break
		var p := Vector3(y0.x, -2, y0.y)
		var hv := c.rint(18, 38)
		B.limb(c, "deadwood", p, p + Vector3(c.rint(-4, 4), hv, 0), 2.6, 0.9)
		for b2 in 4:
			var from := p + Vector3(0, hv * (0.4 + b2 * 0.11), 0)
			var a := b2 * 2.2 + q
			B.limb(c, "deadwood", from, from + Vector3(cos(a) * hv * 0.28, hv * 0.22, sin(a) * hv * 0.28), 1.2, 0.6)
	Y.about(c, spec, 1, ["corner", "graves", "bench", "cairn", "boulder", "wreck", "fence", "pit", "stones", "well"])
	for sd2: int in [-1, 1]:               # gate piers and a run of railing
		B.stones(c, "stone", sd2 * 17 - 4, 0, 84, sd2 * 17 + 4, 25, 92)
		B.box(c, "stone2", sd2 * 17 - 5, 26, 83, sd2 * 17 + 5, 27, 93)
		c.disc("stone2", c.cx + sd2 * 17, c.cz + 88, 3.0, c.gy + 28, c.gy + 32, 2)
		for q2 in 4:
			if c.h(q2, sd2, 9) > 0.22:
				B.box(c, PoiCanvas.METAL, sd2 * (26 + q2 * 23), 0, 88, sd2 * (26 + q2 * 23), 15, 88)
		for y: int in [12]:
			B.box(c, PoiCanvas.METAL, mini(sd2 * 22, sd2 * 108), y, 88, maxi(sd2 * 22, sd2 * 108), y, 88)
