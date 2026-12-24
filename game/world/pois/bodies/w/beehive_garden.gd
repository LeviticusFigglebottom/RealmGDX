extends RefCounted
## The bee garden: straw skeps on benches under little boards, others in the niches of a sunny wall, beds of flowers in
## rows between turfed walks, a wattle fence with a gate, the keeper's shed with the honey press, a dish of water with
## stones for the bees to stand on. `used.knocked`: a skep lies on its side and the bees are out; `used.robbed`: the
## benches stand half empty. Hooks "bees" give the swarms their places.

const D := preload("res://world/pois/bodies/w/w_draw.gd")
const HALF := Vector2(10.5, 9.5)
const HEIGHT := 5.5
const GROUND := "level"


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var hx := c.rrange(8.4, 9.8)
	var hz := c.rrange(7.4, 8.8)
	var side := 1.0 if c.r01() < 0.5 else -1.0
	# The fence, the gate in front.
	for s: float in [-1.0, 1.0]:
		D.wattle(c, Vector2(s * hx, -hz), Vector2(s * hx, hz), 1.1)
		D.wattle(c, Vector2(s * hx, hz), Vector2(s * 0.9, hz), 1.1)
		D.rod(c, "timber", Vector3(s * 0.9, 0.0, hz), Vector3(s * 0.9, 2.4, hz), 2)
	D.box(c, "timber", -1.25, 2.375, hz, 1.375, 2.625, hz + 0.25)
	D.box(c, "roof", -1.6, 2.625, hz - 0.375, 1.75, 2.75, hz + 0.625)
	D.box(c, "roof", -1.6, 2.75, hz - 0.125, 1.75, 2.875, hz + 0.375)
	_bole_wall(c, hx, -hz, spec)
	D.patch(c, "path", 0.0, hz * 0.4, 1.1, hz * 0.75)
	D.patch(c, "path", 0.0, -hz + 2.6, hx - 1.0, 0.9)
	# Beds, and the benches of skeps between them.
	var rows := 3
	for q in rows:
		var z := -hz + 5.0 + float(q) * (2.0 * hz - 7.2) / float(rows - 1)
		for s2: float in [-1.0, 1.0]:
			if s2 == side and q == rows - 1:
				continue
			_bed(c, s2 * (hx * 0.5 + 0.35), z, hx - 2.4, q * 2 + int(s2 > 0.0))
			if q < rows - 1:
				_bench(c, s2 * (hx * 0.5 + 0.35), z + 1.7, c.rint(3, 4), spec, q * 2 + int(s2 > 0.0))
	_shed(c, side * (hx - 2.5), hz - 2.4, -side)
	_dish(c, -side * 1.7, 0.4)
	c.hook("keeper", Vector3(side * (hx - 5.0), 0.0, hz - 2.2))
	c.hook("buy", Vector3(side * (hx - 4.4), 0.0, hz - 1.2))
	c.hook("work", Vector3(-side * 1.2, 0.0, -hz + 6.7))


## One straw skep: rings of straw narrowing to a knob, a small dark mouth to the front.
static func skep(c: PoiCanvas, i: int, y: int, k: int, r := 3.0) -> void:
	for t in 7:
		var rr: float = [r, r + 0.3, r + 0.3, r, r - 0.6, r - 1.4, 0.8][t]
		c.disc("straw", i, k, rr, y + t, y + t, 1)
	c.fill("rope", i, y + 7, k, i, y + 7, k)
	c.fill("dark", i, y, k + int(r), i, y, k + int(r) + 1)


