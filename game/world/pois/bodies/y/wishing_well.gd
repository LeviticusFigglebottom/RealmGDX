extends RefCounted
## The wishing well: old, mossed, with no village near it. Far down in it the water is black, and coins gleam there. A frog has the rim.
##   plan    roofed: a round well on two worn steps, a windlass and a bucket under the people's own roof
##           arch:   an eight-sided kerb under a stone arch with an iron hook
##           thorn:  a square kerb in the grip of an old thorn's roots, the bough over it hung with the wishes of others
##           hive:   a round hut of corbelled stone built over it, a low door, the water black inside
##           sweep:  a plain kerb and a great balanced pole on a forked post, its bucket over the water
##           in three sizes, turned and somewhere on its plot; the house it belonged to, or what the land has standing about it;
##           and one thing of its own: a ring of the coins that floated, a stone hand, a heron, a child's boat, a ladder going down ...
##   wealth  rich: flags laid round it and a gilded finial; poor and old: roof and kerb half come down
##   card    ritual: a new coin bright in the water, a ring still going out from it, and the frog has moved; rest: the seat swept of its leaves

const Kit := preload("res://world/pois/bodies/y/water_kit.gd")
const S := PoiCanvas.S


static func plan(spec: Dictionary) -> Dictionary:
	var u := func(n: int) -> float: return Kit.u(spec, n)
	var big := clampi(int(float(u.call(5)) * 3.0) + Kit.wealth(spec) - 1, 0, 2)
	return {"form": ["roofed", "arch", "thorn", "hive", "sweep"][mini(int(float(u.call(225)) * 5.0), 4)], "side": 1.0 if float(u.call(3)) < 0.5 else -1.0,
		"r": 6.6 + 1.5 * float(big), "big": big, "at": Vector2(float(u.call(6)) * 4.4 - 2.2, float(u.call(7)) * 3.2 - 2.4), "quarter": [0, 0, 1, -1][mini(int(float(u.call(8)) * 4.0), 3)]}


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	Kit.role(c, "tuft", "tuft")
	Kit.metals(c)
	Kit.role(c, "pale", "glacierice", "glacier", false, VoxelPalette.Surface.GLASS)
	var p := plan(spec)
	var at: Vector2 = p["at"]
	var r: float = p["r"]
	var form := String(p["form"])
	# He comes to its near side, whichever way it is turned; a hive is entered by its door.
	var to := at + (Vector2(0.0, 4.3) - at).normalized() * (r + 5.0) * S
	if form == "thorn":
		p["quarter"] = 0
	if form == "hive":
		p["quarter"] = 0
		at.x *= 0.3
		to = at + Vector2(0.0, (r + 5.0) * S)
	_ground(c, spec, at, to, r)
	c.hook("act:ritual", Vector3(to.x, 0.0, to.y), atan2(at.x - to.x, at.y - to.y))
	var held: Array = [Vector3(at.x, at.y, (r + 8.0) * S)]
	var side: float = p["side"]
	var out := (r + float({"hive": 12.0, "sweep": 10.0, "thorn": 4.0, "roofed": 6.0}.get(form, 1.8))) * S + 0.45               # what one must go round
	held[0] = Vector3(at.x, at.y, out + 0.6)
	var bench := Vector2.ZERO                                                   # where there is room beside it, and he comes to it straight
	for t in 32:
		var a := TAU * (Kit.u(spec, 9) + float(t) * 0.03125)
		var d := Vector2(cos(a), sin(a))
		bench = at + d * (out + 1.75)
		var way := Geometry2D.get_closest_point_to_segment(at, Vector2(0.0, 4.3), bench - d * 0.8).distance_to(at)
		if absf(bench.x) < 4.4 and absf(bench.y) < 4.4 and way > out and Geometry2D.get_closest_point_to_segment(bench, Vector2(0.0, 4.3), bench - d * 0.8).distance_to(bench) > 0.75 and (form != "thorn" or d.y > 0.1) and Geometry2D.get_closest_point_to_segment(bench, Vector2(0.0, 5.5), to).distance_to(bench) > 1.6:
			break
	held.append(Vector3(bench.x, bench.y, 1.1))
	Kit.seat(c, spec, bench, at, PoiBody.did(spec, "rest"))
	held.append(_own(c, spec, p, held))
	if form == "arch" or (form != "thorn" and Kit.u(spec, 12) < 0.3):
		held.append(_house_corner(c, spec, held))
	var sub := Kit.apart(c, Vector2(4.4, 4.4), 7.3)
	_heart(sub, Kit.flat(spec), p, to - at)
	Kit.stamp(c, sub, at, int(p["quarter"]), side < 0.0)
	Kit.about(c, spec, "wishing_well", Kit.of_land(c), 1 + int(Kit.u(spec, 13) * 4.0), held)
	for q in 10:
		var a := TAU * Kit.u(spec, 60 + q)
		var o := at + Vector2(cos(a), sin(a)) * (r * S + 1.1 + 0.5 * Kit.u(spec, 80 + q))
		if o.distance_to(to) > 1.0 and o.distance_to(bench) > 1.3 and absf(o.x) < 5.2 and absf(o.y) < 5.2 and c.vol.get_column_top(c.vi(o.x), c.vk(o.y)) < c.gy + 1:
			Kit.tuft(c, spec, o.x, o.y, "tuft" if q % 4 > 0 else "accent", 4)
	Kit.tread(c, "wishing_well")


