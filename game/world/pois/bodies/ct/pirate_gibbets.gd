extends RefCounted
## Chains at the tide line: three to five posts driven where the water comes and goes, leaning, black and weeded to the
## height of the spring tide, each with its arm and its iron; a board that faces the sea, not the land. What is in the irons
## follows content.gore. Its front (+Z) is the water. Differs by the count, the lean, hoops or cages, the drift about them.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")
const Y := preload("res://world/pois/bodies/ct/ct_yard.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var laid := B.done(spec, "laid")
	var n := c.rint(3, 5)
	for q in n:
		var x := int(lerpf(-62.0, 58.0, float(q) / float(n - 1))) + c.rint(-4, 4)
		var z := c.rint(2, 16)
		var hv := c.rint(36, 48)
		var tilt := Vector3(c.rrange(-4, 4), hv, c.rrange(-2, 5))
		var top := Vector3(x, 0, z) + tilt
		B.limb(c, "timber", Vector3(x, -6, z), top, 2.0, 1.6)
		B.limb(c, "moss", Vector3(x, -2, z), Vector3(x, 0, z) + tilt * 0.24, 2.5, 2.3)       # weed to the tide's mark
		for b in 5:
			B.box(c, "bone", x - 2 + c.rint(0, 4), 2 + b * 2, z + 2, x - 2 + c.rint(0, 4), 2 + b * 2, z + 2)
		var s := 1 if c.r01() < 0.5 else -1
		var arm := top + Vector3(s * 13, 0, 0)
		B.rod(c, "timber", top + Vector3(-s, -2, 0), arm + Vector3(0, -2, 0), 2)
		B.rod(c, "timber", top - Vector3(0, 11, 0), top + Vector3(s * 8, -2, 0), 2)
		var m := B.mover(c, "irons_%d" % q, c.at_m(c.cx + int(arm.x) - s, c.gy + hv - 2, c.cz + int(top.z)), Vector2(0.75, 0.75), 3.6, B.swing(c, 7.0))
		var t := B.hang_top(m)
		if q % 2 == 0:
			B.cage(m, t - 5, laid)
		else:
			_hoops(m, t, laid)
	# the board to the sea
	for px: int in [-8, 8]:
		B.box(c, "timber", px, 0, -14, px, 20, -14)
	B.box(c, "plank", -13, 12, -13, 13, 21, -13)
	B.box(c, "bone", -2, 15, -12, 2, 19, -12)
	B.box(c, "dark", -1, 17, -12, -1, 17, -12)
	B.box(c, "dark", 1, 17, -12, 1, 17, -12)
	B.rod(c, "bone", Vector3(-6, 13, -12), Vector3(6, 16, -12))
	B.rod(c, "bone", Vector3(-6, 16, -12), Vector3(6, 13, -12))
	# drift, a broken cask, net and weed
	for q2 in 6:
		var dx := c.rint(30, 62) * (-1 if q2 % 2 else 1) - 8
		var dz := c.rint(22, 36)
		B.limb(c, "deadwood", Vector3(dx, 0, dz), Vector3(dx + c.rint(8, 18), 1, dz + c.rint(-7, 7)), 1.5, 0.9)
		B.lump(c, "moss", Vector3(c.rint(-70, 70), 0, c.rint(10, 34)), Vector3(4, 1.3, 2), 0.4)
	B.barrel(c, 34, -26)
	B.cut(c, 32, 4, -28, 37, 8, -26)
	if not B.done(spec, "looted"):
		B.chest(c, -32, 20, false, -2)
	else:
		B.chest(c, -32, 20, true, -2)
	if laid:
		B.laid_out(c, 14, 0, 26)
	B.at(c, "act:take", c.cx - 26, c.gy, c.cz + 32)
	B.at(c, "stand:listen", c.cx - 6, c.gy, c.cz - 26)
	B.at(c, "act:lay", c.cx + 12, c.gy, c.cz + 38)
	B.at(c, "ghost:night", c.cx + 6, c.gy, c.cz - 2)
	B.at(c, "bird:day", c.cx - 62, c.gy + 40, c.cz + 8)


## Chain and hoops alone, as the poor ones were hung.
static func _hoops(m: PoiCanvas, t: int, gone: bool) -> void:
	m.fill(PoiCanvas.METAL, m.cx, t - 7, m.cz, m.cx, t, m.cz)
	for y: int in [8, 13, 18, 23]:
		m.ring("rust", m.cx, m.cz, 2.8, 1.8, t - y, t - y)
	for s: int in [-2, 2]:
		m.fill(PoiCanvas.METAL, m.cx + s, t - 23, m.cz, m.cx + s, t - 8, m.cz)
	m.fill(PoiCanvas.METAL, m.cx - 2, t - 8, m.cz, m.cx + 2, t - 8, m.cz)
	if gone or m.gore == "off":
		return
	m.fill("bone", m.cx - 1, t - 12, m.cz, m.cx + 1, t - 9, m.cz)
	m.fill("dark" if m.gore == "full" else "canvas", m.cx - 1, t - 20, m.cz - 1, m.cx + 1, t - 13, m.cz + 1)
	m.fill("bone", m.cx, t - 25, m.cz, m.cx, t - 21, m.cz)


static func parts(spec: Dictionary) -> Array:
	return B.parts_of(draw, spec)


static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	B.part_of(draw, id, c, spec)