static func _bench(c: PoiCanvas, x: float, z: float, n: int, spec: Dictionary, idx: int) -> void:
	var w := float(n) * 1.05
	D.box(c, "plank", x - w * 0.5, 0.5, z - 0.4, x + w * 0.5, 0.625, z + 0.4)
	for s: float in [-w * 0.42, w * 0.42 - 0.125]:
		D.box(c, "timber", x + s, 0.0, z - 0.3, x + s + 0.125, 0.5, z + 0.3)
	for q in n:
		var i := c.vi(x - w * 0.5 + (float(q) + 0.5) * 1.05)
		if D.used(spec, "robbed") and (q + idx) % 2 == 0 or not D.alive(c) and c.h(q, idx, 4) < 0.5:
			continue
		if D.used(spec, "knocked") and idx == 0 and q == 1:
			c.taper("straw", Vector3(i, c.gy + 3, c.vk(z + 0.8)), Vector3(i, c.gy + 3, c.vk(z + 1.5)), 3.0, 1.2)
			c.hook("bees_angry", Vector3(c.at_m(i, c.gy + 6, c.vk(z)).x, 1.0, z + 1.0))
			continue
		skep(c, i, c.vy(0.625), c.vk(z))
	# A board on props keeps the rain off.
	for s2: float in [-w * 0.48, w * 0.48 - 0.125]:
		D.rod(c, "timber", Vector3(x + s2, 0.0, z - 0.4), Vector3(x + s2, 1.75, z - 0.4), 1)
		D.rod(c, "timber", Vector3(x + s2, 1.75, z - 0.4), Vector3(x + s2, 1.625, z + 0.3), 1)
	D.box(c, "plank", x - w * 0.55, 1.75, z - 0.55, x + w * 0.55, 1.875, z + 0.0)
	D.box(c, "plank", x - w * 0.55, 1.625, z, x + w * 0.55, 1.75, z + 0.55)
	if D.alive(c):
		c.hook("bees", Vector3(x, 1.0, z + 0.6))
	c.take(x, z, w * 0.55, 0.6)


## A bed of flowers in rows: tall ones behind, low ones before, every bed another mixture.
static func _bed(c: PoiCanvas, x: float, z: float, w: float, idx: int) -> void:
	D.box(c, "soil", x - w * 0.5, -0.125, z - 0.7, x + w * 0.5, 0.125, z + 0.7)
	if c.state == "ruined":
		return
	var heads: Array = ["accent", D.BRIGHT, "cloth", "bone"]
	for i in range(c.vi(x - w * 0.5) + 1, c.vi(x + w * 0.5) - 1):
		for k in range(c.vk(z - 0.7) + 1, c.vk(z + 0.7) - 1):
			if c.h(i, k, 31) > 0.42:
				continue
			var row := (k - c.vk(z - 0.7)) / 3
			var hv := 5 - row + int(c.h(i, k, 32) * 2.0)
			var y := c.vy(0.125)
			c.fill("leaf" if c.h(i, k, 33) < 0.7 else "moss", i, y, k, i, y + maxi(hv - 1, 0), k)
			if D.alive(c):
				c.fill(String(heads[(row + idx + int(c.h(i / 7, k, 34) * 2.0)) % heads.size()]), i, y + hv, k, i, y + hv, k)
	c.take(x, z, w * 0.5, 0.7)


## The south wall: masonry with arched niches (bee boles), a skep in each, tiles along the top.
static func _bole_wall(c: PoiCanvas, hx: float, z: float, spec: Dictionary) -> void:
	D.box(c, "stone", -hx, 0.0, z, hx, 2.1, z + 0.875, "courses")
	D.box(c, "roof", -hx - 0.125, 2.1, z - 0.125, hx + 0.125, 2.25, z + 1.0)
	D.box(c, "roof", -hx - 0.125, 2.25, z + 0.125, hx + 0.125, 2.375, z + 0.75)
	var n := int(hx * 2.0 / 1.9)
	for q in n:
		var x := -hx + (float(q) + 0.5) * hx * 2.0 / float(n)
		D.box(c, "stone2", x - 0.625, 0.5, z + 0.75, x + 0.625, 0.625, z + 1.0)
		D.arch(c, x, z + 0.25, z + 1.0, 1.0, 1.125, 0.625)
		if c.state != "ruined" and not (D.used(spec, "robbed") and q % 2 == 0) and (D.alive(c) or q % 3 == 0):
			skep(c, c.vi(x), c.vy(0.625), c.vk(z + 0.62), 2.6)
	if D.alive(c):
		c.hook("bees", Vector3(-hx * 0.5, 1.2, z + 1.4))
		c.hook("bees", Vector3(hx * 0.5, 1.2, z + 1.4))
	c.add_struct(c.vi(-hx), c.vk(z), c.vi(hx), c.vk(z + 0.875), c.gy, c.vy(2.4), 0.8)
	c.take(0.0, z + 0.5, hx, 0.6)


