extends RefCounted
## The fairy ring: a perfect circle of pale caps, rank grass outside it, and inside it bare earth veined with white threads where
## nothing grows. The caps by the way in are small enough to step over. One small shoe has been left in the middle.
##   plan    thorn: a close double row of knee-high caps before an old thorn in flower, hung with ribbons
##           rath:  the ring crowns a round green mound, in whose foot there is a doorway for somebody half a metre tall, lit
##           great: few caps and huge, higher than a man at the back and falling to a hand's breadth at the front
##   card    ritual: a crust of bread inside the ring; rest: the log swept of its leaves, the grass before it pressed flat
##   parts   small lights that go round it, slowly, some one way and some the other; the caps' gills shine by night

const Kit := preload("res://world/pois/bodies/y/water_kit.gd")
const S := PoiCanvas.S


static func plan(spec: Dictionary) -> Dictionary:
	var form := String(["thorn", "rath", "great"][int(Kit.u(spec, 123) * 2.999)])
	var r := {"thorn": 3.5 + 0.8 * Kit.u(spec, 2), "rath": 2.9 + 0.4 * Kit.u(spec, 2), "great": 3.4 + 0.7 * Kit.u(spec, 2)}[form] as float
	return {"form": form, "r": r, "side": 1.0 if Kit.u(spec, 3) < 0.5 else -1.0, "at": Vector2(0.0, 4.6 - r if form != "rath" else -0.4)}


static func _roles(c: PoiCanvas) -> void:
	Kit.role(c, "cap", "chalkrock", "chalk_downs", false, VoxelPalette.Surface.SKIN)
	Kit.role(c, "gill", "gill", "fungal_forest", false, VoxelPalette.Surface.SKIN)
	Kit.role(c, "shine", "sporeglow", "fungal_forest", true)
	Kit.role(c, "mote", "firefly", "mangrove", true)
	Kit.role(c, "rank", "karstgreen", "karst", false, VoxelPalette.Surface.GRASS)
	Kit.role(c, "thread", "mycelium", "fungal_forest")
	Kit.role(c, "bread", "sandstone")
	Kit.role(c, "tuft", "tuft")
	Kit.role(c, "may", "blossom", "blossom_vale", false, VoxelPalette.Surface.LEAF)
	Kit.role(c, "litter", "leafdrift", "witchwood")


## How high the mound stands at `d` metres from its middle.
static func mound(d: float, r: float) -> float:
	return 1.0 * (1.0 - smoothstep(r + 0.35, r + 2.3, d))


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
		_door(c, spec, p)
	_ground(c, spec, p)
	# The ring: caps in their places on one true circle, the smallest by the way in.
	var n := int(TAU * r / (0.34 if form == "thorn" else (0.46 if form == "rath" else 0.62)))
	for q in n:
		var a := TAU * (float(q) + 0.35 * c.h(q, 3)) / float(n)                             # 0 is the front
		var back := 0.5 - 0.5 * cos(a)
		var v := c.h(q, 5)
		var hi := 0.0
		match form:
			"thorn": hi = 0.28 + 0.34 * v + 0.15 * back
			"rath": hi = 0.3 + 0.5 * v * v + 0.5 * back
			"great": hi = 0.25 + (0.55 + 1.5 * back) * (1.0 if q % 3 == 0 else 0.42) * (0.75 + 0.4 * v)
		if back < 0.045:
			hi = 0.1                                                                         # he steps over these
		_cap(c, at + Vector2(sin(a), cos(a)) * r, hi, a, q)
	if form == "thorn":                                                                     # a second row, thinner, just within
		for q in n / 2:
			var a := TAU * (float(q) + 0.5 * c.h(q, 13)) / float(n / 2)
			if 0.5 - 0.5 * cos(a) > 0.05:
				_cap(c, at + Vector2(sin(a), cos(a)) * (r - 0.45), 0.2 + 0.15 * c.h(q, 15), a, q + 300)
		var ends := Kit.thorn(c, spec, Vector2(side * (r * 0.45), at.y - r - 1.1), 4.8 + 0.8 * Kit.u(spec, 8), Vector2(-side * 0.8, 0.35), "leaf", false)
		Kit.fleck(c, "may", Vector2(-6.3, -6.3), Vector2(6.3, 0.0), 2.4, 0.3)
		Kit.ribbons(c, ends, ["canvas", "cloth", "web", "accent"], 16)
	_shoe(c, at + Vector2(0.35 * side, -0.3))
	if PoiBody.did(spec, "ritual"):
		_crust(c, at + Vector2(-0.35, r - 0.95))
	c.hook("act:ritual", _on(c, at + Vector2(0.0, r - 0.62)), PI)
	_log(c, spec, p)
	for q in 3:                                                                              # by night the ring is lit from within itself
		var a := TAU * (float(q) + 0.5) / 3.0
		c.light(_on(c, at + Vector2(sin(a), cos(a)) * (r - 0.3)) + Vector3(0, 0.55, 0), Color("#7ff0c8"), 0.7, 4.5)
	Kit.snow(c, func(x: float, z: float) -> bool: return (Vector2(x, z) - at).length() > r + 0.35)


