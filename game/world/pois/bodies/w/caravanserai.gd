extends RefCounted
## The caravanserai: a walled court on the trade road. A gatehouse with an arch a laden camel passes, bastions at the
## corners, cells behind an arcade on two or three sides (each a room with a bed to lie on), a stable under a lean roof,
## the well and its trough in the middle, bales and carts of who rests here tonight. Three of a kind differ in the
## court's plan, the side the stable takes, the bastions (round or square), the crown of the wall and what stands about.

const D := preload("res://world/pois/bodies/w/w_draw.gd")
const WALL_T := 0.75


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var hx := c.rrange(10.5, 12.0)
	var hz := c.rrange(10.0, 11.75)
	var wall_h := c.rrange(3.75, 4.5)
	var round_towers := c.r01() < 0.5
	var stable_side := 1.0 if c.r01() < 0.5 else -1.0
	var gx := 0.0                      # the way in runs straight through it
	var crown := c.rint(0, 2)          # stepped merlons, a plain coping, blind battlements with slits
	_curtain(c, hx, hz, wall_h, crown)
	_bastions(c, hx, hz, wall_h, round_towers)
	_gate(c, gx, hz, wall_h)
	# The court: trodden, paved from the gate to the well.
	for tx in range(int(-hx / 1.5), int(hx / 1.5) + 1):
		for tz in range(int(-hz / 1.5), int(hz / 1.5) + 1):
			c.fill("path", c.vi(maxf(float(tx) * 1.5, -hx + WALL_T)), c.gy, c.vk(maxf(float(tz) * 1.5, -hz + WALL_T)), c.vi(minf(float(tx) * 1.5 + 1.5, hx - WALL_T)) - 1, c.gy, c.vk(minf(float(tz) * 1.5 + 1.5, hz - WALL_T)) - 1)
	D.box(c, "stone2", gx - 1.5, 0.0, 2.0, gx + 1.5, 0.125, hz + 0.75)
	var cell_h := 2.75
	_cells(c, -hx + WALL_T, hx - WALL_T, -hz + WALL_T, cell_h, spec)                                  # along the back
	if hx > 11.6:
		_side_cells(c, -stable_side * (hx - WALL_T), -hz + 6.0, hz - 3.0, cell_h, -stable_side)
	else:
		_bales(c, -stable_side * (hx - 3.0), 0.0)
	_stable(c, stable_side * (hx - WALL_T), -hz + 6.0, hz - 3.0, stable_side)
	_heart(c, gx * 0.4, 0.6)
	c.take(0.0, 9.0, 1.1, 6.0)                                              # the way in, and his mat by it
	c.take(3.1, hz - 3.7, 1.7, 1.6)
	_guests(c, spec, hx, hz, gx, stable_side)
	D.person(c, "keeper", 3.4, hz - 2.9, -0.6)
	D.act(c, "gift", 2.5, hz - 3.6, 1.2)
	D.box(c, "hide", 3.0, 0.0, hz - 4.6, 4.2, 0.125, hz - 3.6)              # his mat, and what guests leave on it
	D.box(c, "stone2", 3.4, 0.125, hz - 4.3, 3.75, 0.25, hz - 3.95)
	if D.did(spec, "gift"):
		D.box(c, "straw", 3.4, 0.25, hz - 4.3, 3.75, 0.5, hz - 3.95)
		D.box(c, D.BRIGHT, 3.875, 0.125, hz - 4.2, 4.0, 0.25, hz - 4.075)
	D.way(c, spec)


