extends RefCounted
## A house in the stem of a giant mushroom: a round door, a room with a curved bench and a stove, a ladder of shelf fungus
## up the outside, gills that glow under a cap wide enough to keep the rain off the yard; its smaller kin about it, some lit
## from within. Differs by the cap's shape (dome, bell or plate), its colour, its lean and how many stand round it.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")
const Y := preload("res://world/pois/bodies/ct/ct_yard.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var hv := c.rint(36, 62)
	var shape: String = ["dome", "bell", "plate"][c.rint(0, 2)]
	var cap := _hue(c, ["cloth", "accent", "hide"][c.rint(0, 2)])
	var rr := c.rint(30, 50)
	var z := c.rint(-28, -14)
	var ci := c.cx
	var ck := c.cz + z
	# the stem, wide at the foot, hollow to twice a man's height
	for y in range(0, hv, 3):
		var f := float(y) / float(hv)
		var r := 23.0 - 9.0 * sin(clampf(f, 0.0, 1.0) * PI * 0.62) + 2.0 * maxf(0.0, 0.12 - f) * 20.0
		c.ring("canvas", ci, ck, r, 14.5 if y < 24 else 0.0, c.gy + y, c.gy + mini(y + 2, hv - 1))
		if y % 12 == 3 and y > 24:
			c.ring("bone", ci, ck, r + 0.8, r - 1.0, c.gy + y, c.gy + y)
	c.disc("plank", ci, ck, 14.5, c.gy, c.gy, 1)
	c.ring("bone", ci, ck, 21.0, 14.0, c.gy + 24, c.gy + 25)
	# the door: round-headed, a step, a lantern
	B.cut(c, -5, 1, z + 10, 5, 13, z + 32)
	B.cut(c, -4, 14, z + 10, 4, 15, z + 32)
	B.cut(c, -3, 16, z + 10, 3, 17, z + 32)
	B.box(c, "plank", -5, 0, z + 12, 5, 0, z + 30)
	B.box(c, "door", -6, 1, z + 24, -6, 14, z + 33)
	for wx: int in [-1, 1]:              # two round windows
		var a := PI * 0.5 + wx * 1.15
		for d in range(12, 24):
			var p := Vector2(cos(a), sin(a)) * d
			c.clear(ci + int(p.x) - 1, c.gy + 9, ck + int(p.y) - 1, ci + int(p.x) + 1, c.gy + 13, ck + int(p.y) + 1)
		var g := Vector2(cos(a), sin(a)) * 16.0
		c.pane(ci + int(g.x) - 1, c.gy + 9, ck + int(g.y) - 1, ci + int(g.x) + 1, c.gy + 13, ck + int(g.y) + 1)
	_cap(c, ci, ck, hv, rr, shape, cap)
	_room(c, z, spec)
	# shelf fungus up the stem, a rope beside it
	for q in 6:
		var a2 := 0.15 + q * 0.32
		var y2 := 4 + q * 6
		B.lump(c, "hide" if q % 2 else "bone", Vector3(cos(a2) * 21.0, y2, z - sin(a2) * 21.0), Vector3(5, 1.6, 5), 0.12)
	B.way_in(c, [Vector3i(0, 0, 22), Vector3i(0, 1, z + 26), Vector3i(0, 1, z + 6)])
	B.at(c, "enter", c.cx, c.gy + 1, c.cz + z + 23)
	B.at(c, "stand:talk", c.cx, c.gy, c.cz + 22)
	B.at(c, "act:gift", c.cx + 8, c.gy, c.cz + z + 37)
	if B.done(spec, "gift"):               # on the doorstep
		B.box(c, "straw", 7, 0, z + 28, 10, 1, z + 30)
		B.box(c, "canvas", 8, 2, z + 29, 9, 2, z + 29)
	B.at(c, "person:night", c.cx + 3, c.gy + 1, c.cz + z)
	# baskets of caps, where there is room
	var k := Y.spot_for(c, spec, 13, 6, 0)
	if k.x > 900:
		k = Vector2i(-40, 50)
	for q3 in 3 + (2 if B.done(spec, "caps") else 0):
		var kx := k.x - 8 + q3 % 3 * 8
		var ky := 5 if q3 > 2 else 0
		c.disc("straw", c.cx + kx, c.cz + k.y, 3.0, c.gy + ky, c.gy + ky + 2, 1)
		c.disc("bone" if q3 % 2 else cap, c.cx + kx, c.cz + k.y, 2.2, c.gy + ky + 3, c.gy + ky + 4, 1)
	var to := Y.beside(spec, k, 12, 4)
	B.at(c, "act:caps", c.cx + to.x, c.gy, c.cz + to.y)
	var by := Y.beside(spec, k, 12, 4, 7, 9)
	B.at(c, "person:day", c.cx + by.x, c.gy, c.cz + by.y)
	# its kin: a few great ones or many small
	var great := c.r01() < 0.4
	for q2 in (c.rint(2, 4) if great else c.rint(5, 10)):
		var hh := c.rint(22, 40) if great else c.rint(7, 20)
		var at := Y.spot_for(c, spec, maxi(int(hh * 0.3), 4), maxi(int(hh * 0.3), 4))
		if at.x < 900:
			small(c, at.x, at.y, hh, q2 % 2 == 0, cap)
	Y.about(c, spec, c.rint(1, 3), ["bench", "woodpile", "rack", "stump", "boulder", "butt", "line", "thorn", "stones"])


## One colour for all the caps here, in three shades: a cloth's own are red and blue at once.
static func _hue(c: PoiCanvas, of: String) -> String:
	var ids := c.ids(of)
	var col := c.pal.color_of(ids[mini(int(c.h(3, 5, 7) * float(ids.size())), ids.size() - 1)])
	c.pal.register_group(&"cap_here", [col.to_html(false), col.darkened(0.10).to_html(false), col.lightened(0.07).to_html(false)], 0.0, false)
	c.roles["cap"] = &"cap_here"
	c.pal.apply_to(c.vol)
	return "cap"


static func _cap(c: PoiCanvas, ci: int, ck: int, hv: int, r: int, shape: String, cap: String) -> void:
	var th := {"dome": 24, "bell": 34, "plate": 13}[shape] as int
	for t in range(0, th, 2):
		var f := float(t) / float(th)
		var rad := float(r)
		match shape:
			"dome": rad = r * sqrt(maxf(0.0, 1.0 - f * f))
			"bell": rad = r * (1.0 - pow(f, 0.8)) * (1.0 + 0.35 * sin(f * PI)) + 1.0
			"plate": rad = r * (0.94 + 0.14 * f) if t < 7 else r * (1.05 - (f - 0.5) * 1.1)
		c.disc(cap, ci, ck, rad, c.gy + hv + t, c.gy + hv + t + 1, 2)
	# gills: ribs of pale stuff under the cap, lit between
	for a in 14:
		var ang := a * TAU / 14.0
		for d in range(12, r - 3):
			var i := ci + int(roundf(cos(ang) * d))
			var k := ck + int(roundf(sin(ang) * d))
			c.fill("bone" if a % 5 else "glow", i, c.gy + hv - 3 + int(2.0 * d / r), k, i, c.gy + hv + 2, k)
	B.lit(c, c.at_m(ci, c.gy + hv - 5, ck + 26), "fen", 1.3, 11.0)
	# spots
	for q in 26:
		var a2 := q * 2.399
		var d2 := sqrt(q / 26.0) * r * 0.92
		var i2 := ci + int(cos(a2) * d2)
		var k2 := ck + int(sin(a2) * d2)
		var y := c.vol.get_column_top(i2, k2)
		if y > c.gy + hv:
			c.disc("bone", i2, k2, c.rrange(1.5, 4.0), y, y + 1, 2)


static func _room(c: PoiCanvas, z: int, spec: Dictionary) -> void:
	for a in 40:                          # a bench round half the wall
		var ang := PI + a * PI * 0.5 / 40.0
		B.box(c, "plank", int(cos(ang) * 12.0), 1, z + int(sin(ang) * 12.0), int(cos(ang) * 12.0) + 1, 4, z + int(sin(ang) * 12.0) + 1)
	B.box(c, PoiCanvas.METAL, 6, 1, z - 9, 10, 7, z - 5)
	if B.lived_in(c):
		B.box(c, "ember", 7, 3, z - 4, 9, 4, z - 4)
		B.lit(c, c.at_m(c.cx + 3, c.gy + 12, c.cz + z), "fen2", 1.1, 5.0)
	c.disc("bone", c.cx - 5, c.cz + z + 3, 1.4, c.gy + 1, c.gy + 5, 1)      # a table that grew there
	c.disc("door", c.cx - 5, c.cz + z + 3, 4.0, c.gy + 6, c.gy + 7, 1)
	for q in 5:
		B.box(c, "glow", -9 + q * 5, 22, z - 6 + q % 3 * 4, -9 + q * 5, 23, z - 6 + q % 3 * 4)
	if B.done(spec, "gift"):
		B.box(c, "straw", -6, 8, z + 2, -4, 8, z + 4)


static func small(c: PoiCanvas, x: int, z: int, hv: int, lit: bool, cap: String) -> void:
	var r := hv * 0.55
	B.limb(c, "canvas", Vector3(x, -2, z), Vector3(x + c.rint(-2, 2), hv + 3, z), maxf(2.0, hv * 0.12), maxf(1.8, hv * 0.09))
	for t in range(0, int(r * 0.7) + 1, 2):
		c.disc(cap, c.cx + x, c.cz + z, r * sqrt(maxf(0.0, 1.0 - pow(t / (r * 0.75), 2.0))), c.gy + hv + t, c.gy + hv + t + 1, 2)
	c.disc("glow" if lit else "bone", c.cx + x, c.cz + z, r * 0.75, c.gy + hv - 1, c.gy + hv - 1, 1)
	if lit and hv > 14:
		B.lit(c, c.at_m(c.cx + x, c.gy + hv - 3, c.cz + z), "fen3", 0.7, 5.0)
	c.take(x / B.INV, z / B.INV, 1.0, 1.0)