static func _heart(c: PoiCanvas, spec: Dictionary, p: Dictionary, _to: Vector2) -> void:
	var form := String(p["form"])
	var sides := {"arch": 8, "thorn": 4}.get(form, 0) as int
	var r: float = p["r"]
	for t in 2:                                                                       # two steps, a voxel each, worn; the kerb; the shaft
		c.ring("stone2" if t == 0 else "stone", c.cx, c.cz, r + 7.0 - 3.0 * float(t), 0.0, c.gy + t, c.gy + t, sides)
	var y := c.gy + 2
	var top := y + 5 + int(p["big"])
	c.ring("stone", c.cx, c.cz, r, r - 3.0, y, top - 1, sides)
	c.ring("stone2", c.cx, c.cz, r + 1.0, r - 3.0, top, top, sides)
	c.add_struct(c.cx - 11, c.cz - 11, c.cx + 11, c.cz + 11, y, top, 0.5)
	_shaft(c, spec, r - 3.0, top, sides)
	match form:
		"roofed": _roofed(c, spec, p, r, top)
		"arch": _arch(c, spec, p, r, top)
		"thorn": _thorn(c, spec, p, r, top)
		"hive": _hive(c, spec, p, r)
		"sweep": _sweep(c, spec, p, r, top)
	if Kit.fallen(spec) and form in ["roofed", "arch", "hive"]:
		Kit.breach(c, Vector2(r * S * 0.8, 0.6 if form == "roofed" else 0.0), (2.9 if form == "roofed" else 2.0) + 0.35 * float(p["big"]), 0.8, "timber" if form == "roofed" else "stone")
	_moss(c, spec, r, top)
	_frog(c, spec, r, top, sides)
	for q in 3:                                                                      # coppers that missed, on the kerb
		var a := TAU * c.h(q, 5)
		var i := c.cx + int(cos(a) * (r - 1.0))
		var k := c.cz + int(sin(a) * (r - 1.0))
		if c.vol.get_voxel(i, top, k) != 0:
			c.fill("small", i, top + 1, k, i, top + 1, k)


static func _ground(c: PoiCanvas, spec: Dictionary, at: Vector2, to: Vector2, r: float) -> void:
	var rich := Kit.wealth(spec) == 2
	for k in range(c.vk(-5.2), c.vk(5.4)):
		for i in range(c.vi(-5.2), c.vi(5.2) + 1):
			var o := Vector2(float(i - c.cx) * S, float(k - c.cz) * S)
			var n := 0.7 * (Kit.noise(c.seed_v, o.x, o.y, 0.8) - 0.5)
			if o.distance_to(at) < r * S + 1.3 + n or Geometry2D.get_closest_point_to_segment(o, to, Vector2(0.0, 5.3)).distance_to(o) < 0.6 + n:
				var b := Kit.block(c.seed_v + 6, o.x, o.y, 0.55)
				if not rich or b.z < 0.85:
					c.fill_id(c.shade("stone2" if rich else "path", int(b.x * 9.0), int(b.y * 9.0)), i, c.gy - 1, k, i, c.gy - 1, k)