static func _curtain(c: PoiCanvas, hx: float, hz: float, hv: float, crown: int) -> void:
	for s: float in [-1.0, 1.0]:
		D.box(c, "wall", -hx, 0.0, s * hz - (WALL_T if s > 0.0 else 0.0), hx, hv, s * hz + (0.0 if s > 0.0 else WALL_T))
		D.box(c, "wall", s * hx - (WALL_T if s > 0.0 else 0.0), 0.0, -hz, s * hx + (0.0 if s > 0.0 else WALL_T), hv, hz)
		D.box(c, "stone", -hx - 0.125, 0.0, s * hz - (WALL_T if s > 0.0 else 0.125), hx + 0.125, 0.75, s * hz + (0.125 if s > 0.0 else WALL_T))
		D.box(c, "stone", s * hx - (WALL_T if s > 0.0 else 0.125), 0.0, -hz, s * hx + (0.125 if s > 0.0 else WALL_T), 0.75, hz)
	_crown(c, -hx, hx, -hz, hv, true, crown)
	_crown(c, -hx, hx, hz - 0.375, hv, true, crown)
	_crown(c, -hz, hz, -hx, hv, false, crown)
	_crown(c, -hz, hz, hx - 0.375, hv, false, crown)
	c.add_struct(c.vi(-hx), c.vk(-hz), c.vi(hx), c.vk(-hz + WALL_T), c.gy, c.vy(hv + 0.7), 0.8)
	c.add_struct(c.vi(-hx), c.vk(-hz), c.vi(-hx + WALL_T), c.vk(hz), c.gy, c.vy(hv + 0.7), 0.6)
	c.add_struct(c.vi(hx - WALL_T), c.vk(-hz), c.vi(hx), c.vk(hz), c.gy, c.vy(hv + 0.7), 0.6)
	c.add_struct(c.vi(-hx), c.vk(hz - WALL_T), c.vi(hx), c.vk(hz), c.gy, c.vy(hv + 0.7), 0.5)


## What stands on a wall from a to b, its outer face at `at`.
static func _crown(c: PoiCanvas, a: float, b: float, at: float, hv: float, along_x: bool, style: int) -> void:
	var step := 2.0 if style == 0 else 2.5
	if style == 1:
		_on_wall(c, "stone", a, b, at, hv, hv + 0.25, along_x)
		return
	var n := int((b - a) / step)
	for q in n:
		var x := a + (float(q) + 0.25) * step
		_on_wall(c, "wall", x, x + step * 0.55, at, hv, hv + 0.5, along_x)
		if style == 0:
			_on_wall(c, "wall", x + 0.125, x + step * 0.55 - 0.125, at, hv + 0.5, hv + 0.75, along_x)


static func _on_wall(c: PoiCanvas, role: String, a: float, b: float, at: float, y0: float, y1: float, along_x: bool) -> void:
	if along_x:
		D.box(c, role, a, y0, at, b, y1, at + 0.375)
	else:
		D.box(c, role, at, y0, a, at + 0.375, y1, b)


static func _bastions(c: PoiCanvas, hx: float, hz: float, hv: float, is_round: bool) -> void:
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var top := hv + c.rrange(0.5, 1.1)
			var ci := c.vi(sx * (hx - 0.4))
			var ck := c.vk(sz * (hz - 0.4))
			var r := 12.0
			var lay := c.vy(top)
			if is_round:
				D.drum(c, "wall", ci, ck, c.gy, lay - c.gy, r + 1.5, r - 1.0, 0, 12)
				c.ring("stone", ci, ck, r + 0.5, r - 3.0, lay, lay + 2)
			else:
				D.drum(c, "wall", ci, ck, c.gy, lay - c.gy, r + 1.0, r - 1.5, 4, 12)
				c.ring("stone", ci, ck, r - 0.5, r - 3.0, lay, lay + 2, 4)
			c.add_struct(ci - 14, ck - 14, ci + 14, ck + 14, c.gy, lay + 3, 0.7)


