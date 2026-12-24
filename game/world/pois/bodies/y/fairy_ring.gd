extends RefCounted
## The fairy ring: a perfect circle of pale caps, rank grass thinning out from it, and inside it bare earth veined with white threads
## where nothing grows. The caps where one comes to it are small enough to step over.
##   plan    thorn:  a close double row of knee-high caps before an old thorn in flower, hung with ribbons
##           rath:   the ring crowns a round green mound, in whose foot there is a doorway for somebody half a metre tall, lit
##           great:  few caps and huge, higher than a man at the back and falling to a hand's breadth at the front
##           twin:   two rings that touch, one the other's child
##           stump:  a tree older than the ring, hollow, the caps going up it like a stair
##           stones: the caps round three stones and the slab they carry
##           three sizes, anywhere on its plot, the thorn and the log on any side, what the land has standing about;
##           and one thing in its middle by which people know it: a shoe, a table laid for six, a door in its frame, a fiddler ...
##   card    ritual: a crust of bread inside the ring; rest: the log swept of its leaves, the grass before it pressed flat
##   parts   by night only, small lights that go round it, slowly, some one way and some the other; the caps' gills shine

const Kit := preload("res://world/pois/bodies/y/water_kit.gd")
const S := PoiCanvas.S


static func plan(spec: Dictionary) -> Dictionary:
	var u := func(n: int) -> float: return Kit.u(spec, n)
	var form := String(["thorn", "rath", "great", "twin", "stump", "stones"][mini(int(float(u.call(161)) * 6.0), 5)])
	var r: float = [2.3, 3.0, 3.8][int(float(u.call(5)) * 2.999)] + 0.4 * float(u.call(2))
	if form == "rath":
		r = 2.0 + 1.1 * float(u.call(2))
	elif form == "twin":
		r = minf(r, 2.9)
	var room := 7.4 - r - (2.5 if form == "rath" else 0.6)
	var at := Vector2((float(u.call(6)) * 2.0 - 1.0) * room, lerpf(-room, minf(5.6 - r - (1.4 if form == "rath" else 0.0), room), float(u.call(7))))
	if form == "rath":                                                        # its door is beside the way, not in it
		at.x *= 0.25
	var to := (PoiBody.spot_of("fairy_ring") - at).normalized()
	var rings: Array = [[at, r]]
	if form == "twin":                                                       # the child lies on whichever side there is more room
		var r2 := r * (0.5 + 0.2 * float(u.call(8)))
		var d := Vector2(-signf(at.x) * 0.92, -0.38 * signf(at.y + 0.5)).normalized()
		rings.append([at + d * (r + r2), r2])
	return {"form": form, "r": r, "side": 1.0 if float(u.call(3)) < 0.5 else -1.0, "at": at, "to": to, "rings": rings}


static func _roles(c: PoiCanvas) -> void:
	Kit.role(c, "cap", "chalkrock", "chalk_downs", false, VoxelPalette.Surface.SKIN)
	Kit.role(c, "gill", "gill", "fungal_forest", false, VoxelPalette.Surface.SKIN)
	Kit.role(c, "shine", "sporeglow", "fungal_forest", true)
	Kit.role(c, "mote", "firefly", "mangrove", true)
	Kit.role(c, "rank", "karstgreen", "karst", false, VoxelPalette.Surface.GRASS)
	Kit.role(c, "thread", "mycelium", "fungal_forest")
	Kit.role(c, "crust", "sandstone")
	Kit.role(c, "tuft", "tuft")
	Kit.role(c, "may", "blossom", "blossom_vale", false, VoxelPalette.Surface.LEAF)
	Kit.role(c, "litter", "leafdrift", "witchwood")


