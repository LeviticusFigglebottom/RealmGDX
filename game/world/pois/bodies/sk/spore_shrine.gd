extends RefCounted
## The spore shrine: a toadstool as tall as a house, its foot grown into an altar of shelves at a man's waist, and round it the
## ring its threads lift. The gills shine at night. Plans: one head, leaning twins, three heads.

const K := preload("res://world/pois/bodies/sk/shapes.gd")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	K.role(c, "cap", [["capviolet", "capteal"][c.rint(0, 1)]], ["#6a4a86", "#7e5a9c", "#583c72"])
	K.role(c, "cap2", ["capteal"], ["#3f8a86", "#4e9e98", "#347470"])
	K.role(c, "stem", ["gill"], ["#d8cdb4", "#c8bca0", "#e4dbc6"])
	K.role(c, "spot", ["bone"], ["#e8e0cc", "#d8d0ba"])
	K.role(c, "gills", ["sporeglow"], ["#7ce8d8", "#5cc8c0"], true)
	K.role(c, "thread", ["mycelium"], ["#c8c0b0", "#b4ac9c"])
	var heads := K.plan(c, ["one head", "leaning twins", "three heads"]) + 1
	var big := c.rrange(0.84, 1.14)
	K.ground(c, "thread", "stem", 0.0, -0.8, 7.0, 6.0, 0.4)
	K.front(c, spec, 0.0, 4.3)
	var root := Vector3(0, 0, -2.2)
	for i in heads:
		var side := 0.0 if heads == 1 else float(i) / float(heads - 1) * 2.0 - 1.0
		var hv := (7.8 - 1.6 * absf(side) - (1.3 if heads == 2 and i == 1 else 0.0)) * big
		var bend := Vector3(side * 2.9 + c.rrange(-0.4, 0.4), 0, 0.7 - 1.0 * absf(side))
		var pts := PackedVector3Array()
		for k in 6:
			var t := float(k) / 5.0
			pts.append(root + Vector3(side * 0.6, 0, 0) + bend * t * t + Vector3(0.16 * sin(t * 6.0 + float(i)), hv * t - 0.3 * (1.0 - t), 0))
		K.toadstool(c, pts, (0.95 - 0.12 * float(heads)) * big, 0.42 * big, (4.7 - 0.85 * float(heads - 1)) * big, 2.3 * big, "cap" if i != 1 else "cap2", "gills")
		c.light(pts[5] - Vector3(0, 0.6, 0), Color("#7ce8d8"), 0.9, 7.5)
	# shelves grown out of the foot, the lowest an altar: plates with a pale rim
	for q: Array in [[Vector3(0, 0.88, -1.05), 1.45, 0.34], [Vector3(-0.95, 1.62, -1.7), 0.85, 0.24], [Vector3(0.95, 2.06, -1.75), 0.75, 0.22]]:
		var p: Vector3 = q[0]
		var o := K.at(c, p.x, p.y, p.z)
		var r: float = float(q[1]) * big * K.INV
		c.disc("stem", int(o.x), int(o.z), r * 0.72, int(o.y) - 3, int(o.y) - 2, 1)
		c.disc("cap2", int(o.x), int(o.z), r * 0.94, int(o.y) - 1, int(o.y) - 1, 1)
		c.disc("spot", int(o.x), int(o.z), r, int(o.y), int(o.y), 1)
		c.disc("cap2", int(o.x), int(o.z), r * 0.88, int(o.y), int(o.y), 1)
	K.taper(c, "stem", Vector3(0, -0.2, -1.4), Vector3(0, 0.6, -1.2), 0.75 * big, 0.95 * big)
	var a := K.at(c, 0, 1.0, -0.55)                       # the cup he breathes from
	c.ring("spot", int(a.x), int(a.z), 3.2, 1.8, int(a.y), int(a.y) + 2)
	c.disc("gills", int(a.x), int(a.z), 2.0, int(a.y), int(a.y) + 1, 1)
	c.hook("act:offer", Vector3(0.35, 0.0, 0.75), PI)
	if c.state in ["intact", "occupied"] or PoiBody.marked(spec, "tended"):                 # somebody was here: small things in a row
		for k in 5:
			var i2 := c.vi(-0.8 + 0.4 * float(k))
			var kk := c.vk(-0.1 - 0.35 * absf(float(k) - 2.0))
			c.fill(["gold", "accent", "bone", "cloth", "accent"][k], i2, int(a.y), kk, i2, int(a.y) + posmod(k, 2), kk)
	# the ring, open where he comes in: caps of every height, and the threads that feed them
	var n := c.rint(6, 8)
	for i in n:
		var ang := PI * 0.5 + lerpf(0.6, TAU - 0.6, (float(i) + c.rrange(-0.25, 0.25)) / float(n - 1))
		var d := c.rrange(4.2, 6.0)
		var p := Vector3(cos(ang) * d, 0, -0.9 + sin(ang) * d * 0.86)
		if Vector2(p.x + 2.2, p.z - 1.6).length() < 1.7 or Vector2(p.x - 1.9, p.z - 2.2).length() < 1.5:
			continue
		var hv := c.rrange(0.5, 2.7) * big
		K.toadstool(c, PackedVector3Array([p - Vector3(0, 0.2, 0), p + Vector3(c.rrange(-0.2, 0.2), hv, c.rrange(-0.2, 0.2))]), 0.10 + hv * 0.07, 0.08 + hv * 0.04, hv * c.rrange(0.42, 0.6), hv * 0.36, "cap" if posmod(i, 3) != 1 else "cap2", "gills")
		for k in c.rint(0, 1):
			var s := p + Vector3(c.rrange(-0.8, 0.8), 0, c.rrange(-0.8, 0.8))
			K.toadstool(c, PackedVector3Array([s - Vector3(0, 0.1, 0), s + Vector3(0, c.rrange(0.2, 0.5), 0)]), 0.07, 0.07, c.rrange(0.16, 0.3), 0.14, "cap2", "gills", false)
		var last := root
		for k in 4:
			var t := float(k + 1) / 4.0
			var w := root.lerp(p, t) + Vector3(0.45 * sin(t * 9.0 + ang), 0, 0.35 * sin(t * 7.0)) * sin(PI * t)
			K.taper(c, "thread", last, w, 0.17 * (1.1 - t), 0.15 * (1.1 - t))
			last = w
	if PoiBody.did(spec, "offer"):                         # his copper on the rim, the lamp trimmed
		c.fill("gold", int(a.x) - 5, int(a.y), int(a.z), int(a.x) - 5, int(a.y), int(a.z) + 1)
		c.fill("lamp", int(a.x) + 5, int(a.y), int(a.z), int(a.x) + 5, int(a.y) + 1, int(a.z))
		c.light(Vector3(0.6, 1.4, -0.4), Color("#ffc878"), 1.0, 5.0)
	var kneel := Vector3(-2.2, 0, 1.9)                     # where one kneels: a mat of threads worn hollow, a low cap before it
	c.ring("thread", c.vi(kneel.x), c.vk(kneel.z), 4.6, 2.6, c.gy, c.gy)
	K.toadstool(c, PackedVector3Array([kneel - Vector3(0, 0.1, 0.9), kneel + Vector3(0, 0.45, -0.9)]), 0.12, 0.1, 0.42, 0.2, "cap2", "gills")
	if PoiBody.did(spec, "pray"):
		for s: int in [-3, 0, 3]:
			c.fill("accent", c.vi(kneel.x) + s, c.gy, c.vk(kneel.z - 0.5), c.vi(kneel.x) + s, c.gy + 1, c.vk(kneel.z - 0.5))
	c.hook("act:pray", kneel, PI)
	c.hook("person:keeper", Vector3(1.9, 0, 2.2), PI + 0.5)
	c.take(0, -1.5, 2.4, 2.4)
