extends RefCounted
## One huge dead tree with ropes on it: a hollow bole on spread roots, boughs worn smooth where the ropes ran, frayed ends
## that move, names cut into the bark as high as a man can reach, and a hollow at the foot where things are left. Who hangs
## there follows content.gore, until its moment has begun (PlaceMoment): then the ropes are empty. Differs in every bough: the tree is grown from the seed.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")
const Y := preload("res://world/pois/bodies/ct/ct_yard.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var laid := B.done(spec, "laid")
	var empty := laid or B.done(spec, "mo_here")      # its moment: there only a shadow is ever seen, whatever the measure of blood
	var lean := Vector3(c.rrange(-8, 8), 0, c.rrange(-6, 2))
	var fork := Vector3(0, c.rrange(34, 44), 0) + lean
	B.limb(c, "deadwood", Vector3(0, -3, 0), fork * 0.5, 10.0, 7.5)
	B.limb(c, "deadwood", fork * 0.5, fork, 7.5, 6.0)
	for r in 9:                           # roots
		var a := r * TAU / 9.0 + c.rrange(-0.2, 0.2)
		var knee := Vector3(cos(a) * 14.0, 3, sin(a) * 14.0)
		B.limb(c, "deadwood", Vector3(cos(a) * 5.0, 8, sin(a) * 5.0), knee, 4.0, 2.6)
		B.limb(c, "deadwood", knee, Vector3(cos(a + 0.2) * c.rrange(24, 34), -3, sin(a + 0.2) * c.rrange(24, 34)), 2.6, 1.2)
	# boughs: three that carry, the rest reach for the sky
	var hang: Array = []
	var n := c.rint(6, 8)
	for q in n:
		var a2 := q * TAU / n + c.rrange(-0.25, 0.25)
		var low := q % 2 == 0
		var ln := c.rrange(34, 46) if low else c.rrange(24, 36)
		var from := fork - Vector3(0, 8 if low else 0, 0)
		var mid := from + Vector3(cos(a2) * ln * 0.55, 10 if low else 20, sin(a2) * ln * 0.55)
		var tip := from + Vector3(cos(a2) * ln, 11 if low else 42, sin(a2) * ln)
		B.limb(c, "deadwood", from, mid, 4.0, 2.6)
		B.limb(c, "deadwood", mid, tip, 2.6, 1.2)
		if low:
			hang.append(mid.lerp(tip, 0.45))
		for t in 4:
			var b := mid.lerp(tip, 0.2 + t * 0.25)
			var a3 := a2 + (0.8 if t % 2 else -0.8)
			var up := b + Vector3(cos(a3) * ln * 0.25, c.rrange(4, 12), sin(a3) * ln * 0.25)
			B.limb(c, "deadwood", b, up, 1.4, 0.8)
			B.limb(c, "deadwood", up, up + Vector3(cos(a3 + 0.5) * 6.0, 5, sin(a3 + 0.5) * 6.0), 0.9, 0.6)
	for h in hang.size():
		var p: Vector3 = hang[h]
		var y := int(p.y) - 1
		var who := c.gore == "full" and h < 3 or c.gore == "low" and h == 0
		var ht := clampf((y - 14) / 8.0, 2.4, 4.4)
		var m := B.mover(c, "rope_%d" % h, c.at_m(c.cx + int(p.x), c.gy + y, c.cz + int(p.z)), Vector2(0.7, 0.7), ht, B.swing(c, 5.0 if who and not empty else 10.0))
		if who and not empty:
			B.hanged(m, B.hang_top(m) - maxi(1, int(ht * 8.0) - 20))
		else:
			m.fill("rope", m.cx, B.hang_top(m) - (5 if laid else c.rint(9, int(ht * 8.0) - 3)), m.cz, m.cx, B.hang_top(m), m.cz)
	# the hollow, with what was left in it; names in the bark
	B.cut(c, -4, 1, 5, 4, 9, 13)
	B.box(c, "dark", -4, 1, 4, 4, 9, 4)
	if not B.done(spec, "looted"):
		B.box(c, "door", -2, 1, 8, 1, 2, 10)
		B.box(c, PoiCanvas.BRIGHT, 2, 1, 9, 2, 1, 9)
	for q2 in 14:
		var ny := 11 + (q2 % 5) * 2
		var nx := -6 + (q2 * 5) % 12
		for z in range(16, 2, -1):
			if c.vol.get_voxel(c.cx + nx, c.gy + ny, c.cz + z) != 0:
				B.box(c, "bark", nx, ny, z, nx + 1, ny, z)
				break
	if c.gore == "full" and not empty:
		B.box(c, "bone", 14, 0, 12, 18, 0, 12)
		B.box(c, "bone", 12, 0, 15, 13, 1, 16)
	B.box(c, "accent", 9, 0, 20, 10, 1, 21)
	if laid:
		B.laid_out(c, 0, 0, 34)
	B.at(c, "act:take", c.cx, c.gy, c.cz + 20)
	B.at(c, "stand:listen", c.cx + 14, c.gy, c.cz + 38)
	B.at(c, "act:lay", c.cx - 10, c.gy, c.cz + 40)
	B.at(c, "ghost:night", c.cx - 26, c.gy, c.cz + 22)
	B.at(c, "bird:day", c.cx + int(hang[0].x), c.gy + int(hang[0].y) + 3, c.cz + int(hang[0].z))


static func parts(spec: Dictionary) -> Array:
	return B.parts_of(draw, spec)


static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	B.part_of(draw, id, c, spec)
