extends RefCounted
## The skyshard isle: a piece of land afloat over the hollow it was torn from, torn chains and roots hanging off it, stones of the
## same fall for a stair round it; on top a tree with ribbons, a hut, or a ruin, and what somebody carried up and did not carry down.

const K := preload("res://world/pois/bodies/sk/shapes.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	K.begin(c, spec)
	K.role(c, "under", [])
	K.role(c, "vein", ["arcanevein"], true)
	var plan := K.plan(c, ["a tree", "a hut", "a ruin", "a pond", "an orchard", "a ring of stones"])
	var rad := c.rrange(4.0, 5.9)
	var high := c.rrange(6.2, 9.8)
	K.isle(c, 0, high, 0, rad, c.rrange(0.5, 1.05) * minf(rad, high - 2.4), c.rrange(0.62, 1.0))
	K.front(c, spec, 0.0, 6.6)
	# the hollow: bare soil, a broken lip, open to the way in
	K.ground(c, "soil", "path", 0, 0, rad, rad * 0.95, 0.3)
	for i in 11:
		var a := TAU * float(i) / 11.0 + c.rrange(-0.1, 0.1)
		if absf(angle_difference(a, PI * 0.5)) > 0.95:
			K.blob(c, "under", Vector3(cos(a) * rad * 0.98, 0.05, sin(a) * rad * 0.95), Vector3(c.rrange(0.35, 0.8), c.rrange(0.25, 0.6), c.rrange(0.35, 0.7)), 0.4)
	# it floats; what once held it hangs off it: chains with nothing at their ends, each torn at another height, one within reach
	for k in 3:
		var a2 := PI * 0.5 + TAU * float(k + 1) / 4.0 + c.rrange(-0.25, 0.25)
		var top := Vector3(cos(a2) * rad * 0.8, high - 0.8, sin(a2) * rad * 0.8)
		K.chain(c, top, top - Vector3(0, c.rrange(2.0, high - 2.2), 0))
	for k in 7:                                                      # and roots, feeling for the ground they had
		var a6 := K.GOLDEN * float(k) + 0.7
		var r6 := rad * c.rrange(0.25, 0.7)
		var from := Vector3(cos(a6) * r6, high - 1.6, sin(a6) * r6)
		K.limb(c, "bark", PackedVector3Array([from, from + Vector3(c.rrange(-0.3, 0.3), -1.6, c.rrange(-0.3, 0.3)), from + Vector3(c.rrange(-0.5, 0.5), -c.rrange(2.6, 4.4), c.rrange(-0.5, 0.5))]), 0.11, 0.07)
	var hang := Vector3(c.rrange(-0.7, 0.7), 0, rad * 0.62)
	K.chain(c, hang + Vector3(0, high - 0.9, 0), hang + Vector3(0, 1.5, 0))
	if PoiBody.did(spec, "ritual"):                                  # a ribbon tied where he let go
		for e in range(-4, 6):
			c.fill("cloth", c.vi(hang.x) + e, c.vy(2.0), c.vk(hang.z) - 4, c.vi(hang.x) + e, c.vy(2.0) + 1, c.vk(hang.z) + 5)
		c.fill("cloth", c.vi(hang.x) + 1, c.vy(1.3), c.vk(hang.z) + 5, c.vi(hang.x) + 2, c.vy(2.0), c.vk(hang.z) + 5)
	c.hook("act:ritual", Vector3(hang.x, 0, hang.z + 1.0), PI)
	K.seat(c, "stone", -signf(hang.x + 0.01) * 2.4, rad * 0.62, -signf(hang.x + 0.01) * -0.5)
	if PoiBody.did(spec, "rest"):
		c.ring("stone", c.vi(-signf(hang.x + 0.01) * 0.9), c.vk(rad * 0.62), 3.4, 2.2, c.gy, c.gy)
		c.disc("ash", c.vi(-signf(hang.x + 0.01) * 0.9), c.vk(rad * 0.62), 2.0, c.gy, c.gy, 1)
	c.hook("beast:goat", Vector3(1.4, high, -1.9), 2.2)
	# the stair: each stone lies on the next, one voxel higher (more holds a man's foot), round to the rim
	var turn := 1.0 if c.r01() < 0.5 else -1.0
	var r0 := rad + 1.9
	var n := ceili(high / 0.125)
	var a0 := PI * 0.5 - turn * 0.5
	if K.land(spec, cos(a0) * r0, sin(a0) * r0) < -0.1:             # where the land falls away: a floor from the spot to its foot
		c.fill("path", c.vi(cos(a0) * (r0 + 0.9)), c.gy - 1, c.vk(4.6), c.cx, c.gy - 1, c.vk(6.5))
		K.front(c, spec, cos(a0) * r0, 6.9)
		c.hook("way", Vector3(cos(a0) * r0, K.land(spec, cos(a0) * r0, 10.3), 10.3))
	const LANDING := 6                                                    # level stones from the round in over the rim
	for k in n + LANDING:
		var t := minf(float(k + 1) / float(n), 1.0)
		var a3 := a0 - turn * float(mini(k, n)) * 0.37 / r0
		var d := lerpf(r0, rad - 1.0, maxf(float(k + 1 - n) / float(LANDING), 0.0))
		var o := K.at(c, cos(a3) * d, high * t, sin(a3) * d)
		var under := c.rrange(3.0, 7.0)
		var r := c.rrange(5.4, 6.6)
		if posmod(k, 2) == 0:                                      # the body of every other one hangs lower
			c.disc("under", int(o.x), int(o.z), r * 0.4, int(o.y - 1.0 - under), int(o.y) - 4, 9)
			c.disc("under", int(o.x), int(o.z), r * 0.8, int(o.y) - 3, int(o.y) - 2, 2)
		if posmod(k, 9) == 0 or k == n - 1 or k == n + LANDING - 1:
			c.hook("way", Vector3(cos(a3) * d, high * t, sin(a3) * d))
		c.disc("stone" if posmod(k >> 1, 5) != 0 else "moss", int(o.x), int(o.z), r, int(o.y) - 1, int(o.y) - 1, 1)
	c.clear(int(K.at(c, -9.0, 0, 0).x), c.vy(high), 2, int(K.at(c, 9.0, 0, 0).x), c.sy - 2, c.sz - 3)       # nothing of the stair stands over the turf
	c.hook("steps", Vector3(cos(a0) * r0, 0.0, sin(a0) * r0))
	c.hook("inside", Vector3(cos(a0 - turn * float(n) * 0.37 / r0) * (rad - 1.2), high, sin(a0 - turn * float(n) * 0.37 / r0) * (rad - 1.2)))
	match plan:
		0:
			_tree(c, Vector3(0.3, high, -0.6))
		1:
			_hut(c, high)
		3:                                                         # a pond that ought to have run out, reeds, a heron's stone
			var o3 := K.at(c, 0.6, high, -0.9)
			c.ring("stone", int(o3.x), int(o3.z), 14.0, 12.0, int(o3.y) - 1, int(o3.y) - 1)
			c.disc("water", int(o3.x), int(o3.z), 12.0, int(o3.y) - 1, int(o3.y) - 1, 1)
			for q in 26:
				var a9 := c.rrange(2.6, 5.6)
				c.fill("leaf", int(o3.x) + int(cos(a9) * 13.0), int(o3.y), int(o3.z) + int(sin(a9) * 13.0), int(o3.x) + int(cos(a9) * 13.0), int(o3.y) + c.rint(4, 11), int(o3.z) + int(sin(a9) * 13.0))
			K.blob(c, "stone", Vector3(0.6, high + 0.2, -0.9), Vector3(0.5, 0.5, 0.4), 0.2)
		4:                                                         # three small trees in a row, one felled
			for q in 3:
				var p9 := Vector3(-2.2 + 2.0 * float(q), high, -1.4)
				if q == 1:
					K.taper(c, "bark", p9, p9 + Vector3(0, 0.4, 0), 0.24, 0.22)
					K.taper(c, "bark", p9 + Vector3(0.3, 0.2, 0.7), p9 + Vector3(1.9, 0.25, 1.6), 0.2, 0.14)
					continue
				K.taper(c, "bark", p9 - Vector3(0, 0.3, 0), p9 + Vector3(0.1, 1.5, 0), 0.2, 0.14)
				K.blob(c, "leaf", p9 + Vector3(0.1, 2.1, 0), Vector3(1.0, 0.8, 1.0), 0.45)
				for f in 5:
					K.blob(c, "accent", p9 + Vector3(cos(float(f) * 1.3) * 0.9, 2.0 + 0.2 * float(posmod(f, 2)), sin(float(f) * 1.3) * 0.9), Vector3(0.14, 0.14, 0.14), 0.0)
		5:
			for q in 6:
				var a10 := TAU * (float(q) + 0.5) / 6.0
				var p10 := Vector3(cos(a10) * 2.3, high - 0.2, -0.4 + sin(a10) * 2.3)
				K.taper(c, "stone", p10, p10 + Vector3(c.rrange(-0.2, 0.2), c.rrange(1.2, 2.6), c.rrange(-0.2, 0.2)), 0.34, 0.24)
			K.blob(c, "stone2", Vector3(0, high + 0.25, -0.4), Vector3(0.9, 0.35, 0.6), 0.1)
		_:
			for k in 7:
				var a5 := lerpf(0.7, TAU - 0.7, float(k) / 6.0) + PI * 0.5
				var hh := c.rrange(0.8, 3.4)
				var p := Vector3(cos(a5) * 2.5, high, -0.3 + sin(a5) * 2.5)
				var o2 := K.at(c, p.x, p.y, p.z)
				c.disc("stone", int(o2.x), int(o2.z), 3.2, int(o2.y), int(o2.y + hh * K.INV), 3)
				if k < 5 and hh > 2.2:                               # a length of the ring it bore
					var a6 := a5 + TAU / 14.0
					K.taper(c, "stone2", p + Vector3(0, hh, 0), Vector3(cos(a6) * 2.5, high + hh, -0.3 + sin(a6) * 2.5), 0.28, 0.24)
			K.box(c, "stone2", Vector3(0.9, high, 0.9), Vector3(1.7, 0.4, 0.6))
	K.chest(c, -1.9 if plan != 1 else 2.6, high, 1.6, PoiBody.marked(spec, "looted"))
	for i in int(rad * 7.0):                                       # grass and flowers of its own
		var a7 := c.rrange(0.0, TAU)
		var d7 := rad * 0.86 * sqrt(c.r01())
		var i7 := c.vi(cos(a7) * d7)
		var k7 := c.vk(sin(a7) * d7)
		var y7 := c.vy(high)
		if c.vol.get_voxel(i7, y7, k7) == 0 and c.vol.get_voxel(i7, y7 - 1, k7) != 0:
			c.fill("ground" if posmod(i, 4) != 0 else "accent", i7, y7, k7, i7, y7 + posmod(i, 3), k7)
	K.oddity(c, ["boat", "ladder", "wheel", "dog", "door"], Vector2(10.5, 10.5))
	K.finish(c, spec)


static func _tree(c: PoiCanvas, p: Vector3) -> void:
	K.taper(c, "bark", p - Vector3(0, 0.4, 0), p + Vector3(0.3, 2.3, 0.1), 0.42, 0.28)
	for k in 6:
		var a := K.GOLDEN * float(k)
		var tip := p + Vector3(cos(a) * 1.5, 2.9 + 0.35 * float(posmod(k, 3)), sin(a) * 1.5)
		K.taper(c, "bark", p + Vector3(0.25, 1.9, 0.1), tip, 0.18, 0.08)
		K.blob(c, "leaf", tip + Vector3(0, 0.35, 0), Vector3(1.15, 0.85, 1.15), 0.5)
	K.blob(c, "leaf", p + Vector3(0.2, 4.0, 0), Vector3(1.5, 1.0, 1.5), 0.45)
	for k in 5:                                                       # ribbons of those who came up
		var a2 := TAU * float(k) / 5.0
		var o := K.at(c, p.x + 0.12 + cos(a2) * 0.45, p.y + 1.5, p.z + sin(a2) * 0.45)
		c.fill(["cloth", "canvas", "accent"][posmod(k, 3)], int(o.x), int(o.y) - 4, int(o.z), int(o.x), int(o.y), int(o.z))


static func _hut(c: PoiCanvas, high: float) -> void:
	var o := K.at(c, 0, high, -0.7)
	var i := int(o.x)
	var y := int(o.y)
	var k := int(o.z)
	const W := 13
	const D := 11
	const H := 17
	c.bands("plank", i - W, y, k - D, i + W, y + H, k + D, 2)
	c.clear(i - W + 1, y + 1, k - D + 1, i + W - 1, y + H, k + D - 1)
	for s: int in [-W, W]:
		for t: int in [-D, D]:
			c.fill("timber", i + s, y, k + t, i + s + (1 if s < 0 else 0), y + H, k + t)
	c.clear(i - 4, y + 1, k + D - 1, i + 4, y + 16, k + D)             # the door, open; a window either side
	for s: int in [-W, W]:
		c.clear(i + s, y + 7, k - 3, i + s, y + 11, k + 3)
	for q in W + 3:                                                   # a steep roof with a bitten edge
		c.bands("roof", i - W - 2 + q, y + H + 1 + q, k - D - 3, i - W - 2 + q, y + H + 2 + q, k + D + 3, 2)
		c.bands("roof", i + W + 2 - q, y + H + 1 + q, k - D - 3, i + W + 2 - q, y + H + 2 + q, k + D + 3, 2)
		for t: int in [-D, D]:
			c.fill("plank", i - W + q, y + H + q, k + t, i + W - q, y + H + 1 + q, k + t)
	c.fill("cloth", i - 11, y + 3, k - 9, i - 3, y + 4, k - 3)          # a bed under the slope
	c.fill("plank", i - 11, y + 1, k - 9, i - 3, y + 2, k - 3)
	c.fill("lamp", i + 8, y + 9, k - 9, i + 8, y + 10, k - 9)
	c.fill(K.DULL, i + 8, y + 11, k - 10, i + 8, y + 11, k - 9)
	c.light(c.at_m(i + 6, y + 9, k - 6), K.glow("lamp"), 1.0, 5.0)
