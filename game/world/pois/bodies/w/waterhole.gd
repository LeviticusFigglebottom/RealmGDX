extends RefCounted
## The waterhole: the shore of a shallow pool that everything comes to. Trodden mud with the tracks of many feet, runs
## that lead to it, a tree or two that found the water, stones a man can sit on, drovers' troughs and a hollowed log, a
## watcher's hide of branches, bones of what was too slow. The dry bank and the way in lie at +Z, the water at -Z.
## Beasts stand at the hooks "beast:drink0" to "4"; "lurk" is where a hunter would lie.

const Green := preload("res://world/pois/bodies/poi_green.gd")
const D := preload("res://world/pois/bodies/w/w_draw.gd")
const EDGE := 0.5
static var floored := true                # tests only: false as it was, every thing on a block of its own


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	var side := 1.0 if c.r01() < 0.5 else -1.0
	var drinks := PackedFloat32Array()
	if is_nan(D.water(spec)):
		D.pond(c, -11.0, -9.8, 11.0, EDGE, 0.8, 2.6)
	if floored:
		_floor(c)
	c.worn.append({"shore": 3.1, "back": 0.7})                        # the mud, as wide as they stand to drink
	for q in 5:
		var a := lerpf(-1.1, 1.1, float(q) / 4.0) + c.rrange(-0.12, 0.12)
		_run(c, Vector2(sin(a) * 3.0, EDGE + 0.6), Vector2(sin(a) * 11.0, EDGE + 1.0 + cos(a) * 7.0))
		D.beast(c, "drink%d" % q, sin(a) * 5.4, EDGE + 1.1, PI)
		drinks.append(sin(a) * 5.4)
	_tree(c, side * 8.6, 4.4, c.rrange(5.6, 7.2))
	if c.r01() < 0.7:
		_tree(c, side * 10.6, 7.6, c.rrange(4.4, 5.6))
	_stones(c, -side * 6.8, 2.2)
	_log_trough(c, -side * 3.4, 6.2, D.did(spec, "help"))
	if c.r01() < 0.6:
		D.hitch(c, -side * 5.4, 8.4, 3.0)
	_hide(c, side * 5.2, 9.2)
	D.own_thing(c, spec, [Vector2(-side * 9.8, 9.4), Vector2(side * 10.0, 9.2), Vector2(-side * 10.8, 2.6), Vector2(-side * 2.2, 10.6)])
	_bones(c, -side * 9.6, 5.8)
	_reeds(c, drinks)
	c.hook("lurk", Vector3(side * 10.4, 0.0, 2.2))
	D.act(c, "help", -side * 3.4, 5.0)
	D.act(c, "buy", -side * 1.0, EDGE + 0.9, PI)
	if D.did(spec, "buy"):                                             # where he knelt to fill his skin
		D.box(c, "water", -side * 1.0 - 0.25, 0.0, EDGE + 0.1, -side * 1.0 + 0.25, 0.125, EDGE + 0.35)
		D.box(c, "stone", -side * 1.0 + 0.5, 0.0, EDGE + 0.2, -side * 1.0 + 0.875, 0.25, EDGE + 0.5)
	var spot := PoiBody.spot_of(String(spec["kind"]))
	c.worn.append({"a": Vector2(spot.x, EDGE + 1.0), "b": Vector2(spot.x, c.half.y), "ra": 1.0, "rb": 0.6})      # his own way in, as broad as the trodden one that brings him


## Level earth under all that stands on this shore, round at its corners: on falling land a bone, a stone or a trough beside it stood on a
## block of itself that hung out of the bank.
static func _floor(c: PoiCanvas) -> void:
	var z0 := EDGE - 0.6
	var z1 := c.half.y - 0.5
	for k in range(c.vk(z0), c.vk(z1)):
		for i in range(c.vi(-12.4), c.vi(12.4)):
			var p := c.at_m(i, c.gy, k)
			var wave := (VoxelVolume.value_noise(float(i) / 15.0, float(k) / 15.0, c.seed_v + 23) - 0.5) * 1.2
			var out := Vector2(maxf(absf(p.x) - 8.4, 0.0), maxf(p.z - (z1 - 4.0), 0.0)).length()
			if out + wave < 3.9 and c.vol.get_voxel(i, c.gy, k) == 0:
				c.fill("ground", i, c.gy, k, i, c.gy, k)


## A path worn by feet that always came this way.
static func _run(c: PoiCanvas, a: Vector2, b: Vector2) -> void:
	var bend := Vector2(-(b - a).y, (b - a).x).normalized() * c.rrange(-1.4, 1.4)
	var was := a
	for s in range(1, 7):
		var t := float(s) / 6.0
		var p := a.lerp(b, t) + bend * sin(t * PI)
		c.worn.append({"a": was, "b": p, "ra": lerpf(0.65, 0.3, t - 1.0 / 6.0), "rb": lerpf(0.65, 0.3, t)})
		was = p


## A tree of the land by the water; a dead one in a ruin.
static func _tree(c: PoiCanvas, x: float, z: float, hv: float) -> void:
	Green.put(c, "snag" if c.state == "ruined" else "tree", x, z, hv)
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


## The rivers' own reeds and cattails, in clumps along the shore: the tall ones in the middle, leaning outward, none where they come to drink.
static func _reeds(c: PoiCanvas, drinks: PackedFloat32Array) -> void:
	for q in 11:
		var x := lerpf(-11.6, 11.6, (float(q) + c.rrange(0.15, 0.85)) / 11.0)
		var near := 99.0
		for d in drinks:
			near = minf(near, absf(x - d))
		if near < 1.0:
			continue
		var wide := c.rrange(0.45, 1.25)
		var over := c.rrange(0.0, 0.5)
		for r in c.rint(4, 9):
			var at := Vector2(c.rrange(-1.0, 1.0), c.rrange(-1.0, 1.0))
			c.reeds.append({"n": q * 20 + r, "x": x + at.x * wide, "over": over + at.y * wide * 0.55,
				"h": lerpf(1.12, 0.55, minf(at.length(), 1.0)) * c.rrange(0.85, 1.12), "lean": at * 0.16 + Vector2(c.rrange(-0.09, 0.09), c.rrange(-0.09, 0.09)), "yaw": c.rrange(0.0, TAU)})
