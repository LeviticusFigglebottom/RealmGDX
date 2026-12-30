extends RefCounted
## The besiegers' lines before a town of the country (WarPlaces: only while the Chronicle has it besieged). The bank and its wicker lie at
## the back (-Z), toward the walls; one walks up from the front past the diggers' shelters.
##   seed     how the bank bends and how far it reaches at either end, where it breaks for the bowmen, one shelter to three and where, the fire,
##            how high the standard is, which end the great shield on wheels stands
##   card     help: the ditch is longer by what he dug, fresh earth on the bank, more baskets
##   state    abandoned (the siege is over): the bank slumped, the wicker down, no shelters

const S := preload("res://world/pois/setpieces/poi_setpiece_grammar.gd")
const HALF := 13.0


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var y := S._symbols()
	var gone := String(spec["state"]) in ["abandoned", "ruined"]
	var side := 1.0 if c.h(1, 5) < 0.5 else -1.0
	var gap := (c.h(2, 2) - 0.5) * 8.0
	var helped := PoiBody.did(spec, "help")
	var ends := Vector2(-HALF + 5.0 * c.h(3, 3), HALF - 5.0 * c.h(4, 4))
	if side > 0.0:                                      # the end he digs at reaches all the way
		ends.y = HALF
	else:
		ends.x = -HALF
	# The bank, thrown up behind its own ditch, higher where there is time to dig.
	for i in range(c.vi(ends.x), c.vi(ends.y) + 1):
		var x := float(i - c.cx) * PoiCanvas.S
		var top := 1.25 + 0.35 * VoxelVolume.value_noise(float(i) / 14.0, 3.0, c.seed_v)
		if gone:
			top *= 0.55
		if absf(x - gap) < 0.9:
			top = 0.5                                     # where the bowmen shoot
		if not helped and x * side > HALF - 4.0:
			top *= 0.3                                    # not yet dug
		top *= clampf(minf(x - ends.x, ends.y - x) / 1.2, 0.0, 1.0)
		var o := _bend(c, x)
		for k in range(c.vk(-7.2 + o), c.vk(-3.6 + o)):
			var z := float(k - c.cz) * PoiCanvas.S
			var h := top - absf(z + 5.4 - o) * 0.85
			var g := c.ground_at(i, k)
			var n := int(roundf(h * PoiCanvas.INV))
			if n > 0:
				c.fill_id(c.shade("soil", i / 3, k / 3), i, g, k, i, g + n - 1, k)
			elif z - o > -4.6 and z - o < -3.7:
				c.fill_id(c.shade("soil", i / 3, k / 2), i, g - 1, k, i, g - 1, k)
	if not gone:
		_wicker(c, gap, side, helped, ends)
		# Shelters, one to three, never across the way from the fire to the digging.
		var spots := [side * (7.2 + 1.6 * c.h(5, 1)), -side * (3.8 + 0.9 * c.h(5, 2)), -side * (8.8 + 0.9 * c.h(5, 3))]
		for q in 1 + int(c.h(5, 4) * 3.0):
			var hx: float = spots.pop_at(int(c.h(5, q + 5) * 0.999 * spots.size()))
			y.draw("lean_to", c, hx, 1.4 + 1.8 * c.h(5, q + 8), 2, {"w": 2.8 + 1.0 * c.h(6, q), "d": 2.2, "h": 1.6 + 0.5 * c.h(7, q)})
		y.draw("fire", c, 0.0, 1.0, 0, {"r": 0.6})
		c.light(Vector3(0.0, 0.6, 1.0), Color(String((PoiStyle._json(S.DIR + "_u_lights.json").get("lights", {}) as Dictionary).get("fire", "white"))), 1.6, 8.0)
		y.draw("barrels", c, -side * (8.8 + 2.4 * c.h(8, 1)), 0.4 + 3.6 * c.h(8, 2), 0, {"n": 2})
		y.draw("weapons", c, -side * (2.6 + 3.0 * c.h(8, 3)), 4.2 + 0.8 * c.h(8, 4), 0, {})
		y.draw("banner", c, -side * (6.0 + 5.6 * c.h(8, 5)), -1.8, 0, {"h": 3.4 + 3.2 * c.h(8, 6)})
		_mantlet(c, side * (8.8 + 1.8 * c.h(8, 7)), -0.4 + 2.2 * c.h(8, 8))
		c.hook("person:watcher", Vector3(gap, 0.0, -3.2 + _bend(c, gap)), PI)
		c.hook("person:digger", Vector3(side * 7.4, 0.0, -2.8 + _bend(c, side * 7.4)), PI)
		c.hook("person:man", Vector3(1.3, 0.0, 1.7), -2.2)
	# The spades and baskets, where a hand is wanted.
	var at := side * 5.4
	var o2 := maxf(_bend(c, at), 0.0)
	for q in 2 + (3 if helped else 0):
		_basket(c, at - side * 0.9 * float(q % 3), -2.6 + o2 + 0.9 * float(q / 3), q < 2 and not helped)
	c.beam("timber", Vector3(c.vi(at + side * 0.8), c.gy, c.vk(-2.7 + o2)), Vector3(c.vi(at + side * 0.8), c.gy + 10, c.vk(-3.1 + o2)), 1)
	c.hook("act:help", Vector3(at, 0.0, -1.5 + o2), PI)


