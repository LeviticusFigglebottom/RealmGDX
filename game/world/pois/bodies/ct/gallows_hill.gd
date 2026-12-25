extends RefCounted
## A gallows that can be seen from the road: the triple tree on three posts, a beam on two, or a stage with a drop and its
## steps; nooses that swing, a cart track worn to it, a ladder, crows' perch, a stone where the last words are said and the
## row of nameless graves behind. Who hangs there follows content.gore; laid to rest, they are down and the ropes cut.

const B := preload("res://world/pois/bodies/ct/ct_bodies.gd")
const Y := preload("res://world/pois/bodies/ct/ct_yard.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var laid := B.done(spec, "laid")
	var ox := c.rint(-18, 18)
	B.shifted(c, ox, c.rint(-24, 6), func() -> void: _frame(c, spec, laid))
	# the cart track worn to it
	for z in range(20, 72, 3):
		var o := int(sin(z * 0.08 + ox) * 5.0) + int(ox * (1.0 - z / 72.0))
		for e: int in [-6, 5]:
			var gy := mini(0, int(roundf(PoiBody.land_at(spec, (o + e) / 8.0, z / 8.0) * 8.0)))
			B.box(c, "path", o + e, gy - 1, z, o + e + 2, gy - (1 if gy < 0 else 0), z + 2)
	# the stone where the last words are said: what is left of them lies on it
	var st := Y.spot_for(c, spec, 8, 7, -10)
	if st.x > 900:
		st = Vector2i(-58, 40)
	B.stones(c, "stone", st.x - 6, 0, st.y - 4, st.x + 5, 4, st.y + 4)
	B.box(c, "stone2", st.x - 7, 5, st.y - 5, st.x + 6, 5, st.y + 5)
	if not B.done(spec, "looted"):
		B.lump(c, "cloth", Vector3(st.x, 7, st.y), Vector3(3, 2, 2.5), 0.3)
		B.box(c, PoiCanvas.METAL, st.x + 4, 6, st.y - 2, st.x + 5, 6, st.y + 3)
	var to := Y.beside(spec, st, 7, 5)
	B.at(c, "act:take", c.cx + to.x, c.gy, c.cz + to.y)
	# the graves nobody signed: a row, or a huddle
	var n := c.rint(2, 7)
	var gr := Y.spot_for(c, spec, 8 * n / 2 + 6, 9)
	if gr.x > 900:
		n = 2
		gr = Y.spot_for(c, spec, 14, 9)
	if gr.x < 900:
		for g in n:
			var gx := gr.x - 4 * n + 4 + g * 8
			B.lump(c, "soil" if g % 3 else "ground", Vector3(gx, 0, gr.y), Vector3(3.0, 2.2, 6), 0.2)
			B.box(c, "timber", gx, 0, gr.y - 8, gx + 1, c.rint(4, 9), gr.y - 8)
			if laid:
				B.candle(c, gx, 2, gr.y + 4)
	var ly := Y.spot_for(c, spec, 8, 8, -30)
	if ly.x > 900:
		ly = Vector2i(58, 50)
	if laid:
		B.laid_out(c, ly.x, 0, ly.y)
	var by := Y.beside(spec, ly, 7, 7)
	B.at(c, "act:lay", c.cx + by.x, c.gy, c.cz + by.y)
	B.at(c, "stand:listen", c.cx, c.gy, c.cz + 50)
	Y.about(c, spec, c.rint(2, 5), Y.LONELY)


static func _frame(c: PoiCanvas, spec: Dictionary, laid: bool) -> void:
	var form: String = ["tree", "beam", "stage"][c.rint(0, 2)]
	var hv := c.rint(34, 46)
	var arm := c.rrange(17.0, 26.0)
	var hang: Array = []                  # [x, z]
	match form:
		"tree":
			var p: Array = []
			for a in 3:
				p.append(Vector3(cos(a * TAU / 3.0 - PI * 0.5) * arm, 0, -8 + sin(a * TAU / 3.0 - PI * 0.5) * arm))
			for a2 in 3:
				var q: Vector3 = p[a2]
				var q2: Vector3 = p[(a2 + 1) % 3]
				B.stones(c, "stone", int(q.x) - 3, 0, int(q.z) - 3, int(q.x) + 4, 2, int(q.z) + 4)
				B.box(c, "timber", int(q.x) - 1, 0, int(q.z) - 1, int(q.x) + 1, hv, int(q.z) + 1)
				B.rod(c, "timber", q + Vector3(0, hv - 1, 0), q2 + Vector3(0, hv - 1, 0), 3)
				var m := q.lerp(q2, 0.5)
				hang.append([int(m.x) + 1, int(m.z) + 1])
		"beam":
			for px: int in [-24, 22]:
				B.stones(c, "stone", px - 3, 0, -13, px + 5, 2, -5)
				B.box(c, "timber", px, 0, -10, px + 2, hv, -8)
				B.rod(c, "timber", Vector3(px + (3 if px < 0 else -1), hv - 11, -9), Vector3(px + (12 if px < 0 else -10), hv - 1, -9), 2)
			B.box(c, "timber", -28, hv, -10, 28, hv + 2, -8)
			hang = [[-13, -9], [0, -9], [12, -9]]
		"stage":
			hv = c.rint(44, 54)
			for px2: int in [-26, -9, 8, 25]:
				for pz: int in [-26, -10, 5]:
					B.box(c, "timber", px2, 0, pz, px2 + 1, 13, pz + 1)
			B.bands(c, "plank", -28, 14, -28, 28, 14, 8, 1)
			B.cut(c, -4, 14, -14, 4, 14, -6)       # the drop, hanging open
			B.box(c, "plank", -4, 6, -14, 4, 13, -14)
			for t in 14:                         # steps up its front
				B.box(c, "timber", -22, 0, 9 + (13 - t) * 2, -10, t, 10 + (13 - t) * 2)
			for px3: int in [-20, 18]:
				B.box(c, "timber", px3, 15, -11, px3 + 2, hv, -9)
			B.box(c, "timber", -23, hv, -11, 23, hv + 2, -9)
			hang = [[0, -10]]
			B.box(c, "timber", 14, 15, -12, 14, 21, -12)
			for rx: int in [-28, 28]:
				B.box(c, "timber", rx, 22, -28, rx, 22, 8)
				for rz: int in [-28, -10, 8]:
					B.box(c, "timber", rx, 14, rz, rx, 22, rz)
	for n in hang.size():
		var top := hv - 2 if form == "tree" else hv - 1
		var full := (n == 0 or c.gore == "full") and c.gore != "off" and not laid
		var m2 := B.mover(c, "rope_%d" % n, c.at_m(c.cx + int(hang[n][0]), c.gy + top, c.cz + int(hang[n][1])), Vector2(0.7, 0.7), 4.6, B.swing(c, 5.0 if full else 9.0))
		if full:
			B.hanged(m2, B.hang_top(m2) - 9)
		elif laid:
			m2.fill("rope", m2.cx, B.hang_top(m2) - 5, m2.cz, m2.cx, B.hang_top(m2), m2.cz)     # cut
		else:
			B.noose(m2, 9)
	# ladder against a post, the stone, the track
	var lx := 30 if form == "stage" else 24
	for r: int in [0, 7]:
		B.rod(c, "timber", Vector3(lx + r, 0, 8), Vector3(lx + r, 34 if form != "stage" else 13, -6), 1)
	for q3 in (8 if form != "stage" else 3):
		var f := (q3 + 0.5) / 8.5
		B.rod(c, "timber", Vector3(lx, 34 * f, 8 - 14 * f), Vector3(lx + 7, 34 * f, 8 - 14 * f), 1)
	if c.gore == "full" and not laid:
		B.box(c, "bone", 6, 0, 2, 9, 0, 3)
		B.box(c, "bone", 10, 0, 5, 10, 1, 6)
	B.at(c, "ghost:night", c.cx, c.gy + (15 if form == "stage" else 0), c.cz - 1)
	var perch := Vector3i(0, hv + 1, int(-8.0 - arm)) if form == "tree" else Vector3i(0, hv + 3, -9)         # a post of the three, or the beam
	B.at(c, "bird:day", c.cx + perch.x, c.gy + perch.y, c.cz + perch.z)


static func parts(spec: Dictionary) -> Array:
	return B.parts_of(draw, spec)


static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	B.part_of(draw, id, c, spec)
