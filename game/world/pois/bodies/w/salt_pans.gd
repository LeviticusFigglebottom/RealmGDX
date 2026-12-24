extends RefCounted
## The salt pans: a chequer of shallow pans behind clay banks, each a day further than the last: sea water, brine, a white
## rind, raked salt. A feed ditch with little boards that let the water from pan to pan; cones of salt on the banks, the
## boiling house with its lead pan over the fire, the store on stones, rakes and barrows. The sea lies behind (-Z): it is drawn
## towards the sea and turned about at the end.
## Three of a kind differ in the pans' grid and skew, in where the boiling house stands and how far the season is.

const D := preload("res://world/pois/bodies/w/w_draw.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var nx := c.rint(2, 5)
	var nz := c.rint(2, 3)
	var w := c.rrange(17.5, 22.0) / float(nx)
	var d := (13.0 if nz == 3 else c.rrange(8.5, 11.0)) / float(nz)
	var gap := c.rint(0, nx * nz * 2)                        # a pan given up long ago, where there is one
	var skew := c.rrange(-0.9, 0.9)
	var x0 := -14.0
	var z1 := 10.5
	var hut_back := c.r01() < 0.5
	var dry := c.r01()
	for r in nz:
		for q in nx:
			var a := x0 + float(q) * w + (skew if r % 2 == 1 else 0.0)
			var b := z1 - float(r + 1) * d
			# Nearest the sea it is still water; the last row is salt.
			var ripe := (float(r) + c.h(q, r, 3) * 0.9 + dry * 0.6) / float(nz)
			if r * nx + q == gap and r > 0:
				D.patch(c, "ground", a + w * 0.4, b + d * 0.4, w * 0.4, d * 0.4)
				continue
			_pan(c, a, b, a + w - 0.5, b + d - 0.5, PoiSky.ripe(spec, ripe), spec)      # rain fills them, a drought ripens them (cloud WE)
	# The feed ditch along the sea side, boarded, and the sluice that takes the tide.
	var long := w * float(nx)
	D.box(c, "soil", x0 - 0.5, 0.0, z1 - 0.25, x0 + long + 0.75, 0.375, z1 + 1.25)
	D.cut(c, x0, 0.125, z1 + 0.125, x0 + long + 0.25, 0.375, z1 + 0.875)
	D.box(c, "water", x0, 0.0, z1 + 0.125, x0 + long + 0.25, 0.25, z1 + 0.875)
	for q2 in nx + 1:
		var bx := x0 + float(q2) * w + 0.5
		D.box(c, "plank", bx, 0.0, z1 - 0.25, bx + 0.625, 0.75, z1 - 0.125)
		D.box(c, "timber", bx + 0.25, 0.75, z1 - 0.25, bx + 0.375, 1.125, z1 - 0.125)
	_pump(c, _pump_at(spec))
	if D.of_seed(spec, 31) < 0.7:
		_store(c, spec, 11.7, c.rrange(3.6, 7.6))
	else:                                                     # no store: great ricks of salt under rushes
		for rk in 3:
			var rz := 2.4 + float(rk) * 2.7
			D.heap(c, "snow", 11.8, rz, 1.15, 1.6)
			c.cone("straw", c.vi(11.8), c.vk(rz), c.vy(1.0), c.vn(1.0), 8.0, 1.0)
	_house(c, spec, 12.0 if hut_back else 11.7, -4.6)
	if D.alive(c):
		D.barrow(c, x0 + w * 1.5, z1 - d - 0.1, "snow")
		D.barrow(c, 13.0, 1.7, "" if D.looted(spec) else "snow")
	D.tool(c, x0 + w - 0.25, z1 - d * 0.5, "plank", 1.9, 0.375)
	D.tool(c, x0 + w * 2.0 - 0.25, z1 - d * 1.5, "plank", 1.9, 0.375)
	D.act(c, "help", x0 + w * 1.5, z1 - float(nz) * d - 1.2)        # from the bank he rakes the last row
	# What is for sale, on a board at the landward side: nobody has to thread his way between pans and house.
	D.box(c, "plank", 5.2, 0.625, -5.2, 7.2, 0.75, -4.6)
	for lx: float in [5.3, 7.0]:
		D.box(c, "timber", lx, 0.0, -5.0, lx + 0.125, 0.625, -4.8)
	if D.alive(c) and not D.looted(spec):
		for sx in 4 - int(D.did(spec, "buy")):
			D.box(c, "canvas", 5.35 + float(sx) * 0.45, 0.75, -5.05, 5.65 + float(sx) * 0.45, 1.125, -4.75)
	c.take(6.2, -4.9, 1.2, 0.5)
	D.act(c, "buy", 6.0, -5.9)
	if D.did(spec, "help"):                                              # what he raked together lies on the bank
		D.heap(c, "snow", 2.0, -3.6, 0.7, 0.9)
		D.heap(c, "snow", 3.6, -3.4, 0.55, 0.7)
	D.own_thing(c, spec, [Vector2(-9.0, -8.8), Vector2(-6.4, -10.4), Vector2(-12.4, -6.2), Vector2(9.0, -10.4)])
	D.turn_about(c)
	if D.of_seed(spec, 32) < 0.5:
		D.mirror(c)
	D.way(c, spec)


static func _pan(c: PoiCanvas, x0: float, z0: float, x1: float, z1: float, ripe: float, spec: Dictionary) -> void:
	# Banks of puddled clay, their inner edge worn round, set with stakes where they were mended.
	D.box(c, "soil", x0 - 0.5, 0.0, z0 - 0.5, x1 + 0.5, 0.375, z1 + 0.5)
	D.cut(c, x0, 0.125, z0, x1, 0.375, z1)
	var gone := c.state in ["ruined", "abandoned"]
	var bed := "sand" if gone else ("water" if ripe < 0.55 else "snow")
	D.box(c, bed, x0, 0.0, z0, x1, 0.125, z1)
	var i0 := c.vi(x0)
	var i1 := c.vi(x1) - 1
	var k0 := c.vk(z0)
	var k1 := c.vk(z1) - 1
	if gone:
		D.patch(c, "ground", (x0 + x1) * 0.5, (z0 + z1) * 0.5, (x1 - x0) * 0.35, (z1 - z0) * 0.35, 0.125)
		return
	for k in range(k0, k1 + 1):
		for i in range(i0, i1 + 1):
			var e := mini(mini(i - i0, i1 - i), mini(k - k0, k1 - k))
			var n := VoxelVolume.value_noise(float(i) / 5.0, float(k) / 5.0, c.seed_v + i0)
			if ripe < 0.55:
				# A rind grows from the edge, and floes of it float.
				if float(e) < 1.0 + ripe * 7.0 * n or n > 1.02 - ripe * 0.35:
					c.fill("snow", i, c.gy, k, i, c.gy, k)
			elif ripe < 0.8:
				if n < 0.32:
					c.fill("sand", i, c.gy, k, i, c.gy, k)
			elif (i + int(n * 3.0)) % 5 == 0:
				c.fill("snow", i, c.gy + 1, k, i, c.gy + 1, k)              # raked into ridges
	if ripe >= 0.8 and not D.looted(spec):
		for q in c.rint(2, 4):
			D.heap(c, "snow", lerpf(x0 + 0.8, x1 - 0.8, c.r01()), lerpf(z0 + 0.8, z1 - 0.8, c.r01()), c.rrange(0.45, 0.75), c.rrange(0.5, 0.9), 0.125)
	elif ripe >= 0.55:
		D.heap(c, "snow", x1 - 0.7, z0 + 0.7, 0.45, 0.5, 0.125)


## The store: boards on staddle stones, open to the landward side, sacks and a great heap within.
static func _store(c: PoiCanvas, spec: Dictionary, x: float, z: float) -> void:
	for sx: float in [-1.6, 0.0, 1.6]:
		for sz: float in [-1.3, 1.3]:
			D.box(c, "stone", x + sx - 0.25, 0.0, z + sz - 0.25, x + sx + 0.25, 0.5, z + sz + 0.25)
	D.box(c, "plank", x - 2.0, 0.5, z - 1.6, x + 2.0, 0.625, z + 1.6, "bands")
	for sx2: float in [-1.9, 1.775]:
		for sz2: float in [-1.55, 1.425]:
			D.box(c, "timber", x + sx2, 0.625, z + sz2, x + sx2 + 0.125, 2.6, z + sz2 + 0.125)
	D.box(c, "plank", x - 1.9, 0.625, z + 1.45, x + 1.9, 2.5, z + 1.575, "bands")
	D.box(c, "plank", x + 1.775, 0.625, z - 1.5, x + 1.9, 2.5, z + 1.5, "bands")
	D.box(c, "plank", x - 1.9, 0.625, z - 1.5, x - 1.775, 1.5, z + 1.5, "bands")
	if not D.looted(spec) and D.alive(c):
		D.heap(c, "snow", x + 0.8, z + 0.5, 0.75, 1.0, 0.625)
		for q in 3:
			D.box(c, "canvas", x - 1.5 + float(q) * 0.55, 0.625, z + 0.5, x - 1.1 + float(q) * 0.55, 1.25, z + 0.95)
			D.box(c, "rope", x - 1.4 + float(q) * 0.55, 1.25, z + 0.6, x - 1.2 + float(q) * 0.55, 1.375, z + 0.8)
	for t in 10:
		var hw := 2.0 - float(t) * 0.2
		D.box(c, "roof", x - 2.3, 2.5 + float(t) * 0.15, z - hw, x + 2.3, 2.75 + float(t) * 0.15, z + hw)
	D.box(c, "stone", x - 1.0, 0.0, z - 2.1, x + 0.2, 0.25, z - 1.7)
	c.add_struct(c.vi(x - 2.3), c.vk(z - 2.0), c.vi(x + 2.3), c.vk(z + 2.0), c.gy, c.vy(4.2))
	c.take(x, z, 2.4, 2.1)


## The boiling house: open on two sides, the lead pan on a brick hearth, a hood in the roof the steam leaves by.
static func _house(c: PoiCanvas, _spec: Dictionary, x: float, z: float) -> void:
	var hw := 2.25 + 0.125 * float(c.rint(0, 4))
	var hd := 2.5 + 0.25 * float(c.rint(0, 3))
	var up := 0.375 * float(c.rint(0, 4))                      # how high its walls carry the roof
	D.patch(c, "path", x - 1.0, z, 3.4, 3.4)
	D.box(c, "wall", x - hw, 0.0, z - hd, x + hw, 2.5 + up, z - hd + 0.25)
	D.box(c, "wall", x + hw - 0.25, 0.0, z - hd, x + hw, 2.5 + up, z + hd)
	D.box(c, "stone", x - hw, 0.0, z - hd - 0.125, x + hw, 0.375, z - hd + 0.25, "courses")
	for p: Vector2 in [Vector2(-hw, hd - 0.25), Vector2(-hw, 0.0), Vector2(0.0, hd - 0.25), Vector2(hw - 0.25, hd - 0.25), Vector2(-hw, -hd)]:
		D.box(c, "timber", x + p.x, 0.0, z + p.y, x + p.x + 0.25, 2.5 + up, z + p.y + 0.25)
	D.box(c, "timber", x - hw, 2.375 + up, z - hd, x + hw, 2.625 + up, z + hd)
	D.cut(c, x - hw + 0.25, 2.375 + up, z - hd + 0.25, x + hw - 0.25, 2.625 + up, z + hd - 0.25)
	var n := 14
	for t in n:
		var in_z := float(t) * 0.21
		if hd + 0.35 - in_z < 0.15:
			break
		D.box(c, "roof", x - hw - 0.35, 2.6 + up + float(t) * 0.17, z - hd - 0.35 + in_z, x + hw + 0.35, 2.85 + up + float(t) * 0.17, z + hd + 0.35 - in_z)
	D.cut(c, x - hw + 0.25, 2.6 + up, z - hd + 0.6, x + hw - 0.25, 3.3 + up, z + hd - 0.6)
	D.cut(c, x - 0.75, 3.2 + up, z - 0.5, x + 0.75, 6.0 + up, z + 0.5)
	for s: float in [-0.85, 0.75]:
		D.box(c, "timber", x + s, 3.0 + up, z - 0.5, x + s + 0.125, 5.25 + up, z + 0.5)
	D.box(c, "roof", x - 1.1, 5.25 + up, z - 0.8, x + 1.1, 5.5 + up, z + 0.8)
	# The hearth and the pan.
	D.box(c, "stone", x - 1.4, 0.0, z - 1.4, x + 1.4, 0.75, z + 0.9, "courses")
	D.cut(c, x - 0.75, 0.0, z + 0.3, x + 0.75, 0.5, z + 0.95)
	D.box(c, D.METAL, x - 1.5, 0.75, z - 1.5, x + 1.5, 1.125, z + 1.0)
	D.cut(c, x - 1.375, 0.875, z - 1.375, x + 1.375, 1.125, z + 0.875)
	if D.alive(c):
		D.box(c, "water", x - 1.375, 0.875, z - 1.375, x + 1.375, 1.0, z + 0.875)
		D.patch(c, "snow", x + 0.5, z - 0.6, 0.7, 0.5, 0.875)
		D.box(c, "ember", x - 0.5, 0.0, z + 0.4, x + 0.5, 0.125, z + 0.8)
		c.flame(Vector3(x, 0.2, z + 0.6), 0.7)
		D.glow(c, Vector3(x, 0.9, z + 1.4), "ember", 1.6, 8.0)
		c.hook("steam", Vector3(x, 5.0 + up, z))
	else:
		D.box(c, "ash", x - 0.5, 0.0, z + 0.4, x + 0.5, 0.125, z + 0.8)
	D.put(c, "logpile", x - 0.6, z + hd + 1.1, 0, {"len": 2.2, "rows": 3})
	c.add_struct(c.vi(x - hw), c.vk(z - hd), c.vi(x + hw), c.vk(z + hd), c.gy, c.vy(5.5 + up))
	c.take(x, z, hw + 0.4, hd + 0.4)
	D.person(c, "salter", x - hw - 0.9, z + 0.8, PI * 0.5)


# ------------------------------------------------------------------ the scoop mill: a little post mill that lifts the tide

static func _pump_at(spec: Dictionary) -> Vector2:
	return Vector2([-12.0, -9.0, -6.0, -3.0, 1.0][int(D.of_seed(spec, 33) * 4.999)], 11.1)


static func _pump(c: PoiCanvas, at: Vector2) -> void:
	for s: float in [-1.0, 1.0]:
		D.rod(c, "timber", Vector3(at.x + s * 0.9, 0.0, at.y), Vector3(at.x + s * 0.15, 3.6, at.y), 2)
		D.rod(c, "timber", Vector3(at.x, 0.0, at.y + s * 0.7), Vector3(at.x, 3.6, at.y + s * 0.1), 2)
	D.box(c, "plank", at.x - 0.375, 3.5, at.y - 0.625, at.x + 0.375, 4.25, at.y + 0.5, "bands")
	D.box(c, "roof", at.x - 0.5, 4.25, at.y - 0.75, at.x + 0.5, 4.375, at.y + 0.625)
	D.box(c, "roof", at.x - 0.25, 4.375, at.y - 0.75, at.x + 0.25, 4.5, at.y + 0.625)
	D.rod(c, "plank", Vector3(at.x, 3.8, at.y - 0.6), Vector3(at.x, 3.8, at.y - 1.5), 1)
	D.box(c, "plank", at.x, 3.5, at.y - 1.75, at.x + 0.125, 4.25, at.y - 1.25)
	D.rod(c, "timber", Vector3(at.x, 0.25, at.y), Vector3(at.x, 3.5, at.y), 1)
	c.hook("creak", Vector3(at.x, 3.8, at.y))


static func parts(spec: Dictionary) -> Array:
	if String(spec["state"]) == "ruined":
		return []
	var at := _pump_at(spec)
	return [{"id": "sails", "at": Vector3(at.x if D.of_seed(spec, 32) < 0.5 else -at.x, 3.9, -at.y - 0.75), "axis": Vector3(0, 0, 1), "half": Vector3(2.1, 2.1, 0.5), "motion": "wind", "when": "always", "rate": 2.2}]


static func draw_part(_id: String, c: PoiCanvas, _spec: Dictionary) -> void:
	c.fill("timber", c.cx - 1, c.gy - 1, c.cz - 3, c.cx, c.gy, c.cz)
	for q in 4:
		var d: Vector2i = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][q]
		var side := Vector2i(-d.y, d.x)
		for t in range(0, 15):
			var p := d * t
			c.fill("timber", c.cx + p.x, c.gy + p.y, c.cz, c.cx + p.x, c.gy + p.y, c.cz)
			if t > 3:
				for w in range(1, 4):
					var e := p + side * w
					c.fill("canvas", c.cx + e.x, c.gy + e.y, c.cz, c.cx + e.x, c.gy + e.y, c.cz)