## A round hut of stone laid in shrinking rings, without mortar; one bends to go in under the lintel.
static func _hive(c: PoiCanvas, spec: Dictionary, p: Dictionary, r: float) -> void:
	var ro := r + 12.0
	var hv := 25 + 2 * int(p["big"])
	for t in hv:
		var q := ro * sqrt(maxf(1.0 - pow(float(t) / float(hv + 1), 2.2), 0.0))
		if t % 2 == 0:
			c.ring("stone", c.cx, c.cz, q, maxf(q - 4.0, -1.0), c.gy + t, mini(c.gy + t + 1, c.gy + hv - 1))
	for k in range(c.cz + int(r) + 5, c.cz + int(ro) + 2):                        # its door
		c.clear(c.cx - 5, c.gy, k, c.cx + 5, c.gy + 15, k)
	c.fill("stone2", c.cx - 8, c.gy + 16, c.cz + int(ro) - 5, c.cx + 8, c.gy + 18, c.cz + int(ro) - 1)
	c.fill("dark", c.cx - 1, c.gy + hv - 5, c.cz - 1, c.cx + 1, c.gy + hv, c.cz + 1)
	c.clear(c.cx - 1, c.gy + hv - 4, c.cz - 1, c.cx + 1, c.gy + hv + 1, c.cz + 1)      # light comes in by the crown
	c.add_struct(c.cx - int(ro), c.cz - int(ro), c.cx + int(ro), c.cz + int(ro), c.gy, c.gy + hv, 0.7)
	c.lamp_light("lamp", Vector3(0.0, 1.9, 0.4), 0.7, 4.0)
	c.fill("lamp", c.cx + int(r) + 5, c.gy + 12, c.cz, c.cx + int(r) + 5, c.gy + 13, c.cz)
	c.fill("stone2", c.cx + int(r) + 5, c.gy + 11, c.cz - 1, c.cx + int(r) + 9, c.gy + 11, c.cz + 1)
	if Kit.wealth(spec) == 2:
		c.fill("gleam", c.cx + 2, c.gy + hv, c.cz, c.cx + 2, c.gy + hv + 3, c.cz)


## A pole balanced on a forked post, a stone lashed to its tail; the bucket hangs over the water.
static func _sweep(c: PoiCanvas, _spec: Dictionary, p: Dictionary, r: float, top: int) -> void:
	var px := c.cx + int(r) + 9
	var hv := 21 + 3 * int(p["big"])
	c.fill("timber", px - 1, c.gy - 3, c.cz - 1, px, c.gy + hv, c.cz)
	c.fill("timber", px - 1, c.gy + hv - 2, c.cz - 3, px, c.gy + hv + 3, c.cz - 2)
	c.fill("timber", px - 1, c.gy + hv - 2, c.cz + 1, px, c.gy + hv + 3, c.cz + 2)
	var tip := Vector3(c.cx, c.gy + hv + 8, c.cz - 1)
	var tail := Vector3(px + 13, c.gy + hv - 1, c.cz - 1)
	Kit.line(c, "timber", tip, tail)
	Kit.line(c, "timber", tip + Vector3(0, 0, 1), tail + Vector3(0, 0, 1))
	c.blob("stone", tail, Vector3(3.5, 3.0, 3.0), 0.2)
	c.fill("rope", c.cx, top + 4, c.cz, c.cx, int(tip.y), c.cz)
	Kit.disc(c, c.shade("plank", 5), c.cx, c.cz, 2.2, top + 1, top + 4)
	c.clear(c.cx - 1, top + 3, c.cz - 1, c.cx + 1, top + 4, c.cz + 1)
	c.fill("rope", c.cx, top + 2, c.cz, c.cx, int(tip.y), c.cz)


