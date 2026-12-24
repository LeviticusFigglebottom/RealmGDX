extends RefCounted
## What the camp of felt tents leaves behind when the season has moved it (CampRounds): a round of trodden, paler ground where each tent
## stood, a hearth ring gone cold in the middle, the lines where the horses were tied, ruts of a cart, a peg or a strap forgotten.
## It follows the land; nothing on it is higher than a hand, and it holds nobody.


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var n := c.rint(4, 5)
	var ph := c.rrange(-0.12, 0.12)
	for q in n:                                             # the tents' own horseshoe, open to the way in (bodies/ct/nomad_camp.gd)
		var a := lerpf(-PI * 1.12, PI * 0.12, float(q) / float(n - 1)) + ph
		_patch(c, int(cos(a) * 80.0), int(sin(a) * 66.0) + 10, float(c.rint(17, 21)), "straw", 0.55)
	_patch(c, 0, 8, 17.0, "soil", 0.7)
	for q in 11:                                            # the hearth
		var a2 := TAU * float(q) / 11.0
		var i := c.cx + int(cos(a2) * 6.0)
		var k := c.cz + 8 + int(sin(a2) * 6.0)
		var y := c.ground_at(i, k)
		c.fill("rubble", i, y - 1, k, i + 1, y + c.rint(0, 1), k + 1)
	_patch(c, 0, 8, 4.0, "ash", 1.0)
	var s := -1 if c.r01() < 0.5 else 1
	for row in 2:                                           # where the horses stood
		for d in 9:
			var x := s * 74 + d * 3 - 12 + c.rint(-1, 1)
			_patch(c, clampi(x, -108, 108), 62 + row * 14 + c.rint(-2, 2), 2.2, "soil", 0.9)
	for side: int in [-3, 3]:                               # and the cart went out by the front
		for z in range(20, 100):
			if c.h(z, side, 7) < 0.7:
				_dab(c, -s * 20 + side + int(sin(float(z) * 0.05) * 5.0), z, "soil")
	for q in 3:                                             # forgotten
		var i2 := c.cx + c.rint(-70, 70)
		var k2 := c.cz + c.rint(-30, 60)
		c.fill("timber" if q else "hide", i2, c.ground_at(i2, k2) - 1, k2, i2 + (0 if q else 2), c.ground_at(i2, k2), k2 + 1)
	c.hook("act:track", Vector3(-float(s) * 2.5, float(c.ground_at(c.cx - s * 20, c.cz + 60) - c.gy) * 0.125, 7.5), PI)
	c.hook("act:rest", Vector3(0.0, float(c.ground_at(c.cx, c.cz + 24) - c.gy) * 0.125, 3.0), PI)


static func _patch(c: PoiCanvas, x: int, z: int, r: float, role: String, thick: float) -> void:
	for k in range(int(-r), int(r) + 1):
		for i in range(int(-r), int(r) + 1):
			if Vector2(i, k).length() <= r - c.h((x + i) / 3, (z + k) / 3, 5) * 2.0 and c.h(x + i, z + k, 9) < thick:
				_dab(c, x + i, z + k, role)


## One voxel of the ground's own top in another shade: nothing to stumble over.
static func _dab(c: PoiCanvas, x: int, z: int, role: String) -> void:
	var i := c.cx + x
	var k := c.cz + z
	if i < 2 or k < 2 or i > c.sx - 3 or k > c.sz - 3:
		return
	c.fill(role, i, c.ground_at(i, k), k, i, c.ground_at(i, k), k)
