extends RefCounted
## The upward falls: water climbs out of a pool and goes through a hole in the isle that floats over it, roots hanging about it.
## Isle and water are parts: the one bobs, the other is a running sheet (live.gd). Plans: one rope, three strands, two springs.

const K := preload("res://world/pois/bodies/sk/shapes.gd")
const Live := preload("res://world/pois/bodies/sk/live.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	K.begin(c, spec)
	K.role(c, "under", [])
	K.role(c, "vein", ["arcanevein"], true)
	K.role(c, "foam", ["snow"])
	K.role(c, "wet", ["oasiswater"])
	var w := measures(spec)
	c.counts["plan:" + String(["one rope", "three strands", "two springs"][int(w["plan"])])] = 1
	var pr := float(w["pr"])
	K.ground(c, "moss", "ground", 0, 0, pr + 3.0, pr + 2.7, 0.35)
	c.disc("wet", c.cx, c.cz, pr * K.INV, c.gy, c.gy, 1)
	for i in 5:                                                       # rings that run in, not out
		c.ring("foam", c.cx, c.cz, pr * K.INV * (0.25 + 0.17 * float(i)), pr * K.INV * (0.25 + 0.17 * float(i)) - 1.0, c.gy, c.gy)
	K.front(c, spec, 0.0, pr + 1.4)
	var n := 21
	for i in n:
		var a := TAU * float(i) / float(n) + c.rrange(-0.07, 0.07)
		if absf(angle_difference(a, PI * 0.5)) < (0.62 if cos(a) > 0.0 else 0.95):
			continue
		var s := c.rrange(0.35, 0.85)
		K.blob(c, "stone", Vector3(cos(a) * (pr + 0.35), 0.1, sin(a) * (pr + 0.35)), Vector3(s, s * c.rrange(0.5, 1.2), s), 0.35)
		if c.r01() < 0.6:
			K.blob(c, "moss", Vector3(cos(a) * (pr + 0.4), 0.1 + s * 0.6, sin(a) * (pr + 0.4)), Vector3(s * 0.7, 0.15, s * 0.7), 0.4)
	for i in 26:
		var a4 := c.rrange(0.0, TAU)
		var d4 := pr + c.rrange(0.9, 2.3)
		var i4 := c.vi(cos(a4) * d4)
		var k4 := c.vk(sin(a4) * d4)
		if sin(a4) * d4 > 0.0 and absf(cos(a4) * d4) < 4.2:                   # not where he walks
			continue
		if c.vol.get_voxel(i4, c.gy + 1, k4) == 0:
			c.fill("leaf", i4, c.gy, k4, i4, c.gy + 1, k4)
			c.fill("accent", i4, c.gy + 2, k4, i4, c.gy + 2, k4)
	if PoiBody.did(spec, "ritual"):                                   # what he dropped in goes round and will go up
		for s in 5:
			var a5 := TAU * float(s) / 5.0 + 0.4
			c.fill("accent", c.vi(cos(a5) * pr * 0.6), c.gy + 1, c.vk(sin(a5) * pr * 0.6), c.vi(cos(a5) * pr * 0.6) + 1, c.gy + 1, c.vk(sin(a5) * pr * 0.6))
	c.hook("act:ritual", Vector3(0, 0, pr + 0.9), PI)
	K.seat(c, "stone", -3.0, pr + 1.9, 0.6)
	if PoiBody.did(spec, "rest"):
		K.on_seat(c, "leaf", -3.0, pr + 1.9)
	c.hook("beast:deer", Vector3(3.6, 0, pr + 1.2), -2.2)
	K.oddity(c, ["boat", "chair", "ladder", "head", "cage"], Vector2(8.0, 8.0))
	K.finish(c, spec)


## What the body and its ropes must agree on, off the seed.
static func measures(spec: Dictionary) -> Dictionary:
	var s := K.key(spec)
	return {"plan": mini(int(VoxelVolume.hash3(s, 3, 401) * 3.0), 2), "high": lerpf(9.0, 11.5, VoxelVolume.hash3(s, 5, 401)), "pr": lerpf(3.0, 3.8, VoxelVolume.hash3(s, 7, 401))}


static func parts(spec: Dictionary) -> Array:
	var w := measures(spec)
	var high := float(w["high"])
	return [{"id": "isle", "at": Vector3(0, high, 0), "axis": Vector3.UP, "half": Vector2(5.2, 5.2), "height": 2.4, "footing": 7.4, "motion": "bob", "amp": 0.06, "rate": 0.5},
		{"id": "water", "at": Vector3(0, 0.1, 0), "node": true}]


## The isle: it floats, a hole through it, its roots hanging down about the water.
static func draw_part(_id: String, c: PoiCanvas, spec: Dictionary) -> void:
	K.begin(c, spec)
	K.role(c, "under", [])
	K.role(c, "vein", ["arcanevein"], true)
	K.role(c, "wet", ["oasiswater"])
	var rad := c.rrange(3.2, 4.1)
	K.isle(c, 0, 0, 0, rad, c.rrange(2.2, 3.4))
	c.disc("dark", c.cx, c.cz, 7.0, c.gy - 1, c.gy - 1, 1)
	c.disc("wet", c.cx, c.cz, 6.5, c.gy, c.gy, 1)
	c.ring("stone", c.cx, c.cz, 9.0, 6.5, c.gy - 1, c.gy + 1)
	for i in 9:
		var a := K.GOLDEN * float(i)
		var r := rad * c.rrange(0.45, 0.85)
		var from := Vector3(cos(a) * r, -0.7, sin(a) * r)
		var long := c.rrange(1.8, 6.0)
		var mid := from + Vector3(c.rrange(-0.4, 0.4), -long * 0.5, c.rrange(-0.4, 0.4))
		K.limb(c, "bark", PackedVector3Array([from, mid, mid + Vector3(c.rrange(-0.4, 0.4), -long * 0.5, c.rrange(-0.4, 0.4))]), 0.13, 0.07)
		K.blob(c, "leaf", from + Vector3(0, -0.2, 0), Vector3(0.4, 0.3, 0.4), 0.6)
		if long > 3.5:
			K.blob(c, "leaf", mid, Vector3(0.28, 0.2, 0.28), 0.6)
	if c.r01() < 0.6:
		var t := Vector3(-rad * 0.55, 0, -rad * 0.3)
		K.taper(c, "bark", t - Vector3(0, 0.4, 0), t + Vector3(0.1, 1.2, 0), 0.16, 0.12)
		K.blob(c, "leaf", t + Vector3(0.1, 1.6, 0), Vector3(0.95, 0.65, 0.95), 0.45)


## The water, its drops and its cloud: no voxels (live.gd).
static func node_part(_id: String, spec: Dictionary) -> Node3D:
	var w := measures(spec)
	var n := Node3D.new()
	var strands: int = 3 if int(w["plan"]) == 1 else 1
	for q in strands:
		n.add_child(Live.rising(float(w["high"]) - 0.4, 0.95 if strands == 1 else 0.42, TAU * float(q) / float(strands), 0.35 if strands == 1 else 1.0))
	if int(w["plan"]) == 2:
		var second := Live.rising(float(w["high"]) - 0.8, 0.34, 1.0, 0.5)
		second.position = Vector3(float(w["pr"]) * 0.45 * K.side(spec), 0, 0.6)
		n.add_child(second)
	n.add_child(Live.drops(float(w["high"]) - 1.0, 2.4))
	var cloud := Live.steam(2.6, 1.5, "cloud")
	cloud.position.y = float(w["high"]) + 0.1
	n.add_child(cloud)
	return n
