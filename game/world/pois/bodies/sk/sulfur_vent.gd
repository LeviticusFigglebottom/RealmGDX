extends RefCounted
## The sulphur vent: a mouth in the ground crusted yellow, fire deep in it, the trees near it dead, and the basket of whoever
## scrapes the crust for the healers. Its breath is a part that turns. Plans: a crack, three chimneys, a crater.

const K := preload("res://world/pois/bodies/sk/shapes.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	K.role(c, "sulfur", ["sulfur"])
	K.role(c, "crust", ["tuff"])
	var plan := plan_of(spec)
	c.counts["plan:" + String(["a crack", "three chimneys", "a crater"][plan])] = 1
	var big := big_of(spec)
	K.ground(c, "ash", "crust", 0, -0.4, 6.8, 6.0, 0.35)
	K.ground(c, "crust", "sulfur", 0, -0.8, 4.9 * big, 3.9 * big, 0.4)
	var mouths := mouths_of(spec)
	K.front(c, spec, 0.0, 5.2)
	var ember := c.ids("ember")
	for m in mouths:
		var s := m.z * big
		var hv: float = s * float([0.75, 1.75, 0.65][plan])
		var lip: float = s * float([0.42, 0.34, 0.62][plan])
		var o := K.at(c, m.x, 0, m.y)
		var layers := maxi(int(hv * K.INV), 3)
		for y in layers:                                                   # terraces: a cone that climbs in steps
			var t2 := float(y) / float(layers - 1)
			var r := lerpf(s * 1.65, lip * 1.45, pow(t2, 0.6)) * K.INV + (1.0 if posmod(y, 3) == 0 else 0.0)
			c.blob("sulfur" if t2 > 0.35 or posmod(y, 3) == 0 else "crust", Vector3(o.x, float(c.gy + y), o.z), Vector3(r, 1.2, r), 0.25)
		var ri := lip * K.INV
		c.disc("dark", int(o.x), int(o.z), ri + 0.6, c.gy, c.gy + layers + 2, 1)
		for k in range(-int(ri) - 1, int(ri) + 2):
			for i in range(-int(ri) - 1, int(ri) + 2):
				if sqrt(float(i * i + k * k)) <= ri:
					c.clear(int(o.x) + i, c.gy + maxi(int(float(layers) * 0.45), 1), int(o.z) + k, int(o.x) + i, c.gy + layers + 4, int(o.z) + k)
					if c.h(i, k, 13) < 0.45:
						c.fill_id(ember[posmod(i + k, ember.size())], int(o.x) + i, c.gy + maxi(int(float(layers) * 0.45), 1) - 1, int(o.z) + k, int(o.x) + i, c.gy + maxi(int(float(layers) * 0.45), 1) - 1, int(o.z) + k)
		for k in int(s * 13.0):                                            # needles of it round the lip
			var a2 := c.rrange(0.0, TAU)
			var p := Vector3(m.x + cos(a2) * lip * 1.25, hv * 0.92, m.y + sin(a2) * lip * 1.25)
			K.taper(c, "sulfur", p, p + Vector3(cos(a2) * 0.18, c.rrange(0.12, 0.4), sin(a2) * 0.18), 0.09, 0.05)
		c.light(Vector3(m.x, hv * 0.8, m.y), K.glow("fire"), 0.9 if mouths.size() > 1 else 1.5, 4.5)
	if plan == 0:
		for k in mouths.size() - 1:
			var p0 := K.at(c, mouths[k].x, 0, mouths[k].y)
			var p1 := K.at(c, mouths[k + 1].x, 0, mouths[k + 1].y)
			c.beam("dark", p0, p1, 2)
			c.beam("ember", p0 + Vector3(1, 0, 0), p1 + Vector3(1, 0, 0), 1)
	for i in 46:                                                          # flowers of it on the crust
		var m2 := mouths[posmod(i, mouths.size())]
		var a3 := c.rrange(0.0, TAU)
		var d := m2.z * big * c.rrange(1.5, 3.0)
		var p2 := Vector3(m2.x + cos(a3) * d, 0, m2.y + sin(a3) * d * 0.85)
		if p2.z > 2.4 or absf(p2.x) > 6.0:
			continue
		K.blob(c, "sulfur", p2, Vector3(c.rrange(0.15, 0.45), c.rrange(0.12, 0.3), c.rrange(0.15, 0.45)), 0.5)
	for i in c.rint(2, 4):                                                 # what stood too near
		var a4 := K.GOLDEN * float(i) + 3.3 + c.rrange(-0.2, 0.2)
		var f := Vector3(cos(a4) * 6.0, -0.3, -0.4 + sin(a4) * 5.0)
		if f.z > 2.5:
			continue
		var tip := f + Vector3(c.rrange(-0.7, 0.7), c.rrange(2.2, 4.0), c.rrange(-0.5, 0.5))
		K.taper(c, "char", f, tip, 0.20, 0.08)
		for k in 3:
			var from := f.lerp(tip, c.rrange(0.5, 0.9))
			var a5 := c.rrange(0.0, TAU)
			K.taper(c, "char", from, from + Vector3(cos(a5) * 0.8, 0.5, sin(a5) * 0.8), 0.09, 0.06)
	# the scraper's: a basket, a long hoe, a cloth on a stick to tie before the mouth
	var bk := K.at(c, 2.2, 0, 3.4)
	c.ring("straw", int(bk.x), int(bk.z), 2.8, 1.6, c.gy, c.gy + 3)
	c.disc("straw", int(bk.x), int(bk.z), 2.4, c.gy, c.gy, 1)
	if c.state in ["intact", "occupied"]:
		c.disc("sulfur", int(bk.x), int(bk.z), 1.8, c.gy + 1, c.gy + 3, 1)
	K.taper(c, "timber", Vector3(2.8, 0.05, 3.7), Vector3(1.9, 0.95, 2.2), 0.05, 0.05)
	K.box(c, K.DULL, Vector3(1.9, 0.9, 2.15), Vector3(0.38, 0.125, 0.25))
	K.box(c, "timber", Vector3(3.1, 0, 3.1), Vector3(0.125, 1.5, 0.125))
	K.box(c, "canvas", Vector3(3.35, 0.95, 3.1), Vector3(0.45, 0.5, 0.125))
	var bare := Vector3(-0.9, 0, 2.7)                                       # where the crust is taken: paler each time
	c.disc("sulfur", c.vi(bare.x), c.vk(bare.z), 5.0, c.gy, c.gy, 1)
	K.blob(c, "sulfur", bare + Vector3(0.1, 0.05, -0.2), Vector3(0.5, 0.3, 0.4), 0.4)
	if PoiBody.did(spec, "ritual"):
		c.clear(c.vi(bare.x) - 4, c.gy, c.vk(bare.z) - 5, c.vi(bare.x) + 5, c.gy + 5, c.vk(bare.z) + 3)
		c.disc("ash", c.vi(bare.x), c.vk(bare.z), 4.0, c.gy, c.gy, 1)
	c.hook("act:ritual", bare + Vector3(0, 0, 1.0), PI)
	K.seat(c, "rubble", -3.6, 4.6, 0.5)                                      # upwind
	if PoiBody.did(spec, "rest"):
		K.on_seat(c, "canvas", -3.6, 4.6)
	c.hook("work", bare + Vector3(0.9, 0, 0.9), PI + 0.7)                    # his side of the crust: a visitor has the front
	c.hook("person:scraper", Vector3(1.7, 0, 4.4), PI + 0.4)


static func plan_of(spec: Dictionary) -> int:
	return mini(int(VoxelVolume.hash3(int(spec["seed"]), 3, 461) * 3.0), 2)


static func big_of(spec: Dictionary) -> float:
	return lerpf(0.88, 1.15, VoxelVolume.hash3(int(spec["seed"]), 5, 461))


## Where it opens: x, z and the size of each mouth.
static func mouths_of(spec: Dictionary) -> Array[Vector3]:
	var s := int(spec["seed"])
	var big := big_of(spec)
	var out: Array[Vector3] = []
	match plan_of(spec):
		0:
			var yaw := lerpf(-0.4, 0.4, VoxelVolume.hash3(s, 7, 461))
			for k in 6:
				var t := float(k) / 5.0 * 2.0 - 1.0
				out.append(Vector3(t * 3.6 * big * cos(yaw), -0.8 + t * 3.6 * big * sin(yaw) + 0.3 * sin(float(k) * 2.4), 0.55 + 0.45 * (1.0 - t * t)))
		1:
			for k in 3:
				var a := TAU * float(k) / 3.0 - PI * 0.5 + lerpf(-0.3, 0.3, VoxelVolume.hash3(s, 11 + k, 461))
				out.append(Vector3(cos(a) * 2.1 * big, -0.9 + sin(a) * 1.7 * big, lerpf(0.75, 1.25, VoxelVolume.hash3(s, 17 + k, 461))))
		_:
			out.append(Vector3(0, -0.9, 2.0))
	return out


static func parts(spec: Dictionary) -> Array:
	var out: Array = []
	var ms := mouths_of(spec)
	for k in ms.size():
		if ms.size() > 3 and posmod(k, 2) == 0:                          # a crack breathes at every other mouth
			continue
		out.append({"id": "breath%d" % k, "at": Vector3(ms[k].x, 3.6, ms[k].y), "axis": Vector3.UP, "half": Vector3(1.6, 2.9, 1.6), "motion": "turn", "rate": 0.5 + 0.17 * float(k)})
	return out


## Its breath: shreds of steam on a screw, wide and thin to the top; turning, they climb.
static func draw_part(_id: String, c: PoiCanvas, _spec: Dictionary) -> void:
	K.role(c, "steam", [])
	for i in 34:
		var t := float(i) / 34.0
		var a := t * TAU * 1.7 + c.rrange(-0.3, 0.3)
		var d := (0.15 + 0.85 * t) * 8.0
		var o := Vector3(float(c.cx) + cos(a) * d, 3.0 + t * float(c.sy - 10), float(c.cz) + sin(a) * d)
		var r := lerpf(1.6, 3.4, sin(PI * minf(t * 1.2 + 0.1, 1.0)))
		if VoxelVolume.hash3(c.seed_v, i, 5) > 0.25 + 0.5 * t:
			c.blob("steam", o, Vector3(r, r * 0.55, r), 0.55)
