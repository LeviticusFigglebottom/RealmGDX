extends RefCounted
## The woodcutters' camp: a felled ring of fresh stumps round a saw-pit under its own roof, a pair of sheers that lifts the
## trunks, ricks of cordwood and ricks of sawn boards with laths between them, the crew's log house or lean-tos round the
## fire. The ring of stumps
## is wider where the realm prospers; who lends a hand sees the ricks grow.

const D := preload("res://world/pois/bodies/w/w_draw.gd")
const Green := preload("res://world/pois/bodies/poi_green.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	D.patch(c, "path", 0.0, 1.0, 9.5, 8.0)
	var side := 1.0 if c.r01() < 0.5 else -1.0
	D.patch(c, "straw", side * 4.6, -2.2, 3.4, 2.2)          # sawdust
	_sawpit(c, side * 4.6, -2.2)
	if D.of_seed(spec, 11) < 0.6:
		_sheers(c, side * 9.6, c.rrange(1.6, 4.4), side)
	if c.r01() < 0.5:
		D.put(c, "hut", -side * 6.4, -6.6, 0, {"w": c.rrange(4.4, 7.0), "d": c.rrange(3.4, 4.6), "h": c.rrange(2.1, 3.9), "walls": "log", "chimney": true, "windows": 2, "roof": "gable" if c.r01() < 0.6 else "hip"})
	else:
		for q in c.rint(1, 3):
			D.put(c, "lean_to", -side * (2.4 + float(q) * 4.0), -7.0 - 1.4 * float(q % 2), 0, {"w": 3.6, "d": 2.6, "h": 2.2, "work": "bunks" if q < 2 else "saws"})
	D.put(c, "fire", -side * 4.4, -1.6)
	for a: float in [0.5, 2.6, 4.4]:
		var p := Vector2(-side * 4.4 + cos(a) * 1.8, -1.6 + sin(a) * 1.6)
		c.taper("bark", Vector3(c.vi(p.x - 0.6), c.gy + 1, c.vk(p.y)), Vector3(c.vi(p.x + 0.6), c.gy + 1, c.vk(p.y)), 1.7, 1.6)
	_boards(c, side * 5.0, -7.6, spec)
	if D.of_seed(spec, 12) < 0.7:
		_cordwood(c, -side * 9.8, 2.0, c.rrange(3.0, 6.0), spec)
	else:
		D.put(c, "logpile", -side * 9.4, 1.6, 1, {"len": 4.4, "rows": 4})
	_cordwood(c, -side * 6.6, 6.4, 3.5, spec)
	D.own_thing(c, spec, [Vector2(-side * 10.4, 6.6), Vector2(side * 9.6, 7.8), Vector2(side * 10.4, -5.6), Vector2(-side * 11.2, -3.6)])
	_block(c, -side * 6.8, 3.2)
	c.take(-side * 3.0, 7.2, 2.4, 0.9)                         # the lines he walks: to the stacks, to the pit
	c.take(side * 2.6, 4.0, 1.9, 3.0)
	D.put(c, "sawhorse", -side * 2.6, 3.6)
	for _t in 14:
		var x := c.rrange(-9.0, 9.0)
		var z := c.rrange(3.0, 8.5)
		if absf(x) > 3.2 and c.is_free(x, z, 2.9, 1.2):
			D.put(c, D.CART, x, z)
			break
	var n := 9 + 2 * int(float((spec["facts"] as Dictionary).get("prosperity", 1.0)) * 2.0)
	for q2 in n:
		for _t2 in 10:
			var b := c.rrange(0.0, TAU)
			var d := c.rrange(0.82, 0.97)
			var p2 := Vector2(cos(b) * 13.2 * d, sin(b) * 11.8 * d)
			if (absf(p2.x) > 2.6 or p2.y < 0.0) and c.is_free(p2.x, p2.y, 0.45, 0.45):
				_stump(c, p2)
				break
	_great(c, spec, side)
	D.act(c, "help", side * 4.6, 0.3, PI)
	D.person(c, "woodcutter", -side * 2.6, 0.2, PI)
	D.act(c, "buy", -side * 5.4, 6.4, -side * PI * 0.5)
	D.way(c, spec)


## The great tree they have left till last, alone behind the camp, a notch cut to see how sound it is; and the one it could hang in. Hooks for whoever
## fells it (cloud Y): `tree:great`, `tree:next`. The mark `felled` leaves the stump.
static func _great(c: PoiCanvas, spec: Dictionary, side: float) -> void:
	if int(spec.get("rev", RegionSwitch.GROUNDED)) < RegionSwitch.GROUNDED:
		return
	var at := Vector2(-side * 0.6, -10.4)
	var near := Vector2(side * 10.6, -10.0)
	c.hook("tree:great", Vector3(at.x, 0.0, at.y), 0.0)
	c.hook("tree:next", Vector3(near.x, 0.0, near.y), 0.0)
	Green.put(c, "tree", near.x, near.y, 9.5)
	if PoiBody.marked(spec, "felled"):
		_stump(c, at)
		return
	Green.put(c, "great", at.x, at.y, 14.0 + 1.25 * float(int(D.of_seed(spec, 31) * 4.999)), NAN, 0)
	c.take(at.x, at.y, 0.9, 0.9)


## The pit's frame, a trunk on it cut half its length into boards, the long saw in the cut, a roof on four posts.
static func _sawpit(c: PoiCanvas, x: float, z: float) -> void:
	D.box(c, "dark", x - 2.2, 0.0, z - 0.5, x + 2.2, 0.125, z + 0.5)
	for s: float in [-0.75, 0.625]:
		D.box(c, "timber", x - 2.6, 0.0, z + s, x + 2.6, 0.125, z + s + 0.125)
	for sx: float in [-2.4, 0.0, 2.3]:
		for sz: float in [-0.75, 0.625]:
			D.rod(c, "timber", Vector3(x + sx, 0.0, z + sz), Vector3(x + sx, 1.5, z + sz * 0.8), 1)
		D.box(c, "timber", x + sx, 1.375, z - 0.875, x + sx + 0.125, 1.5, z + 0.875)
	c.taper("bark", Vector3(c.vi(x - 2.9), c.vy(1.8), c.vk(z)), Vector3(c.vi(x + 2.9), c.vy(1.8), c.vk(z)), 2.8, 2.5)
	D.cut(c, x - 0.1, 2.0, z - 0.5, x + 3.1, 2.375, z + 0.5)
	D.box(c, "plank", x - 0.1, 1.875, z - 0.3, x + 2.9, 2.0, z + 0.3)
	D.cut(c, x + 0.1, 1.25, z, x + 3.1, 2.375, z + 0.125)
	if c.state != "ruined":
		D.box(c, D.METAL, x + 0.1, 0.5, z, x + 0.35, 3.0, z + 0.125)
		for y: float in [0.375, 3.0]:
			D.box(c, "timber", x + 0.1, y, z - 0.375, x + 0.35, y + 0.125, z + 0.5)
	var hv := 3.0 + 0.375 * float(c.rint(0, 4))
	for sx2: float in [-3.1, 3.0]:
		for sz2: float in [-1.6, 1.5]:
			D.rod(c, "timber", Vector3(x + sx2, 0.0, z + sz2), Vector3(x + sx2, hv, z + sz2), 2)
	if c.state != "ruined":
		for t in 11:
			var hw := 2.1 - float(t) * 0.2
			D.box(c, "roof", x - 3.5, hv + float(t) * 0.15, z - hw, x + 3.5, hv + 0.25 + float(t) * 0.15, z + hw)
		D.cut(c, x - 3.0, hv, z - 1.5, x + 3.0, hv + 0.3, z + 1.5)
	c.add_struct(c.vi(x - 3.5), c.vk(z - 2.1), c.vi(x + 3.5), c.vk(z + 2.1), c.gy, c.vy(hv + 1.8), 0.6)
	c.take(x, z, 3.6, 2.2)


## Two tall spars lashed at the head, a trunk hanging from their block.
static func _sheers(c: PoiCanvas, x: float, z: float, side: float) -> void:
	if c.state == "ruined":
		D.rod(c, "deadwood", Vector3(x, 0.0, z - 3.0), Vector3(x, 0.125, z + 3.0), 1)
		return
	var hh := 4.75 + 0.5 * float(c.rint(0, 4))
	var head := Vector3(x, hh, z)
	for s: float in [-1.0, 1.0]:
		D.rod(c, "timber", Vector3(x, 0.0, z + s * 2.2), head, 2)
	D.rod(c, "rope", head, Vector3(x + side * 3.4, 0.0, z), 1)
	D.box(c, D.METAL, x - 0.125, hh - 0.6, z - 0.125, x + 0.25, hh - 0.125, z + 0.25)
	D.rod(c, "rope", Vector3(x, 2.4, z), Vector3(x, hh - 0.5, z), 1)
	c.taper("bark", Vector3(c.vi(x), c.vy(2.1), c.vk(z - 1.9)), Vector3(c.vi(x), c.vy(2.1), c.vk(z + 1.9)), 2.4, 2.0)
	for q in 2:
		c.taper("bark", Vector3(c.vi(x - side * 1.5) + q * 5, c.gy + 2, c.vk(z - 2.4)), Vector3(c.vi(x - side * 1.5) + q * 5, c.gy + 2, c.vk(z + 2.4)), 2.4, 2.1)
	c.take(x, z, 2.0, 2.6)


## Sawn boards stacked to dry, laths between the layers, stones on top against the warp.
static func _boards(c: PoiCanvas, x: float, z: float, spec: Dictionary) -> void:
	var lay := 6 + 2 * int(D.did(spec, "help")) - int(D.did(spec, "buy")) if not D.looted(spec) else 1
	for q in 2:
		var x0 := x - 2.6 + float(q) * 2.8
		var n := lay + c.rint(-1, 2)
		for t in n:
			var y := 0.25 + float(t) * 0.25
			for s: float in [0.1, 1.1, 2.1]:
				D.box(c, "timber", x0 + s, y - 0.125 if t > 0 else 0.0, z - 0.75, x0 + s + 0.125, y, z + 0.75)
			for b in 4:
				D.box(c, "plank", x0, y, z - 0.75 + float(b) * 0.375, x0 + 2.4, y + 0.125, z - 0.5 + float(b) * 0.375)
		D.box(c, "stone", x0 + 1.0, 0.125 + 0.25 * float(n), z - 0.25, x0 + 1.375, 0.375 + 0.25 * float(n), z + 0.125)
	c.take(x, z, 2.9, 1.0)


## A rick of split billets, their pale ends out, between stakes, under a strip of bark.
static func _cordwood(c: PoiCanvas, x: float, z: float, ln: float, spec: Dictionary) -> void:
	var hv := (1.0 if D.did(spec, "buy") and ln < 4.0 else 1.5) if not D.looted(spec) else 0.5
	for i in range(c.vi(x - 0.5), c.vi(x + 0.5)):
		for k in range(c.vk(z - ln * 0.5), c.vk(z + ln * 0.5)):
			var top := c.vy(hv) + int(c.h(k / 5, 12) * 3.0) - 1
			for y in range(c.gy, top):
				var edge := (y / 2 + k / 2 * 3) % 7
				c.fill("bark" if edge == 0 else ("plank" if edge < 4 else "straw"), i, y, k, i, y, k)
	for s: float in [-1.0, 1.0]:
		D.rod(c, "timber", Vector3(x, 0.0, z + s * (ln * 0.5 + 0.1)), Vector3(x, hv + 0.4, z + s * (ln * 0.5 + 0.1)), 1)
	c.take(x, z, 0.8, ln * 0.5 + 0.2)


static func _block(c: PoiCanvas, x: float, z: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	c.disc("bark", i, k, 3.2, c.gy, c.gy + 3, 1)
	c.disc("plank", i, k, 2.4, c.gy + 4, c.gy + 4, 1)
	c.fill(D.METAL, i - 1, c.gy + 5, k, i + 1, c.gy + 6, k)
	c.beam("timber", Vector3(i, c.gy + 6, k), Vector3(i + 5, c.gy + 10, k), 1)
	for q in 9:
		D.box(c, "plank" if q % 2 == 0 else "straw", x + c.rrange(-1.1, 1.0), 0.0, z + c.rrange(-1.0, 1.0), x + 0.25 + c.rrange(-1.1, 1.0), 0.125, z + 0.125 + c.rrange(-1.0, 1.0))
	c.take(x, z, 0.8, 0.8)


static func _stump(c: PoiCanvas, p: Vector2) -> void:
	var i := c.vi(p.x)
	var k := c.vk(p.y)
	var r := c.rrange(2.0, 3.6)
	var t := c.gy + c.rint(2, 4)
	c.disc("bark", i, k, r, c.gy, t, 1)
	c.disc("plank" if D.alive(c) else "deadwood", i, k, r - 0.9, t, t, 1)
	c.fill("bark", i, t, k, i, t, k)
	c.take(p.x, p.y, 0.45, 0.45)