## The corner of a house, all that is left of whoever drank here; its hearth is black yet. Returns the room it takes.
static func _house_corner(c: PoiCanvas, spec: Dictionary, held: Array) -> Vector3:
	var at := Vector2(-3.4, -3.4)
	for t in 4:
		var o := Vector2(3.5 * (1.0 if t % 2 == 0 else -1.0), -3.5 if t < 2 else 2.6)
		var free := Kit.off_lanes(o, Kit.lanes(c, "wishing_well")) > 2.0
		for h: Vector3 in held:
			free = free and Vector2(h.x, h.y).distance_to(o) > h.z + 1.3
		at = o
		if free:
			break
		if t == 3:
			return Vector3(at.x, at.y, 0.1)
	var sx := signf(at.x)
	var sz := signf(at.y)
	var long := 17 + int(8.0 * Kit.u(spec, 21))
	for q in long:
		var hh := int((13.0 + 9.0 * Kit.u(spec, 22)) * pow(1.0 - float(q) / float(long + 1), 1.2) + 3.0 * c.h(q / 3, 21))
		for run in 2:
			if run == 1 and q > long * 3 / 4:
				continue
			var i := c.vi(at.x + sx * 1.4) - int(sx) * (q if run == 0 else 0)
			var k := c.vk(at.y + sz * 1.4) - int(sz) * (0 if run == 0 else q)
			c.courses("stone", i, c.gy - 2, k, i - int(sx) * (0 if run == 0 else 2), c.gy + hh, k - int(sz) * (2 if run == 0 else 0))
	c.fill("char", c.vi(at.x) - 3, c.gy, c.vk(at.y) - 3, c.vi(at.x) + 3, c.gy, c.vk(at.y) + 2)
	c.fill("char", c.vi(at.x) - 2, c.gy + 1, c.vk(at.y) - 1, c.vi(at.x) + 1, c.gy + 1, c.vk(at.y))
	return Vector3(at.x, at.y, 1.9)


## The one thing by which people know this well from the next. Returns the room it takes.
static func _own(c: PoiCanvas, spec: Dictionary, p: Dictionary, held: Array) -> Vector3:
	var at: Vector2 = p["at"]
	var o := Vector2.ZERO
	for t in 24:
		var a := TAU * Kit.u(spec, 30 + t)
		o = at + Vector2(cos(a), sin(a)) * (float(p["r"]) * S + 2.2)
		var free := absf(o.x) < 4.4 and absf(o.y) < 4.4 and Kit.off_lanes(o, Kit.lanes(c, "wishing_well")) > 1.4
		for h: Vector3 in held:
			free = free and Vector2(h.x, h.y).distance_to(o) > h.z + 0.6
		if free:
			break
		if t == 23:
			return Vector3(o.x, o.y, 0.1)
	var i := c.vi(o.x)
	var k := c.vk(o.y)
	var y := c.gy
	match int(Kit.u(spec, 31) * 8.0):
		0:                                                                          # a great stone hand, palm up, a copper in it
			c.fill("stone", i - 2, y - 2, k - 2, i + 2, y + 4, k + 2)
			c.fill("stone", i - 4, y + 5, k - 3, i + 4, y + 7, k + 3)
			for q in 4:
				c.fill("stone", i - 4 + q * 2 + q / 3, y + 8, k - 3, i - 4 + q * 2 + q / 3, y + 12 + (1 if q in [1, 2] else 0), k - 2)
			c.fill("stone", i + 5, y + 7, k, i + 6, y + 10, k + 1)
			c.fill("small", i, y + 8, k + 1, i + 1, y + 8, k + 1)
		1:                                                                          # a heron that has stood there longer than anyone recalls: it is carved
			c.fill("stone2", i - 3, y - 1, k - 3, i + 3, y + 1, k + 3)
			c.fill("stone2", i, y + 2, k, i, y + 8, k)
			c.fill("bone", i - 1, y + 9, k - 4, i + 1, y + 12, k + 1)
			c.fill("bone", i, y + 13, k + 1, i, y + 18, k + 1)
			c.fill("bone", i, y + 18, k + 1, i, y + 19, k + 3)
			c.fill("small", i, y + 18, k + 4, i, y + 18, k + 7)
		2:                                                                          # a child's boat with a leaf for a sail, waiting for the rain
			c.fill("plank", i - 3, y - 1, k - 6, i + 3, y, k + 6)
			c.fill("water", i - 2, y, k - 5, i + 2, y, k + 5)
			c.fill("bark", i - 1, y + 1, k - 2, i + 1, y + 1, k + 2)
			c.fill("bark", i, y + 1, k - 3, i, y + 2, k + 3)
			c.fill("timber", i, y + 2, k, i, y + 6, k)
			c.fill("leaf", i, y + 3, k + 1, i, y + 6, k + 2)
		3:                                                                          # a cairn of coins turned to green stone
			c.cone("moss", i, k, y - 1, 7, 6.0, 1.5)
			for q in 22:
				var a := TAU * c.h(q, 71)
				var ci := i + int(cos(a) * 5.0 * c.h(q, 73))
				var ck := k + int(sin(a) * 5.0 * c.h(q, 73))
				var t := c.vol.get_column_top(ci, ck)
				c.fill("gleam" if q % 4 == 0 else "small", ci, t, ck, ci, t, ck)
		4:                                                                          # she who waited, bones now, under her hat
			Kit.bones(c, i, y + 2, k, "straw")
			c.fill("stone", i - 3, y - 1, k - 3, i + 3, y + 1, k + 1)
		5:                                                                          # a chair with nobody in it, set to look at the water
			c.fill("timber", i - 3, y - 1, k - 3, i - 3, y + 9, k - 3)
			c.fill("timber", i + 3, y - 1, k - 3, i + 3, y + 9, k - 3)
			c.fill("timber", i - 3, y - 1, k + 3, i - 3, y + 3, k + 3)
			c.fill("timber", i + 3, y - 1, k + 3, i + 3, y + 3, k + 3)
			c.fill("plank", i - 3, y + 4, k - 3, i + 3, y + 4, k + 3)
			c.fill("cloth", i - 2, y + 6, k - 3, i + 2, y + 9, k - 3)
		6:                                                                          # a gallows-high pole of little bells
			c.fill("timber", i, y - 3, k, i, y + 24, k)
			for q in 3:
				c.fill("timber", i - 4 + q, y + 14 + q * 4, k, i + 4 - q, y + 14 + q * 4, k)
				for s: int in [-1, 1]:
					c.fill("gleam", i + s * (4 - q), y + 12 + q * 4, k, i + s * (4 - q), y + 13 + q * 4, k)
		_:                                                                          # a sword somebody gave back
			c.blob("stone", Vector3(i, y + 1, k), Vector3(5, 4, 5), 0.2)
			Kit.blade(c, i, c.vol.get_column_top(i, k) + 1, k)
	return Vector3(o.x, o.y, 0.8)


