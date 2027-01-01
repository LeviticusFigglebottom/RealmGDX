extends RefCounted
## The peat cuttings: a black face cut in steps through the raised moss, wet at its foot, the last turfs still in their
## row; before it the drying ground with footed turfs leaning in threes, walls and long stacks of dry ones, a plank road
## for the barrow, the cutters' shelter of turf, the winged spade standing in the face. The face stands at the back (-Z).
## Three of a kind differ in how the face runs, its steps, how far the summer's drying has come. `used.robbed`: no stacks.

const D := preload("res://world/pois/bodies/w/w_draw.gd")
const Green := preload("res://world/pois/bodies/poi_green.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var steps := c.rint(3, 4)
	var dry := c.r01()
	_face(c, steps, D.of_seed(spec, 61), D.of_seed(spec, 62))
	D.patch(c, "soil", 0.0, 2.0, 11.0, 7.0)
	var side := 1.0 if c.r01() < 0.5 else -1.0
	c.take(0.0, 9.0, 0.9, 2.4)
	c.take(-side * 2.0, -1.4, 0.7, 0.7)
	c.take(side * 6.4, 3.6, 0.6, 0.6)
	_road(c, side)
	_shelter(c, -side * 9.0, c.rrange(3.0, 8.2), side)
	if not D.looted(spec):
		_stack(c, side * 8.6, 5.6, c.rrange(3.6, 6.4), c.rrange(1.4, 2.0) - 0.375 * float(D.did(spec, "buy")))
		if dry > 0.4:
			_stack(c, side * 5.6, 7.9, c.rrange(2.4, 3.8), 1.3)
		if D.of_seed(spec, 63) < 0.5:                    # a third, across the ground
			_stack(c, -side * 5.4, 4.2, 3.0, 1.2)
	for q in 26 + int(dry * 10.0) + 10 * int(D.did(spec, "help")):
		for _t in 6:
			var x := c.rrange(-10.5, 10.5)
			var z := c.rrange(-1.6, 7.5)
			var on := Geometry2D.get_closest_point_to_segment(Vector2(x, z), Vector2(0.0, 7.5), Vector2(-side * 2.0, -1.4))
			if on.distance_to(Vector2(x, z)) > 1.0 and c.is_free(x, z, 0.5, 0.45):          # nobody lays turf on the way to the face
				if q % 5 == 0:
					_clamp(c, x, z)
				else:
					_footing(c, x, z)
				break
	D.barrow(c, side * 1.6 + 1.0, -1.7, "dark" if D.alive(c) else "")
	D.own_thing(c, spec, [Vector2(-side * 5.6, 9.2), Vector2(side * 10.8, 1.0), Vector2(-side * 11.4, 1.6), Vector2(side * 3.4, 9.4)])
	D.act(c, "help", -side * 2.0, -1.4, PI)
	D.act(c, "buy", side * 6.4, 3.6, side * PI * 0.5)
	D.way(c, spec, 0.75)
	D.person(c, "cutter", -side * 6.2, 7.2, side * PI * 0.5)


## The bank: what was never cut stands `steps` turfs high, its lip wanders, its steps go back as they rise.
static func _face(c: PoiCanvas, steps: int, bend: float, bay: float) -> void:
	var phase := c.rrange(0.0, TAU)
	var ends := Vector2(-12.6, 12.6)                        # one end of it stops short: the ground there was never worth a spade
	if c.r01() < 0.5:
		ends.x = c.rrange(-12.0, -5.0)
	else:
		ends.y = c.rrange(5.0, 12.0)
	var deep := c.rrange(-2.6, 0.3)
	for i in range(c.vi(ends.x), c.vi(ends.y)):
		var x := (float(i - c.cx) + 0.5) * PoiCanvas.S
		var lip := -4.6 + deep + sin(x * lerpf(0.2, 0.55, bend) + phase) * lerpf(0.5, 1.4, bend) + (1.0 if fposmod(x + phase, lerpf(4.5, 11.0, bay)) > 3.5 else 0.0)
		lip += pow(maxf((x if bend > 0.5 else -x) - 5.0, 0.0) / 7.6, 1.5) * lerpf(0.0, 5.5, bay)          # one arm of it comes forward: a corner, or none
		var end := clampf(minf(ends.y - x, x - ends.x) / 2.2, 0.0, 1.0)
		for k in range(c.vk(-10.6), c.vk(2.5)):
			var z := (float(k - c.cz) + 0.5) * PoiCanvas.S
			var back := lip - z
			if back < 0.0:
				if back > -1.1 and end > 0.8:                      # the wet foot of the face
					c.fill("water" if VoxelVolume.value_noise(float(i) / 7.0, float(k) / 5.0, c.seed_v) > 0.42 else "dark", i, c.gy, k, i, c.gy, k)
				continue
			var n := mini(int(back / 0.95) + 1, steps)
			var rim := clampf((z + 10.6) / 1.8, 0.0, 1.0) * end
			var top := int(float(n) * 4.0 * rim + VoxelVolume.value_noise(float(i) / 9.0, float(k) / 9.0, c.seed_v + 3) * 2.0 * rim)
			if top < 1:
				continue
			# Cut turf by turf: the marks of the spade in the face, brown above, black below.
			for y in top:
				var role := "dark" if y < 6 else "soil"
				if (y % 4 == 3 or (i + (y / 4) * 3) % 7 == 0) and n < steps:
					role = "char"
				c.fill(role, i, c.gy + y, k, i, c.gy + y, k)
			if n == steps:
				c.fill("ground", i, c.gy + top, k, i, c.gy + top, k)
				if c.h(i, k, 71) < 0.03:
					Green.small(c, "tuft", (float(i - c.cx) + 0.5) * PoiCanvas.S, (float(k - c.cz) + 0.5) * PoiCanvas.S, 0.8 + 0.5 * c.h(i, k, 72), float(top + 1) * PoiCanvas.S, i)
	# The spade with its wing, left in the second step.
	D.tool(c, 1.0, -4.9, D.METAL, 1.4, 0.75)


## Three or four turfs on end, leaning together with one across.
static func _footing(c: PoiCanvas, x: float, z: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var y := c.gy
	for s: int in [-2, 2]:
		c.fill("dark", i + s, y, k - 1, i + s, y + 2, k + 1)
		c.fill("dark", i + s / 2, y + 3, k - 1, i + s / 2, y + 3, k + 1)
	c.fill("char", i, y + 3, k - 2, i, y + 4, k + 2)
	c.take(x, z, 0.4, 0.4)


## A little beehive of turfs.
static func _clamp(c: PoiCanvas, x: float, z: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	for t in 4:
		c.ring("dark" if t % 2 == 0 else "char", i, k, 4.4 - float(t) * 0.9, 0.0, c.gy + t * 2, c.gy + t * 2 + 1)
	c.take(x, z, 0.7, 0.7)


## The long stack: a wall of dry turfs in herring-bone, rounded over, thatched with rushes at the ridge.
static func _stack(c: PoiCanvas, x: float, z: float, ln: float, hv: float) -> void:
	var hw := 0.85
	for k in range(c.vk(z - ln * 0.5), c.vk(z + ln * 0.5)):
		var end := minf(float(k - c.vk(z - ln * 0.5)), float(c.vk(z + ln * 0.5) - 1 - k)) / 5.0
		for y in c.vn(hv):
			var u := float(y) / float(c.vn(hv))
			var w := int(c.vn(hw) * sqrt(maxf(1.0 - u * u * 0.85, 0.0)) * clampf(end + 0.45, 0.0, 1.0))
			var course := (y / 2)
			var role := "char" if (k + course * (1 if course % 2 == 0 else -1) + y) % 5 == 0 else "dark"
			if (k / 3 + course) % 4 == 0 and role == "dark":
				role = "soil"
			c.fill(role, c.vi(x) - w, c.gy + y, k, c.vi(x) + w, c.gy + y, k)
		c.fill("straw", c.vi(x) - 3, c.gy + c.vn(hv), k, c.vi(x) + 3, c.gy + c.vn(hv), k)
	c.take(x, z, hw + 0.3, ln * 0.5 + 0.3)


static func _road(c: PoiCanvas, side: float) -> void:
	var x := side * 1.6
	for q in 24:
		var z := 10.0 - float(q) * 0.5
		if c.state == "ruined" and c.h(q, 81) < 0.4:
			continue
		D.box(c, "plank" if q % 3 != 0 else "deadwood", x - 0.45 + sin(float(q) * 0.5) * 0.15, 0.0, z - 0.375, x + 0.45 + sin(float(q) * 0.5) * 0.15, 0.125, z)
	c.take(x, 4.0, 0.7, 6.0)


## Turf walls to the breast, a rush roof on bent poles; within, a fire of the place's own stuff.
static func _shelter(c: PoiCanvas, x: float, z: float, open_to: float) -> void:
	for s: float in [-1.0, 1.0]:
		D.box(c, "soil", x - 1.7, 0.0, z + s * 1.5 - 0.25, x + 1.7, 1.25, z + s * 1.5 + 0.25, "bands")
	D.box(c, "soil", x - open_to * 1.7 - 0.25, 0.0, z - 1.75, x - open_to * 1.7 + 0.25, 1.5, z + 1.75, "bands")
	for q in 4:
		var xx := x - 1.5 + float(q) * 1.0
		D.rod(c, "timber", Vector3(xx, 1.0, z - 1.5), Vector3(xx, 2.6, z), 1)
		D.rod(c, "timber", Vector3(xx, 1.0, z + 1.5), Vector3(xx, 2.6, z), 1)
	if c.state != "ruined":
		for t in 14:
			var w := 1.95 - float(t) * 0.14
			D.box(c, "straw" if t % 3 != 2 else "roof", x - 1.95, 1.25 + float(t) * 0.125, z - w, x + 1.95, 1.375 + float(t) * 0.125, z - w + 0.375)
			D.box(c, "straw" if t % 3 != 2 else "roof", x - 1.95, 1.25 + float(t) * 0.125, z + w - 0.375, x + 1.95, 1.375 + float(t) * 0.125, z + w)
	if D.alive(c):
		D.box(c, "stone", x + open_to * 0.4 - 0.375, 0.0, z - 0.375, x + open_to * 0.4 + 0.375, 0.125, z + 0.375)
		D.box(c, "ember", x + open_to * 0.4 - 0.125, 0.125, z - 0.125, x + open_to * 0.4 + 0.125, 0.25, z + 0.125)
		D.glow(c, Vector3(x + open_to * 0.4, 0.7, z), "ember", 1.0, 5.0)
		c.hook("smoke", Vector3(x + open_to * 0.4, 1.0, z))
	c.add_struct(c.vi(x - 1.9), c.vk(z - 1.9), c.vi(x + 1.9), c.vk(z + 1.9), c.gy, c.vy(3.0), 0.7)
	c.take(x, z, 2.2, 2.1)