## The shed: open to the garden, the press with its screw, pots on a shelf, combs in a tray, the smoker.
static func _shed(c: PoiCanvas, x: float, z: float, open_to: float) -> void:
	var hw := 1.9
	var hd := 1.75
	D.box(c, "plank", x - hw, 0.0, z + hd - 0.125, x + hw, 2.4, z + hd, "bands")
	D.box(c, "plank", x - open_to * hw - (0.0 if open_to > 0.0 else 0.125), 0.0, z - hd, x - open_to * hw + (0.125 if open_to > 0.0 else 0.0), 2.4, z + hd, "bands")
	D.box(c, "plank", x - hw, 0.0, z - hd, x + hw, 1.0, z - hd + 0.125, "bands")
	for sx: float in [-hw, hw - 0.25]:
		for sz: float in [-hd, hd - 0.25]:
			D.box(c, "timber", x + sx, 0.0, z + sz, x + sx + 0.25, 2.4, z + sz + 0.25)
	if c.state != "ruined":
		for t in 11:
			var w := hd + 0.4 - float(t) * 0.2
			D.box(c, "roof", x - hw - 0.35, 2.4 + float(t) * 0.17, z - w, x + hw + 0.35, 2.65 + float(t) * 0.17, z + w)
		D.cut(c, x - hw + 0.25, 2.4, z - hd + 0.3, x + hw - 0.25, 2.8, z + hd - 0.3)
	# The press.
	var px := x - open_to * 0.7
	D.box(c, "timber", px - 0.625, 0.0, z + 0.4, px + 0.625, 0.5, z + 1.4)
	for s: float in [-0.625, 0.5]:
		D.box(c, "timber", px + s, 0.5, z + 0.8, px + s + 0.125, 1.75, z + 1.0)
	D.box(c, "timber", px - 0.625, 1.75, z + 0.75, px + 0.625, 2.0, z + 1.05)
	D.box(c, D.METAL, px - 0.0625, 1.0, z + 0.85, px + 0.0625, 1.75, z + 0.95)
	c.disc("plank", c.vi(px), c.vk(z + 0.9), 3.0, c.vy(0.5), c.vy(0.9), 1)
	if D.alive(c):
		c.disc(D.BRIGHT, c.vi(px), c.vk(z + 0.9), 2.0, c.vy(0.9) + 1, c.vy(0.9) + 1, 1)
		for q in 5:
			D.box(c, "bone" if q % 2 == 0 else D.BRIGHT, x + open_to * 0.4 + float(q) * 0.25 - 0.4, 1.0, z - hd - 0.05, x + open_to * 0.4 + float(q) * 0.25 - 0.2, 1.25, z - hd + 0.2)
	c.add_struct(c.vi(x - hw), c.vk(z - hd), c.vi(x + hw), c.vk(z + hd), c.gy, c.vy(4.2), 0.9)
	c.take(x, z, hw + 0.3, hd + 0.3)


static func _dish(c: PoiCanvas, x: float, z: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	c.ring("stone", i, k, 5.5, 4.2, c.gy, c.gy + 1)
	c.disc("water" if D.alive(c) else "moss", i, k, 4.2, c.gy, c.gy, 1)
	for q in 4:
		var a := float(q) * 1.6
		c.fill("stone2", i + int(cos(a) * 2.4), c.gy, k + int(sin(a) * 2.4), i + int(cos(a) * 2.4) + 1, c.gy + 1, k + int(sin(a) * 2.4))
	c.take(x, z, 0.8, 0.8)