## How high the mound stands at `d` metres from its middle.
static func mound(d: float, r: float) -> float:
	return 0.875 * (1.0 - smoothstep(r + 0.2, r + 2.7, d))


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	_roles(c)
	var p := plan(spec)
	var r: float = p["r"]
	var at: Vector2 = p["at"]
	var side: float = p["side"]
	var form := String(p["form"])
	var sd := int(spec["seed"])
	if form == "rath":
		Kit.heap(c, spec, PoiBody.half_of("fairy_ring"),
			func(x: float, z: float) -> float:
				var t := mound((Vector2(x, z) - at).length(), r)
				return t + PoiBody.land_at(spec, x, z) if t > 0.06 else Kit.NONE,
			func(i: int, k: int, _y: int) -> String: return "rank" if Kit.noise(sd, float(i) * S, float(k) * S, 1.1) > 0.6 else "ground", "soil")
		c.restand(0, 0, c.sx - 1, c.sz - 1)
	var front := atan2((p["to"] as Vector2).x, (p["to"] as Vector2).y)
	for g: Array in p["rings"]:
		_ground(c, spec, g[0], g[1])
	# The rings: caps in their places on true circles, the smallest where one comes to it.
	for m in (p["rings"] as Array).size():
		var mid: Vector2 = p["rings"][m][0]
		var rr: float = p["rings"][m][1]
		var gap: float = {"thorn": 0.34, "rath": 0.46, "great": 0.62, "twin": 0.42, "stump": 0.5, "stones": 0.38}[form]
		var n := int(TAU * rr / gap)
		for q in n:
			var a := TAU * (float(q) + 0.35 * c.h(q, 3, m)) / float(n)
			var back := 0.5 - 0.5 * cos(a - front)
			var v := c.h(q, 5, m)
			var hi := 0.0
			match form:
				"thorn", "stones": hi = 0.28 + 0.34 * v + 0.15 * back
				"rath": hi = 0.3 + 0.5 * v * v + 0.5 * back
				"great": hi = 0.25 + (0.55 + 1.5 * back) * (1.0 if q % 3 == 0 else 0.42) * (0.75 + 0.4 * v)
				"twin": hi = (0.35 + 0.8 * v * v) if m == 0 else 0.2 + 0.2 * v
				_: hi = 0.25 + 0.55 * v * v
			var o := mid + Vector2(sin(a), cos(a)) * rr
			if Geometry2D.get_closest_point_to_segment(o, PoiBody.spot_of("fairy_ring"), at).distance_to(o) < 0.62 and back < 0.3:
				hi = 0.1                                                                     # he steps over these
			_cap(c, o, hi, a, q + 97 * m)
	if form == "thorn":                                                                     # a second row, thinner, just within
		for q in int(TAU * r / 0.7):
			var a := TAU * (float(q) + 0.5 * c.h(q, 13)) / float(int(TAU * r / 0.7))
			if 0.5 - 0.5 * cos(a - front) > 0.1:
				_cap(c, at + Vector2(sin(a), cos(a)) * (r - 0.45), 0.2 + 0.15 * c.h(q, 15), a, q + 300)
	c.hook("act:ritual", _on(c, at + (p["to"] as Vector2) * (r - 0.62)), front + PI)
	var held: Array = []
	for g: Array in p["rings"]:
		held.append(Vector3((g[0] as Vector2).x, (g[0] as Vector2).y, float(g[1]) + (1.9 if form == "rath" else 0.85)))
	held.append(_log(c, spec, p, held))
	if form == "rath":                                                       # its door on the side the log is not
		p["side"] = 1.0 if (held.back() as Vector3).x < at.x else -1.0
		_door(c, spec, p)
		held.append(_doorstep(p))
	if form == "thorn":
		for t in 24:
			var a := front + PI + (Kit.u(spec, 9) - 0.5) * 3.4 + 0.26 * float(t)
			var o := at + Vector2(sin(a), cos(a)) * (r + 1.3)
			if absf(o.x) < 6.6 and absf(o.y) < 6.6 and Kit.off_lanes(o, Kit.lanes(c, "fairy_ring")) > 1.6 and Vector2(held.back().x, held.back().y).distance_to(o) > 2.0:
				var ends := Kit.thorn(c, spec, o, 4.6 + 1.3 * Kit.u(spec, 8), (at - o).normalized() * 0.8)
				Kit.fleck(c, "may", o - Vector2(4, 4), o + Vector2(4, 4), 2.4, 0.3)
				Kit.ribbons(c, ends, ["canvas", "cloth", "web", "accent"], 16)
				held.append(Vector3(o.x, o.y, 1.4))
				break
	match form:
		"stump": _stump(c, at, r)
		"stones": _table(c, spec, at, r)
	_own(c, spec, at + (Vector2(-(p["to"] as Vector2).y, (p["to"] as Vector2).x) * r * 0.55 * side if form in ["stump", "stones"] else Vector2.ZERO))
	if PoiBody.did(spec, "ritual"):
		_crust(c, at + (p["to"] as Vector2) * (r - 1.0) + Vector2(-0.35, 0.0))
	Kit.about(c, spec, "fairy_ring", Kit.of_land(c), 2 + int(4.0 * Kit.u(spec, 10)), held)
	Kit.tread(c, "fairy_ring")
	for q in 3:                                                                              # by night the ring is lit from within itself
		var a := TAU * (float(q) + 0.5) / 3.0
		c.lamp_light("shine", _on(c, at + Vector2(sin(a), cos(a)) * (r - 0.3)) + Vector3(0, 0.55, 0), 0.7, 4.5)


