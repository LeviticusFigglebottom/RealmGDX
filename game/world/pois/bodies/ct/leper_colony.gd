extends RefCounted
## A hamlet walled off and looked after: a low wall with a gate that opens only by day, a bell to call them by, a stone
## outside it where bread is left; within, small huts round a well, a chapel no wider than its altar, kept gardens, and a
## row of tended graves. Differs by the number of huts, their walls, the side the chapel stands on.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")
const Y := preload("res://world/pois/bodies/ct/ct_yard.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var s := -1 if c.r01() < 0.5 else 1
	# the wall, chest high, coped; the gate in its front
	var wl := c.rint(98, 116)
	var wr := c.rint(98, 116)
	for r: Array in [[-wl, -104, wr, -101], [-wl, -104, -wl + 3, 58], [wr - 3, -104, wr, 58], [-wl, 55, -10, 58], [10, 55, wr, 58]]:
		B.stones(c, "stone", r[0], 0, r[1], r[2], 10, r[3])
		B.box(c, "stone2", r[0] - 1, 11, r[1] - 1, r[2] + 1, 11, r[3] + 1)
	for px: int in [-13, 10]:
		B.stones(c, "stone", px, 0, 54, px + 3, 25, 59)
	B.box(c, "timber", -14, 26, 55, 14, 27, 58)
	for t in 7:
		B.box(c, "roof", -17 + t, 28 + t / 2, 51 + t / 2, 17 - t, 28 + t / 2, 62 - t / 2)
	B.box(c, "timber", -10, 1, 44, -10, 14, 54)       # the leaf, standing open
	var bell := B.mover(c, "bell", c.at_m(c.cx, c.gy + 25, c.cz + 57), Vector2(0.7, 0.7), 1.4, B.swing(c, 3.0))
	var bt := B.hang_top(bell)
	bell.fill("rope", bell.cx, bt - 1, bell.cz, bell.cx, bt, bell.cz)
	bell.cone(PoiCanvas.BRIGHT, bell.cx, bell.cz, bt - 5, 5, 2.6, 1.0)
	# the bread stone outside
	B.stones(c, "stone", s * 26 - 6, 0, 74, s * 26 + 6, 5, 82)
	B.box(c, "stone2", s * 26 - 7, 6, 73, s * 26 + 7, 6, 83)
	if B.done(spec, "gift"):
		B.lump(c, "straw", Vector3(s * 26, 8, 78), Vector3(3, 2, 2), 0.2)
		B.box(c, "canvas", s * 26 + 4, 7, 76, s * 26 + 6, 8, 80)
	B.at(c, "act:gift", c.cx + s * 26, c.gy, c.cz + 90)
	B.at(c, "stand:talk", c.cx - s * 6, c.gy, c.cz + 70)
	B.at(c, "enter", c.cx, c.gy, c.cz + 56)
	B.at(c, "act:water", c.cx, c.gy, c.cz - 5)
	if B.done(spec, "water"):
		for q5 in 5:                     # full buckets in a row, for whoever comes out first
			c.disc("timber", c.cx - 26 + q5 * 6, c.cz - 52, 2.2, c.gy, c.gy + 2, 1)
			c.disc("water", c.cx - 26 + q5 * 6, c.cz - 52, 1.3, c.gy + 3, c.gy + 3, 1)
	# huts round the yard
	var spots: Array = [[-66, -92], [-12, -94], [40, -92], [-82, -40], [-84, 6]]      # by their middles, the chapel's side last
	var n := c.rint(3, 5)
	for q in n:
		var p: Array = spots[q]
		var w := c.rint(30, 36)
		var x0 := (s * int(p[0]) + c.rint(-5, 5)) - w / 2
		var z0 := int(p[1]) + c.rint(-4 if q > 2 else 0, 5)
		var h := B.house(c, x0, z0, x0 + w, z0 + 28, 19, {"walls": "wall" if (q + int(c.seed_v)) % 3 else "stone", "roof": "gable", "windows": [["s", x0 + 6, 2]],
			"door_x": x0 + w - 10, "leaf": "open" if q < 2 else "shut", "shut_up": q >= 2})
		if q < 2:
			B.bed(c, x0 + 4, z0 + 4, "canvas")
			B.box(c, "timber", x0 + w - 12, 1, z0 + 4, x0 + w - 5, 6, z0 + 7)
		if B.lived_in(c) and q == 0:
			B.candle(c, x0 + w - 9, 7, z0 + 5)
			B.lit(c, c.at_m(c.cx + x0 + w - 9, c.gy + 12, c.cz + z0 + 10), "candle3", 0.9, 5.0)
		if q < 2:
			B.at(c, "enter", c.cx + x0 + w - 10, c.gy + 1, c.cz + z0 + 27)
			B.at(c, "person:night" if q == 0 else "person:night2", c.cx + x0 + w - 9, c.gy + 1, c.cz + z0 + 14)
		c.add_struct(c.cx + x0 - 3, c.cz + z0 - 3, c.cx + x0 + w + 3, c.cz + z0 + 31, c.gy, c.gy + int(h["top"]))
	var cz := c.rint(-48, -36)
	_chapel(c, s * 80 - 14, cz)
	B.way_in(c, [Vector3i(0, 0, 68), Vector3i(0, 0, 48), Vector3i(0, 0, 4), Vector3i(s * 80, 0, cz + 45), Vector3i(s * 80, 1, cz + 37), Vector3i(s * 80, 1, cz + 24)])
	_well(c, c.rint(-10, 10), c.rint(-34, -20))
	B.at(c, "person:day", c.cx - 8, c.gy, c.cz - 14)
	B.at(c, "person:day2", c.cx + s * 40, c.gy, c.cz + 22)
	# a garden, kept; graves, kept
	var gd := -s * 36 - 17
	if n == 5:
		gd = -s * 34 - 17
	for row in 3:
		B.box(c, "soil", gd, 0, 14 + row * 8, gd + 34, 1, 17 + row * 8)
		for i in range(gd + 1, gd + 34, 5):
			B.box(c, "crop" if row % 2 else "leaf", i, 2, 14 + row * 8, i + 1, c.rint(2, 4), 15 + row * 8)
	for g in 6:
		var gx := s * (34 + (g % 3) * 22)
		var gz := 25 + (g / 3) * 19
		B.lump(c, "ground", Vector3(gx, 0, gz), Vector3(3, 2, 7), 0.15)
		B.box(c, "timber", gx, 0, gz - 8, gx, 8, gz - 8)
		B.box(c, "timber", gx - 2, 6, gz - 8, gx + 2, 6, gz - 8)
		if g % 2 == 0:
			B.box(c, "accent", gx - 1, 2, gz + 3, gx + 1, 2, gz + 3)
	Y.about(c, spec, c.rint(2, 6), ["woodpile", "rack", "hives", "line", "coop", "bench", "thorn", "bed", "shed", "oven", "hayrick", "privy", "boulder", "butt"])
	B.weather(c)


static func _chapel(c: PoiCanvas, x: int, z: int) -> void:
	var h := B.house(c, x, z, x + 28, z + 38, c.rint(21, 29), {"walls": "stone", "roof": "gable", "gable": "stone", "windows": [["e", z + 14, 2], ["w", z + 14, 2]]})
	B.box(c, "timber", x + 14, int(h["top"]), z + 36, x + 14, int(h["top"]) + 8, z + 36)
	B.box(c, "timber", x + 11, int(h["top"]) + 5, z + 36, x + 17, int(h["top"]) + 5, z + 36)
	if c.r01() < 0.5:                    # a bell-cote over its back gable, as high as they could pay for
		var ch := c.rint(4, 18)
		B.stones(c, "stone", x + 9, 0, z - 4, x + 19, int(h["top"]) + ch, z)
		B.cut(c, x + 12, int(h["top"]) + ch - 7, z - 4, x + 16, int(h["top"]) + ch - 2, z)
	B.stones(c, "stone", x + 9, 1, z + 5, x + 19, 6, z + 9)
	B.box(c, "canvas", x + 8, 7, z + 5, x + 20, 7, z + 9)
	for q: int in [10, 14, 18]:
		B.candle(c, x + q, 8, z + 7, B.lived_in(c))
	if B.lived_in(c):
		B.lit(c, c.at_m(c.cx + x + 14, c.gy + 14, c.cz + z + 13), "candle4", 1.0, 5.5)
	for q2 in 2:
		B.box(c, "plank", x + 5, 3, z + 17 + q2 * 7, x + 9, 3, z + 19 + q2 * 7)
		B.box(c, "plank", x + 20, 3, z + 17 + q2 * 7, x + 23, 3, z + 19 + q2 * 7)
		for lx: int in [5, 9, 20, 23]:
			B.box(c, "timber", x + lx, 1, z + 18 + q2 * 7, x + lx, 2, z + 18 + q2 * 7)
	B.at(c, "enter", c.cx + x + 14, c.gy + 1, c.cz + z + 37)


static func _well(c: PoiCanvas, x: int, z: int) -> void:
	c.ring("stone", c.cx + x, c.cz + z, 7.0, 4.4, c.gy, c.gy + 6)
	c.disc("water", c.cx + x, c.cz + z, 4.4, c.gy, c.gy + 2, 1)
	for px: int in [-7, 7]:
		B.box(c, "timber", x + px, 0, z, x + px, 20, z)
	B.box(c, "timber", x - 7, 16, z, x + 7, 17, z)
	for t in 6:
		B.box(c, "roof", x - 10, 20 + t, z - 6 + t, x + 10, 20 + t, z + 6 - t)
	B.box(c, "rope", x, 9, z, x, 15, z)
	B.box(c, "plank", x - 1, 7, z - 1, x + 1, 9, z + 1)


static func parts(spec: Dictionary) -> Array:
	return B.parts_of(draw, spec)


static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	B.part_of(draw, id, c, spec)
