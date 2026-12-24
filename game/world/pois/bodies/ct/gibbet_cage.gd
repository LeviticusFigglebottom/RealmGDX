extends RefCounted
## An iron cage at a crossroads: a tall post in a stepped stone foot, a braced arm, the cage on its chain (it swings), the
## finger-boards of the roads on the same post, a tin plate with the crime on it, and what people leave under it. Differs by
## one arm or two, the foot, the lean, whether the post is a tree with its bark on.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var laid := B.done(spec, "laid")
	var two := c.r01() < 0.4
	var wood := "bark" if c.r01() < 0.4 else "timber"
	var hv := c.rint(44, 50)
	for t in 3:
		B.stones(c, "stone", -10 + t * 3, t * 2, -10 + t * 3, 10 - t * 3, t * 2 + 1, 10 - t * 3)
	B.box(c, wood, -1, 0, -1, 1, hv, 1)
	B.box(c, PoiCanvas.METAL, -2, 7, -2, 2, 8, 2)
	for s: int in ([1, -1] if two else [1]):
		B.box(c, wood, mini(0, s * 18), hv - 3, -1, maxi(0, s * 18), hv - 1, 0)
		B.rod(c, wood, Vector3(s * 1, hv - 15, 0), Vector3(s * 11, hv - 4, 0), 2)
		B.box(c, PoiCanvas.METAL, s * 15, hv - 4, -1, s * 17, hv, 0)
		var m := B.mover(c, "cage_%d" % s, c.at_m(c.cx + s * 16, c.gy + hv - 4, c.cz), Vector2(0.75, 0.75), 4.3, B.swing(c, 5.0))
		B.cage(m, B.hang_top(m) - 7, laid or (two and s < 0))
	# the finger-boards, pointing where the roads go
	for q in 3:
		var y := 25 - q * 4
		match (q + int(c.seed_v)) % 3:
			0: B.box(c, "plank", 2, y, 0, 13, y + 2, 0)
			1: B.box(c, "plank", -13, y, 0, -2, y + 2, 0)
			2: B.box(c, "plank", 0, y, 2, 0, y + 2, 13)
	B.box(c, "canvas", -3, 13, 2, 3, 17, 2)      # the plate
	B.box(c, "dark", -2, 15, 3, 2, 15, 3)
	# under it: stones thrown, a posy, a bowl; later candles
	for q2 in 9:
		var px := 11 + c.rint(0, 15)
		var pz := c.rint(-12, 12)
		B.box(c, "rubble", px, 0, pz, px + q2 % 2, 0, pz + q2 % 3 % 2)
	B.box(c, "accent", 14, 0, 6, 15, 1, 6)
	if c.gore == "full" and not laid:
		B.box(c, "bone", 17, 0, -3, 19, 0, -3)
	if laid:
		B.laid_out(c, 18, 0, 0)
	if not B.done(spec, "looted"):
		c.disc("door", c.cx + 20, c.cz + 10, 2.0, c.gy, c.gy, 1)
		B.box(c, PoiCanvas.BRIGHT, 20, 1, 10, 20, 1, 10)
	B.at(c, "act:take", c.cx + 20, c.gy, c.cz + 18)
	B.at(c, "stand:listen", c.cx + 6, c.gy, c.cz + 26)
	B.at(c, "act:lay", c.cx + 28, c.gy, c.cz + 6)
	B.at(c, "ghost:night", c.cx - 18, c.gy, c.cz + 8)
	B.at(c, "bird:day", c.cx + 4, c.gy + hv, c.cz)


static func parts(spec: Dictionary) -> Array:
	return B.parts_of(draw, spec)


static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	B.part_of(draw, id, c, spec)
