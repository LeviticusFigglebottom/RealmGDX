extends RefCounted
## One thing of its own for every grave, ruin and field of the dead: what a traveller tells another about it ("the one with the
## bell"), and what lies about it by chance. `pick` takes one from the list a kind allows; `about` sows stones, bushes, stumps
## and thorn round a place, off its ways. Small footprints (two metres), some of them tall enough to be seen from afar.

const D := preload("res://world/pois/bodies/dg/dg_draw_a.gd")
const Green := preload("res://world/pois/bodies/poi_green.gd")


## Draws the seed's own choice among `may` at (x, z); returns its name.
static func pick(c: PoiCanvas, may: Array[String], x: float, z: float) -> String:
	var what := may[mini(int(c.h(601, 7, 3) * float(may.size())), may.size() - 1)]
	put(c, what, x, z)
	return what


static func put(c: PoiCanvas, what: String, x: float, z: float) -> void:
	match what:
		"tree": tree(c, x, z, c.rrange(5.0, 7.0))
		"bell": bell(c, x, z)
		"wheel": wheel_pole(c, x, z)
		"chair": chair(c, x, z)
		"head": stone_head(c, x, z)
		"casque": great_casque(c, x, z)
		"pyre": pyre(c, x, z)
		"ring": stone_ring(c, x, z)
		"well": D.put(c, "well", x, z)
		"masks": masks(c, x, z)
		"lamp": lamp_shrine(c, x, z)
		"cage": cage(c, x, z)
	c.take(x, z, 1.4, 1.4)


## A tree of the land, left standing.
static func tree(c: PoiCanvas, x: float, z: float, hv: float) -> void:
	Green.put(c, "tree", x, z, hv)