static func _gate(c: PoiCanvas, gx: float, hz: float, wall_h: float) -> void:
	var hw := 2.6
	var top := wall_h + 1.75
	var z0 := hz - 1.75
	var z1 := hz + 0.75
	D.box(c, "stone", gx - hw, 0.0, z0, gx + hw, 1.0, z1, "courses")
	D.box(c, "wall", gx - hw, 1.0, z0, gx + hw, top, z1)
	# The framed field over the arch: the people's tiles, and a sign that reads from the road.
	D.box(c, "accent", gx - hw + 0.375, 1.0, z1 - 0.125, gx + hw - 0.375, top - 0.5, z1)
	D.box(c, "wall", gx - hw + 0.625, 0.75, z1 - 0.125, gx + hw - 0.625, top - 0.75, z1)
	D.arch(c, gx, z0 - 0.1, z1 + 0.1, 2.75, 3.5, 0.0, false, true)
	_crown(c, gx - hw, gx + hw, z1 - 0.375, top, true, 0)
	_crown(c, gx - hw, gx + hw, z0, top, true, 0)
	# The leaves stand open against the passage's sides.
	if c.state != "ruined":
		for s: float in [-1.0, 1.0]:
			D.box(c, "door", gx + s * 1.375 - (0.125 if s > 0.0 else 0.0), 0.0, z0 - 1.25, gx + s * 1.375 + (0.0 if s > 0.0 else 0.125), 2.5, z0, "bands")
			D.box(c, D.METAL, gx + s * 1.375 - (0.125 if s > 0.0 else 0.0), 1.75, z0 - 1.25, gx + s * 1.375 + (0.0 if s > 0.0 else 0.125), 1.875, z0)
	for s2: float in [-1.0, 1.0]:
		var i := c.vi(gx + s2 * 2.1)
		var y := c.vy(2.5)
		c.fill(D.METAL, i, y, c.vk(z1), i, y, c.vk(z1) + 1)
		c.fill("lamp" if D.alive(c) else "dark", i, y - 2, c.vk(z1) + 1, i, y - 1, c.vk(z1) + 1)
		if D.alive(c):
			D.glow(c, Vector3(gx + s2 * 2.1, 2.4, z1 + 0.4), "lamp", 1.5, 9.0)
		# A banner either side of the arch.
		if c.state != "ruined":
			D.box(c, "cloth", gx + s2 * 2.1 - 0.25, 2.75, z1, gx + s2 * 2.1 + 0.25, top - 0.75, z1 + 0.125)
	c.add_struct(c.vi(gx - hw), c.vk(z0), c.vi(gx + hw), c.vk(z1), c.gy, c.vy(top + 0.7), 0.45)


## One guest's room: its open door in the arcade, a bed, a niche with a light.
static func _room(c: PoiCanvas, x0: float, x1: float, z0: float, z1: float, hv: float, n: int) -> void:
	D.cut(c, x0, 0.125, z0, x1, hv - 0.375, z1)
	D.box(c, "wall", x0, 0.0, z0, x1, 0.125, z1)
	if c.state == "ruined":
		return
	var bx := x0 + 0.125 if n % 2 == 0 else x1 - 1.0
	D.box(c, "timber", bx, 0.125, z0 + 0.125, bx + 0.875, 0.375, z0 + 2.0)
	D.box(c, "straw" if n % 2 == 0 else "cloth", bx, 0.375, z0 + 0.125, bx + 0.875, 0.5, z0 + 2.0)
	if D.alive(c) and n % 2 == 0:
		D.glow(c, Vector3((x0 + x1) * 0.5, 1.5, z0 + 0.6), "lamp", 0.7, 4.5)


