extends RefCounted
## A lighthouse: a battered stone tower on its own rock, a stair wound up inside it to the lamp room, a gallery round the
## lamp, the keeper's one-room house at its foot, oil, a fog bell. Differs by plan (round or eight-sided), height, bands of
## limewash, and the side the house stands on. The shutter round the lamp turns (mover "shutter") while it is kept.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var sides := 0 if c.r01() < 0.6 else 8
	var hv := c.rint(108, 136)
	var side := -1 if c.r01() < 0.5 else 1
	var white := c.r01() < 0.6
	var tx := -side * 14
	var tz := -8
	var ci := c.cx + tx
	var ck := c.cz + tz
	# the rock it stands on: low ledges a man walks up
	for q in 7:
		var a := c.rrange(0.0, TAU)
		var rr := c.rrange(38.0, 54.0)
		B.lump(c, "rubble", Vector3(cos(a) * rr, -2, sin(a) * rr - 6.0), Vector3(c.rrange(6, 12), c.rrange(4, 8), c.rrange(6, 11)), 0.35)
	# the shaft, narrowing as it rises
	var r0 := 23.0
	var r1 := 17.0
	var y := 0
	while y < hv:
		var r := lerpf(r0, r1, float(y) / float(hv))
		var ye := mini(y + 5, hv - 1)
		var role := "canvas" if white and (y / 24) % 2 == 1 else "stone"
		c.ring(role, ci, ck, r, 13.0, c.gy + y, c.gy + ye, sides)
		y = ye + 1
	c.ring("stone2", ci, ck, r0 + 1.5, 13.0, c.gy, c.gy + 2, sides)
	c.disc("stone2", ci, ck, 13.5, c.gy, c.gy, 1)
	# the way in, from the yard
	B.cut(c, tx - 5, 1, tz + 11, tx + 5, 17, tz + 27)
	B.box(c, "stone2", tx - 5, 0, tz + 11, tx + 5, 0, tz + 27)
	B.box(c, "timber", tx - 6, 18, tz + 20, tx + 6, 19, tz + 23)
	B.at(c, "enter", ci, c.gy + 1, ck + 26)
	_stair(c, ci, ck, hv)
	# slits, one a turn of the stair
	for s in range(1, hv / 26):
		var a2 := float(s) * 2.1 + 0.6
		for d in range(12, 25):
			c.clear(ci + int(cos(a2) * d) - 1, c.gy + s * 26 + 6, ck + int(sin(a2) * d) - 1, ci + int(cos(a2) * d) + 1, c.gy + s * 26 + 12, ck + int(sin(a2) * d) + 1)
	_lamp(c, ci, ck, hv, sides, spec)
	_house(c, side, spec)
	# the yard: a path of flat stones, oil, a boat hook and coils, the fog bell on its post
	for z in range(tz + 28, 66, 6):
		B.box(c, "path", tx - 4 + c.rint(-1, 1), 0, z, tx + 3, 0, z + 4)
	for q2 in c.rint(2, 4):
		B.barrel(c, tx + side * 20 + q2 * 7 * side, 24 + c.rint(-2, 2))
	var bx := -side * 40
	B.box(c, "timber", bx, 0, 34, bx + 1, 20, 35)
	B.box(c, "timber", bx - 6, 20, 34, bx + 7, 21, 35)
	B.rod(c, "timber", Vector3(bx + 1, 13, 34), Vector3(bx + 6, 20, 34))
	var bell := B.mover(c, "bell", c.at_m(c.cx + bx - 4, c.gy + 20, c.cz + 34), Vector2(0.7, 0.7), 1.4, B.swing(c, 3.0))
	var t := B.hang_top(bell)
	bell.fill("rope", bell.cx, t - 1, bell.cz, bell.cx, t, bell.cz)
	bell.cone("gold", bell.cx, bell.cz, t - 5, 5, 3.0, 1.2)
	bell.fill("iron", bell.cx, t - 7, bell.cz, bell.cx, t - 5, bell.cz)
	B.at(c, "stand:bell", c.cx + bx - 4, c.gy, c.cz + 41)
	c.add_struct(ci - 24, ck - 24, ci + 24, ck + 24, c.gy, c.gy + hv, 0.7)


## A stair round the shaft's inside, a newel in the middle: a tread of one voxel up for each 1/8 m, 1.1 m wide.
static func _stair(c: PoiCanvas, ci: int, ck: int, hv: int) -> void:
	var turn := 32.0                     # voxels up a full turn: 3.5 m of headroom under the turn above, a slope a man walks
	c.disc("stone2", ci, ck, 3.0, c.gy, c.gy + hv - 1, 2)
	var steps := hv
	for k in range(-13, 14):
		for i in range(-13, 14):
			var d := sqrt(float(i * i + k * k))
			if d > 13.6 or d <= 3.0:
				continue
			var a := fposmod(atan2(float(k), float(i)) - PI * 0.5 - 0.62, TAU) / TAU      # begins beside the door
			var y := int(a * turn) + 1
			while y < steps:
				c.fill("stone", ci + i, c.gy + maxi(y - 3, 1), ck + k, ci + i, c.gy + y, ck + k)
				y += int(turn)