static func _on(c: PoiCanvas, q: Vector2) -> Vector3:
	return Vector3(q.x, float(c.ground_at(c.vi(q.x), c.vk(q.y)) - c.gy) * S, q.y)


## Bare earth within, with white threads running out to the ring; without, rank grass, thick at the caps and soon gone.
static func _ground(c: PoiCanvas, spec: Dictionary, at: Vector2, r: float) -> void:
	var sd := int(spec["seed"])
	var n := c.vn(r + 1.5)
	var mi := c.vi(at.x)
	var mk := c.vk(at.y)
	for dk in range(-n, n + 1):
		for di in range(-n, n + 1):
			var d := sqrt(float(di * di + dk * dk)) * S
			var i := mi + di
			var k := mk + dk
			if absf(float(i - c.cx)) > 63.0 or absf(float(k - c.cz)) > 63.0:
				continue
			var l := c.ground_at(i, k)
			if d < r + 0.05:
				c.fill_id(c.shade("path" if Kit.noise(sd + 8, float(i) * S, float(k) * S, 1.2) < 0.75 else "soil", i / 5, k / 5), i, l - 1, k, i, l - 1, k)
			elif d < r + 1.4:
				var thin := (d - r) / 1.4
				if c.h(i / 2, k / 2, 6) * 0.6 + Kit.noise(sd + 4, float(di) * S, float(dk) * S, 0.7) * 0.4 > 0.42 + 0.5 * thin:
					c.fill_id(c.shade("rank" if thin < 0.35 else "tuft", i / 4, k / 4), i, l, k, i, l + int(c.h(i, k, 8) * (3.2 - 2.5 * thin)), k)
	for q in 11:                                                                             # the threads
		var a := TAU * (float(q) + 0.6 * c.h(q, 31)) / 11.0
		var d := 0.35 + 0.8 * c.h(q, 33)
		while d < r:
			a += (c.h(q, int(d * 20.0)) - 0.5) * 0.16 / maxf(d, 0.5)
			var i := c.vi(at.x + sin(a) * d)
			var k := c.vk(at.y + cos(a) * d)
			var l := c.ground_at(i, k) - 1
			c.fill_id(c.shade("thread", q), i, l, k, i, l, k)
			d += 0.1


## A trunk that was old before the ring came: hollow, broken off, caps going up round it.
static func _stump(c: PoiCanvas, at: Vector2, r: float) -> void:
	var i := c.vi(at.x)
	var k := c.vk(at.y)
	var y := c.ground_at(i, k)
	var ro := 5.0 + r * 1.3
	var tall := int(9.0 + r * 5.0)
	for dk in range(-14, 15):
		for di in range(-14, 15):
			var a := atan2(float(dk), float(di))
			var d := sqrt(float(di * di + dk * dk))
			var hh := int(float(tall) * (0.55 + 0.45 * sin(a + 0.6)) + 4.0 * c.h(int(a * 4.0), 3))
			for t in range(-2, hh):
				var ra := ro + 5.0 * exp(-float(t + 2) * 0.35) * (0.6 + 0.5 * sin(a * 5.0))
				if d < ra and (d > ro - 2.5 or t < 1):
					c.fill_id(c.shade("bark" if d > ro - 1.2 else "deadwood", int(a * 5.0), t / 5), i + di, y + t, k + dk, i + di, y + t, k + dk)
	for q in 9:
		var a2 := float(q) * 0.62
		var yy := y + 2 + q * (tall - 6) / 10
		Kit.disc(c, c.shade("cap", q), i + int(cos(a2) * (ro + 1.0)), k + int(sin(a2) * (ro + 1.0)), 2.6, yy, yy)
		Kit.disc(c, c.shade("shine", q), i + int(cos(a2) * (ro + 0.4)), k + int(sin(a2) * (ro + 0.4)), 1.4, yy - 1, yy - 1)


