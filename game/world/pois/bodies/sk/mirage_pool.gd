extends RefCounted
## The mirage pool: the bed of a lake that was, clay split in plates and salt where its shores stood, and what those left who
## came for the water. The lake itself is a part that keeps its distance from whoever walks towards it, till he sits down.
## Plans: a boat, a jetty, a caravan's halt.

const K := preload("res://world/pois/bodies/sk/shapes.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	K.role(c, "clay", [], ["#b09a7c", "#bca88a", "#a08a6e"])
	K.role(c, "salt", ["snow"], ["#f0ebe0", "#e2dccd"])
	K.role(c, "tile", ["tilework"], ["#3aa0a8", "#f0e4c8", "#d8a83c"])
	var plan := K.plan(c, ["a boat", "a jetty", "a caravan's halt"])
	var rx := c.rrange(7.6, 8.7)
	var rz := c.rrange(6.8, 8.0)
	var clay := c.ids("clay")
	var salt := c.ids("salt")
	const CELL := 9
	var wi := int(rx * K.INV)
	var wk := int(rz * K.INV)
	for k in range(-wk, wk + 1):
		for i in range(-wi, wi + 1):
			var ang := atan2(float(k), float(i))
			var d := sqrt(pow(float(i) / float(wi), 2.0) + pow(float(k) / float(wk), 2.0)) / (1.0 - 0.05 + 0.04 * sin(ang * 5.0 + float(c.seed_v & 7)) + 0.03 * sin(ang * 3.0))
			if d > 1.0:
				continue
			var best := 1.0e9
			var next := 1.0e9
			var who := Vector2i.ZERO
			var gi := floori(float(i) / float(CELL))
			var gk := floori(float(k) / float(CELL))
			for qk in range(gk - 1, gk + 2):
				for qi in range(gi - 1, gi + 2):
					var px := (float(qi) + 0.15 + 0.7 * c.h(qi, qk, 41)) * float(CELL) - float(i)
					var pk := (float(qk) + 0.15 + 0.7 * c.h(qi, qk, 43)) * float(CELL) - float(k)
					var dd := sqrt(px * px + pk * pk)
					if dd < best:
						next = best
						best = dd
						who = Vector2i(qi, qk)
					elif dd < next:
						next = dd
			if next - best < lerpf(1.7, 0.7, d):                          # the split, wider where the water stood longest
				continue
			var shore := absf(fposmod(d * 5.0, 1.0) - 0.5) < 0.07 and d > 0.45
			var id := salt[0] if shore else clay[posmod(int(c.h(who.x, who.y, 7) * 53.0), clay.size())]
			c.vol.set_voxel(c.cx + i, c.gy, c.cz + k, id)
			if next - best < 2.6 and c.h(who.x, who.y, 9) < 0.14:          # curled at its edge
				c.vol.set_voxel(c.cx + i, c.gy + 1, c.cz + k, id)
	K.front(c, spec, 0.0, 6.9)
	if PoiBody.did(spec, "ritual"):                                     # it came while he sat: the plates before him are wet
		c.disc("stone2", c.cx, c.cz, 11.0, c.gy, c.gy, 1)
		c.disc("water", c.cx, c.cz, 9.0, c.gy, c.gy, 1)
	match plan:
		0:
			_boat(c, Vector3(c.rrange(-3.5, -1.5), 0, c.rrange(-2.0, 0.5)))
		1:
			var x := c.rrange(-3.6, -2.2)
			for k2 in 26:
				if c.r01() < (0.25 if c.state in ["ruined", "abandoned"] else 0.08):
					continue
				K.box(c, "deadwood", Vector3(x + c.rrange(-0.06, 0.06), 0.62, 5.8 - 0.25 * float(k2)), Vector3(1.4, 0.125, 0.25))
			for k3 in 6:
				for s: float in [-0.6, 0.6]:
					K.box(c, "timber", Vector3(x + s, 0, 5.7 - 1.25 * float(k3)), Vector3(0.18, c.rrange(0.75, 1.15), 0.18))
			for s2: float in [-0.6, 0.6]:
				K.box(c, "timber", Vector3(x + s2, 0.5, 2.7), Vector3(0.14, 0.14, 6.3))
			K.box(c, "timber", Vector3(x, 0.25, 5.95), Vector3(1.4, 0.2, 0.3))                  # a step up at its landward end
			K.box(c, "rope", Vector3(x + 0.6, 0.1, -0.6), Vector3(0.125, 0.8, 0.125))
		_:
			for k4 in 7:
				K.jar(c, "tile" if posmod(k4, 3) == 0 else "clay", -3.0 + 0.62 * float(k4) + c.rrange(-0.08, 0.08), 3.2 + c.rrange(-0.3, 0.3), c.rrange(0.5, 0.8))
			K.box(c, "timber", Vector3(2.6, 0, 2.9), Vector3(0.125, 2.6, 0.125))
			K.box(c, "cloth", Vector3(3.1, 1.9, 2.9), Vector3(0.9, 0.62, 0.125))
			K.box(c, "hide", Vector3(3.4, 0, 3.9), Vector3(1.0, 0.45, 0.6))
			K.box(c, "canvas", Vector3(3.4, 0.45, 3.9), Vector3(0.5, 0.2, 0.62))
	for k5 in 5:                                                        # seats of those who sat and waited, and one's cup
		var a := lerpf(0.5, PI - 0.5, float(k5) / 4.0)
		var p := Vector3(cos(a) * 2.7, 0.1, 5.0 + sin(a) * 1.1)
		if absf(p.x) > 0.6:
			K.blob(c, "stone", p, Vector3(0.42, 0.34, 0.36), 0.2)
			c.disc("path", c.vi(p.x), c.vk(p.z - 0.6), 2.6, c.gy, c.gy, 1)
	c.fill("gold", c.vi(1.7), c.gy, c.vk(5.0), c.vi(1.7) + 1, c.gy + 1, c.vk(5.0) + 1)
	if PoiBody.did(spec, "rest"):                                       # somebody's fire of last night
		c.ring("stone", c.vi(-1.4), c.vk(6.6), 3.2, 2.0, c.gy, c.gy)
		c.disc("ash", c.vi(-1.4), c.vk(6.6), 2.0, c.gy, c.gy, 1)
	c.hook("act:rest", Vector3(-1.5, 0, 5.4), PI)
	c.hook("act:ritual", Vector3(0.9, 0, 5.4), PI)
	c.hook("person:waiting", Vector3(3.3, 0, 6.7), PI + 0.3)


static func parts(spec: Dictionary) -> Array:
	# `shy`: it keeps so many metres from whoever looks for it. When he has sat and waited, it has come: then it lies here.
	return [{"id": "lake", "at": Vector3(0, 0.16, -1.0), "axis": Vector3.UP, "half": Vector3(8.0, 0.5, 6.0), "motion": "bob", "amp": 0.03, "rate": 0.8,
		"shy": 0.0 if PoiBody.did(spec, "ritual") else 34.0}]


## The lake: a skin of light, thin at its shore, reeds and their likeness on their heads in it.
static func draw_part(_id: String, c: PoiCanvas, _spec: Dictionary) -> void:
	K.role(c, "wet", ["oasiswater"], ["#4e9cb4", "#66b4c8", "#3c88a0"])
	K.role(c, "sky", [], ["#a9c8dc", "#bcd6e6", "#94b8d0"])
	var w := c.sx / 2 - 5
	var d := c.sz / 2 - 5
	for k in range(-d, d + 1):
		for i in range(-w, w + 1):
			var a := atan2(float(k), float(i))
			var r := sqrt(pow(float(i) / float(w), 2.0) + pow(float(k) / float(d), 2.0)) / (0.90 + 0.07 * sin(a * 3.0 + 1.0) + 0.03 * sin(a * 8.0))
			if r > 1.0:
				continue
			var band := VoxelVolume.value_noise(float(i >> 3) / 2.8, float(k >> 1) / 1.8, c.seed_v)
			if r > 0.8 and band < (r - 0.8) * 3.6:                              # it tears at its shore, in long streaks
				continue
			c.fill("sky" if band > 0.52 else "wet", c.cx + i, c.gy, c.cz + k, c.cx + i, c.gy, c.cz + k)


static func _boat(c: PoiCanvas, p: Vector3) -> void:
	var o := K.at(c, p.x, 0, p.z)
	var turn := c.rrange(-0.5, 0.5)
	const L := 19
	for s in range(-L * 2, L * 2 + 1):
		var t := float(s) / float(L * 2)
		var half := 6.4 * (1.0 - pow(absf(t), 2.6))
		var sheer := 2.2 * pow(absf(t), 3.0)
		for j in 6:
			var w := half * (0.45 + 0.55 * sqrt(float(j) / 5.0))
			if j == 3 and s > 6 and s < 14:                             # the plank that is gone
				continue
			for e: float in [-1.0, 1.0]:
				var q := Vector2(w * e, t * float(L)).rotated(turn)
				var i := int(floor(o.x + q.x))
				var k := int(floor(o.z + q.y))
				var y := int(o.y + float(j) + sheer)
				c.fill("deadwood" if posmod(j, 2) == 0 else "plank", i, y, k, i, y + 1, k)
		if absf(t) < 0.85:
			for u in range(int(-half * 0.45), int(half * 0.45) + 1):
				var q2 := Vector2(float(u), t * float(L)).rotated(turn)
				c.fill("deadwood", int(floor(o.x + q2.x)), int(o.y), int(floor(o.z + q2.y)), int(floor(o.x + q2.x)), int(o.y), int(floor(o.z + q2.y)))
	for t2: float in [-0.35, 0.3]:
		for u2 in range(-11, 12):
			var q3 := Vector2(float(u2) * 0.5, t2 * float(L)).rotated(turn)
			c.fill("plank", int(floor(o.x + q3.x)), int(o.y) + 4, int(floor(o.z + q3.y)), int(floor(o.x + q3.x)) + 1, int(o.y) + 4, int(floor(o.z + q3.y)) + 1)