static func _on(c: PoiCanvas, q: Vector2) -> Vector3:
	return Vector3(q.x, float(c.ground_at(c.vi(q.x), c.vk(q.y)) - c.gy) * S, q.y)


## Bare earth within, with white threads running out to the ring; without, a belt of rank grass.
static func _ground(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> void:
	var r: float = p["r"]
	var at: Vector2 = p["at"]
	var sd := int(spec["seed"])
	var n := c.vn(r + 1.5)
	var mi := c.vi(at.x)
	var mk := c.vk(at.y)
	for dk in range(-n, n + 1):
		for di in range(-n, n + 1):
			var d := sqrt(float(di * di + dk * dk)) * S
			var i := mi + di
			var k := mk + dk
			var l := c.ground_at(i, k)
			if d < r + 0.05:
				c.fill_id(c.shade("path" if Kit.noise(sd + 8, float(i) * S, float(k) * S, 1.2) < 0.75 else "soil", i / 5, k / 5), i, l, k, i, l, k)
			elif d < r + 0.45 + 0.95 * Kit.noise(sd + 4, float(di) * S, float(dk) * S, 0.9):
				var tuft := 1 if d < r + 0.45 and (absi(di) > 6 or dk < 0) else 0
				c.fill_id(c.shade("rank" if d < r + 0.6 else "tuft", i / 4, k / 4), i, l, k, i, l + tuft, k)
				if c.h(i, k, 6) < 0.05 and (absi(di) > 6 or dk < 0):
					c.fill("tuft", i, l + tuft, k, i, l + tuft + 1 + int(c.h(i, k, 8) * 2.0), k)
	for dk in range(-n, n + 1):                                                              # the earth is the floor of what stands in it
		for di in range(-n, n + 1):
			if di * di + dk * dk < c.vn(r) * c.vn(r):
				c.raise(mi + di, mk + dk, c.ground_at(mi + di, mk + dk) + 1)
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


static func _shoe(c: PoiCanvas, q: Vector2) -> void:
	var i := c.vi(q.x)
	var k := c.vk(q.y)
	var y := c.ground_at(i, k)
	c.fill("hide", i, y, k, i + 2, y, k)
	c.fill("hide", i, y + 1, k, i, y + 1, k)
	c.fill("rust", i + 1, y + 1, k, i + 1, y + 1, k)


static func _crust(c: PoiCanvas, q: Vector2) -> void:
	var i := c.vi(q.x)
	var k := c.vk(q.y)
	var y := c.ground_at(i, k)
	c.fill("leaf", i - 2, y, k - 1, i + 2, y, k + 2)                                          # on a dock leaf
	c.fill("bread", i - 1, y + 1, k, i + 1, y + 2, k + 1)
	c.fill("bone", i + 2, y + 1, k, i + 2, y + 1, k + 1)
	for e: Vector2i in [Vector2i(4, 1), Vector2i(-3, 3), Vector2i(3, 4)]:
		c.fill("bread", i + e.x, c.ground_at(i + e.x, k + e.y), k + e.y, i + e.x, c.ground_at(i + e.x, k + e.y), k + e.y)


## A door in the mound's foot: two stones and a lintel, knee high, and a light far in.
static func _door(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> void:
	var r: float = p["r"]
	var at: Vector2 = p["at"]
	var side: float = p["side"]
	var i := c.vi(at.x + side * 2.2)
	var k := c.vk(at.y + sqrt(maxf(pow(r + 1.7, 2.0) - 4.84, 0.5)))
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
	c.light(c.at_m(i, y + 3, k + 3), Color("#ffb868"), 0.8, 3.5)


## A fallen trunk to sit on, outside, where the birds are: leaves lie on it until somebody sits there.
static func _log(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> void:
	var side: float = -float(p["side"])
	var o := Vector2(side * 4.2, 4.6)
	var i := c.vi(o.x)
	var k := c.vk(o.y)
	var y := c.ground_at(i, k)
	var d := Vector2(0.8, -side * 0.6)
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
	var f := Vector2(-side * 0.6, -0.8) * 0.85                                                 # before it: towards the ring
	var g := o + f
	c.hook("act:rest", _on(c, g), atan2(-o.x, -o.y))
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


# ------------------------------------------------------------------ the small lights

static func parts(spec: Dictionary) -> Array:
	var p := plan(spec)
	var at: Vector2 = p["at"]
	var y := 1.0 if p["form"] == "rath" else 0.0
	var out: Array = []
	for q in 3:
		out.append({"id": "lights%d" % q, "at": Vector3(at.x, y + 0.5 + 0.45 * float(q), at.y), "axis": Vector3(0.08 * float(q), 1.0, 0.1), "half": Vector3(float(p["r"]) + 0.7, 0.6, float(p["r"]) + 0.7),
			"motion": "turn", "rate": [0.11, -0.17, 0.07][q], "when": "night"})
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
