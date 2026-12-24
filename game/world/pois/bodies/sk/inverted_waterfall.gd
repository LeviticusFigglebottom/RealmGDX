extends RefCounted
## The upward falls: water climbs out of a pool in a rope and goes through a hole in the isle above it, which old roots hold
## down. The ropes are parts that turn: a screw of water that turns about its axis climbs. Plans: one rope, three strands, two
## springs.

const K := preload("res://world/pois/bodies/sk/shapes.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	K.role(c, "under", [], ["#8a8494", "#9b94a6", "#7b7486"])
	K.role(c, "vein", ["arcanevein"], ["#a890f0", "#c8b4ff"], true)
	K.role(c, "foam", ["snow"], ["#eef6fa", "#dcecf4"])
	K.role(c, "wet", ["oasiswater"], ["#4e9cb4", "#66b4c8", "#3c88a0"])
	var w := measures(spec)
	c.counts["plan:" + String(["one rope", "three strands", "two springs"][int(w["plan"])])] = 1
	var high := float(w["high"])
	var pr := float(w["pr"])
	var rad := c.rrange(3.2, 4.0)
	K.ground(c, "moss", "ground", 0, 0, pr + 3.0, pr + 2.7, 0.35)
	c.disc("wet", c.cx, c.cz, pr * K.INV, c.gy, c.gy, 1)
	for i in 5:                                                       # rings that run in, not out
		c.ring("foam", c.cx, c.cz, pr * K.INV * (0.25 + 0.17 * float(i)), pr * K.INV * (0.25 + 0.17 * float(i)) - 1.0, c.gy, c.gy)
	K.front(c, spec, 0.0, pr + 1.4)
	var n := 21
	for i in n:
		var a := TAU * float(i) / float(n) + c.rrange(-0.07, 0.07)
		if absf(angle_difference(a, PI * 0.5)) < 0.42:
			continue
		var s := c.rrange(0.35, 0.85)
		K.blob(c, "stone", Vector3(cos(a) * (pr + 0.35), 0.1, sin(a) * (pr + 0.35)), Vector3(s, s * c.rrange(0.5, 1.2), s), 0.35)
		if c.r01() < 0.6:
			K.blob(c, "moss", Vector3(cos(a) * (pr + 0.4), 0.1 + s * 0.6, sin(a) * (pr + 0.4)), Vector3(s * 0.7, 0.15, s * 0.7), 0.4)
	K.isle(c, 0, high, 0, rad, c.rrange(2.2, 3.0))
	c.disc("dark", c.cx, c.cz, 7.0, c.vy(high) - 1, c.vy(high) - 1, 1)
	c.disc("wet", c.cx, c.cz, 6.5, c.vy(high), c.vy(high), 1)
	c.ring("stone", c.cx, c.cz, 9.0, 6.5, c.vy(high) - 1, c.vy(high) + 1)
	for i in 3:                                                       # where it brims over it goes off as cloud
		var a1 := c.rrange(0.0, TAU)
		for k in 4:
			K.blob(c, "foam", Vector3(cos(a1) * (rad * 0.75 + 0.45 * float(k)), high + 0.1 + 0.28 * float(k), sin(a1) * (rad * 0.75 + 0.45 * float(k))), Vector3(0.5, 0.3, 0.5) * (1.0 - 0.12 * float(k)), 0.5)
	# roots that hold it: they went down with it when it rose, or up
	for i in 3:
		var a2 := PI * 0.5 + TAU * float(i + 1) / 4.0 + c.rrange(-0.2, 0.2)
		var pts := PackedVector3Array()
		for k in 10:
			var t := float(k) / 9.0
			var d := lerpf(pr + 0.7, rad * 0.62, smoothstep(0.0, 1.0, t)) + 0.35 * sin(t * 8.0 + float(i))
			pts.append(Vector3(cos(a2 + 0.5 * t) * d, high * t - 0.4 * (1.0 - t) - 0.7 * t, sin(a2 + 0.5 * t) * d))
		K.limb(c, "bark", pts, 0.30, 0.17)
		for k in range(2, 9):
			K.blob(c, "leaf", pts[k] + Vector3(0, 0.1, 0), Vector3(0.36, 0.2, 0.36), 0.6)
	for i in 26:
		var a4 := c.rrange(0.0, TAU)
		var d4 := pr + c.rrange(0.9, 2.3)
		var i4 := c.vi(cos(a4) * d4)
		var k4 := c.vk(sin(a4) * d4)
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


## What the body and its ropes must agree on, off the seed.
static func measures(spec: Dictionary) -> Dictionary:
	var s := int(spec["seed"])
	return {"plan": mini(int(VoxelVolume.hash3(s, 3, 401) * 3.0), 2), "high": lerpf(9.0, 11.5, VoxelVolume.hash3(s, 5, 401)), "pr": lerpf(3.0, 3.8, VoxelVolume.hash3(s, 7, 401))}


static func parts(spec: Dictionary) -> Array:
	var w := measures(spec)
	var hv := (float(w["high"]) - 1.6) * 0.5
	var out: Array = [{"id": "rope", "at": Vector3(0, hv + 0.1, 0), "axis": Vector3.UP, "half": Vector3(1.5, hv + 0.2, 1.5), "motion": "turn", "rate": 1.7},
		{"id": "drops", "at": Vector3(0, hv + 0.1, 0), "axis": Vector3.UP, "half": Vector3(2.4, hv, 2.4), "motion": "turn", "rate": 0.9}]
	if int(w["plan"]) == 2:
		out.append({"id": "spring", "at": Vector3(float(w["pr"]) * 0.52, hv * 0.55, 0.7), "axis": Vector3.UP, "half": Vector3(0.8, hv * 0.56, 0.8), "motion": "turn", "rate": 2.6})
	return out


## A left-handed screw: turned the way its part turns, every thread of it goes up.
static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	K.role(c, "foam", ["snow"], ["#eef6fa", "#dcecf4"])
	K.role(c, "wet", ["oasiswater"], ["#4e9cb4", "#66b4c8", "#3c88a0"])
	var long := float(c.sy - 6)
	if id == "drops":
		for i in 70:
			var t := (float(i) + 0.5) / 70.0
			var a := -t * TAU * 5.0 + float(posmod(i, 3)) * TAU / 3.0
			var d := c.rrange(1.4, 2.2) * K.INV
			var x := c.cx + int(cos(a) * d)
			var z := c.cz + int(sin(a) * d)
			var y := 2 + int(t * (long - 4.0))
			c.fill("foam" if posmod(i, 2) == 0 else "wet", x, y, z, x, y + c.rint(0, 2), z)
		return
	var threads: int = 3 if int(measures(spec)["plan"]) == 1 else 2
	var turns := 1.6 if id == "rope" else 1.1
	var wide := (0.62 if threads == 2 else 0.95) if id == "rope" else 0.34
	for y in range(1, c.sy - 3):
		var t := float(y) / long
		var flare := 0.45 + 0.75 * pow(absf(t * 2.0 - 1.0), 1.8)
		for q in threads:
			var a := -t * TAU * turns + TAU * float(q) / float(threads)
			var r := wide * flare * K.INV
			var o := Vector2(float(c.cx) + cos(a) * r, float(c.cz) + sin(a) * r)
			var thick := (2.7 if threads == 2 else 2.0) * (0.75 + 0.5 * absf(t * 2.0 - 1.0)) * (1.0 if id == "rope" else 0.7)
			var m := ceili(thick)
			for k in range(-m, m + 1):
				for i in range(-m, m + 1):
					var d2 := sqrt(float(i * i + k * k))
					if d2 > thick:
						continue
					var streak := VoxelVolume.value_noise(float(i + q * 9) / 1.6, float(k * 3 + y) / 5.0, c.seed_v)
					c.fill("foam" if streak > 0.66 or (d2 > thick - 1.0 and t > 0.8) else "wet", int(o.x) + i, y, int(o.y) + k, int(o.x) + i, y, int(o.y) + k)
