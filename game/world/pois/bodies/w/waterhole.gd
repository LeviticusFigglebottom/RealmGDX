extends RefCounted
## The waterhole: the shore of a shallow pool that everything comes to. Trodden mud with the tracks of many feet, runs
## that lead to it, a tree or two that found the water, stones a man can sit on, drovers' troughs and a hollowed log, a
## watcher's hide of branches, bones of what was too slow. The dry bank and the way in lie at +Z, the water at -Z.
## Beasts stand at the hooks "beast:drink0" to "4"; "lurk" is where a hunter would lie.

const D := preload("res://world/pois/bodies/w/w_draw.gd")
const EDGE := 0.5


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var side := 1.0 if c.r01() < 0.5 else -1.0
	if is_nan(D.water(spec)):
		D.pond(c, -12.6, -11.4, 12.6, EDGE)
	_mud(c)
	for q in 5:
		var a := lerpf(-1.1, 1.1, float(q) / 4.0) + c.rrange(-0.12, 0.12)
		_run(c, Vector2(sin(a) * 3.0, EDGE + 0.6), Vector2(sin(a) * 11.0, EDGE + 1.0 + cos(a) * 7.0))
		D.beast(c, "drink%d" % q, sin(a) * 5.4, EDGE + 1.1, PI)
	_tree(c, side * 8.6, 4.4, c.rrange(5.6, 7.2))
	if c.r01() < 0.7:
		_tree(c, side * 10.6, 7.6, c.rrange(4.4, 5.6))
	_stones(c, -side * 6.8, 2.2)
	_log_trough(c, -side * 3.4, 6.2, D.did(spec, "help"))
	if c.r01() < 0.6:
		D.hitch(c, -side * 5.4, 8.4, 3.0)
	_hide(c, side * 5.2, 9.2)
	D.own_thing(c, spec, [Vector2(-side * 9.8, 9.4), Vector2(side * 11.4, 10.4), Vector2(-side * 11.4, 2.4), Vector2(-side * 2.2, 10.6)])
	_bones(c, -side * 9.6, 5.8)
	for q2 in 22:
		var x := c.rrange(-12.0, 12.0)
		_reeds(c, x, EDGE + c.rrange(-1.6, 0.2) - absf(x) * 0.03)
	c.hook("lurk", Vector3(side * 10.4, 0.0, 2.2))
	D.act(c, "help", -side * 3.4, 5.0)
	D.act(c, "buy", -side * 1.0, EDGE + 0.9, PI)
	if D.did(spec, "buy"):                                             # where he knelt to fill his skin
		D.box(c, "water", -side * 1.0 - 0.25, 0.0, EDGE + 0.1, -side * 1.0 + 0.25, 0.125, EDGE + 0.35)
		D.box(c, "stone", -side * 1.0 + 0.5, 0.0, EDGE + 0.2, -side * 1.0 + 0.875, 0.25, EDGE + 0.5)
	D.way(c, spec)


static func _mud(c: PoiCanvas) -> void:
	for k in range(c.vk(EDGE - 0.6), c.vk(EDGE + 4.2)):
		for i in range(c.vi(-11.5), c.vi(11.5)):
			var p := c.at_m(i, c.gy, k)
			var d := (p.z - EDGE) / 4.2 + absf(p.x) / 26.0
			var n := VoxelVolume.value_noise(float(i) / 8.0, float(k) / 8.0, c.seed_v + 23)
			if d + (n - 0.5) * 0.6 > 0.75:
				continue
			# Hoof by hoof: pairs of prints, some holding water.
			var print_ := posmod(i + (k / 5) * 3, 6) < 2 and posmod(k, 5) < 2 and c.h(i / 6, k / 5, 24) < 0.5
			if print_:
				if d < 0.25:
					c.fill("water", i, c.gy, k, i, c.gy, k)
				continue
			c.fill("soil" if n < 0.6 else "path", i, c.gy, k, i, c.gy, k)


## A path worn by feet that always came this way.
static func _run(c: PoiCanvas, a: Vector2, b: Vector2) -> void:
	var bend := Vector2(-(b - a).y, (b - a).x).normalized() * c.rrange(-1.4, 1.4)
	var n := int(a.distance_to(b) * 4.0)
	for s in n + 1:
		var t := float(s) / float(n)
		var p := a.lerp(b, t) + bend * sin(t * PI)
		var w := lerpf(0.55, 0.3, t) + c.h(s, 25) * 0.1
		for k in range(c.vk(p.y - w), c.vk(p.y + w) + 1):
			for i in range(c.vi(p.x - w), c.vi(p.x + w) + 1):
				if c.vol.get_voxel(i, c.gy, k) == 0 and c.h(i, k, 26) < 0.86:
					c.fill("path", i, c.gy, k, i, c.gy, k)