## Dark all the way down; the water at its foot, the coins in it.
static func _shaft(c: PoiCanvas, spec: Dictionary, r: float, top: int, sides: int) -> void:
	var gave := PoiBody.did(spec, "ritual")
	var ri := int(ceilf(r))
	var w := c.gy + 1 + roundi(PoiSky.level(spec, 0.0) * PoiCanvas.INV)                # the water's top layer: high in a flood, low in a drought
	for dk in range(-ri, ri + 1):
		for di in range(-ri, ri + 1):
			var d := c._dist(di, dk, sides)
			if d > r:
				continue
			var i := c.cx + di
			var k := c.cz + dk
			c.clear(i, c.gy - 3, k, i, top + 3, k)
			c.fill("dark", i, c.gy - 5, k, i, c.gy - 5, k)
			if d > r - 1.0:
				c.fill("dark", i, c.gy - 4, k, i, top - 3, k)                              # its sides, green at the top only
				c.fill("moss" if c.h(i, k, 7) < 0.6 else "stone2", i, top - 2, k, i, top - 1, k)
				c.clear(i, top, k, i, top + 1, k)
				continue
			c.fill("water", i, c.gy - 4, k, i, w, k)
			if c.h(i, k, 9) < 0.13:
				c.fill("gleam" if c.h(i, k, 11) < 0.35 else "small", i, w, k, i, w, k)
			if gave and absf(d - 3.0) < 0.55:                                              # the ring of the coin just dropped
				c.fill("pale", i, w, k, i, w, k)
	if gave:
		c.fill("gleam", c.cx, w, c.cz, c.cx + 1, w, c.cz)
		c.fill("lamp", c.cx, w, c.cz + 1, c.cx, w, c.cz + 1)
	if PoiSky.ice(spec):                                                               # a skin of ice, the coins seen through it
		PoiSky.freeze(c, w, c.cx - ri, c.cz - ri, c.cx + ri, c.cz + ri)
	c.lamp_light("glow", Vector3(0.0, 0.5, 0.0), 0.5, 2.2)


