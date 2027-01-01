extends RefCounted
## An iron cage at a crossroads: a tall post in a stepped stone foot, a braced arm, the cage on its chain (it swings), the
## finger-boards of the roads on the same post, a tin plate with the crime on it, and what people leave under it. Differs by
## one arm or two, the foot, the lean, whether the post is a tree with its bark on.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")
const Y := preload("res://world/pois/bodies/ct/ct_yard.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var laid := B.done(spec, "laid")
	B.shifted(c, c.rint(-20, 20), c.rint(-28, 2), func() -> void: _post(c, laid))
	# under it: what was thrown, a bowl, a posy; later candles
	var at := Y.spot_for(c, spec, 9, 9, -30)
	if at.x > 900:
		at = Vector2i(-34, 24)
	for q2 in 9:
		var px := at.x + c.rint(-9, 9)
		var pz := at.y + c.rint(-9, 9)
		B.box(c, "rubble", px, 0, pz, px + q2 % 2, 0, pz + q2 % 3 % 2)
	B.box(c, "accent", at.x - 4, 0, at.y + 5, at.x - 3, 1, at.y + 5)
	if c.gore == "full" and not laid:
		B.box(c, "bone", at.x + 2, 0, at.y - 6, at.x + 4, 0, at.y - 6)
	if laid:
		B.laid_out(c, at.x, 0, at.y)
	if not B.done(spec, "looted"):
		c.disc("door", c.cx + at.x + 4, c.cz + at.y + 6, 2.0, c.gy, c.gy, 1)
		B.box(c, PoiCanvas.BRIGHT, at.x + 4, 1, at.y + 6, at.x + 4, 1, at.y + 6)
	var a := Y.beside(spec, at, 8, 8, 3, 5)
	var b := Y.beside(spec, at, 8, 8, 3, -5)
	B.at(c, "act:take", c.cx + a.x, c.gy, c.cz + a.y)
	B.at(c, "act:lay", c.cx + b.x, c.gy, c.cz + b.y)
	B.at(c, "stand:listen", c.cx, c.gy, c.cz + 26)
	Y.about(c, spec, c.rint(1, 4), ["boulder", "cairn", "bench", "stones", "stump", "thorn", "crowpole", "trough", "hurdles", "pit"])


## What it hangs from: a post with an arm or two, a tree with its head off, a frame of three legs, a pier of stone with a crane.
static func _post(c: PoiCanvas, laid: bool) -> void:
	var form := c.rint(0, 4)
	var hv := c.rint(38, 54)
	var s := -1 if c.r01() < 0.5 else 1
	var arms: Array = [s, -s] if form == 1 else [s]
	var out := 16
	var wood := "bark" if form == 2 or c.r01() < 0.3 else "timber"
	match form:
		0, 1:
			for t in 3:
				B.stones(c, "stone", -10 + t * 3, t * 2, -10 + t * 3, 10 - t * 3, t * 2 + 1, 10 - t * 3)
			B.box(c, wood, -1, 0, -1, 1, hv, 1)
			B.box(c, PoiCanvas.METAL, -2, 7, -2, 2, 8, 2)
		2:
			B.limb(c, wood, Vector3(0, -2, 0), Vector3(-s * 2, hv, 0), 4.0, 2.2)
			for q in 5:
				var a := q * 1.3
				B.limb(c, wood, Vector3(-s, hv * (0.5 + q * 0.1), 0), Vector3(-s + cos(a) * 9.0, hv * (0.5 + q * 0.1) + 6, sin(a) * 9.0), 1.6, 0.8)
		3:
			hv = mini(hv, 44)
			out = 0
			for q2 in 3:
				B.rod(c, wood, Vector3(cos(q2 * TAU / 3.0 + 0.5) * 16.0, 0, sin(q2 * TAU / 3.0 + 0.5) * 16.0), Vector3(0, hv, 0), 3)
			B.box(c, PoiCanvas.METAL, -2, hv - 2, -2, 2, hv + 1, 2)
		4:
			B.stones(c, "stone", -6, 0, -6, 6, hv - 14, 6)
			B.box(c, "stone2", -7, hv - 13, -7, 7, hv - 12, 7)
			B.box(c, "timber", -1, hv - 12, -1, 1, hv, 1)
			out = 19
	for e: int in arms:
		if out > 0:
			B.box(c, wood, mini(0, e * (out + 2)), hv - 3, -1, maxi(0, e * (out + 2)), hv - 1, 0)
			B.rod(c, wood, Vector3(e, hv - 13, 0), Vector3(e * 11, hv - 4, 0), 2)
			B.box(c, PoiCanvas.METAL, e * out - 1, hv - 4, -1, e * out + 1, hv, 0)
		var m := B.mover(c, "cage_%d" % e, c.at_m(c.cx + e * out, c.gy + hv - 4, c.cz), Vector2(0.75, 0.75), 4.3, B.swing(c, 5.0))
		B.cage(m, B.hang_top(m) - c.rint(3, 9), laid or (arms.size() > 1 and e == -s))
	# the finger-boards, pointing where the roads go, and the plate with the crime on it
	if out > 0:
		for q3 in c.rint(1, 3):
			var y := 25 - q3 * 4
			match (q3 + int(c.seed_v)) % 3:
				0: B.box(c, "plank", 2, y, 0, 13, y + 2, 0)
				1: B.box(c, "plank", -13, y, 0, -2, y + 2, 0)
				2: B.box(c, "plank", 0, y, 2, 0, y + 2, 13)
		var f := 7 if form == 4 else (4 if form == 2 else 2)
		B.box(c, "canvas", -3, 13, f, 3, 17, f)
		B.box(c, "dark", -2, 15, f + 1, 2, 15, f + 1)
	if form == 3:                                                 # where a pin is pushed in (cloud Y): the nearest leg's foot, else before the post
		B.at(c, "post:foot", c.cx + roundi(cos(0.5) * 16.0), c.gy, c.cz + roundi(sin(0.5) * 16.0))
	else:
		B.at(c, "post:foot", c.cx, c.gy, c.cz)
	B.at(c, "ghost:night", c.cx - s * 18, c.gy, c.cz + 8)
	B.at(c, "bird:day", c.cx + s * 4, c.gy + hv, c.cz)


static func parts(spec: Dictionary) -> Array:
	return B.parts_of(draw, spec)


static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	B.part_of(draw, id, c, spec)