## Three stones and the slab they carry.
static func _table(c: PoiCanvas, _spec: Dictionary, at: Vector2, r: float) -> void:
	var i := c.vi(at.x)
	var k := c.vk(at.y)
	var y := c.ground_at(i, k)
	var h := 6 + int(r * 2.2)
	for o: Vector2i in [Vector2i(-6, -3), Vector2i(5, -4), Vector2i(0, 5)]:
		c.fill("stone", i + o.x - 1, y - 2, k + o.y - 1, i + o.x + 2, y + h, k + o.y + 1)
	c.blob("stone", Vector3(i, y + h + 2, k), Vector3(10.0, 2.6, 8.0), 0.12)


## One toadstool, `hi` metres high: a stem swollen at its foot, a cap with pale gills, a ring on the tall ones, a slight lean outward.
static func _cap(c: PoiCanvas, q: Vector2, hi: float, a: float, n: int) -> void:
	var hv := maxi(int(roundf(hi * 8.0)), 1)
	var i := c.vi(q.x)
	var k := c.vk(q.y)
	var y := c.ground_at(i, k)
	if hv <= 3:                                                                               # a button
		c.fill("gill", i, y - 1, k, i, y + hv - 2, k)
		c.fill("cap", i, y + hv - 1, k, i, y + hv - 1, k)
		if hv == 3:
			for e: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				c.fill("cap", i + e.x, y + 1, k + e.y, i + e.x, y + 1, k + e.y)
		return
	var rc := clampf(1.3 + float(hv) * 0.36 * (0.85 + 0.4 * c.h(n, 41)), 1.5, 7.6)
	var rs := maxf(rc * 0.24, 0.6)
	var lean := Vector2(sin(a), cos(a)) * float(hv) * 0.07 * c.h(n, 43)
	var gill := c.shade("gill", n)
	var skin := c.shade("cap", n, 1)
	Kit.disc(c, gill, i, k, rs + 0.7, y - 1, y + maxi(hv / 9, 0))
	for t in hv - 1:
		var o := lean * float(t) / float(hv)
		Kit.disc(c, gill, i + int(roundf(o.x)), k + int(roundf(o.y)), rs, y + t, y + t)
	var ti := i + int(roundf(lean.x))
	var tk := k + int(roundf(lean.y))
	var dome := maxi(int(roundf(rc * 0.62)), 2)
	var top := y + hv - 1
	if hv > 9:
		c.disc("gill", i + int(roundf(lean.x * 0.6)), k + int(roundf(lean.y * 0.6)), rs + 1.0, y + hv * 3 / 5, y + hv * 3 / 5, 1)
		Kit.disc(c, c.shade("shine", n), ti, tk, maxf(rc * 0.45, rs + 1.0), top - 1, top - 1)
	Kit.disc(c, c.shade("thread", n), ti, tk, rc * 0.86, top, top)
	for t in dome:
		var u := (float(t) + 0.5) / float(dome)
		Kit.disc(c, skin, ti, tk, maxf(rc * sqrt(maxf(1.0 - u * u, 0.0)), 0.6), top + 1 + t, top + 1 + t)
	if hv > 9:                                                                                # flecks of the skin it grew out of
		for f in 5:
			var fa := TAU * c.h(n, 51 + f)
			var fd := rc * (0.25 + 0.5 * c.h(n, 61 + f))
			var fi := ti + int(cos(fa) * fd)
			var fk := tk + int(sin(fa) * fd)
			var ft := c.vol.get_column_top(fi, fk)
			if ft > top:
				c.fill("thread", fi, ft + 1, fk, fi + 1, ft + 1, fk)


