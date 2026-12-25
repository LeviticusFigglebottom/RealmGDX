extends RefCounted
## A hermit's one-room cottage and the one thing he will not stop making: bottles hung in a tree, a tower of flat stones, or
## a hundred carved birds on poles. A goat's pen, a garden bed, a chopping block; a room with a hearth, a bed, a table for
## one, and shelves for company. Differs by quirk, by the walls of its land, by side.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")
const Y := preload("res://world/pois/bodies/ct/ct_yard.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var s := -1 if c.r01() < 0.5 else 1
	var w := c.rint(34, 52)
	var d := c.rint(28, 40)
	var x0 := clampi(-s * c.rint(0, 34) - w / 2, -62, 62 - w)
	var z1 := c.rint(-26, -8)
	var z0 := maxi(z1 - d, -64)
	var hv := c.rint(19, 26)
	var walls: String = ["stone", "log", "wall"][c.rint(0, 2)]
	var dx := x0 + (15 if c.r01() < 0.5 else w - 15)
	var hx := x0 + w - 12 if dx < x0 + w / 2 else x0 + 12            # the hearth away from the door
	var bx := x0 + 4 if hx > dx else x0 + w - 11
	var h := B.house(c, x0, z0, x0 + w, z1, hv, {"walls": walls, "roof": "gable" if c.r01() < 0.7 else "hip", "windows": [["s", hx, 2], ["n", dx, 2]],
		"door_x": dx, "leaf": "open", "leaf_side": -1 if hx > dx else 1})
	B.hearth(c, hx, z0 + 3, int(h["top"]))
	B.bed(c, bx, z0 + 4, "hide")
	B.table(c, hx + 2 if hx > dx else hx - 10, z1 - 12)               # by the wall: in a small room it stood in the doorway's line
	B.stool(c, hx - 2 if hx > dx else hx, z1 - 10)
	for y: int in [11, 15]:
		B.shelf(c, mini(dx, hx) + 2, maxi(dx, hx) - 8, y, z0 + 3, ["bone", "door", "cloth", "canvas", "plank"])
	if c.r01() < 0.6 and x0 > -48 and s > 0:
		B.annex(c, x0 - 15, z0 + 4, x0 - 1, z1 - c.rint(2, 12), c.rint(9, 13), -1, "plank" if walls != "stone" else "stone")
	elif c.r01() < 0.75 and x0 + w < 48:
		B.annex(c, x0 + w + 1, z0 + 4, x0 + w + 15, z1 - c.rint(2, 12), c.rint(9, 13), 1, "plank" if walls != "stone" else "stone")
	B.at(c, "enter", c.cx + dx, c.gy + 1, c.cz + z1 - 1)
	B.at(c, "stand:talk", c.cx + dx, c.gy, c.cz + z1 + 7)
	var gx := dx + (6 if hx > dx else -6)
	B.way_in(c, [Vector3i(dx, 0, z1 + 10), Vector3i(dx, 1, z1 - 1), Vector3i(dx + (2 if hx > dx else -2), 1, z1 - 14)])
	B.at(c, "act:gift", c.cx + gx, c.gy, c.cz + z1 + 7)
	B.at(c, "person:night", c.cx + hx, c.gy + 1, c.cz + z0 + 13)
	c.add_struct(c.cx + x0 - 2, c.cz + z0 - 2, c.cx + x0 + w + 2, c.cz + z1 + 2, c.gy, c.gy + int(h["top"]))
	if B.done(spec, "gift"):
		B.box(c, "straw", gx, 0, z1 + 1, gx + 3, 1, z1 + 3)      # on the doorstep
		B.box(c, "canvas", gx + 1, 2, z1 + 2, gx + 2, 2, z1 + 2)
	# The block and its stack stand off the way he comes: beyond the door, seen from the spot, or on the spot's far side.
	var side := c.rint(0, 8)
	_block(c, (mini(dx, 0) - 20 - side) if dx >= 0 else (maxi(dx, 0) + 20 + side), c.rint(8, 20), spec)
	# what he will not stop making, his goat, his garden: wherever there is room
	var q := Y.spot_for(c, spec, 17, 16)
	if q.x < 900:
		match c.rint(0, 2):
			0: _bottles(c, q.x, q.y)
			1: _stones(c, q.x, q.y)
			2: _birds(c, q.x, q.y)
	var g := Y.spot_for(c, spec, 14, 14)
	if g.x < 900:
		_goat(c, g.x, g.y)
	else:
		B.at(c, "beast:goat", c.cx + x0 + w / 2, c.gy, c.cz + 40)
	var gd := Y.spot_for(c, spec, 17, 17)
	if gd.x < 900 and c.r01() < 0.8:
		_garden(c, gd.x, gd.y)
	Y.about(c, spec, c.rint(1, 4), Y.HOMELY)


## The chopping block and what comes off it.
static func _block(c: PoiCanvas, bx: int, z: int, spec: Dictionary) -> void:
	B.lump(c, "bark", Vector3(bx, 1, z), Vector3(3, 3, 3), 0.1)
	B.rod(c, "timber", Vector3(bx, 4, z), Vector3(bx + 6, 9, z + 2))
	B.box(c, PoiCanvas.METAL, bx - 1, 4, z - 1, bx + 1, 6, z)
	for q in 9:
		var kx := bx - 9 + c.rint(0, 11)
		var kz := z + 4 + c.rint(0, 5)
		B.box(c, "plank", kx, 0, kz, kx + q % 2, 0, kz + (q + 1) % 2)
	if B.done(spec, "split"):
		for y2 in 4:
			for q3 in 6 - y2 % 2:
				B.box(c, "bark" if (q3 + y2) % 3 else "plank", bx - 6 + q3 * 2 + y2 % 2, y2, z - 10, bx - 6 + q3 * 2 + y2 % 2, y2, z - 5)
	B.at(c, "act:split", c.cx + bx, c.gy, c.cz + z + 12)
	c.hook("person:day", c.at_m(c.cx + bx - 7, c.gy, c.cz + z - 1), PI * 0.5)      # before the block, turned to it


static func _garden(c: PoiCanvas, x: int, z: int) -> void:
	for row in 4:
		B.box(c, "soil", x - 14, 0, z - 12 + row * 7, x + 14, 1, z - 9 + row * 7)
		for i in range(-13, 14, 4):
			if c.r01() < 0.8:
				B.lump(c, "crop" if row % 2 == 0 else "leaf", Vector3(x + i, 2, z - 10 + row * 7), Vector3(1.6, c.rrange(1.2, 3.0), 1.6), 0.2)
	for q in 9:
		B.box(c, "timber", x - 17 + q * 4, 0, z + 17, x - 17 + q * 4, 5, z + 17)
	B.rod(c, "timber", Vector3(x - 17, 4, z + 17), Vector3(x + 17, 4, z + 17))


static func _goat(c: PoiCanvas, x: int, z: int) -> void:
	for q: Array in [[-13, -13, 13, -13], [-13, -13, -13, 13], [13, -13, 13, 13], [-13, 13, 0, 13]]:
		for y: int in [3, 7]:
			B.rod(c, "timber", Vector3(x + q[0], y, z + q[1]), Vector3(x + q[2], y, z + q[3]))
		B.box(c, "timber", x + q[0], 0, z + q[1], x + q[0], 9, z + q[1])
		B.box(c, "timber", x + q[2], 0, z + q[3], x + q[2], 9, z + q[3])
	B.box(c, "straw", x - 11, 0, z - 11, x, 0, z - 4)
	B.at(c, "beast:goat", c.cx + x, c.gy, c.cz + z)


## A dead tree hung with bottles: they catch any light there is.
static func _bottles(c: PoiCanvas, x: int, z: int) -> void:
	B.limb(c, "deadwood", Vector3(x, -2, z), Vector3(x, 26, z), 3.0, 1.6)
	for a in 7:
		var ang := a * TAU / 7.0 + c.rrange(-0.2, 0.2)
		var from := Vector3(x, 14 + a * 2, z)
		var to := from + Vector3(cos(ang) * 14.0, 8.0, sin(ang) * 14.0)
		B.limb(c, "deadwood", from, to, 1.4, 0.7)
		for q in 2:
			var p := from.lerp(to, 0.6 + 0.35 * q)
			var ln := c.rint(2, 5)
			B.box(c, "rope", int(p.x), int(p.y) - ln, int(p.z), int(p.x), int(p.y), int(p.z))
			B.box(c, "water" if (a + q) % 3 else "crystal", int(p.x), int(p.y) - ln - 3, int(p.z), int(p.x) + 1, int(p.y) - ln - 1, int(p.z) + 1)
	B.at(c, "look:quirk", c.cx + x, c.gy, c.cz + z + 16)


## Flat stones, one a day, higher than he is.
static func _stones(c: PoiCanvas, x: int, z: int) -> void:
	for t: Array in [[0, 0, 30], [14, 6, 16], [-13, 8, 11]]:
		var y := 0
		var n := 0
		while y < int(t[2]):
			var r := lerpf(6.0, 2.0, float(y) / float(t[2])) + c.rrange(-0.6, 0.6)
			c.disc("rubble" if n % 3 else "stone", c.cx + x + int(t[0]), c.cz + z + int(t[1]), r, c.gy + y, c.gy + y + 1, 2)
			y += 2
			n += 1
	B.at(c, "look:quirk", c.cx + x, c.gy, c.cz + z + 20)


## Carved birds on poles, all looking at the road.
static func _birds(c: PoiCanvas, x: int, z: int) -> void:
	for q in 13:
		var px := x + c.rint(-14, 13)
		var pz := z + c.rint(-14, 13)
		var hv := c.rint(8, 24)
		B.box(c, "timber", px, 0, pz, px, hv, pz)
		var role: String = ["bone", "door", "dark", "canvas"][q % 4]
		B.box(c, role, px, hv + 1, pz - 2, px, hv + 2, pz + 1)
		B.box(c, role, px - 2, hv + 2, pz - 1, px + 2, hv + 2, pz)
		B.box(c, role, px, hv + 3, pz + 2, px, hv + 3, pz + 2)
		B.box(c, role, px, hv + 2, pz + 2, px, hv + 2, pz + 2)
	B.at(c, "look:quirk", c.cx + x, c.gy, c.cz + z + 20)