## A bell in a frame of two posts, cracked, its rope gone.
static func bell(c: PoiCanvas, x: float, z: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := D.high(c, x, z, 0.8)
	for s: int in [-9, 8]:
		c.fill("timber", i + s, c.ground_at(i + s, k) - 4, k - 1, i + s + 1, g + 28, k)
	c.fill("timber", i - 11, g + 26, k - 1, i + 11, g + 28, k)
	D.line(c, "timber", Vector3(i - 8, g + 18, k), Vector3(i - 3, g + 25, k), 1)
	D.line(c, "timber", Vector3(i + 7, g + 18, k), Vector3(i + 2, g + 25, k), 1)
	c.fill(PoiCanvas.METAL, i - 1, g + 23, k - 1, i, g + 25, k)
	for t in 10:
		var r := 3 + (t * t) / 26
		c.fill_id(c.shade("rust", 1), i - r - 1, g + 22 - t, k - r - 1, i + r, g + 22 - t, k + r)
	c.fill("dark", i + 1, g + 13, k + 5, i + 1, g + 18, k + 7)
	c.clear(i - 3, g + 13, k - 3, i + 2, g + 14, k + 2)


## A cart wheel on a pole, and what sits on it.
static func wheel_pole(c: PoiCanvas, x: float, z: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.ground_at(i, k)
	var t := g + c.rint(30, 40)
	c.fill("deadwood", i - 1, g - 4, k - 1, i, t, k)
	var fine := PoiFine.on(c)
	if fine:
		PoiFine.put(c, "wheel", c.at_m(i, t, k) + Vector3(0, 0.10, 0), Basis(Vector3.RIGHT, PI * 0.5 + 0.06), {"r": 0.94, "wood": "deadwood", "metal": "rust", "gone": 2})
	for q in (0 if fine else 40):
		var a := float(q) * TAU / 40.0
		var p := Vector2i(i + int(roundf(cos(a) * 7.0)), k + int(roundf(sin(a) * 7.0)))
		c.fill("deadwood", p.x - 1, t, p.y - 1, p.x, t + 1, p.y)
	for b in (0 if fine else 4):
		var d := Vector2(cos(float(b) * PI / 4.0), sin(float(b) * PI / 4.0)) * 7.0
		D.line(c, "deadwood", Vector3(i - d.x, t, k - d.y), Vector3(i + d.x, t, k + d.y), 1)
	c.disc("straw", i, k, 4.0, t + 1, t + 2, 1)
	c.hook("beast:crow", c.at_m(i, t + 3, k), c.rrange(-PI, PI))


## A chair of stone, too big for a man, that looks at the way in.
static func chair(c: PoiCanvas, x: float, z: float) -> void:
	var y := D.high(c, x, z, 0.9)
	D.on(c, y, func() -> void:
		D.ashlar(c, x - 1.0, 0.0, z - 0.75, x + 1.0, 1.25, z + 0.75, "stone", 5)
		D.ashlar(c, x - 1.0, 1.25, z - 0.75, x + 1.0, 4.0, z - 0.375, "stone", 6)
		D.box(c, "stone", x - 0.5, 4.0, z - 0.75, x + 0.5, 4.5, z - 0.375)
		for s: float in [-1.0, 0.75]:
			D.box(c, "stone2", x + s, 1.25, z - 0.375, x + s + 0.25, 2.0, z + 0.75))
	D.sink(c, x - 1.0, z - 0.75, x + 1.0, z + 0.75, y, "stone")


## The head of some great figure, fallen, half in the turf: brow, nose, the shut mouth.
static func stone_head(c: PoiCanvas, x: float, z: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.ground_at(i, k)
	var tilt := c.rint(-3, 3)
	for y in range(-4, 18, 2):
		var u := float(y + 4) / 22.0
		var r := int(5.0 + sin(u * 2.6 + 0.3) * 5.0)
		var off := tilt * y / 9
		c.fill_id(c.shade("stone", y / 8, 3), i - r + off, g + y, k - r + 1, i + r - 1 + off, g + y + 1, k + r - 2)
	var o := tilt
	c.fill("stone", i - 7 + o, g + 11, k + 8, i + 6 + o, g + 12, k + 9)
	c.fill("dark", i - 6 + o, g + 9, k + 8, i - 3 + o, g + 10, k + 8)
	c.fill("dark", i + 2 + o, g + 9, k + 8, i + 5 + o, g + 10, k + 8)
	c.fill("stone", i - 1 + o, g + 6, k + 8, i + o, g + 11, k + 10)
	c.fill("dark", i - 3 + o, g + 3, k + 9, i + 2 + o, g + 3, k + 9)


## A helm no man could lift, on its side in the grass; something has nested in it.
static func great_casque(c: PoiCanvas, x: float, z: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.ground_at(i, k)
	for t in 12:
		var r := 9.0 if t < 7 else 9.0 - float(t - 6) * 1.5
		c.vol.fill_cone(Vector3(i, g - 2 + t, k), 1.0, r, r, PackedInt32Array([c.shade("rust", t / 5)]), 0.0, 1, false)
	c.fill(PoiCanvas.METAL, i - 1, g - 2, k + 8, i, g + 9, k + 9)
	c.fill(PoiCanvas.METAL, i - 9, g + 4, k - 9, i + 8, g + 5, k + 9)
	c.fill("dark", i - 6, g + 2, k + 9, i - 2, g + 3, k + 9)
	c.fill("dark", i + 1, g + 2, k + 9, i + 5, g + 3, k + 9)
	c.fill("rust", i - 1, g + 10, k - 6, i, g + 14, k + 5)


## Logs stacked for a fire nobody has lit.
static func pyre(c: PoiCanvas, x: float, z: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := D.high(c, x, z, 1.0)
	for t in 7:
		var r := 9 - t
		for s: int in [-1, 1]:
			if t % 2 == 0:
				c.fill("bark", i - r, g + t * 3 - (4 if t == 0 else 0), k + s * (r - 2) - 1, i + r - 1, g + t * 3 + 2, k + s * (r - 2) + 1)
			else:
				c.fill("bark", i + s * (r - 2) - 1, g + t * 3, k - r, i + s * (r - 2) + 1, g + t * 3 + 2, k + r - 1)
	c.fill("timber", i - 1, g - 3, k - 1, i, g + 27, k)
	c.fill("straw", i - 3, g + 21, k - 3, i + 2, g + 23, k + 2)


## Five small stones in a ring, one of them down.
static func stone_ring(c: PoiCanvas, x: float, z: float) -> void:
	for q in 5:
		var a := float(q) * TAU / 5.0 + 0.3
		var i := c.vi(x + cos(a) * 1.5)
		var k := c.vk(z + sin(a) * 1.5)
		var g := c.ground_at(i, k)
		var t := c.rint(8, 17) if q != 2 else 3
		c.fill("stone", i - 2, g - 3, k - 1, i + 1, g + t, k + 1)


## Faces on poles, looking out.
static func masks(c: PoiCanvas, x: float, z: float) -> void:
	for q in 3:
		var i := c.vi(x + (float(q) - 1.0) * 1.0)
		var k := c.vk(z + float(q % 2) * 0.4)
		var g := c.ground_at(i, k)
		var t := g + c.rint(15, 25)
		c.fill("timber", i, g - 3, k, i + 1, t, k + 1)
		c.fill(["bone", "cloth", "hide"][q], i - 2, t - 5, k + 2, i + 3, t + 2, k + 2)
		c.fill("dark", i - 1, t - 1, k + 3, i, t, k + 3)
		c.fill("dark", i + 2, t - 1, k + 3, i + 3, t, k + 3)
		c.fill("dark", i, t - 4, k + 3, i + 1, t - 4, k + 3)


## A niche of stones with a light in it that somebody keeps.
static func lamp_shrine(c: PoiCanvas, x: float, z: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.ground_at(i, k)
	c.fill("stone", i - 4, g - 3, k - 3, i + 3, g + 7, k + 2)
	c.fill("stone2", i - 5, g + 8, k - 4, i + 4, g + 8, k + 3)
	c.fill("stone", i - 4, g + 9, k - 3, i + 3, g + 14, k - 2)
	for s: int in [-4, 3]:
		c.fill("stone", i + s, g + 9, k - 1, i + s, g + 14, k + 2)
	for t in 4:
		c.fill("stone2", i - 5 + t, g + 15 + t, k - 4, i + 4 - t, g + 15 + t, k + 3)
	c.fill("lamp", i - 1, g + 9, k, i, g + 11, k + 1)
	c.lamp_light("lamp", c.at_m(i, g + 11, k + 4), 1.1, 9.0)


## An empty cage on its hook.
static func cage(c: PoiCanvas, x: float, z: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	var g := c.ground_at(i, k)
	c.fill("timber", i - 1, g - 4, k - 1, i + 1, g + 36, k + 1)
	c.fill("timber", i, g + 34, k, i + 12, g + 35, k + 1)
	D.line(c, "timber", Vector3(i + 1, g + 26, k), Vector3(i + 8, g + 33, k), 1)
	c.fill(PoiCanvas.METAL, i + 10, g + 28, k, i + 10, g + 33, k)
	c.fill(PoiCanvas.METAL, i + 7, g + 27, k - 3, i + 13, g + 27, k + 3)
	c.fill(PoiCanvas.METAL, i + 7, g + 15, k - 3, i + 13, g + 15, k + 3)
	for q: Vector2i in [Vector2i(7, -3), Vector2i(10, -3), Vector2i(13, -3), Vector2i(7, 0), Vector2i(13, 0), Vector2i(7, 3), Vector2i(10, 3), Vector2i(13, 3)]:
		c.fill(PoiCanvas.METAL, i + q.x, g + 16, k + q.y, i + q.x, g + 26, k + q.y)


## What lies about by chance: `n` things in the ring between `r0` and `r1` (metres, an oval as the ground is), off the ways.
static func about(c: PoiCanvas, mid: Vector2, r0: Vector2, r1: Vector2, n: int, clear: PackedVector2Array, keep := 1.5) -> void:
	for q in n:
		for _try in 8:
			var a := c.rrange(0.0, TAU)
			var t := c.r01()
			var p := mid + Vector2(cos(a) * lerpf(r0.x, r1.x, t), sin(a) * lerpf(r0.y, r1.y, t))
			if absf(p.x) > c.half.x - 1.6 or absf(p.y) > c.half.y - 1.6 or D.near_way(clear, p) < keep or not c.is_free(p.x, p.y, 0.9, 0.9):
				continue
			match int(c.r01() * 5.0):
				0:
					Green.put(c, "rock", p.x, p.y, c.rrange(0.5, 1.0))
				1: bush(c, p.x, p.y)
				2: D.snag(c, p.x, p.y, c.rrange(2.4, 4.6))
				3: stump(c, p.x, p.y)
				_: thorn(c, p.x, p.y)
			c.take(p.x, p.y, 0.9, 0.9)
			break


static func bush(c: PoiCanvas, x: float, z: float) -> void:
	Green.put(c, "bush", x, z, c.rrange(0.9, 1.6))


static func stump(c: PoiCanvas, x: float, z: float) -> void:
	Green.put(c, "stump", x, z, c.rrange(0.6, 1.0))


static func thorn(c: PoiCanvas, x: float, z: float) -> void:
	Green.put(c, "bush", x, z, c.rrange(0.7, 1.2), NAN, 1)