static func _lamp(c: PoiCanvas, ci: int, ck: int, hv: int, sides: int, spec: Dictionary) -> void:
	var y := c.gy + hv
	# the gallery floor, open where the stair comes up
	c.disc("stone2", ci, ck, 25.0, y - 2, y - 1, 1)
	var a_end := fposmod(float(hv) / 32.0, 1.0) * TAU + PI * 0.5 + 0.62
	for k in range(-13, 14):
		for i in range(-13, 14):
			var d := sqrt(float(i * i + k * k))
			if d > 13.2 or d <= 3.0:
				continue
			var back := fposmod(a_end - atan2(float(k), float(i)), TAU)
			if back < 4.4:      # headroom over the last steps
				c.clear(ci + i, y - 2, ck + k, ci + i, y - 1, ck + k)
	for a in 16:                          # a rail round it
		var pi_ := ci + int(roundf(cos(a * TAU / 16.0) * 24.0))
		var pk := ck + int(roundf(sin(a * TAU / 16.0) * 24.0))
		c.fill("iron", pi_, y, pk, pi_, y + 8, pk)
	c.ring("iron", ci, ck, 24.6, 23.6, y + 8, y + 8)
	c.ring("iron", ci, ck, 24.6, 23.6, y + 4, y + 4)
	# the lamp house: eight posts and a roof on them, open to the gallery all round
	for a2 in 8:
		var qi := ci + int(roundf(cos((a2 + 0.5) * TAU / 8.0) * 15.0))
		var qk := ck + int(roundf(sin((a2 + 0.5) * TAU / 8.0) * 15.0))
		c.fill("timber", qi, y, qk, qi + 1, y + 19, qk + 1)
	c.ring("timber", ci, ck, 16.6, 13.5, y + 20, y + 21, sides)
	c.cone("roof", ci, ck, y + 22, 15, 19.0, 1.5, sides)
	c.disc("dark", ci, ck, 12.0, y + 22, y + 24, 1)
	c.fill("gold", ci, y + 37, ck, ci, y + 41, ck)
	# the lamp on the newel
	c.disc("stone2", ci, ck, 3.4, y, y + 5, 2)
	c.disc("iron", ci, ck, 4.4, y + 6, y + 6, 1)
	if B.lived_in(c):
		c.disc("ember", ci, ck, 3.0, y + 7, y + 7, 1)
		c.disc("lamp", ci, ck, 2.2, y + 8, y + 10, 1)
		c.flame(c.at_m(ci, y + 9, ck), 1.5)
		c.light(c.at_m(ci, y + 11, ck), Color(1.0, 0.8, 0.5), 3.2, 26.0)
		var sh := B.mover(c, "shutter", c.at_m(ci, y + 20, ck), Vector2(1.2, 1.2), 2.2, {"motion": "turn", "rate": TAU / 14.0, "axis": Vector3.UP, "when": "night"})
		var t := B.hang_top(sh)
		sh.fill("iron", sh.cx, t - 1, sh.cz, sh.cx, t, sh.cz)
		sh.fill("iron", sh.cx - 7, t - 2, sh.cz, sh.cx + 7, t - 2, sh.cz)
		for s: int in [-7, 7]:
			sh.fill("iron", sh.cx + s, t - 14, sh.cz - 4, sh.cx + s, t - 2, sh.cz + 4)
	else:
		c.disc("ash", ci, ck, 3.0, y + 7, y + 7, 1)
	B.at(c, "stand:lamp", ci + 18, y, ck)
	B.at(c, "person:night", ci, y, ck + 18)


static func _house(c: PoiCanvas, side: int, spec: Dictionary) -> void:
	var x0 := 14 if side > 0 else -62
	var h := B.house(c, x0, -26, x0 + 48, 10, 21, {"walls": "stone", "windows": [["n", x0 + 14, 2], ["s", x0 + 40, 2]], "roof": "gable", "gable": "stone",
		"leaf": "open" if B.lived_in(c) else "shut"})
	B.hearth(c, x0 + 30, -23, int(h["top"]))
	B.bed(c, x0 + 4, -22)
	B.table(c, x0 + 34, -8)
	B.stool(c, x0 + 30, -6)
	B.shelf(c, x0 + 4, x0 + 14, 14, -23, ["lamp", "bone", "cloth", "iron"])
	B.box(c, "canvas", x0 + 35, 7, -7, x0 + 38, 7, -4)      # the log he keeps of ships
	B.at(c, "stand:talk", c.cx + x0 + 24, c.gy + 1, c.cz - 4)
	B.at(c, "person:day", c.cx + x0 + 32, c.gy + 1, c.cz - 12)
	B.at(c, "act:gift", c.cx + x0 + 38, c.gy + 1, c.cz + 1)
	B.at(c, "enter", c.cx + x0 + 24, c.gy + 1, c.cz + 9)
	c.add_struct(c.cx + x0, c.cz - 26, c.cx + x0 + 48, c.cz + 10, c.gy, c.gy + int(h["top"]))
	if B.done(spec, "gift"):
		B.box(c, "straw", x0 + 39, 7, -6, x0 + 41, 8, -5)


static func parts(spec: Dictionary) -> Array:
	return B.parts_of(draw, spec)


static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	B.part_of(draw, id, c, spec)