static func _roofed(c: PoiCanvas, spec: Dictionary, p: Dictionary, r: float, top: int) -> void:
	var w := int(r)
	var hv := 13 + 3 * int(p["big"])
	for s: int in [-1, 1]:
		c.fill("timber", c.cx + s * w - (1 if s > 0 else 0), c.gy - 3, c.cz - 1, c.cx + s * w + (0 if s > 0 else 1), top + hv, c.cz)
		for t in 4:
			c.fill("timber", c.cx + s * (w - 2 - t), top + hv - 5 + t, c.cz - 1, c.cx + s * (w - 1 - t), top + hv - 4 + t, c.cz)
	c.fill("timber", c.cx - w, top + hv, c.cz - 1, c.cx + w, top + hv + 1, c.cz)
	# The windlass, its handle, the rope and the bucket, let down a little way.
	c.fill("timber", c.cx - w - 1, top + 7, c.cz - 1, c.cx + w + 3, top + 8, c.cz)
	c.fill("rope", c.cx - 2, top + 6, c.cz - 2, c.cx + 2, top + 9, c.cz + 1)
	c.fill("metal", c.cx + w + 3, top + 4, c.cz, c.cx + w + 3, top + 8, c.cz)
	c.fill("timber", c.cx + w + 3, top + 4, c.cz, c.cx + w + 5, top + 4, c.cz)
	c.fill("rope", c.cx, top + 1, c.cz, c.cx, top + 6, c.cz)
	Kit.disc(c, c.shade("plank", 5), c.cx, c.cz, 2.0, top - 3, top)
	Kit.disc(c, c.shade("metal", 5), c.cx, c.cz, 2.3, top - 2, top - 2)
	c.clear(c.cx - 1, top, c.cz - 1, c.cx + 1, top, c.cz + 1)
	c.fill("rope", c.cx, top - 1, c.cz, c.cx, top + 1, c.cz)
	var roof: Object = PoiSetpieceGrammar._symbols()
	var y: int = roof.call(&"roof", c, c.cx - w, c.cz - 6, c.cx + w, c.cz + 6, top + hv + 2, "gable" if String(spec["culture"]) != "wellfolk" else "dome")
	if float(spec["wear"]) > 0.55:                                                     # a hole in the old roof
		var a := c.cx + int(p["side"]) * w / 2
		c.vol.fill_blob(Vector3(a, top + hv + 5, c.cz + 6), Vector3(4, 4, 5), PackedInt32Array([0]), 0.3, c.seed_v, false)
	c.add_struct(c.cx - w - 2, c.cz - 8, c.cx + w + 2, c.cz + 8, top + 1, y, 0.8)


static func _arch(c: PoiCanvas, spec: Dictionary, p: Dictionary, r: float, top: int) -> void:
	var ra := r + 0.5
	var spring := top + 5 + 3 * int(p["big"])
	for s: int in [-1, 1]:
		c.courses("stone", c.cx + s * int(ra) - 1, c.gy - 2, c.cz - 2, c.cx + s * int(ra) + 1, spring, c.cz + 2)
		c.fill("stone2", c.cx + s * int(ra) - 2, spring, c.cz - 3, c.cx + s * int(ra) + 2, spring, c.cz + 3)
	for q in 90:                                                                        # the arch, stone by stone
		var a := PI * float(q) / 89.0
		var id_v := c.shade("stone", int(a * 4.0), 1, 4)
		for t in 4:
			var i := c.cx + int(roundf(cos(a) * (ra - 1.0 + float(t))))
			var y := spring + int(roundf(sin(a) * (ra - 1.0 + float(t)) * 1.15))
			c.fill_id(id_v, i, y, c.cz - 1, i, y, c.cz + 1)
	var crown := spring + int(ra * 1.15)
	c.fill("stone2", c.cx - 1, crown - 2, c.cz - 2, c.cx + 1, crown + 4, c.cz + 2)       # its keystone, a face on it
	c.fill("dark", c.cx - 1, crown + 2, c.cz + 2, c.cx - 1, crown + 2, c.cz + 2)
	c.fill("dark", c.cx + 1, crown + 2, c.cz + 2, c.cx + 1, crown + 2, c.cz + 2)
	c.fill("dark", c.cx, crown, c.cz + 2, c.cx, crown, c.cz + 2)
	c.fill("metal", c.cx, crown - 7, c.cz, c.cx, crown - 3, c.cz)
	c.fill("metal", c.cx, crown - 7, c.cz, c.cx + 1, crown - 7, c.cz)
	c.fill("metal", c.cx + 2, crown - 7, c.cz, c.cx + 2, crown - 6, c.cz)
	c.add_struct(c.cx - 12, c.cz - 4, c.cx + 12, c.cz + 4, top + 1, crown + 4, 0.8)