## The one thing in its middle, by which people know this ring from the next.
static func _own(c: PoiCanvas, spec: Dictionary, q: Vector2) -> void:
	var i := c.vi(q.x)
	var k := c.vk(q.y)
	var y := c.ground_at(i, k)
	match int(Kit.u(spec, 171) * 9.0):
		0:                                                                                    # a child's shoe
			c.fill("hide", i, y, k, i + 2, y, k)
			c.fill("hide", i, y + 1, k, i, y + 1, k)
			c.fill("rust", i + 1, y + 1, k, i + 1, y + 1, k)
		1:                                                                                    # a table laid for six, a hand high
			c.fill("plank", i - 5, y + 2, k - 2, i + 5, y + 2, k + 2)
			for e: Vector2i in [Vector2i(-4, -1), Vector2i(4, -1), Vector2i(-4, 1), Vector2i(4, 1)]:
				c.fill("timber", i + e.x, y, k + e.y, i + e.x, y + 1, k + e.y)
			for t in 3:
				for s: int in [-1, 1]:
					c.fill("cap", i - 3 + t * 3, y, k + s * 5, i - 3 + t * 3 + 1, y + 1, k + s * 5)
					c.fill("bone", i - 3 + t * 3, y + 3, k + s, i - 3 + t * 3, y + 3, k + s)
			c.fill("shine", i, y + 3, k, i, y + 4, k)
		2:                                                                                    # a cradle
			c.fill("timber", i - 3, y, k - 4, i + 3, y, k - 4)
			c.fill("timber", i - 3, y, k + 4, i + 3, y, k + 4)
			c.fill("plank", i - 2, y + 1, k - 4, i + 2, y + 4, k + 4)
			c.clear(i - 1, y + 2, k - 3, i + 1, y + 4, k + 3)
			c.fill("canvas", i - 1, y + 2, k - 3, i + 1, y + 2, k + 1)
			c.fill("plank", i - 2, y + 5, k - 4, i + 2, y + 7, k - 4)
		3:                                                                                    # the fiddler, who was told he might stop when he was tired
			c.fill("stone", i - 2, y - 1, k - 3, i + 2, y + 1, k + 1)
			Kit.bones(c, i, y + 2, k, "cloth")
			c.fill("timber", i + 2, y + 5, k + 1, i + 4, y + 6, k + 4)
			c.fill("timber", i + 3, y + 6, k + 5, i + 3, y + 6, k + 8)
		4:                                                                                    # a door in its frame, and no house
			for s: int in [-1, 1]:
				c.fill("timber", i + s * 6, y - 2, k, i + s * 6, y + 17, k + 1)
			c.fill("timber", i - 7, y + 17, k, i + 7, y + 18, k + 1)
			c.fill("door", i - 5, y, k, i + 5, y + 16, k)
			c.fill("lamp", i + 3, y + 8, k + 1, i + 3, y + 8, k + 1)
			c.fill("lamp", i - 5, y, k + 1, i + 5, y, k + 1)
		5:                                                                                    # a high seat of root, a crown left on it
			c.fill("bark", i - 3, y - 1, k - 3, i + 3, y + 4, k + 2)
			c.fill("bark", i - 3, y + 5, k - 3, i + 3, y + 13, k - 2)
			c.fill("bark", i - 4, y + 5, k - 3, i - 3, y + 7, k + 2)
			c.fill("bark", i + 3, y + 5, k - 3, i + 4, y + 7, k + 2)
			c.fill("bark", i - 4, y + 14, k - 3, i - 4, y + 16, k - 2)
			c.fill("bark", i + 4, y + 14, k - 3, i + 4, y + 16, k - 2)
			c.ring("mote", i, k, 1.8, 0.8, y + 5, y + 5)
		6:                                                                                    # a horse's skull on a staff, bells in its mane
			c.fill("timber", i, y - 2, k, i, y + 12, k)
			c.fill("bone", i - 1, y + 12, k - 1, i + 1, y + 15, k + 2)
			c.fill("bone", i - 1, y + 11, k + 2, i + 1, y + 13, k + 6)
			c.fill("dark", i - 1, y + 14, k + 1, i - 1, y + 14, k + 1)
			c.fill("dark", i + 1, y + 14, k + 1, i + 1, y + 14, k + 1)
			for t in 3:
				c.fill("cloth", i - 1 + t, y + 6 + t, k - 1, i - 1 + t, y + 11, k - 1)
		7:                                                                                    # birds, lying in a ring of their own
			for t in 9:
				var a := TAU * float(t) / 9.0
				var bi := i + int(cos(a) * 7.0)
				var bk := k + int(sin(a) * 7.0)
				c.fill("feather", bi, y, bk, bi + 1, y, bk + 1)
				c.fill("bone", bi, y, bk + 2, bi, y, bk + 2)
		_:                                                                                    # a well-kept grave the length of a hand
			c.fill("moss", i - 2, y, k - 4, i + 2, y, k + 4)
			c.fill("stone", i - 2, y - 1, k - 6, i + 2, y + 5, k - 5)
			c.fill("mote", i, y + 1, k + 2, i, y + 1, k + 2)