## How far forward of a straight line the bank lies at `x`: it follows the ground round the town, never quite the same.
static func _bend(c: PoiCanvas, x: float) -> float:
	return (0.5 + 0.7 * c.h(2, 6)) * sin(x / HALF * (1.5 + 2.6 * c.h(2, 7)) + TAU * c.h(2, 8)) + 0.4 * (c.h(2, 9) - 0.5)


## Hurdles of woven wicker on the bank's crown, on stakes.
static func _wicker(c: PoiCanvas, gap: float, side: float, helped: bool, ends: Vector2) -> void:
	var i := c.vi(ends.x + 1.2)
	while i < c.vi(ends.y - 1.2):
		var x := float(i - c.cx) * PoiCanvas.S
		var k := c.vk(-5.4 + _bend(c, x))
		if absf(x - gap) > 1.0 and (helped or x * side < HALF - 4.2):
			var y0 := _top(c, i, k)
			var up := 7 + c.rint(0, 2)
			for e in range(0, 8):                          # rods round stakes: over one, under the next, row by row
				var foot := mini(_top(c, i + e, k), y0)
				for t in range(foot, y0 + up):
					var stake := e % 4 == 0
					c.fill("bark" if stake else ("straw" if ((t / 2) + e / 4) % 2 == 0 else "plank"), i + e, t, k, i + e, t, k)
				if e % 4 == 0:
					c.fill("bark", i + e, y0 + up, k, i + e, y0 + up + 1, k)
		i += 8


static func _top(c: PoiCanvas, i: int, k: int) -> int:
	var y := c.ground_at(i, k)
	while c.vol.get_voxel(i, y, k) != 0 and y < c.gy + 24:
		y += 1
	return y


## A basket of earth, or an empty one.
static func _basket(c: PoiCanvas, x: float, z: float, empty: bool) -> void:
	c.ring("straw", c.vi(x), c.vk(z), 3.2, 2.2, c.gy, c.gy + 6)
	c.disc("soil", c.vi(x), c.vk(z), 2.2, c.gy, c.gy + (1 if empty else 6), 1)


## The great shield on two wheels, pushed before those who go up to the wall.
static func _mantlet(c: PoiCanvas, x: float, z: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	c.bands("plank", i - 8, c.gy + 3, k, i + 8, c.gy + 16, k + 1, 3)
	c.fill("iron", i - 8, c.gy + 6, k - 1, i + 8, c.gy + 6, k - 1)      # theme-lint: ok (a palette role of PoiStyle)
	c.fill("iron", i - 8, c.gy + 13, k - 1, i + 8, c.gy + 13, k - 1)      # theme-lint: ok (a palette role of PoiStyle)
	c.beam("timber", Vector3(i, c.gy + 13, k + 2), Vector3(i, c.gy, k + 11), 2)
	c.beam("timber", Vector3(i - 8, c.gy + 4, k + 4), Vector3(i + 8, c.gy + 4, k + 4), 2)
	for s: int in [-1, 1]:
		for a in 24:
			var t := TAU * a / 24.0
			c.fill("timber", i + s * 10, c.gy + 4 + int(roundf(sin(t) * 4.0)), k + 4 + int(roundf(cos(t) * 4.0)), i + s * 10, c.gy + 4 + int(roundf(sin(t) * 4.0)), k + 4 + int(roundf(cos(t) * 4.0)))
		c.fill("timber", i + s * 10, c.gy + 4, k, i + s * 10, c.gy + 4, k + 8)
