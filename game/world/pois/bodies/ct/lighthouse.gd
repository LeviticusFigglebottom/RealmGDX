extends RefCounted
## A lighthouse: a battered stone tower on its own rock, a stair wound up inside it to the lamp room, a gallery round the
## lamp, the keeper's one-room house at its foot, oil, a fog bell. Differs by plan (round or eight-sided), height, bands of
## limewash, and the side the house stands on. The shutter round the lamp turns (mover "shutter") while it is kept.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")
const Y := preload("res://world/pois/bodies/ct/ct_yard.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var sides := 0 if c.r01() < 0.6 else 8
	var hv := c.rint(96, 112)
	var side := -1 if c.r01() < 0.5 else 1
	var white := c.r01() < 0.6
	var tx := -side * c.rint(12, 34)
	var tz := c.rint(-30, 0)
	var ci := c.cx + tx
	var ck := c.cz + tz
	# the rock it stands on: low ledges a man walks up
	for q in 7:
		var a := c.rrange(PI * 1.12, PI * 1.88)
		var rr := c.rrange(40.0, 60.0)
		B.lump(c, "rubble", Vector3(cos(a) * rr, -2, sin(a) * rr - 6.0), Vector3(c.rrange(6, 12), c.rrange(4, 8), c.rrange(6, 11)), 0.35)
	# the shaft, narrowing as it rises
	var r0 := 23.0
	var r1 := 17.0
	PoiRound.one(c, ci, ck, r0, r1, 13.0, c.gy, c.gy + hv - 1, sides, func() -> void:
		var y := 0
		while y < hv:
			var ye := mini(y + 5, hv - 1)
			var r := lerpf(r0, r1, (float(y + ye) * 0.5) / float(hv - 1))
			var role := "canvas" if white and (y / 24) % 2 == 1 else "stone"
			c.ring(role, ci, ck, r, 13.0, c.gy + y, c.gy + ye, sides)
			y = ye + 1)
	c.ring("stone2", ci, ck, r0 + 1.5, 13.0, c.gy, c.gy + 2, sides)
	c.disc("stone2", ci, ck, 13.5, c.gy, c.gy, 1)
	# the way in, from the yard
	B.cut(c, tx - 5, 1, tz + 11, tx + 5, 17, tz + 27)
	B.box(c, "stone2", tx - 5, 0, tz + 11, tx + 5, 0, tz + 27)
	B.box(c, "timber", tx - 6, 18, tz + 20, tx + 6, 19, tz + 23)
	B.at(c, "enter", ci, c.gy + 1, ck + 26)
	_lamp(c, ci, ck, hv, sides, spec)
	_stair(c, ci, ck, hv)            # after the floor it comes up through
	_way_up(c, tx, tz, hv)
	# slits, one a turn of the stair
	for s in range(1, hv / 26):
		var a2 := float(s) * 2.1 + 0.6
		for d in range(12, 25):
			c.clear(ci + int(cos(a2) * d) - 1, c.gy + s * 26 + 6, ck + int(sin(a2) * d) - 1, ci + int(cos(a2) * d) + 1, c.gy + s * 26 + 12, ck + int(sin(a2) * d) + 1)
	var toward := c.rint(0, maxi(absi(tx) - 12, 0))
	B.shifted(c, -side * toward, c.rint(-24, 14), func() -> void: _house(c, side, spec))
	# the yard: a path of flat stones, oil, a boat hook and coils, the fog bell on its post
	B.path(c, spec, tx, 4, tz + 28, 70, "path", 5, 1)
	var carried := B.done(spec, "oil")
	var o := Y.spot_for(c, spec, 13, 5, 0)
	if o.x > 900:
		o = Vector2i(side * 50, 50)
	for q2 in 3:
		if carried:                      # emptied: on its side
			B.limb(c, "plank", Vector3(o.x - 8 + q2 * 8, 2, o.y - 3), Vector3(o.x - 8 + q2 * 8, 2, o.y + 3), 2.4, 2.4)
		else:
			B.barrel(c, o.x - 8 + q2 * 8, o.y + c.rint(-1, 1))
	var to := Y.beside(spec, o, 12, 4)
	B.at(c, "act:oil", c.cx + to.x, c.gy, c.cz + to.y)
	var bp := Y.spot_for(c, spec, 9, 5, -10)
	if bp.x < 900:
		B.box(c, "timber", bp.x, 0, bp.y, bp.x + 1, 20, bp.y + 1)
		B.box(c, "timber", bp.x - 6, 20, bp.y, bp.x + 7, 21, bp.y + 1)
		B.rod(c, "timber", Vector3(bp.x + 1, 13, bp.y), Vector3(bp.x + 6, 20, bp.y))
		var bell := B.mover(c, "bell", c.at_m(c.cx + bp.x - 4, c.gy + 20, c.cz + bp.y), Vector2(0.7, 0.7), 1.4, B.swing(c, 3.0))
		var t := B.hang_top(bell)
		bell.fill("rope", bell.cx, t - 1, bell.cz, bell.cx, t, bell.cz)
		bell.cone(PoiCanvas.BRIGHT, bell.cx, bell.cz, t - 5, 5, 3.0, 1.2)
		bell.fill(PoiCanvas.METAL, bell.cx, t - 7, bell.cz, bell.cx, t - 5, bell.cz)
		B.at(c, "bell", c.cx + bp.x - 4, c.gy, c.cz + bp.y + 7)      # where a man rings it (the keeper's voice, place_voices.json)
	Y.about(c, spec, c.rint(1, 4), ["boat", "line", "rack", "woodpile", "boulder", "shed", "butt", "pole", "coop", "bench", "stones", "bed"])
	c.add_struct(ci - 24, ck - 24, ci + 24, ck + 24, c.gy, c.gy + hv, 0.7)


## A stair round the shaft's inside, a newel in the middle: one voxel up at a time, near 0.2 m deep where he walks.
static func _stair(c: PoiCanvas, ci: int, ck: int, hv: int) -> void:
	var turn := 27.0                     # voxels up a full turn: 2.9 m of headroom under the turn above, a slope a man walks
	c.disc("stone2", ci, ck, 4.0, c.gy, c.gy + hv - 1, 2)
	var steps := hv
	for k in range(-13, 14):
		for i in range(-13, 14):
			var d := sqrt(float(i * i + k * k))
			if d > 13.6 or d <= 3.0:
				continue
			var a := fposmod(atan2(float(k), float(i)) - PI * 0.5 - 0.62, TAU) / TAU      # begins beside the door
			var y := int(a * turn) + 1
			while y < steps:
				c.fill("stone", ci + i, c.gy + maxi(y - 2, 1), ck + k, ci + i, c.gy + y, ck + k)
				y += int(turn)


static func _lamp(c: PoiCanvas, ci: int, ck: int, hv: int, sides: int, spec: Dictionary) -> void:
	var y := c.gy + hv
	# the gallery floor, open where the stair comes up
	c.disc("stone2", ci, ck, 25.0, y - 2, y - 1, 1)
	var a_end := fposmod(float(hv - 1) / 27.0, 1.0) * TAU + PI * 0.5 + 0.62
	for k in range(-13, 14):
		for i in range(-13, 14):
			var d := sqrt(float(i * i + k * k))
			if d > 13.2 or d <= 3.0:
				continue
			var back := fposmod(a_end - atan2(float(k), float(i)), TAU)
			if back < 4.8:      # headroom over the last steps
				c.clear(ci + i, y - 2, ck + k, ci + i, y - 1, ck + k)
	for a in 16:                          # a rail round it
		var pi_ := ci + int(roundf(cos(a * TAU / 16.0) * 24.0))
		var pk := ck + int(roundf(sin(a * TAU / 16.0) * 24.0))
		c.fill(PoiCanvas.METAL, pi_, y, pk, pi_, y + 8, pk)
	c.ring(PoiCanvas.METAL, ci, ck, 24.6, 23.6, y + 8, y + 8)
	c.ring(PoiCanvas.METAL, ci, ck, 24.6, 23.6, y + 4, y + 4)
	# the lamp house: eight posts and a roof on them, open to the gallery all round
	for a2 in 8:
		var qi := ci + int(roundf(cos((a2 + 0.5) * TAU / 8.0) * 15.0))
		var qk := ck + int(roundf(sin((a2 + 0.5) * TAU / 8.0) * 15.0))
		c.fill("timber", qi, y, qk, qi + 1, y + 19, qk + 1)
	c.ring("timber", ci, ck, 16.6, 13.5, y + 20, y + 21, sides)
	c.cone("roof", ci, ck, y + 22, 15, 19.0, 1.5, sides)
	c.disc("dark", ci, ck, 12.0, y + 22, y + 24, 1)
	c.fill(PoiCanvas.BRIGHT, ci, y + 37, ck, ci, y + 41, ck)
	# the lamp on the newel
	c.disc("stone2", ci, ck, 3.4, y, y + 5, 2)
	c.disc(PoiCanvas.METAL, ci, ck, 4.4, y + 6, y + 6, 1)
	if B.lived_in(c) and not PoiBody.did(spec, "mo_dark"):      # (the night its light fails, moments/kinds/lighthouse.gd: no fire, no shutter that turns by itself)
		c.disc("ember", ci, ck, 3.0, y + 7, y + 7, 1)
		c.disc("lamp", ci, ck, 3.6, y + 8, y + 13, 1)
		c.flame(c.at_m(ci, y + 9, ck), 1.5)
		B.lit(c, c.at_m(ci, y + 11, ck), "candle5", 3.2, 26.0)
		var sh := B.mover(c, "shutter", c.at_m(ci, y + 20, ck), Vector2(1.2, 1.2), 2.2, {"motion": "turn", "rate": TAU / 14.0, "axis": Vector3.UP, "when": "night"})
		var t := B.hang_top(sh)
		PoiFine.put(sh, "lantern", sh.at_m(sh.cx, t, sh.cz), Basis.IDENTITY, {"r": 0.84, "h": 1.42})      # the beam leaves it by +z (cloud Y turns the part)
		# The crank that winds its clockwork, on the lamp's pedestal, turned toward the gap he comes in by: a part of its own.
		var wind := B.mover(c, "crank", c.at_m(ci, y + 3, ck) + Vector3(0.0, 0.0, 0.56), Vector2(0.6, 0.6), 0.9, {"motion": "still", "axis": Vector3.BACK})
		PoiFine.put(wind, "crank", wind.at_m(wind.cx, B.hang_top(wind), wind.cz))
		B.at(c, "stand:crank", ci, y, ck + 10)
	else:
		c.disc("ash", ci, ck, 3.0, y + 7, y + 7, 1)
	B.at(c, "stand:lamp", ci + 18, y, ck)
	B.at(c, "person:night", ci, y, ck + 18)


static func _house(c: PoiCanvas, side: int, spec: Dictionary) -> void:
	var w := c.rint(36, 52)
	var x0 := 14 if side > 0 else -14 - w
	var h := B.house(c, x0, -26, x0 + w, 10, c.rint(20, 26), {"walls": "stone", "windows": [["n", x0 + 14, 2], ["s", x0 + w - 7, 2]], "roof": "gable" if c.r01() < 0.6 else "hip", "gable": "stone", "leaf_side": 1,
		"leaf": "open" if B.lived_in(c) else "shut"})
	B.hearth(c, x0 + w - 14, -23, int(h["top"]))
	B.bed(c, x0 + 4, -22)
	B.table(c, x0 + w - 13, -8)
	if w > 44:
		B.stool(c, x0 + w - 17, -6)
	B.box(c, "canvas", x0 + w - 12, 7, -7, x0 + w - 9, 7, -4)      # the log he keeps of ships
	B.at(c, "stand:talk", c.cx + x0 + w / 2, c.gy + 1, c.cz - 4)
	B.at(c, "person:day", c.cx + x0 + w / 2 - 4, c.gy + 1, c.cz - 9)
	B.at(c, "act:gift", c.cx + x0 + w / 2 + 6, c.gy, c.cz + 17)
	B.at(c, "enter", c.cx + x0 + w / 2, c.gy + 1, c.cz + 9)
	c.add_struct(c.cx + x0, c.cz - 26, c.cx + x0 + w, c.cz + 10, c.gy, c.gy + int(h["top"]))
	if B.done(spec, "gift"):
		B.box(c, "straw", x0 + w / 2 + 7, 0, 12, x0 + w / 2 + 10, 1, 14)


static func _way_up(c: PoiCanvas, tx: int, tz: int, hv: int) -> void:
	var from := PI * 0.5 + 0.62
	var end := float(hv - 1) / 27.0 * TAU
	var pts: Array = [Vector3i(tx, 0, tz + 34), Vector3i(tx, 1, tz + 20), Vector3i(tx - 1, 1, tz + 10)]
	var a := 0.5
	while a < end:
		pts.append(Vector3i(tx + int(cos(from + a) * 10.4), int(a / TAU * 27.0) + 2, tz + int(sin(from + a) * 10.4)))
		a += 0.6
	var gap := ceilf((from + end + 0.3) / (PI * 0.25)) * PI * 0.25      # between two posts of the lamp house
	var b := from + end + 0.3
	while b < gap - 0.2:                                              # along the lamp house to the gap, not across it into a post
		pts.append(Vector3i(tx + int(cos(b) * 10.4), hv, tz + int(sin(b) * 10.4)))
		b += 0.35
	pts.append(Vector3i(tx + int(cos(gap) * 10.4), hv, tz + int(sin(gap) * 10.4)))
	pts.append(Vector3i(tx + int(cos(gap) * 19.0), hv, tz + int(sin(gap) * 19.0)))
	B.way_in(c, pts)


static func parts(spec: Dictionary) -> Array:
	return B.parts_of(draw, spec)


static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	B.part_of(draw, id, c, spec)
