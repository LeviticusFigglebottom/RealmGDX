extends RefCounted
## A shepherd's hut on four wheels, drawn up beside its fold: steps to a half door, a stove with a crooked pipe, a bunk
## under the window; hurdles round the flock's night pen, a trough, a crook against the wall, the dog's own box. Differs by
## the way the hut faces its fold, the pen's shape, how far the roof is patched, and what hangs on the wall.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")
const Y := preload("res://world/pois/bodies/ct/ct_yard.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var s := -1 if c.r01() < 0.5 else 1
	var at := c.rint(12, 36)
	var hx := c.rint(15, 29)
	var hz := c.rint(14, 26)
	var fx := clampi(c.rint(18, 44), 25 + hx - at, 69 - hx)
	var fz := c.rint(-62 + hz, 20 - hz / 2)
	_hut(c, -s * at, c.rint(-56, -18), spec)
	_fold(c, s * fx, fz, hx, hz, B.done(spec, "fold"), c.r01() < 0.4)
	# the dog's box, against the hut's far side or by the fold's gate
	var dx := -s * (at + 27)
	var dz := c.rint(-40, 6)
	B.bands(c, "plank", dx - 6, 0, dz, dx + 5, 7, dz + 10, 2)
	B.cut(c, dx - 4, 1, dz + 2, dx + 3, 6, dz + 10)
	B.box(c, "roof", dx - 8, 8, dz - 2, dx + 7, 9, dz + 12)
	B.box(c, "straw", dx - 4, 0, dz + 2, dx + 3, 0, dz + 10)
	B.at(c, "beast:dog", c.cx + dx, c.gy, c.cz + dz + 16)
	Y.about(c, spec, c.rint(2, 5), ["trough", "hayrick", "hurdles", "woodpile", "stump", "boulder", "thorn", "line", "shed", "butt", "fence", "cairn", "bench"])


static func _hut(c: PoiCanvas, x: int, z: int, spec: Dictionary) -> void:
	var w := c.rint(15, 17)              # half its width
	var fy := 6                          # its floor is a wheel's height up
	var z1 := z + 26
	for q: Array in [[-w - 2, z + 5], [w + 1, z + 5], [-w - 2, z1 - 6], [w + 1, z1 - 6]]:
		B.wheel(c, PoiCanvas.METAL, x + int(q[0]), 5, int(q[1]), 5, "x")
	for az2: int in [z + 5, z1 - 6]:
		B.box(c, "timber", x - w - 1, 4, az2, x + w + 1, 5, az2 + 1)
	B.box(c, "timber", x - w, fy - 1, z, x + w, fy, z1)
	var hv := fy + c.rint(17, 22)
	var arch := float(c.rint(4, 13))
	var pipe := c.rint(4, 14)
	for r: Array in [[-w, z, w, z + 1], [-w, z1 - 1, w, z1], [-w, z, -w + 1, z1], [w - 1, z, w, z1]]:
		B.bands(c, "plank", x + r[0], fy + 1, r[1], x + r[2], hv, r[3], 2)
	B.box(c, "plank", x - w + 2, fy, z + 2, x + w - 2, fy, z1 - 2)
	# a barrel roof, patched
	for t in range(-w - 2, w + 3):
		var up := int(roundf(sqrt(maxf(0.0, 1.0 - pow(float(t) / float(w + 3), 2.0))) * arch))
		B.box(c, PoiCanvas.METAL if c.h(t / 7, 2) > 0.8 else "roof", x + t, hv + up, z - 2, x + t, hv + up + 1, z1 + 3)
		if absi(t) <= w:
			for ez: int in [z, z1]:
				B.box(c, "plank", x + t, hv, ez, x + t, hv + up, ez)
	# the half door, its steps, the window at the bunk
	B.cut(c, x - 5, fy + 1, z1 - 1, x + 5, fy + 17, z1)
	B.box(c, "door", x - 7, fy + 1, z1 + 1, x - 6, fy + 9, z1 + 9)
	for st in 6:
		B.box(c, "timber", x - 6, 0, z1 + 1 + st * 2, x + 6, fy - 1 - st, z1 + 2 + st * 2)
	B.cut(c, x - 4, fy + 9, z, x + 4, fy + 14, z + 1)
	B.pane(c, x - 4, fy + 9, z + 1, x + 4, fy + 14, z + 1)
	B.box(c, "timber", x, fy + 9, z, x, fy + 14, z)
	B.bed(c, x - w + 3, z + 3, "hide", fy)
	# the stove and its crooked pipe
	B.box(c, PoiCanvas.METAL, x + w - 8, fy + 1, z + 4, x + w - 3, fy + 7, z + 9)
	B.box(c, PoiCanvas.METAL, x + w - 6, fy + 8, z + 6, x + w - 5, hv + 5 + pipe, z + 7)
	B.box(c, PoiCanvas.METAL, x + w - 5, hv + 5 + pipe, z + 6, x + w - 3, hv + 9 + pipe, z + 7)
	if B.lived_in(c):
		B.box(c, "ember", x + w - 7, fy + 3, z + 10, x + w - 5, fy + 4, z + 10)
		B.lit(c, c.at_m(c.cx + x + w - 8, c.gy + fy + 8, c.cz + z + 13), "fire4", 1.0, 5.0)
	# the crook, a fleece, a lantern by the door
	B.rod(c, "timber", Vector3(x + w + 2, 0, z1 - 1), Vector3(x + w + 1, 14, z1 - 1))
	B.box(c, "timber", x + w + 1, 15, z1 - 1, x + w + 3, 15, z1 - 1)
	B.box(c, "canvas", x - w - 1, fy + 8, z + 12, x - w - 1, fy + 14, z + 17)
	B.box(c, "lamp", x + 8, fy + 13, z1 + 1, x + 8, fy + 14, z1 + 1)
	if B.lived_in(c):
		B.lit(c, c.at_m(c.cx + x + 8, c.gy + fy + 14, c.cz + z1 + 3), "candle7", 0.8, 5.0)
	B.at(c, "enter", c.cx + x, c.gy + fy, c.cz + z1)
	B.way_in(c, [Vector3i(x, 0, z1 + 20), Vector3i(x, fy + 1, z1 - 1), Vector3i(x + 2, fy + 1, z + 14)])
	B.at(c, "act:gift", c.cx + x, c.gy, c.cz + z1 + 20)
	B.at(c, "stand:talk", c.cx + x + 14, c.gy, c.cz + z1 + 14)
	B.at(c, "person:day", c.cx + x - signi(x) * 18, c.gy, c.cz + z1 + 20)
	B.at(c, "person:night", c.cx + x + 2, c.gy + fy + 1, c.cz + z + 14)
	if B.done(spec, "gift"):
		B.box(c, "straw", x + 4, fy, z1 + 2, x + 6, fy + 1, z1 + 3)
	c.add_struct(c.cx + x - w - 3, c.cz + z - 2, c.cx + x + w + 3, c.cz + z1 + 3, c.gy, c.gy + hv + 9)


static func _rim(x: int, z: int, hx: int, hz: int, a: float, square: bool) -> Vector3:
	var f := 1.0 / maxf(absf(cos(a)), absf(sin(a))) if square else 1.0
	return Vector3(x + cos(a) * hx * f, 0, z + sin(a) * hz * f)


## Hurdles on stakes round trodden ground, a gap for a gate, hay in a rack.
static func _fold(c: PoiCanvas, x: int, z: int, hx: int, hz: int, shut: bool, square: bool) -> void:
	c.disc("soil", c.cx + x, c.cz + z, float(mini(hx, hz)) - 3.0, c.gy, c.gy, 1)
	var n := 22
	for a in n:
		if a == 5 or a == 6:             # the gate, toward the front
			continue
		var p := _rim(x, z, hx, hz, a * TAU / n, square)
		var q := _rim(x, z, hx, hz, (a + 1) * TAU / n, square)
		B.box(c, "timber", int(p.x), 0, int(p.z), int(p.x), 9, int(p.z))
		if a != 4:
			for y: int in [2, 4, 6, 8]:
				B.rod(c, "bark" if y % 4 == 0 else "timber", p + Vector3(0, y, 0), q + Vector3(0, y, 0), 2)
	if shut:                             # the hurdle across the gate
		for px: int in [-9, 0, 9]:
			B.box(c, "timber", x + px, 0, z + hz, x + px, 9, z + hz)
		for y2: int in [2, 5, 8]:
			B.box(c, "plank", x - 9, y2, z + hz, x + 9, y2, z + hz)
		B.rod(c, "plank", Vector3(x - 8, 2, z + hz + 1), Vector3(x + 8, 8, z + hz + 1), 2)
	B.at(c, "act:fold", c.cx + x, c.gy, c.cz + z + hz + 8)
	B.box(c, "timber", x - 6, 3, z - 2, x + 6, 3, z + 2)
	for lx: int in [-6, 6]:
		B.box(c, "timber", x + lx, 0, z, x + lx, 8, z)
	B.lump(c, "straw", Vector3(x, 5, z), Vector3(6, 3, 3), 0.25)
	for q2 in 3:
		B.at(c, ["beast:sheep", "beast:sheep2", "beast:sheep3"][q2], c.cx + x + (q2 - 1) * 11, c.gy, c.cz + z + 9 + (q2 % 2) * 4)
	for q3 in 2:                         # two more beside the rack
		B.at(c, ["beast:sheep4", "beast:sheep5"][q3], c.cx + x + (q3 * 2 - 1) * maxi(9, hx - 9), c.gy, c.cz + z - 6)