static func _thorn(c: PoiCanvas, spec: Dictionary, p: Dictionary, r: float, top: int) -> void:
	var s: float = p["side"]
	var at := Vector2(-s * 1.0, -2.1)
	var ends := Kit.thorn(c, spec, at, 5.2 + 0.7 * float(p["big"]), Vector2(s * 0.45, 0.35))
	Kit.role(c, "may", "blossom", "blossom_vale", false, VoxelPalette.Surface.LEAF)
	if Kit.u(spec, 13) < 0.6:
		Kit.fleck(c, "may", Vector2(-4.2, -4.2), Vector2(4.2, 4.2), 2.4, 0.22)
	Kit.ribbons(c, ends, ["canvas", "cloth", "web", "accent"], 18)
	var root := Vector3(c.vi(at.x), c.gy + 3, c.vk(at.y))
	for q in 5:                                                                         # its roots have hold of the kerb
		var side := -r + 2.0 * r * (float(q) + 0.5) / 5.0
		var on := Vector3(c.cx + side, top + 1, c.cz - r + 1.0)
		c.taper("bark", root, on, 1.8, 1.2)
		c.taper("bark", on, Vector3(on.x + (2.0 if side > 0.0 else -2.0), c.gy + 1, c.cz - r * 0.2 + 2.0 * float(q)) if absf(side) > r * 0.5 else on + Vector3(0, -5, 1), 1.2, 0.7)


## Moss on the kerb and the steps, thick on the side the sun does not reach, a fern or two in the joints.
static func _moss(c: PoiCanvas, spec: Dictionary, r: float, top: int) -> void:
	var n := int(r) + 8
	for dk in range(-n, n + 1):
		for di in range(-n, n + 1):
			var i := c.cx + di
			var k := c.cz + dk
			var t := c.vol.get_column_top(i, k)
			if t < c.gy or t > top + 1:
				continue
			var north := 0.25 - 0.35 * float(dk) / float(n)
			if Kit.noise(c.seed_v + 6, float(di) * S, float(dk) * S, 0.55) < 0.3 + north + 0.2 * float(spec["wear"]):
				c.fill_id(c.shade("moss", i / 2, k / 2), i, t, k, i, t, k)
				for y in range(t - 1 - int(3.0 * c.h(i, k, 31)), t):                          # down its face
					if y > c.gy and c.vol.get_voxel(i, y, k) != 0:
						c.fill_id(c.shade("moss", i / 2, k / 2), i, y, k, i, y, k)


static func _frog(c: PoiCanvas, spec: Dictionary, r: float, top: int, sides: int) -> void:
	var a := 0.7 if not PoiBody.did(spec, "ritual") else 2.5                               # from the front, to the right and to the left
	var d := r - 1.0
	var i := c.cx + int(sin(a) * d)
	var k := c.cz + int(cos(a) * d)
	if sides == 4:
		k = c.cz + int(d) * signi(k - c.cz)
	var y := top + 1
	c.fill("tuft", i - 1, y, k - 1, i + 1, y, k + 1)
	c.fill("tuft", i, y + 1, k - 1, i, y + 1, k)
	c.fill("gleam", i - 1, y + 1, k + 1, i - 1, y + 1, k + 1)
	c.fill("gleam", i + 1, y + 1, k + 1, i + 1, y + 1, k + 1)