static func _crust(c: PoiCanvas, q: Vector2) -> void:
	var i := c.vi(q.x)
	var k := c.vk(q.y)
	var y := c.ground_at(i, k)
	c.fill("leaf", i - 2, y, k - 1, i + 2, y, k + 2)                                          # on a dock leaf
	c.fill("crust", i - 1, y + 1, k, i + 1, y + 2, k + 1)
	c.fill("bone", i + 2, y + 1, k, i + 2, y + 1, k + 1)
	for e: Vector2i in [Vector2i(4, 1), Vector2i(-3, 3), Vector2i(3, 4)]:
		c.fill("crust", i + e.x, c.ground_at(i + e.x, k + e.y), k + e.y, i + e.x, c.ground_at(i + e.x, k + e.y), k + e.y)


## Where its door is, and the room before it: its side is `p.side`.
static func _doorstep(p: Dictionary) -> Vector3:
	var at: Vector2 = p["at"]
	return Vector3(at.x + float(p["side"]) * 1.9, at.y + sqrt(maxf(pow(float(p["r"]) + 1.6, 2.0) - 3.6, 0.5)), 1.0)


## A door in the mound's foot: two stones and a lintel, knee high, and a light far in.
static func _door(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> void:
	var o := _doorstep(p)
	var i := c.vi(o.x)
	var k := c.vk(o.y)
	var y := Kit.land(c, spec, i, k)
	c.clear(i - 2, y, k - 5, i + 2, y + 5, k + 6)
	c.fill("dark", i - 2, y, k - 5, i + 2, y + 5, k - 5)
	c.fill("lamp", i + 1, y + 2, k - 4, i + 1, y + 3, k - 4)
	c.fill("path", i - 2, y - 1, k - 4, i + 2, y - 1, k + 6)
	for s: int in [-1, 1]:
		c.fill("stone", i + s * 3, y - 1, k - 5, i + s * 4, y + 5, k + 1)
		c.fill("stone", i + s * 4, y - 1, k + 2, i + s * 5, y + 1, k + 5)
	c.fill("stone", i - 5, y + 6, k - 4, i + 5, y + 7, k + 2)
	c.fill("moss", i - 4, y + 8, k - 4, i + 3, y + 8, k + 1)
	c.fill("door", i - 3, y, k + 2, i - 3, y + 4, k + 5)                                      # its door, ajar
	c.lamp_light("lamp", c.at_m(i, y + 3, k + 3), 0.8, 3.5)


## A fallen trunk to sit on, outside, where the birds are: leaves lie on it until somebody sits there.
static func _log(c: PoiCanvas, spec: Dictionary, p: Dictionary, held: Array) -> Vector3:
	var at: Vector2 = p["at"]
	var r: float = p["r"]
	var spot := PoiBody.spot_of("fairy_ring")
	var wide := r + (1.5 if p["form"] == "great" else 0.95)                    # what one must go round
	var clear := r + (1.6 if p["form"] == "rath" else 0.7)                    # and what the log keeps off
	var o := Vector2.ZERO
	var n := Vector2.ZERO
	for t in 300:
		var an := TAU * (Kit.u(spec, 11) + float(t % 60) / 60.0)
		n = -Vector2(sin(an), cos(an))                                           # from it to the ring
		o = at - n * (clear + 1.5 + 1.1 * float(t / 60))
		if t > 119:                                                              # no room close by: anywhere on the plot, looking to it
			o = Vector2(Kit.u(spec, 400 + t) * 13.0 - 6.5, Kit.u(spec, 700 + t, 37) * 13.4 - 6.6)
			n = (at - o).normalized()
		var g0 := o + n * 0.9
		var free := absf(o.x) < 6.6 and absf(o.y) < 6.9 and Kit.off_lanes(o, Kit.lanes(c, "fairy_ring")) > 1.5
		free = free and Geometry2D.get_closest_point_to_segment(at, spot, g0).distance_to(at) > wide and Geometry2D.get_closest_point_to_segment(o, spot, g0).distance_to(o) > 0.8
		for e: float in [-1.35, 1.35]:                                             # nor over its own ends
			free = free and Geometry2D.get_closest_point_to_segment(o + Vector2(-n.y, n.x) * e, spot, g0).distance_to(o + Vector2(-n.y, n.x) * e) > 0.8
		free = free and at.distance_to(o) > clear + 0.6
		for h in range(1, held.size()):
			free = free and Geometry2D.get_closest_point_to_segment(Vector2(held[h].x, held[h].y), spot, g0).distance_to(Vector2(held[h].x, held[h].y)) > float(held[h].z) and Vector2(held[h].x, held[h].y).distance_to(o) > float(held[h].z) + 1.2
		if free:
			break
	var i := c.vi(o.x)
	var k := c.vk(o.y)
	var y := c.ground_at(i, k)
	var side := signf(o.x)
	var d := Vector2(-n.y, n.x)
	var a := Vector3(i, y + 1.5, k) - Vector3(d.x, 0, d.y) * 9.0
	var b := Vector3(i, y + 1.5, k) + Vector3(d.x, 0, d.y) * 9.0
	a.y = float(c.ground_at(int(a.x), int(a.z))) + 1.6
	b.y = float(c.ground_at(int(b.x), int(b.z))) + 1.6
	c.taper("deadwood", a, b, 2.9, 2.3)
	for e: Vector3 in [a, b]:                                                                 # its sawn ends
		c.blob("plank", e + (e - Vector3(i, e.y, k)).normalized() * 2.0, Vector3(1.4, 1.6, 1.4), 0.0)
	var rested := PoiBody.did(spec, "rest")
	for q in 10:
		var m := a.lerp(b, (float(q) + 0.5) / 10.0)
		var mi := int(m.x) + int(c.h(q, 71) * 3.0) - 1
		var mk := int(m.z) + int(c.h(q, 73) * 3.0) - 1
		var t := c.vol.get_column_top(mi, mk)
		if t < y + 1:
			continue
		if q > 1 and q < 8:
			if not rested:
				c.fill("litter", mi, t + 1, mk, mi + q % 2, t + 1, mk)
		else:
			c.fill("moss", mi, t + 1, mk, mi + 1, t + 1, mk)
	var g := o + n * 0.9                                                                      # before it: towards the ring
	c.hook("act:rest", _on(c, g), atan2(n.x, n.y))
	if rested:
		for w in range(-5, 6):
			for v in range(-2, 3):
				if c.h(w, v, 77) < 0.75:
					var gi := c.vi(g.x) + int(float(w) * d.x + float(v) * d.y)
					var gk := c.vk(g.y) + int(float(w) * d.y - float(v) * d.x)
					var l := c.ground_at(gi, gk)
					if c.vol.get_voxel(gi, l, gk) == 0:
						c.fill("straw", gi, l - 1, gk, gi, l - 1, gk)
	for q in 2:
		var m2 := a.lerp(b, 0.12 + 0.76 * float(q))
		c.hook("beast:finch" if q == 0 else "beast:finch2", Vector3((m2.x - float(c.cx)) * S, float(c.vol.get_column_top(int(m2.x), int(m2.z)) + 1 - c.gy) * S, (m2.z - float(c.cz)) * S), side * 1.2 + 2.0 * float(q))
	return Vector3(o.x, o.y, 1.2)


# ------------------------------------------------------------------ the small lights

static func parts(spec: Dictionary) -> Array:
	var p := plan(spec)
	var at: Vector2 = p["at"]
	var y := 0.875 if p["form"] == "rath" else 0.0
	var out: Array = []
	for q in 3:
		out.append({"id": "lights%d" % q, "at": Vector3(at.x, y + 0.5 + 0.45 * float(q), at.y), "axis": Vector3(0.08 * float(q), 1.0, 0.1), "half": Vector3(float(p["r"]) + 0.7, 0.6, float(p["r"]) + 0.7),
			"motion": "turn", "rate": [0.11, -0.17, 0.07][q], "when": "night", "shown": "night"})
	return out


static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	_roles(c)
	var q := int(id.trim_prefix("lights"))
	var r: float = float(plan(spec)["r"]) * [0.9, 0.55, 1.05][q]
	for n in 3:
		var a := TAU * (float(n) + 0.7 * c.h(n, 81)) / 3.0
		var i := c.cx + int(sin(a) * r * 8.0)
		var k := c.cz + int(cos(a) * r * 8.0)
		var y := c.gy + int(c.h(n, 83) * 5.0) - 2
		c.fill("mote", i, y, k, i, y, k)
