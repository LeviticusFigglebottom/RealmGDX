extends RefCounted
## A host's camp by the road (WarPlaces: only where a host of the Chronicle lies). Front (+Z): the pickets' gap in a line of stakes, a
## beaten way up between the tents, the cooks' fire in the middle, the captain's tent and the standard at the head of it.
##   seed     how many tents to a row, which side the horses stand, the captain's tent striped or plain, where the wagon is
##   card     help: wood split and stacked and full butts by the fire
##   state    abandoned (the host has gone): trodden squares, ash, a broken pole

const S := preload("res://world/pois/setpieces/poi_setpiece_grammar.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var y := S._symbols()
	var side := 1.0 if c.h(1, 2) < 0.5 else -1.0
	var gone := String(spec["state"]) in ["abandoned", "ruined"]
	var rows := 3 + (1 if c.h(3, 1) < 0.5 else 0)
	_way(c, side)
	for r in rows:
		var z := 5.2 - 3.6 * r
		for s: float in [-1.0, 1.0]:
			for k in 2:
				var x := s * (4.0 + 3.5 * k) + (c.h(r, k, int(s) + 3) - 0.5) * 0.5
				if s == side and k == 1 and r < 2:
					continue                                     # the horses' ground
				if gone:
					_print(c, x, z)
				else:
					y.draw("tent", c, x, z, 1 if s < 0.0 else 3, {"w": 1.9, "d": 2.5, "h": 1.5 + 0.2 * c.h(r, k, 9)})
	if gone:
		y.draw("fire", c, 0.0, 0.5, 0, {"r": 0.8})
		c.beam("timber", Vector3(c.vi(-1.0), c.gy, c.vk(-8.0)), Vector3(c.vi(2.2), c.gy + 3, c.vk(-7.0)), 2)
		return
	# The captain's: larger, a floor of boards before it, the standard beside.
	y.draw("tent", c, 0.0, -8.6, 0, {"w": 3.6, "d": 3.6, "h": 2.5})
	c.bands("plank", c.vi(-1.4), c.gy - 1, c.vk(-6.4), c.vi(1.4), c.gy - 1, c.vk(-5.4), 2)
	y.draw("banner", c, 2.9, -6.2, 0, {"h": 6.4})
	y.draw("banner", c, -2.9, -6.2, 0, {"h": 3.6})
	# The cooks: the fire, a pot on three legs, the butts, the wood.
	y.draw("fire", c, 0.0, 0.5, 0, {"r": 0.8})
	for q in 3:
		var a := TAU * q / 3.0
		c.beam("iron", Vector3(c.vi(cos(a) * 0.9), c.gy, c.vk(0.5 + sin(a) * 0.9)), Vector3(c.cx, c.gy + 13, c.vk(0.5)), 1)      # theme-lint: ok (a palette role of PoiStyle)
	c.disc("iron", c.cx, c.vk(0.5), 2.6, c.gy + 5, c.gy + 8, 1)      # theme-lint: ok (a palette role of PoiStyle)
	c.light(Vector3(0.0, 0.7, 0.5), Color(String(PoiBody.row("war_camp").get("ember", "white"))), 1.8, 9.0)
	var helped := PoiBody.did(spec, "help")
	for n in (9 if helped else 3):
		var lvl := n / 5
		c.beam("bark", Vector3(c.vi(-side * 2.2) - 4, c.gy + 1 + lvl * 3, c.vk(0.9) + (n % 5) * 3), Vector3(c.vi(-side * 2.2) + 4, c.gy + 1 + lvl * 3, c.vk(0.9) + (n % 5) * 3), 2)
	for n in 2:
		var bz := c.vk(-0.9) - n * 7
		c.ring("plank", c.vi(-side * 2.2), bz, 3.0, 2.0, c.gy, c.gy + 6)
		c.disc("stone2", c.vi(-side * 2.2), bz, 2.0, c.gy, c.gy + (5 if helped else 1), 1)
	c.hook("act:help", Vector3(-side * 1.15, 0.0, 1.0), -side * PI * 0.5)
	c.hook("person:cook", Vector3(side * 1.5, 0.0, 0.2), -side * PI * 0.5)
	# The horse line: two posts, a rope, hay.
	var hx := side * 7.8
	c.post("timber", c.vi(hx), c.vk(6.6), c.gy + 9, 2)
	c.post("timber", c.vi(hx), c.vk(0.4), c.gy + 9, 2)
	c.beam("rope", Vector3(c.vi(hx), c.gy + 8, c.vk(6.6)), Vector3(c.vi(hx), c.gy + 8, c.vk(0.4)), 1)
	c.blob("straw", Vector3(c.vi(hx + side * 1.4), c.gy + 2, c.vk(3.4)), Vector3(4.0, 3.0, 7.0), 0.3)
	c.hook("beast:horse_a", Vector3(hx - side * 1.6, 0.0, 5.0), side * PI * 0.5)      # theme-lint: ok (hook names of its row)
	c.hook("beast:horse_b", Vector3(hx - side * 1.6, 0.0, 2.2), side * PI * 0.5)      # theme-lint: ok (hook names of its row)
	y.draw("crates", c, -side * 10.6, -2.0, 0, {"n": 3})
	y.draw("barrels", c, side * 10.4, -4.4, 0, {"n": 3})
	y.draw("weapons", c, 3.4, 8.3, 0, {})
	# The front: stakes leaning out, a gap for the way, a picket at it.
	for s2: float in [-1.0, 1.0]:
		var i := c.vi(s2 * 1.9)
		while absf(float(i - c.cx)) * PoiCanvas.S < 12.0:
			var h0 := 8 + c.rint(0, 3)
			c.beam("timber", Vector3(i, c.gy - 1, c.vk(9.6)), Vector3(i, c.gy + h0, c.vk(10.3)), 1)
			i += int(s2) * 4
	c.hook("person:picket", Vector3(1.4, 0.0, 9.2), 0.0)
	c.hook("person:man", Vector3(-1.5, 0.0, -4.4), 0.4)


static func _way(c: PoiCanvas, side: float) -> void:
	for k in range(c.vk(-6.8), c.vk(11.4)):
		for i in range(c.vi(-9.5), c.vi(9.5) + 1):
			var dx := absf(float(i - c.cx)) * PoiCanvas.S
			var worn := 1.0 - dx / 2.4 if signf(float(i - c.cx)) != side else 1.0 - dx / 5.0
			if worn + (VoxelVolume.value_noise(float(i) / 8.0, float(k) / 8.0, c.seed_v) - 0.5) * 0.9 > 0.12:
				var g := c.ground_at(i, k) - 1
				c.fill_id(c.shade("path", i / 3, k / 3), i, g, k, i, g, k)


## Where a tent stood.
static func _print(c: PoiCanvas, x: float, z: float) -> void:
	for k in range(c.vk(z - 1.2), c.vk(z + 1.2)):
		for i in range(c.vi(x - 0.9), c.vi(x + 0.9)):
			if c.h(i, k) < 0.8:
				c.fill_id(c.shade("straw", i / 2, k / 2), i, c.gy - 1, k, i, c.gy - 1, k)
