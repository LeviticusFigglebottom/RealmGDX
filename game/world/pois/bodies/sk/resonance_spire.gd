extends RefCounted
## The resonance spire: a pillar of crystal as tall as a church, standing in the figure its own note draws in the sand, with the
## smaller ones that answer it, and the bar of tuned rods somebody hung there. Plans: one, two that lean together, a crown.

const K := preload("res://world/pois/bodies/sk/shapes.gd")


## 1 where the sounding ground lies still and the sand gathers, 0 between (the still lines of a square plate).
static func figure(x: float, z: float, m: float, n: float) -> float:
	var f := cos(m * x * PI * 0.5) * cos(n * z * PI * 0.5) - cos(n * x * PI * 0.5) * cos(m * z * PI * 0.5)
	return 1.0 - smoothstep(0.08, 0.30, absf(f))


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	K.begin(c, spec)
	K.role(c, "blue", [])
	K.role(c, "rose", [])
	K.role(c, "pale", ["quartz"])
	K.role(c, "vein", ["arcane"], true)
	var plan := K.plan(c, ["one", "two that lean together", "a ring of seven"])
	var a := "blue" if c.r01() < 0.6 else "rose"
	var b := a                                            # one colour a place
	var high := c.rrange(12.5, 16.0) * (1.0 if plan == 0 else 0.88)
	# the floor
	var m := float(c.rint(2, 4))
	var n := m + float(c.rint(1, 3))
	if PoiBody.did(spec, "ritual"):                      # he gave it a note back: the sand lies in another figure
		n += 2.0
	var rad := 6.2
	var pale := c.ids("pale")
	var w := int(rad * K.INV)
	for k in range(-w, w + 1):
		for i in range(-w, w + 1):
			var x := float(i) / float(w)
			var z := float(k) / float(w)
			var d := sqrt(x * x + z * z)
			if d > 1.0:
				continue
			var f := figure(x * 1.6, z * 1.6, m, n)
			if f > 0.5 + 0.55 * d * d * d and c.h(i >> 1, k >> 1, 3) > 0.9 * pow(d, 4.0):      # ridges of pale sand on the land's own ground, blown away to its rim
				c.vol.set_voxel(c.cx + i, c.gy - 1, c.cz + k, pale[posmod(i >> 2, pale.size())])
				if f > 0.96 and d < 0.8:
					c.vol.set_voxel(c.cx + i, c.gy, c.cz + k, pale[0])
	K.ground(c, "stone2", "stone2", 0, 0, 5.0, 5.0, 0.3)
	K.front(c, spec, 0.0, 5.8)
	match plan:
		0:
			K.prism(c, a, Vector3(0, -0.4, 0), Vector3(c.rrange(-0.6, 0.6), high, c.rrange(-0.6, 0.6)), 1.15, 6)
			K.prism(c, a, Vector3(0.9, -0.4, 0.35), Vector3(1.9, high * 0.6, 0.6), 0.66, 6)
			K.prism(c, b, Vector3(-0.95, -0.4, -0.3), Vector3(-2.0, high * 0.42, -0.6), 0.56, 5)
			_vein(c, high * 0.86, 0.0)
		1:
			for s: float in [-1.0, 1.0]:                     # a way through, and above it they all but touch
				K.prism(c, a if s < 0.0 else b, Vector3(2.1 * s, -0.4, 0), Vector3(0.62 * s, high * (1.0 if s < 0.0 else 0.92), 0), 0.98, 6)
		_:
			for k in 7:
				var g := TAU * (float(k) + 0.5) / 7.0 + PI * 0.5
				var out := Vector3(cos(g), 0, sin(g))
				var hk := high * (0.98 if k == 3 else c.rrange(0.40, 0.72))
				K.prism(c, a if posmod(k, 2) == 1 else b, out * 2.3 - Vector3(0, 0.4, 0), out * (2.3 + hk * 0.11) + Vector3(0, hk, 0), 0.95 if k == 3 else 0.62, 6)
	var small := c.rint(10, 16)
	for i in small:
		var g2 := PI * 0.5 + lerpf(0.55, TAU - 0.55, (float(i) + c.rrange(-0.25, 0.25)) / float(small - 1))
		var d2 := c.rrange(6.0, 7.6)
		var q := Vector3(cos(g2) * d2, -0.3, sin(g2) * d2)
		if q.z > 3.6 and absf(q.x) < 4.2:
			continue
		var hs := c.rrange(0.5, 3.2)
		if c.state == "ruined" and c.r01() < 0.4:
			hs *= 0.35
		K.prism(c, a if c.r01() < 0.6 else b, q, q + Vector3(cos(g2) * hs * 0.3, hs + 0.3, sin(g2) * hs * 0.3), 0.14 + hs * 0.10, 6)
		for k in 3:
			var g3 := c.rrange(0.0, TAU)
			var h3 := hs * c.rrange(0.25, 0.5)
			var q3 := q + Vector3(cos(g3), 0, sin(g3)) * 0.42
			K.prism(c, a, q3, q3 + Vector3(cos(g3) * h3 * 0.5, h3 + 0.3, sin(g3) * h3 * 0.5), 0.12 + h3 * 0.08, 5)
	# whoever listened: a seat, and rods cut to its notes on a bar; one is gone
	K.seat(c, "stone", -2.4, 5.4, 0.0)
	if PoiBody.did(spec, "rest"):
		K.on_seat(c, "cloth", -2.4, 5.4)
	var bar := Vector3(2.0, 0, 4.9)
	for s: float in [-0.8, 0.8]:
		K.box(c, "timber", bar + Vector3(s, 0, 0), Vector3(0.14, 1.9, 0.14))
	K.box(c, "timber", bar + Vector3(0, 1.8, 0), Vector3(2.0, 0.14, 0.14))
	var gone := c.rint(0, 5)
	for k in 6:
		if k == gone and not PoiBody.did(spec, "ritual"):
			continue
		var x4 := bar.x - 0.62 + 0.25 * float(k)
		K.box(c, "rope", Vector3(x4, 1.62, bar.z), Vector3(0.125, 0.2, 0.125))
		var l := 0.38 + 0.13 * float(k)
		K.box(c, "vein" if posmod(k, 2) == 0 else "pale", Vector3(x4, 1.62 - l, bar.z), Vector3(0.125, l, 0.125))
	c.hook("act:ritual", bar + Vector3(0, 0, 1.0), PI)
	c.hook("person:listener", Vector3(-4.0, 0, 7.2), PI - 0.6)
	c.light(Vector3(0, 3.0, 1.6), K.glow("blue") if a == "blue" else K.glow("rose"), 1.1, 9.0)
	K.oddity(c, ["bell", "chair", "table", "cage", "head"], Vector2(8.5, 8.5))
	K.finish(c, spec)


## Thin light in the pillar's front faces, broken in lengths.
static func _vein(c: PoiCanvas, high: float, x: float) -> void:
	var y := 1.0
	while y < high:
		var l := c.rrange(0.4, 1.6)
		var o := K.at(c, x + 0.35 * sin(y * 0.8), y, 0)
		for k in range(12, -1, -1):
			if c.vol.get_voxel(int(o.x), int(o.y), c.cz + k) != 0:
				c.fill("vein", int(o.x), int(o.y), c.cz + k, int(o.x), int(o.y + l * K.INV), c.cz + k)
				break
		y += l + c.rrange(0.3, 1.2)
