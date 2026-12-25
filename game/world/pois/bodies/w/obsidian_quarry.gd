extends RefCounted
## The obsidian quarry: a face of black glass worked back in benches, its columns split and shining, ladders from bench
## to bench, a sheer-legs over the blocks; before it the knapping floor under an awning: anvil stones, hammers of antler,
## a drift of flakes, blades laid out on hides, cores in baskets. The face stands at the back (-Z). `used.robbed`: the
## hides lie empty. Three of a kind differ in the benches, the run of the face and where the knappers sit.

const D := preload("res://world/pois/bodies/w/w_draw.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var side := 1.0 if c.r01() < 0.5 else -1.0
	var benches := c.rint(2, 3)
	_face(c, benches, D.of_seed(spec, 71), D.of_seed(spec, 72))
	D.patch(c, "ash", 0.0, 1.0, 11.0, 7.5)
	c.take(0.0, 9.0, 0.9, 3.0)
	side = -1.0 if D.of_seed(spec, 71) > 0.5 else 1.0          # the hut and the derrick on the open side
	_ladder(c, -side * 4.0, -2.6, 2.0)
	if D.of_seed(spec, 73) < 0.6:
		_derrick(c, side * c.rrange(4.6, 7.8), c.rrange(-0.4, 1.2))
	_floor(c, -side * 5.2, 5.4, spec)
	for q in 9 + 4 * int(D.did(spec, "help")):
		var x := c.rrange(-11.0, 11.0)
		var z := c.rrange(-1.5, 9.5)
		if c.is_free(x, z, 0.8, 0.8):
			_block(c, x, z, c.rrange(0.4, 0.8))
	D.put(c, "hut", side * c.rrange(7.4, 9.4), c.rrange(5.2, 8.2), 0, {"w": c.rrange(3.2, 4.8), "d": c.rrange(2.8, 3.8), "h": c.rrange(2.0, 2.7), "walls": "stone" if c.r01() < 0.6 else "culture", "windows": 1,
		"round": D.of_seed(spec, 74) < 0.35, "roof": "gable" if c.r01() < 0.6 else "flat"})
	D.own_thing(c, spec, [Vector2(side * 4.4, 9.6), Vector2(side * 11.4, 1.6), Vector2(side * 3.6, 5.6), Vector2(-side * 1.9, 2.4)])
	D.barrow(c, side * 2.4, 2.4, "dark" if D.alive(c) else "")
	D.tool(c, side * 3.8, -1.6, D.METAL, 1.25)
	D.lamp_post(c, -side * 1.6, 8.8)
	D.act(c, "help", -side * 1.6, -0.6, PI)
	D.person(c, "knapper", -side * 5.0, 5.5)
	D.act(c, "buy", -side * 5.2, 9.2, PI)
	D.way(c, spec, 0.75)


## The glass itself: the shared dark, broken by grey glints where a flake went. Columns of five or six voxels.
static func _face(c: PoiCanvas, benches: int, horn: float, high: float) -> void:
	var phase := c.rrange(0.0, TAU)
	var step_h := lerpf(3.8, 6.2, high) / float(benches)
	for i in range(c.vi(-13.0), c.vi(13.0)):
		var x := (float(i - c.cx) + 0.5) * PoiCanvas.S
		var col := int(floor(x / 0.875))
		var run := -3.4 + sin(x * 0.28 + phase) * 1.2 + c.h(col, 1, 91) * 0.7 - pow(absf(x) / 13.0, 3.0) * 4.0
		var arm := (x if horn > 0.5 else -x) - lerpf(6.5, 10.5, fposmod(horn * 2.0, 1.0))
		if arm > 0.0 and high < 0.75:                  # one flank comes forward, so that the floor lies in a corner of the glass
			run += minf(arm * 2.2, 6.5)
		for k in range(c.vk(-11.6), c.vk(3.4)):
			var z := (float(k - c.cz) + 0.5) * PoiCanvas.S
			var cell := int(floor((z + float(col % 2) * 0.4375) / 0.875))
			var back := run - (float(cell) * 0.875 + 0.4375)
			if back < 0.0:
				continue
			var bench := mini(int(back / 1.9) + 1, benches)
			var rim := clampf(minf((13.0 - absf(x)) / 2.4, (z + 11.6) / 1.4), 0.0, 1.0)
			var hv := (float(bench) * step_h + (c.h(col, cell, 92) - 0.4) * 0.7) * rim
			var top := int(hv * PoiCanvas.INV)
			if top < 1:
				continue
			# Whole columns in one shade, dark joints between them, a glint where a flake went.
			if posmod(i - int(floor(float(col) * 0.875 * PoiCanvas.INV)) - c.cx, 7) == 0:
				c.fill_id(c.shade("dark", 1), i, c.gy, k, i, c.gy + top - 1, k)
			else:
				var y := 0
				while y < top:
					var shine := c.h(col * 5 + y / 14, cell, 93)
					var role := "rubble" if shine < 0.62 else ("stone2" if shine < 0.88 else D.METAL)
					c.fill_id(c.shade(role, col, cell, y / 14), i, c.gy + y, k, i, c.gy + mini(y + 14, top) - 1, k)
					y += 14
			if bench == benches and rim > 0.7 and c.h(col, cell, 94) < 0.6:
				c.fill_id(c.shade("ground", col, cell), i, c.gy + top, k, i, c.gy + top, k)
	c.restand(c.vi(-13.0), c.vk(-11.6), c.vi(13.0), c.vk(3.4))


static func _ladder(c: PoiCanvas, x: float, z: float, hv: float) -> void:
	for s: float in [-0.25, 0.25]:
		D.rod(c, "timber", Vector3(x + s, 0.0, z + 0.9), Vector3(x + s, hv + 1.0, z - 0.6), 1)
	for q in 8:
		var t := (float(q) + 0.5) / 8.0
		D.rod(c, "timber", Vector3(x - 0.25, (hv + 1.0) * t, z + 0.9 - 1.5 * t), Vector3(x + 0.25, (hv + 1.0) * t, z + 0.9 - 1.5 * t), 1)


static func _derrick(c: PoiCanvas, x: float, z: float) -> void:
	if c.state == "ruined":
		return
	var head := Vector3(x, 5.6, z)
	for p: Vector2 in [Vector2(-1.4, 1.3), Vector2(1.4, 1.3), Vector2(0.0, -1.7)]:
		D.rod(c, "timber", Vector3(x + p.x, 0.0, z + p.y), head, 2)
	D.rod(c, "rope", Vector3(x, 1.8, z), Vector3(x, 5.5, z), 1)
	D.box(c, "dark", x - 0.5, 1.0, z - 0.4, x + 0.5, 1.75, z + 0.4)
	D.box(c, "rope", x - 0.5, 1.75, z - 0.0625, x + 0.5, 1.875, z + 0.0625)
	c.take(x, z, 1.7, 1.9)


static func _block(c: PoiCanvas, x: float, z: float, r: float) -> void:
	c.blob("rubble", Vector3(c.vi(x), c.gy + 1, c.vk(z)), Vector3(r * 8.0, r * 6.0, r * 7.0), 0.5)
	c.fill(D.METAL, c.vi(x), c.gy + int(r * 5.0), c.vk(z), c.vi(x) + 1, c.gy + int(r * 5.0), c.vk(z) + 1)
	c.take(x, z, r, r)


static func _floor(c: PoiCanvas, x: float, z: float, spec: Dictionary) -> void:
	# The drift of flakes: thick by the anvils, thinning outward.
	for i in range(c.vi(x - 3.6), c.vi(x + 3.6)):
		for k in range(c.vk(z - 2.8), c.vk(z + 3.0)):
			var d := Vector2(float(i - c.vi(x)) / 28.0, float(k - c.vk(z)) / 22.0).length()
			if d < 1.0 and c.h(i, k, 95) > d * 1.1:
				c.fill("dark" if c.h(i, k, 96) < 0.8 else D.METAL, i, c.gy, k, i, c.gy, k)
	for s: Vector2 in [Vector2(-1.3, -0.7), Vector2(0.9, -1.0), Vector2(0.1, 1.0)]:
		D.box(c, "stone", x + s.x - 0.3, 0.0, z + s.y - 0.3, x + s.x + 0.3, 0.5, z + s.y + 0.3)
		D.box(c, "hide", x + s.x - 0.9, 0.125, z + s.y - 0.3, x + s.x - 0.4, 0.375, z + s.y + 0.3)
		D.box(c, "dark", x + s.x - 0.125, 0.5, z + s.y - 0.125, x + s.x + 0.125, 0.75, z + s.y + 0.125)
		D.rod(c, "bone", Vector3(x + s.x + 0.4, 0.125, z + s.y), Vector3(x + s.x + 0.75, 0.125, z + s.y + 0.3), 1)
	for p: Vector2 in [Vector2(-2.6, -2.0), Vector2(2.4, -2.0), Vector2(-2.6, 1.7), Vector2(2.4, 1.7)]:
		D.rod(c, "timber", Vector3(x + p.x, 0.0, z + p.y), Vector3(x + p.x, 2.5 if p.y > 0.0 else 3.0, z + p.y), 1)
	if c.state != "ruined":
		for k2 in range(c.vk(z - 2.2), c.vk(z + 2.0)):
			var t := float(k2 - c.vk(z - 2.2)) / float(c.vk(z + 2.0) - c.vk(z - 2.2))
			for i2 in range(c.vi(x - 2.8), c.vi(x + 2.7)):
				var u := float(i2 - c.vi(x - 2.8)) / float(c.vi(x + 2.7) - c.vi(x - 2.8))
				var y := 3.0 - 0.5 * t - 0.3 * sin(u * PI)
				c.fill("canvas" if (i2 / 6) % 2 == 0 else "cloth", i2, c.vy(y), k2, i2, c.vy(y) + 1, k2)
	# What is for sale, laid out on a hide before the awning.
	D.box(c, "hide", x - 1.6, 0.0, z + 2.3, x + 1.6, 0.125, z + 3.3)
	if D.alive(c) and not D.looted(spec):
		for q in 8 - int(D.did(spec, "buy")):
			D.box(c, "dark", x - 1.45 + float(q) * 0.375, 0.125, z + 2.45, x - 1.3 + float(q) * 0.375, 0.25, z + 2.45 + (0.75 if q % 3 == 0 else 0.4))
	c.take(x, z + 0.4, 3.2, 3.2)
