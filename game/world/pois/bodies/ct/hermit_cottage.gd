extends RefCounted
## A hermit's one-room cottage and the one thing he will not stop making: bottles hung in a tree, a tower of flat stones, or
## a hundred carved birds on poles. A goat's pen, a garden bed, a chopping block; a room with a hearth, a bed, a table for
## one, and shelves for company. Differs by quirk, by the walls of its land, by side.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var s := -1 if c.r01() < 0.5 else 1
	var x0 := -s * 14 - 21
	var w := c.rint(38, 44)
	var walls: String = ["stone", "log", "wall"][c.rint(0, 2)]
	var h := B.house(c, x0, -46, x0 + w, -12, 20, {"walls": walls, "roof": "gable", "windows": [["s", x0 + w - 8, 2], ["w" if s > 0 else "e", -30, 2]],
		"door_x": x0 + 15, "leaf": "open"})
	B.hearth(c, x0 + w - 12, -43, int(h["top"]))
	B.bed(c, x0 + 4, -42, "hide")
	B.table(c, x0 + w - 13, -24)
	B.stool(c, x0 + w - 17, -22)
	for y: int in [11, 15]:
		B.shelf(c, x0 + 13, x0 + w - 21, y, -43, ["bone", "door", "cloth", "canvas", "plank"])
	B.at(c, "enter", c.cx + x0 + 15, c.gy + 1, c.cz - 13)
	B.at(c, "stand:talk", c.cx + x0 + 15, c.gy, c.cz - 5)
	B.way_in(c, [Vector3i(x0 + 15, 0, -2), Vector3i(x0 + 15, 1, -13), Vector3i(x0 + 17, 1, -26)])
	B.at(c, "act:gift", c.cx + x0 + 21, c.gy, c.cz - 5)
	B.at(c, "person:night", c.cx + x0 + w - 12, c.gy + 1, c.cz - 33)
	c.add_struct(c.cx + x0 - 2, c.cz - 48, c.cx + x0 + w + 2, c.cz - 10, c.gy, c.gy + int(h["top"]))
	# the chopping block, kindling
	var bx := x0 + w + 2 if s > 0 else x0 - 4
	bx = clampi(bx, -48, 48)
	B.lump(c, "bark", Vector3(bx, 1, 6), Vector3(3, 3, 3), 0.1)
	B.rod(c, "timber", Vector3(bx, 4, 6), Vector3(bx + 6, 9, 8))
	B.box(c, PoiCanvas.METAL, bx - 1, 4, 5, bx + 1, 6, 6)
	for q in 9:
		B.box(c, "plank", bx - 9 + c.rint(0, 5), 0, 9 + c.rint(0, 6), bx - 8 + c.rint(0, 6), 0, 10 + c.rint(0, 6))
	if B.done(spec, "split"):
		for y2 in 4:
			for q3 in 6 - y2 % 2:
				B.box(c, "bark" if (q3 + y2) % 3 else "plank", bx - 6 + q3 * 2 + y2 % 2, y2, -7, bx - 6 + q3 * 2 + y2 % 2, y2, -1)
	B.at(c, "act:split", c.cx + bx, c.gy, c.cz + 17)
	B.at(c, "person:day", c.cx + bx - 9, c.gy, c.cz + 3)
	_garden(c, s * 34, 34)
	_goat(c, -s * 38, 32)
	match c.rint(0, 2):
		0: _bottles(c, s * 38, -30)
		1: _stones(c, s * 38, -30)
		2: _birds(c, s * 38, -28)
	if B.done(spec, "gift"):
		B.box(c, "straw", x0 + 22, 0, -11, x0 + 25, 1, -9)      # on the doorstep
		B.box(c, "canvas", x0 + 23, 2, -10, x0 + 24, 2, -10)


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
