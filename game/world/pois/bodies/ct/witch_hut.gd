extends RefCounted
## A crooked house in the deep wood: each course of its walls slips a little further the way the wind goes, on a foot of old
## roots; a roof too tall for it, a chimney that leans the other way, herbs and bone charms on strings (they move), a
## cauldron over the fire inside. What hangs and what is in the cauldron follow content.gore. Differs by lean, roof, yard.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")
const Y := preload("res://world/pois/bodies/ct/ct_yard.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	B.shifted(c, c.rint(-16, 16), c.rint(-14, 6), func() -> void: _house(c, spec))
	_ring_bed(c, spec)
	Y.about(c, spec, c.rint(3, 6), ["woodpile", "rack", "stump", "thorn", "boulder", "butt", "crowpole", "stones", "cairn", "shed", "privy", "pit", "hives"])


static func _house(c: PoiCanvas, spec: Dictionary) -> void:
	var lean := (-1.0 if c.r01() < 0.5 else 1.0) * c.rrange(0.16, 0.26)
	var x1 := c.rint(15, 23)
	var x0 := -x1
	var z0 := -c.rint(32, 42)
	var z1 := 0
	var hv := c.rint(20, 26)
	# roots under it, out into the yard
	for a in 11:
		var ang := a * TAU / 11.0 + c.rrange(-0.2, 0.2)
		if sin(ang) > 0.75:              # not across the door
			continue
		var from := Vector3(cos(ang) * 17.0, 4, z0 / 2 + sin(ang) * 14.0)
		B.limb(c, "bark", from, Vector3(cos(ang) * c.rrange(30, 40), -2, z0 / 2 + sin(ang) * c.rrange(27, 36)), 3.0, 1.0)
	stones_floor(c, x0, z0, x1, z1)
	for y in hv:
		var o := int(roundf(float(y) * lean))
		for r: Array in [[x0, z0, x1, z0 + 1], [x0, z1 - 1, x1, z1], [x0, z0, x0 + 1, z1], [x1 - 1, z0, x1, z1]]:
			B.box(c, "wall" if y > 2 else "stone", o + r[0], y, r[1], o + r[2], y, r[3])
		for q: Array in [[x0, z0], [x1 - 1, z0], [x0, z1 - 1], [x1 - 1, z1 - 1], [-7, z1 - 1], [6, z1 - 1], [-7, z0], [6, z0]]:
			B.box(c, "timber", o + q[0], y, q[1], o + q[0] + 1, y, q[1] + 1)
	for y2: int in [9, hv - 1]:
		var o2 := int(roundf(float(y2) * lean))
		B.box(c, "timber", o2 + x0, y2, z0, o2 + x1, y2, z0)
		B.box(c, "timber", o2 + x0, y2, z1, o2 + x1, y2, z1)
	for y3 in range(1, 18):              # the door leans with the house
		var o3 := int(roundf(float(y3) * lean))
		B.cut(c, o3 - 5, y3, z1 - 1, o3 + 5, y3, z1)
		B.box(c, "timber", o3 - 6, y3, z1, o3 - 6, y3, z1 + 1)
		B.box(c, "timber", o3 + 6, y3, z1, o3 + 6, y3, z1 + 1)
	B.box(c, "door", -5, 1, z1 - 12, -5, 16, z1 - 3)
	var ow := int(roundf(10.0 * lean))
	for wx: int in [-x1 + 5, x1 - 7]:            # two eyes for windows
		B.cut(c, ow + wx - 1, 9, z1 - 1, ow + wx + 2, 13, z1)
		B.pane(c, ow + wx - 1, 9, z1 - 1, ow + wx + 2, 13, z1 - 1)
		B.box(c, "timber", ow + wx - 2, 8, z1, ow + wx + 3, 8, z1 + 1)
	if c.r01() < 0.55:                   # a turret grown out of its side
		_turret(c, (x1 + 5) * (1 if lean < 0.0 else -1), z0 + c.rint(6, 20), c.rint(30, 44), lean)
	_roof(c, x0, z0, x1, z1, hv, lean)
	_inside(c, x0, z0, spec)
	_charms(c)
	B.way_in(c, [Vector3i(0, 0, 10), Vector3i(0, 1, -1), Vector3i(1, 1, -13)])
	B.at(c, "enter", c.cx, c.gy + 1, c.cz - 1)
	B.at(c, "stand:talk", c.cx, c.gy, c.cz + 9)
	B.at(c, "person:night", c.cx + 1, c.gy + 1, c.cz - 15)
	c.add_struct(c.cx + x0 - 6, c.cz + z0 - 4, c.cx + x1 + 6, c.cz + z1 + 4, c.gy, c.gy + hv + 40, 0.8)


static func _turret(c: PoiCanvas, x: int, z: int, hv: int, lean: float) -> void:
	for y in range(0, hv, 2):
		c.ring("wall" if y > 6 else "stone", c.cx + x - int(y * lean * 0.7), c.cz + z, 7.0 + (1.5 if y > hv - 12 else 0.0), 5.0, c.gy + y, c.gy + y + 1)
	c.cone("roof", c.cx + x - int(hv * lean * 0.7), c.cz + z, c.gy + hv, c.rint(16, 24), 11.0, 0.8)
	B.box(c, "lamp", x - int(hv * lean * 0.7) - 1, hv - 8, z + 8, x - int(hv * lean * 0.7) + 1, hv - 5, z + 8)


static func stones_floor(c: PoiCanvas, x0: int, z0: int, x1: int, z1: int) -> void:
	B.stones(c, "stone", x0 - 1, 0, z0 - 1, x1 + 1, 0, z1 + 1)
	B.box(c, "plank", x0 + 2, 0, z0 + 2, x1 - 2, 0, z1 - 2)


## A steep roof that bends over at its tip.
static func _roof(c: PoiCanvas, x0: int, z0: int, x1: int, z1: int, y: int, lean: float) -> void:
	var n := c.rint(34, 42)
	var mz := (z0 + z1) / 2
	for t in n:
		var f := float(t) / float(n)
		var hx := lerpf(float(x1 - x0) * 0.5 + 4.0, 1.0, pow(f, 0.75))
		var hz := lerpf(float(z1 - z0) * 0.5 + 4.0, 1.0, pow(f, 0.75))
		var o := int(roundf(float(y + t) * lean + signf(lean) * 14.0 * f * f))
		B.box(c, "roof", o - int(hx), y + t, mz - int(hz), o + int(hx), y + t, mz + int(hz))
		if hx > 6.0 and hz > 6.0 and t < n - 4:
			B.cut(c, o - int(hx) + 3, y + t, mz - int(hz) + 3, o + int(hx) - 3, y + t, mz + int(hz) - 3)
	var top := int(roundf(float(y + n) * lean + signf(lean) * 13.0))
	B.box(c, "bone", top, y + n - 1, mz, top, y + n + 3, mz)
	B.box(c, "bone", top - 2, y + n + 3, mz, top + 2, y + n + 3, mz)
	# the chimney, leaning the other way
	for t2 in 26:
		var o2 := int(roundf(float(y) * lean - float(t2) * lean * 0.8))
		var side := x0 - 3 if lean > 0.0 else x1 - 1
		B.box(c, "stone", side + o2, y - 6 + t2, mz - 8, side + o2 + 4, y - 6 + t2, mz - 4)


static func _inside(c: PoiCanvas, x0: int, z0: int, spec: Dictionary) -> void:
	# the fire in the middle of the back wall, the cauldron over it
	var x := -4
	var z := z0 + 8
	B.stones(c, "stone", x - 5, 1, z - 5, x + 5, 1, z + 4)
	B.box(c, PoiCanvas.METAL, x - 5, 1, z, x - 5, 13, z)
	B.box(c, PoiCanvas.METAL, x + 5, 1, z, x + 5, 13, z)
	B.box(c, PoiCanvas.METAL, x - 5, 13, z, x + 5, 13, z)
	B.box(c, PoiCanvas.METAL, x, 10, z, x, 12, z)
	c.disc(PoiCanvas.METAL, c.cx + x, c.cz + z, 3.6, c.gy + 5, c.gy + 9, 1)
	c.disc("glow" if B.lived_in(c) else "dark", c.cx + x, c.cz + z, 2.6, c.gy + 9, c.gy + 9, 1)
	if B.lived_in(c):
		B.box(c, "ember", x - 2, 2, z - 1, x + 2, 2, z + 1)
		c.flame(c.at_m(c.cx + x, c.gy + 3, c.cz + z), 0.5)
		B.lit(c, c.at_m(c.cx + x, c.gy + 13, c.cz + z + 4), "fen5", 1.2, 6.5)
	if c.gore == "full":
		B.box(c, "bone", x - 1, 10, z + 2, x, 11, z + 2)
	B.bed(c, 9, z0 + 4, "dark")
	B.table(c, 8, z0 + 23, 8, 6)
	B.shelf(c, x0 + 3, x0 + 3 + 9, 12, z0 + 2, ["crystal", "leaf", "door", "bone" if c.gore != "off" else "straw"])
	for q in 5:                          # bunches of herbs from the beams
		var hx := -13 + q * 6
		B.box(c, "timber", hx, 19, z0 + 14, hx, 21, z0 + 14)
		B.box(c, "leaf" if q % 2 else "accent", hx - 1, 16, z0 + 13, hx + 1, 18, z0 + 15)
	B.box(c, "timber", x0 + 2, 21, z0 + 14, 18, 21, z0 + 14)
	B.at(c, "act:gift", c.cx + 9, c.gy, c.cz + 9)
	if B.done(spec, "gift"):               # on the doorstep
		B.box(c, "straw", 9, 0, 3, 12, 1, 5)
		B.box(c, "canvas", 10, 2, 4, 11, 2, 4)
	if B.done(spec, "gift"):
		B.box(c, "straw", 10, 7, z0 + 25, 12, 8, z0 + 26)


static func _charms(c: PoiCanvas) -> void:
	# charms on poles either side of the way in; the strings move
	for s: int in [-1, 1]:
		var px := s * c.rint(17, 21)
		var pz := c.rint(18, 26)
		B.limb(c, "deadwood", Vector3(px, -2, pz), Vector3(px - s * 3, 24, pz), 1.6, 1.0)
		B.limb(c, "deadwood", Vector3(px - s * 3, 22, pz), Vector3(px - s * 11, 24, pz), 1.1, 0.7)
		var m := B.mover(c, "charm_%d" % s, c.at_m(c.cx + px - s * 9, c.gy + 23, c.cz + pz), Vector2(0.5, 0.5), 1.6, B.swing(c, 11.0))
		var t := B.hang_top(m)
		m.fill("rope", m.cx, t - 9, m.cz, m.cx, t, m.cz)
		var role := "bone" if c.gore != "off" else "straw"
		m.fill(role, m.cx - 2, t - 4, m.cz, m.cx + 2, t - 4, m.cz)
		m.fill(role, m.cx - 1, t - 7, m.cz, m.cx + 1, t - 6, m.cz)
		m.fill("feather", m.cx, t - 11, m.cz, m.cx, t - 10, m.cz)


## Her garden: nightshade in rings.
static func _ring_bed(c: PoiCanvas, spec: Dictionary) -> void:
	var at := Y.spot_for(c, spec, 14, 14, -20)
	if at.x > 900:
		at = Vector2i(-46, 46)
	var x := at.x
	var z := at.y
	c.ring("rubble", c.cx + x, c.cz + z, 12.0, 10.5, c.gy, c.gy + 1)
	c.disc("soil", c.cx + x, c.cz + z, 10.0, c.gy, c.gy, 1)
	for q in 12:
		if B.done(spec, "pick") and q % 2 == 0:
			continue
		var a := q * 2.4
		B.lump(c, "leaf" if q % 3 else "accent", Vector3(x + cos(a) * (2.0 + q * 0.6), 2, z + sin(a) * (2.0 + q * 0.6)), Vector3(1.5, c.rrange(1.5, 4.0), 1.5), 0.2)
	var to := Y.beside(spec, at, 12, 12)
	B.at(c, "act:pick", c.cx + to.x, c.gy, c.cz + to.y)
	var by := Y.beside(spec, at, 12, 12, 5, 9)
	B.at(c, "person:day", c.cx + by.x, c.gy, c.cz + by.y)


static func parts(spec: Dictionary) -> Array:
	return B.parts_of(draw, spec)


static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	B.part_of(draw, id, c, spec)