static func _cells(c: PoiCanvas, x0: float, x1: float, z: float, hv: float, _spec: Dictionary) -> void:
	var depth := 3.0
	var walk := 1.75
	var n := maxi(int((x1 - x0) / 3.25), 4)
	var w := (x1 - x0) / float(n)
	D.box(c, "wall", x0, 0.0, z, x1, hv, z + depth)
	D.box(c, "plank", x0, hv - 0.25, z + depth, x1, hv, z + depth + walk)
	D.box(c, "wall", x0, hv, z, x1, hv + 0.25, z + depth + walk + 0.125)
	for q in n:
		var a := x0 + float(q) * w
		_room(c, a + 0.25, a + w - 0.25, z + 0.125, z + depth - 0.25, hv, q)
		D.arch(c, a + w * 0.5, z + depth - 0.375, z + depth + 0.1, 1.25, 2.25, 0.125)
	# The arcade: a pier between every two rooms and an arch from pier to pier.
	var pz := z + depth + walk - 0.375
	D.box(c, "wall", x0, 0.0, pz, x1, hv - 0.25, pz + 0.375)
	for q2 in n:
		D.arch(c, x0 + (float(q2) + 0.5) * w, pz - 0.1, pz + 0.5, w - 0.625, hv - 0.5, 0.0, false, true)
	D.box(c, "accent", x0, hv - 0.25, pz + 0.25, x1, hv - 0.125, pz + 0.375)
	c.add_struct(c.vi(x0), c.vk(z), c.vi(x1), c.vk(pz + 0.375), c.gy, c.vy(hv + 0.25), 0.9)
	c.take((x0 + x1) * 0.5, z + (depth + walk) * 0.5, (x1 - x0) * 0.5, (depth + walk) * 0.5)


static func _side_cells(c: PoiCanvas, x: float, z0: float, z1: float, hv: float, side: float) -> void:
	var depth := 2.75
	var xa := x - side * depth
	var lo := minf(x, xa)
	var hi := maxf(x, xa)
	var n := maxi(int((z1 - z0) / 3.25), 2)
	var w := (z1 - z0) / float(n)
	D.box(c, "wall", lo, 0.0, z0, hi, hv, z1)
	D.box(c, "wall", lo, hv, z0, hi, hv + 0.25, z1)
	for q in n:
		var a := z0 + float(q) * w
		_room(c, lo + 0.25, hi - 0.25, a + 0.25, a + w - 0.25, hv, q + 1)
		var fx := xa
		D.arch(c, a + w * 0.5, minf(fx, fx + side * 0.375) - 0.1, maxf(fx, fx + side * 0.375) + 0.1, 1.25, 2.25, 0.125, true)
	c.add_struct(c.vi(lo), c.vk(z0), c.vi(hi), c.vk(z1), c.gy, c.vy(hv + 0.25), 0.9)
	c.take((lo + hi) * 0.5, (z0 + z1) * 0.5, depth * 0.5, (z1 - z0) * 0.5)


## Stalls under a roof that leans on the wall: posts, a manger along the back, straw, a beam between beasts.
static func _stable(c: PoiCanvas, x: float, z0: float, z1: float, side: float) -> void:
	var depth := 3.25
	var n := maxi(int((z1 - z0) / 2.5), 3)
	var w := (z1 - z0) / float(n)
	var steps := int(depth * 4.0)
	for s in steps:
		var xx := x - side * (float(s) + 0.5) * 0.25
		var y := lerpf(3.1, 2.4, float(s) / float(steps))
		if c.state == "ruined" and c.h(s / 3, 51) < 0.6:
			continue
		D.box(c, "roof", xx - 0.125, y, z0 - 0.25, xx + 0.125, y + 0.25, z1 + 0.25)
	var fx := x - side * (depth - 0.25)
	for q in n + 1:
		var z := z0 + float(q) * w
		D.rod(c, "timber", Vector3(fx, 0.0, z), Vector3(fx, 2.4, z), 2)
		D.rod(c, "timber", Vector3(x - side * 0.25, 3.0, z), Vector3(fx, 2.4, z), 1)
		if q < n and q > 0:
			D.rod(c, "timber", Vector3(x - side * 0.5, 1.0, z), Vector3(fx, 1.0, z), 1)
	D.rod(c, "timber", Vector3(fx, 2.3, z0), Vector3(fx, 2.3, z1), 1)
	var mx := x - side * 0.45
	D.box(c, "plank", mx - 0.3, 0.5, z0, mx + 0.3, 1.0, z1)
	D.box(c, "straw", mx - 0.175, 0.875, z0 + 0.125, mx + 0.175, 1.0 + 0.125, z1 - 0.125)
	for q3 in n:
		D.box(c, "timber", mx - 0.3, 0.0, z0 + float(q3) * w, mx + 0.3, 0.5, z0 + float(q3) * w + 0.25)
		D.patch(c, "straw", x - side * 1.9, z0 + (float(q3) + 0.5) * w, 1.1, 0.9)
	c.add_struct(c.vi(minf(x, fx)), c.vk(z0), c.vi(maxf(x, fx)), c.vk(z1), c.gy, c.vy(3.4), 0.9)
	c.take(x - side * depth * 0.5, (z0 + z1) * 0.5, depth * 0.5 + 0.2, (z1 - z0) * 0.5)
	D.beast(c, "mount", x - side * 2.0, z0 + (z1 - z0) / float(n) * 0.5, -side * PI * 0.5)