## A tree that leans over the water: a bent trunk, roots, crowns in clumps; bare in a dry land's ruin.
static func _tree(c: PoiCanvas, x: float, z: float, hv: float) -> void:
	var base := Vector3(c.vi(x), c.gy, c.vk(z))
	var lean := Vector3(-signf(x) * 9.0, 0.0, -8.0)
	var mid := base + lean * 0.4 + Vector3(0.0, hv * 4.4, 0.0)
	var top := base + lean + Vector3(0.0, hv * 7.0, 0.0)
	c.taper("bark", base, mid, 3.4, 2.4)
	c.taper("bark", mid, top, 2.4, 1.5)
	for q in 5:
		var a := float(q) * TAU / 5.0 + c.rrange(-0.3, 0.3)
		c.taper("bark", base + Vector3(0.0, 2.0, 0.0), base + Vector3(cos(a) * 9.0, -1.0, sin(a) * 9.0), 1.8, 0.8)
		var tip := top + Vector3(cos(a) * hv * 2.6, c.rrange(-4.0, 5.0), sin(a) * hv * 2.6)
		c.taper("bark", mid.lerp(top, 0.7), tip, 1.4, 0.8)
		if c.state != "ruined":
			c.blob("leaf", tip, Vector3(hv * 1.7, hv * 0.85, hv * 1.7), 0.45, true)
	if c.state != "ruined":
		c.blob("leaf", top + Vector3(0.0, 3.0, 0.0), Vector3(hv * 2.0, hv, hv * 2.0), 0.4, true)
	c.take(x, z, 0.9, 0.9)


static func _stones(c: PoiCanvas, x: float, z: float) -> void:
	for q in 4:
		var p := Vector2(x + c.rrange(-1.7, 1.7), z + c.rrange(-1.3, 1.3))
		var r := c.rrange(3.5, 7.0)
		c.blob("stone", Vector3(c.vi(p.x), c.gy + 1, c.vk(p.y)), Vector3(r * 1.25, r * 0.75, r), 0.25)
	c.take(x, z, 2.2, 1.8)


## A log hollowed for the herds, propped with stones.
static func _log_trough(c: PoiCanvas, x: float, z: float, full: bool) -> void:
	var i0 := c.vi(x - 1.9)
	var i1 := c.vi(x + 1.9)
	c.taper("bark", Vector3(i0, c.gy + 3, c.vk(z)), Vector3(i1, c.gy + 3, c.vk(z)), 3.6, 3.2)
	c.clear(i0 + 2, c.gy + 4, c.vk(z) - 2, i1 - 2, c.gy + 7, c.vk(z) + 2)
	c.fill("water" if c.state != "ruined" else "moss", i0 + 2, c.gy + 4, c.vk(z) - 2, i1 - 2, c.gy + (5 if full else 4), c.vk(z) + 2)
	for s: int in [i0 + 3, i1 - 4]:
		c.fill("stone", s, c.gy, c.vk(z) - 5, s + 2, c.gy + 1, c.vk(z) + 5)
	c.take(x, z, 2.2, 0.7)


## The hide: branches bent over a frame, a slot to look through towards the water.
static func _hide(c: PoiCanvas, x: float, z: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	for ii in range(i - 11, i + 12):
		var u := float(ii - i) / 11.5
		var hv := int(12.0 * sqrt(maxf(1.0 - u * u, 0.0))) + 2
		for t in hv:
			var kk := k - 5 + int(5.0 * pow(float(t) / 14.0, 2.0))
			if t >= 7 and t <= 8 and absf(u) < 0.6:
				continue
			c.fill(["deadwood", "leaf", "timber", "straw"][int(c.h(ii, t, 27) * 4.0) % 4], ii, c.gy + t, kk, ii, c.gy + t, kk + 1)
	for s: int in [-10, 0, 10]:
		D.rod(c, "timber", Vector3(x + float(s) * 0.125, 0.0, z - 0.625), Vector3(x + float(s) * 0.125, 1.75 if s == 0 else 0.8, z - 0.5), 1)
	D.box(c, "straw", x - 1.0, 0.0, z - 0.3, x + 1.0, 0.125, z + 0.7)
	c.take(x, z, 1.6, 1.0)


static func _bones(c: PoiCanvas, x: float, z: float) -> void:
	var i := c.vi(x)
	var k := c.vk(z)
	c.fill("bone", i - 6, c.gy, k, i + 5, c.gy, k)
	for q in 5:
		var ii := i - 5 + q * 2
		for s: int in [-1, 1]:
			c.fill("bone", ii, c.gy, k + s, ii, c.gy, k + s * 3)
			c.fill("bone", ii, c.gy + 1, k + s * 3, ii, c.gy + 2 - q / 3, k + s * 3)
	c.fill("bone", i + 6, c.gy, k - 1, i + 8, c.gy + 2, k + 1)
	c.fill("bone", i + 7, c.gy + 2, k - 4, i + 7, c.gy + 2, k + 4)
	c.take(x, z, 1.2, 0.7)


static func _reeds(c: PoiCanvas, x: float, z: float) -> void:
	for q in 7:
		var i := c.vi(x + c.rrange(-0.4, 0.4))
		var k := c.vk(z + c.rrange(-0.3, 0.3))
		var hv := c.rint(5, 11)
		c.fill("leaf" if q % 3 != 0 else "straw", i, c.gy - 6, k, i, c.gy + hv, k)
		if q % 3 == 0:
			c.fill("bark", i, c.gy + hv + 1, k, i, c.gy + hv + 2, k)