## The well under its roof, or a round basin; a long trough and a rail beside it.
static func _heart(c: PoiCanvas, x: float, z: float) -> void:
	if c.r01() < 0.55:
		D.put(c, "well", x, z)
	else:
		var i := c.vi(x)
		var k := c.vk(z)
		c.ring("stone", i, k, 13.0, 10.5, c.gy, c.gy + 4, 8)
		c.disc("water", i, k, 10.5, c.gy, c.gy + 2, 1)
		c.disc("stone", i, k, 2.5, c.gy, c.gy + 9, 2)
		c.disc("accent", i, k, 3.5, c.gy + 10, c.gy + 10, 1)
		c.take(x, z, 1.8, 1.8)
	D.trough(c, x, z - 2.8, 3.0)
	D.hitch(c, x + 4.0, z, 3.0, false)
	c.hook("well", Vector3(x, 0.0, z + 1.9))


static func _bales(c: PoiCanvas, x: float, z: float) -> void:
	for q in c.rint(4, 7):
		var bx := x + c.rrange(-1.4, 1.4)
		var bz := z + c.rrange(-4.0, 4.0)
		if not c.is_free(bx, bz, 0.5, 0.4):
			continue
		var y := 0.0
		for t in c.rint(1, 2):
			D.box(c, ["canvas", "hide", "cloth"][(q + t) % 3], bx - 0.5, y, bz - 0.375, bx + 0.5, y + 0.5, bz + 0.375)
			D.box(c, "rope", bx - 0.1, y, bz - 0.375, bx + 0.1, y + 0.5, bz + 0.375)
			y += 0.5
		c.take(bx, bz, 0.5, 0.4)


static func _guests(c: PoiCanvas, spec: Dictionary, hx: float, hz: float, gx: float, stable_side: float) -> void:
	var fz := hz - 5.2
	if D.alive(c):
		D.put(c, "fire", gx * 0.4 - stable_side * 4.2, fz)
		for a: float in [0.6, 2.4, 4.0]:
			var p := Vector2(gx * 0.4 - stable_side * 4.2 + cos(a) * 1.7, fz + sin(a) * 1.5)
			D.box(c, "cloth" if a < 1.0 else "hide", p.x - 0.5, 0.0, p.y - 0.375, p.x + 0.5, 0.125, p.y + 0.375)
	if not D.looted(spec):
		_bales(c, -stable_side * (hx - 5.5), hz - 4.5)
		for q in c.rint(1, 2):
			for _t in 10:
				var x := c.rrange(-hx + 4.5, hx - 5.5)
				var z := c.rrange(-1.5, hz - 4.0)
				if c.is_free(x, z, 2.8, 1.2):
					D.put(c, D.CART, x, z)
					break
	else:
		D.put(c, D.CART, -stable_side * 4.0, 3.2, 0, {"broken": true})
	D.own_thing(c, spec, [Vector2(-7.4, hz + 1.7), Vector2(9.6, hz + 1.8), Vector2(-stable_side * 4.4, -1.6), Vector2(-9.4, hz + 1.6)])
	# Without the wall: a hitching rail and a trough for who does not come in.
	D.hitch(c, gx + 6.0, hz + 1.6, 3.0)
	D.trough(c, gx + 6.0, hz + 2.4, 2.5)
	D.lamp_post(c, gx - 4.0, hz + 1.8)
