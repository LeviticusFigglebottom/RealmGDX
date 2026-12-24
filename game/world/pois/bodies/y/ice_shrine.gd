extends RefCounted
## The ice shrine: a saint who froze here with her hands folded, whole inside blue ice. Pilgrims have knelt two hollows into the floor.
##   plan    spire: one great shard, tall as a house, others leaning out from its foot; she stands in its front
##           cleft: two slabs of the glacier fallen together, a tent of ice one walks into, she in the wall at its end
##           fall:  a frozen waterfall over a dark ledge, hung with icicles; she stands behind it where the stream caught her
##           hall:  two rows of ice columns, an aisle between, she in the wall at its head
##           berg:  one round hill of old ice with a window worn in it
##           in three sizes, mirrored, facing the way or side-on, somewhere on its plot, with what the cold has left standing about it;
##           and one thing of its own: a wolf in the ice at her feet, somebody else's hand, a ship's prow, a sledge, a bell ...
##   land    the ice is the glacier's own; the rock, the robe's colour and the flags are the land's and its people's
##   card    offer: new candles at her feet, burning, and the ice about them wet; pray: meltwater standing in the hollows
##   marks   tended: every candle lit; neglected: only stubs, and snow blown in over the floor
##   night   the ice holds a little light of its own round her

const Kit := preload("res://world/pois/bodies/y/water_kit.gd")
const S := PoiCanvas.S


static func plan(spec: Dictionary) -> Dictionary:
	var u := func(n: int) -> float: return Kit.u(spec, n)
	var big := clampi(int(float(u.call(5)) * 3.0) + Kit.wealth(spec) - 1, 0, 2)
	var q := [0, 0, 1, -1][mini(int(float(u.call(8)) * 4.0), 3)] as int
	var at := Vector2(float(u.call(6)) * 3.2 - 1.6, -1.7 + 1.5 * float(u.call(7)))
	if q != 0:
		at = Vector2(-float(q) * (0.8 + 0.9 * float(u.call(6))), -1.4 + 2.0 * float(u.call(7)))
	var form := String(["spire", "cleft", "fall", "hall", "berg"][mini(int(float(u.call(225)) * 5.0), 4)])
	if form in ["cleft", "hall"]:                                       # one walks in between: it faces the way
		q = 0
		at = Vector2((float(u.call(6)) - 0.5) * 1.2, -1.7 + 1.5 * float(u.call(7)))
	return {"form": form, "side": 1.0 if float(u.call(3)) < 0.5 else -1.0,
		"tall": 4.4 + 1.2 * float(big), "big": big, "at": at, "quarter": q}


static func _kept(spec: Dictionary) -> bool:
	return PoiBody.marked(spec, "tended") or PoiBody.did(spec, "offer") or float((spec["facts"] as Dictionary).get("prosperity", 1.0)) >= 0.35


static func _roles(c: PoiCanvas) -> void:
	Kit.role(c, "ice", "glacierice", "glacier", false, VoxelPalette.Surface.GLASS)
	Kit.role(c, "rime", "iceblock", "", false, VoxelPalette.Surface.GLASS)
	Kit.role(c, "deep", "deepice", "glacier", true, VoxelPalette.Surface.GLASS)
	Kit.role(c, "face", "gill", "fungal_forest", false, VoxelPalette.Surface.SKIN)
	Kit.metals(c)
	Kit.role(c, "melt", "capteal", "fungal_forest", false, VoxelPalette.Surface.GLASS)


## A shard of ice: a many-sided prism from `a` to `b` (metres), its faces cut flat, each in its own shade; the point is broken aslant.
static func shard(c: PoiCanvas, spec: Dictionary, a: Vector3, b: Vector3, r: float, sides: int, n: int) -> void:
	var axis := b - a
	var hv := c.vn(axis.length() * 1.0)
	var ph := TAU * c.h(n, 7)
	var tilt := Vector2(cos(ph), sin(ph))
	var y0 := maxi(mini(c.gy, Kit.land(c, spec, c.vi(a.x), c.vk(a.z))) - 5, 1)
	var y1 := c.vy(b.y)
	var rv := r * PoiCanvas.INV
	var cut := []
	for q in sides:                                                         # its faces: a direction and how far off each lies
		var an := ph + TAU * (float(q) + 0.35 * c.h(n, q, 9)) / float(sides)
		cut.append(Vector3(cos(an), sin(an), 0.78 + 0.3 * c.h(n, q, 11)))
	for y in range(y0, y1 + 1):
		var t := clampf(float(y - c.vy(a.y)) / float(maxi(y1 - c.vy(a.y), 1)), 0.0, 1.0)
		var mx := (a.x + axis.x * t) * PoiCanvas.INV + float(c.cx)
		var mz := (a.z + axis.z * t) * PoiCanvas.INV + float(c.cz)
		var rr := rv * (1.0 - 0.42 * t)
		for dk in range(-int(rv * 1.15) - 1, int(rv * 1.15) + 2):
			var run := 9999
			var face := 0
			for di in range(-int(rv * 1.15) - 1, int(rv * 1.15) + 3):
				var inside := true
				var best := -INF
				var f := 0
				for q in sides:
					var v: Vector3 = cut[q]
					var e := (float(di) * v.x + float(dk) * v.y) - rr * v.z
					if e > best:
						best = e
						f = q
					if e > 0.0:
						inside = false
						break
				# the broken point: a plane falling across it
				if inside and t > 0.62 and (float(di) * tilt.x + float(dk) * tilt.y) / maxf(rr, 1.0) > (1.0 - t) / 0.38 * 2.1 - 1.05:
					inside = false
				if inside and run == 9999:
					run = di
					face = f
				if run != 9999 and (not inside or f != face):
					_ice(c, int(mx) + run, int(mx) + di - 1, y, int(mz) + dk, face, n, t)
					run = di if inside else 9999
					face = f


static func _ice(c: PoiCanvas, i0: int, i1: int, y: int, k: int, face: int, n: int, t: float) -> void:
	var u := c.h(face, n, 13) + t * 0.35
	var r := "rime" if u > 0.85 or t > 0.93 else "ice"
	c.fill_id(c.shade(r, face, n, (y + face * 5) / 22), i0, y, k, i1, y, k)


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	_roles(c)
	var p := plan(spec)
	var at: Vector2 = p["at"]
	var q: int = p["quarter"]
	var sub := Kit.apart(c, Vector2(4.75, 4.75), 7.8)
	_heart(sub, Kit.flat(spec), p)
	Kit.stamp(c, sub, at, q, false)
	var held: Array = []
	for o: Vector2 in [Vector2(0.0, -1.4), Vector2(-1.4, -0.6), Vector2(1.4, -0.6)]:
		var l := Kit.laid(o, at, q, false)
		held.append(Vector3(l.x, l.y, 1.9))
	held.append(_own(c, spec, held))
	for n in 2 + int(3.0 * Kit.u(spec, 14)):                                       # shards standing by themselves
		for t in 10:
			var o := Vector2(Kit.u(spec, 200 + n, 31 + t) * 2.0 - 1.0, Kit.u(spec, 220 + n, 31 + t) * 2.0 - 1.0) * 5.2
			var free := Kit.off_lanes(o, Kit.lanes(c, "ice_shrine")) > 1.4
			for h: Vector3 in held:
				free = free and Vector2(h.x, h.y).distance_to(o) > h.z + 0.6
			if free:
				var h2 := 1.0 + 2.6 * Kit.u(spec, 240 + n)
				shard(c, spec, Vector3(o.x, 0.0, o.y), Vector3(o.x + 0.5 * Kit.u(spec, 250 + n) - 0.25, h2, o.y + 0.2), 0.3 + 0.13 * h2, 5, 70 + n)
				held.append(Vector3(o.x, o.y, 0.7))
				break
	var stand := ["boulders", "cairn", "dead", "logs", "stones", "graves", "way_post", "crag"]
	Kit.about(c, spec, "ice_shrine", stand, 1 + int(Kit.u(spec, 15) * 3.0), held)
	Kit.tread(c, "ice_shrine")


static func _heart(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> void:
	var kept := _kept(spec)
	_floor(c, spec, kept)
	var front := 0                                                           # the layer (k) of her ice's face
	match String(p["form"]):
		"spire": front = _spire(c, spec, p)
		"cleft": front = _cleft(c, spec, p)
		"fall": front = _fall(c, spec, p)
		"hall": front = _hall(c, spec, p)
		"berg": front = _berg(c, spec, p)
	_she(c, spec, front)
	_candles(c, spec, front + 2, kept)
	_hollows(c, spec)
	_flags(c, spec, p)
	c.hook("act:offer", Vector3(0.35, Kit.foot(c, spec, 0.35, 1.55), 1.55), PI)
	c.hook("act:pray", Vector3(-0.35, Kit.foot(c, spec, -0.35, 1.95), 1.95), PI)


## A sheet of ice for a floor, a voxel over the ground, its edge ragged.
static func _floor(c: PoiCanvas, spec: Dictionary, _lit: bool) -> void:
	for k in range(c.vk(-3.6), c.vk(3.5)):
		for i in range(c.vi(-3.6), c.vi(3.6) + 1):
			var x := float(i - c.cx) * S
			var z := float(k - c.cz) * S
			var e := Vector2(x / 3.0, (z - 0.2) / 3.0).length() + 0.7 * (Kit.noise(c.seed_v + 1, x, z, 1.0) - 0.5)
			if e < 1.0:
				var b := Kit.block(c.seed_v + 5, x, z, 0.9)
				c.fill_id(c.shade("ice" if b.z < 0.75 else "rime", int(b.x * 10.0), int(b.y * 10.0)), i, c.gy, k, i, c.gy, k)


static func _spire(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> int:
	var s: float = p["side"]
	var tall: float = p["tall"]
	for q in 7:                                                               # those that lean out from its foot
		var a := PI * (0.05 + 0.9 * float(q) / 6.0) + PI
		var out := Vector2(cos(a), sin(a)) * 1.5
		var h := (1.3 + 2.4 * c.h(q, 21)) * (1.2 if q % 2 == 0 else 0.75)
		var at := Vector3(out.x, 0.0, out.y - 0.8)
		shard(c, spec, at, at + Vector3(out.x * 0.55, h, out.y * 0.4), 0.42 + 0.3 * c.h(q, 23), 5, q + 1)
	shard(c, spec, Vector3(0.0, 0.0, -0.9), Vector3(s * 0.55, tall, -1.3), 1.5, 7, 0)
	shard(c, spec, Vector3(-s * 1.1, 0.0, -1.2), Vector3(-s * 1.7, tall * 0.62, -1.5), 0.8, 5, 30)
	return c.vk(0.1)


static func _cleft(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> int:
	var tall: float = p["tall"]
	var s: float = p["side"]
	# Two slabs, leaning together over the aisle: each a leaning wall, thick at its foot, its upper edge broken.
	for e: int in [-1, 1]:
		var over := 0.55 if float(e) == s else 0.0                              # one overtops the other
		for k in range(c.vk(-3.4), c.vk(1.3)):
			var z := float(k - c.cz) * S
			var b := Kit.block(c.seed_v + 40 + e, z, 0.0, 1.1)
			var hh := tall * (0.72 + 0.2 * b.z) + over - maxf(z, 0.0) * 0.9
			for y in range(1, c.vy(hh)):
				var t := float(y - c.gy) * S / tall
				var inner := lerpf(1.75, -0.1, clampf(t * 1.12, 0.0, 1.0))
				var thick := lerpf(1.1, 0.5, clampf(t, 0.0, 1.0)) + 0.25 * Kit.noise(c.seed_v + 8 + e, z, float(y) * S, 1.6)
				var seam := Kit.block(c.seed_v + 60 + e, z + t * 1.5, float(y) * S, 1.5)
				var r := "deep" if seam.z > 0.97 else ("rime" if seam.z > 0.6 else "ice")
				var i0 := c.cx + int(roundf(float(e) * inner * 8.0))
				var i1 := c.cx + int(roundf(float(e) * (inner + thick) * 8.0))
				c.fill_id(c.shade(r, int(seam.x * 10.0), int(seam.y * 10.0)), i0, y, k, i1, y, k)
	for k in range(c.vk(-3.3), c.vk(-1.2)):                                     # the wall at its end
		for y in range(1, c.vy(tall * 0.8)):
			var t := float(y - c.gy) * S / tall
			var w := int(maxf(lerpf(1.75, -0.1, t * 1.12), 0.0) * 8.0)
			var b2 := Kit.block(c.seed_v + 70, float(k) * S * 0.6, float(y) * S, 1.2)
			c.fill_id(c.shade("ice", int(b2.x * 10.0), int(b2.y * 10.0)), c.cx - w, y, k, c.cx + w, y, k)
	for q in 5:                                                                 # what broke off lies outside
		var a := Vector3((2.9 + 0.7 * c.h(q, 31)) * (1.0 if q % 2 == 0 else -1.0), 0.0, -2.6 + 1.1 * float(q))
		shard(c, spec, a, a + Vector3(signf(a.x) * 0.4, 0.5 + 1.2 * c.h(q, 33), 0.3), 0.35 + 0.25 * c.h(q, 35), 5, 50 + q)
	return c.vk(-1.2)


static func _fall(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> int:
	var tall: float = p["tall"] - 0.6
	var s: float = p["side"]
	# The ledge: dark rock in blocks.
	Kit.heap(c, spec, Vector2(4.4, 4.4),
		func(x: float, z: float) -> float:
			var b := Kit.block(c.seed_v + 80, x, z, 1.1)
			var d := b.y + 1.3 + absf(b.x) * 0.22 - 0.5 * b.x * s * 0.3
			if d > 0.0 or b.y < -4.2 or absf(b.x) > 3.9:
				return Kit.NONE
			return tall * (0.72 + 0.28 * b.z) * (1.0 - pow(absf(b.x) / 4.6, 2.2)),
		func(_i: int, _k: int, _y: int) -> String: return "stone", "stone")
	# The water as it froze: pipes of ice side by side down its face, spreading at the foot, icicles between.
	for q in 21:
		var u := (float(q) - 10.0) / 10.0
		var i := c.cx + int(u * 19.0) + int(c.h(q, 41) * 2.0)
		var top := 0
		for k in range(c.vk(-2.8), c.vk(-0.6)):
			top = maxi(top, c.vol.get_column_top(i, k))
		var hh := maxi(top + 1 - c.gy, 10)
		var r0 := 2.2 + 2.2 * c.h(q, 43)
		var to := 0 if c.h(q, 45) < 0.72 or absf(u) < 0.4 else int(float(hh) * (0.35 + 0.3 * c.h(q, 47)))       # some never reached the ground
		var k0 := c.vk(-0.95 - absf(u) * 0.35) + int(c.h(q, 49) * 3.0)
		for y in range(c.gy + to - (4 if to == 0 else 0), c.gy + hh + 1):
			var t := float(y - c.gy - to) / float(maxi(hh - to, 1))
			var r := r0 * (1.25 - 0.45 * t if to == 0 else 0.25 + 0.85 * t)
			var z := k0 - int(4.0 * t * t)
			var id_v := c.shade("rime" if c.h(q, (y + q * 7) / 13, 3) > 0.6 else "ice", q, (y + q * 7) / 13)
			Kit.disc(c, id_v, i, z, maxf(r, 0.6), y, y)
		c.fill("rime", i - 2, c.gy + hh, k0 - 12, i + 2, c.gy + hh + 1, k0 - 3)     # over the lip
	return c.vk(-0.55)


static func _hall(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> int:
	var tall: float = p["tall"]
	var s: float = p["side"]
	for n in 3 + int(p["big"]):                                                    # the wall at its head, shard by shard
		var x := (float(n) - float(2 + int(p["big"])) * 0.5) * 0.85
		shard(c, spec, Vector3(x, 0.0, -1.5), Vector3(x * 1.15, tall * (1.0 - 0.13 * absf(x) - 0.12 * c.h(n, 5)), -1.8), 0.85, 6, 80 + n)
	shard(c, spec, Vector3(0.0, 0.0, -1.2), Vector3(0.0, tall * 0.85, -1.5), 1.3, 7, 88)
	for e: int in [-1, 1]:
		for n in 2 + int(int(p["big"]) > 0):
			var z := 0.1 + 1.25 * float(n)
			var down := float(e) == s and n == 1                                      # one has fallen across the snow outside
			shard(c, spec, Vector3(float(e) * 1.95, 0.0, z), Vector3(float(e) * (1.95 if not down else 2.2), (tall * 0.62 if not down else 0.8), z), 0.36, 6, 90 + n * 2 + maxi(e, 0))
			if not down:
				c.fill("rime", c.vi(float(e) * 1.95) - 3, c.vy(tall * 0.6), c.vk(z) - 3, c.vi(float(e) * 1.95) + 3, c.vy(tall * 0.6) + 1, c.vk(z) + 3)
	return c.vk(-0.25)


static func _berg(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> int:
	var tall: float = 2.9 + 0.75 * float(p["big"])
	var wide := 2.0 + 0.45 * float(p["big"])
	var s: float = p["side"]
	for k in range(c.vk(-4.2), c.vk(1.0)):
		for i in range(c.vi(-3.8), c.vi(3.8) + 1):
			var x := float(i - c.cx) * S
			var z := float(k - c.cz) * S
			var b := Kit.block(c.seed_v + 33, x, z, 1.3)
			var d := Vector2((x * 0.6 + b.x * 0.4 - s * 0.35) / wide, (z * 0.6 + b.y * 0.4 + 1.5) / 1.75).length()
			if d > 1.0:
				continue
			var t := tall * pow(1.0 - d * d, 0.4) * (0.86 + 0.22 * b.z)
			var y := c.gy - 4
			while y < c.vy(t):                                                       # old ice lies in beds, blue below and pale above
				var u := float(y - c.gy) / float(c.vy(tall) - c.gy)
				var r := "deep" if u < 0.12 and b.z > 0.5 else ("rime" if u + 0.25 * b.z > 0.85 else "ice")
				c.fill_id(c.shade(r, int(b.x * 9.0), y / 7), i, y, k, i, mini(y + 6, c.vy(t) - 1), k)
				y += 7
	return c.vk(-0.15)


## The one thing by which people know this one from the next. Returns the room it takes.
static func _own(c: PoiCanvas, spec: Dictionary, held: Array) -> Vector3:
	var o := Vector2.ZERO
	for t in 40:
		o = Vector2(Kit.u(spec, 300 + t) * 2.0 - 1.0, Kit.u(spec, 340 + t) * 2.0 - 1.0) * 4.6
		var free := Kit.off_lanes(o, Kit.lanes(c, "ice_shrine")) > 1.6
		for h: Vector3 in held:
			free = free and Vector2(h.x, h.y).distance_to(o) > h.z + 0.9
		if free:
			break
		if t == 39:
			return Vector3(o.x, o.y, 0.1)
	var i := c.vi(o.x)
	var k := c.vk(o.y)
	var y := c.gy
	match int(Kit.u(spec, 16) * 8.0):
		0:                                                                          # a wolf the same frost took, one paw lifted
			c.fill("ice", i - 8, y - 2, k - 4, i + 8, y + 1, k + 4)
			c.fill("deep", i - 7, y + 2, k - 3, i + 7, y + 9, k - 2)
			for x: int in [-5, -3, 3]:
				c.fill("ash", i + x, y + 2, k, i + x, y + 4, k)
			c.fill("ash", i - 6, y + 5, k - 1, i + 4, y + 7, k + 1)
			c.fill("ash", i + 4, y + 7, k - 1, i + 7, y + 9, k + 1)
			c.fill("ash", i + 8, y + 7, k, i + 9, y + 8, k)
			c.fill("char", i + 5, y + 10, k - 1, i + 5, y + 10, k - 1)
			c.fill("char", i + 5, y + 10, k + 1, i + 5, y + 10, k + 1)
			c.fill("ash", i - 9, y + 4, k, i - 7, y + 6, k)
			c.fill("rime", i - 8, y + 2, k + 2, i + 8, y + 3, k + 3)
		1:                                                                          # a hand reaching up out of another shard: nobody knows whose
			shard(c, spec, Vector3(o.x, 0.0, o.y), Vector3(o.x + 0.2, 1.2, o.y), 0.6, 6, 60)
			var t := c.vol.get_column_top(i, k)
			c.fill("cloth", i - 1, t, k - 1, i + 1, t + 2, k + 1)
			c.fill("face", i - 1, t + 3, k, i + 1, t + 5, k)
			for q in 3:
				c.fill("face", i - 1 + q, t + 6, k, i - 1 + q, t + 7 + q % 2, k)
		2:                                                                          # the prow of a ship, and no sea for three days' walk
			for t in 22:
				var w := 5 - t / 5
				c.fill("timber" if t % 4 == 0 else "plank", i - w, y - 1 + t, k - 6 + t / 3, i + w, y - 1 + t, k + 2 + t / 3)
			c.fill("timber", i - 1, y + 20, k + 2, i + 1, y + 28, k + 6)
			c.fill("gleam", i - 1, y + 27, k + 7, i + 1, y + 28, k + 9)
		3:                                                                          # a sledge, its load still roped
			for e: int in [-4, 4]:
				c.fill("timber", i + e, y - 1, k - 9, i + e, y, k + 9)
				c.fill("timber", i + e, y + 1, k + 9, i + e, y + 4, k + 9)
			c.fill("plank", i - 4, y + 2, k - 8, i + 4, y + 2, k + 6)
			for e: int in [-7, 0, 5]:
				c.fill("timber", i - 4, y + 1, k + e, i + 4, y + 1, k + e)
			c.blob("hide", Vector3(i, y + 5, k - 2), Vector3(4.2, 3.4, 5.5), 0.1)
			c.fill("rope", i - 4, y + 3, k - 4, i + 4, y + 8, k - 4)
		4:                                                                          # a bell in a frame, its tongue frozen to its lip
			for e: int in [-7, 7]:
				c.fill("timber", i + e, y - 3, k, i + e, y + 19, k + 1)
			c.fill("timber", i - 8, y + 19, k, i + 8, y + 20, k + 1)
			c.cone("gleam", i, k, y + 9, 8, 4.6, 2.2)
			c.fill("metal", i, y + 17, k, i, y + 18, k)
			for q in 7:
				c.fill("rime", i - 3 + q, y + 8 - int(4.0 * c.h(q, 9)), k + 3 - absi(q - 3), i - 3 + q, y + 9, k + 3 - absi(q - 3))
		5:                                                                          # a dozen staves, for a dozen who did not go down again
			for q in 11:
				var x := i - 10 + q * 2
				var kk := k + int(c.h(q, 11) * 5.0) - 2
				c.fill("timber", x, y - 3, kk, x, y + 9 + int(6.0 * c.h(q, 13)), kk)
				if q % 3 == 0:
					c.fill("cloth", x, y + 6, kk + 1, x, y + 9, kk + 1)
		6:                                                                          # a blade frozen to its hilt; the marks of all who pulled
			c.cone("ice", i, k, y - 1, 6, 6.5, 3.0)
			Kit.blade(c, i, y + 6, k)
			for q in 5:
				c.fill("hide", i - 4 + q * 2, y, k + 7, i - 4 + q * 2, y, k + 8)
		_:                                                                          # geese that were flying over when it happened
			shard(c, spec, Vector3(o.x, 0.0, o.y), Vector3(o.x - 0.3, 2.9, o.y), 0.55, 5, 61)
			for q in 3:
				var yy := y + 9 + q * 5
				var kk := k + 4
				c.fill("ice", i - 1 + q, yy, k, i - 1 + q, yy, kk)
				c.fill("bone", i - 3 + q, yy, kk, i + 1 + q, yy + 1, kk + 1)
				c.fill("bone", i - 6 + q, yy + 1, kk, i + 4 + q, yy + 1, kk)
				c.fill("char", i + 2 + q, yy + 1, kk + 1, i + 3 + q, yy + 1, kk + 1)
	return Vector3(o.x, o.y, 1.2)


## She stands in the ice: a window of clear ice, blue-dark behind her, a gold ring at her head, the frost risen to her knees.
static func _she(c: PoiCanvas, spec: Dictionary, front: int) -> void:
	var y := c.gy + 5
	var hv := 17
	for t in range(-3, hv + 6):
		var w := 7 if t < hv - 2 else 7 - (t - hv + 2)
		if t < 0:
			w = 6 - t
		if w < 0:
			break
		c.clear(c.cx - w, y + t, front - 3, c.cx + w, y + t, front + 6)
		c.fill("deep", c.cx - w, y + t, front - 8, c.cx + w, y + t, front - 4)
		if t >= 0:                                                                # the rim of the window
			for s: int in [-1, 1]:
				c.fill("rime", c.cx + s * (w + 1), y + t, front - 4, c.cx + s * (w + 2), y + t, front)
	c.fill("rime", c.cx - 1, y + hv + 5, front - 4, c.cx + 1, y + hv + 7, front)
	c.fill("ice", c.cx - 9, c.gy, front - 6, c.cx + 9, y - 1, front)
	for dy in range(-5, 6):                                                          # the ring
		for dx in range(-5, 6):
			var d := dx * dx + dy * dy
			if d <= 27 and d >= 15:
				c.fill("gleam", c.cx + dx, y + 15 + dy, front - 4, c.cx + dx, y + 15 + dy, front - 4)
	Kit.saint(c, c.cx, front - 2, y, hv, "canvas", "face", "cloth")
	for i in range(-6, 7):                                                            # frost to her knees, and hanging before her
		var up := int(1.0 + 4.0 * pow(absf(float(i)) / 6.0, 1.5) + 2.0 * c.h(i, 51))
		c.fill("rime" if i % 2 == 0 else "ice", c.cx + i, y, front - 1, c.cx + i, y + up - 1, front)
		if absi(i) > 2:
			var hang := int(2.0 + 5.0 * c.h(i, 53))
			var top := y + hv + 2 - maxi(absi(i) - 3, 0)
			c.fill("rime", c.cx + i, top - hang, front, c.cx + i, top, front)
	c.lamp_light("glow", Vector3(0.0, 2.2, float(front - c.cz) * S + 0.7), 0.9, 5.5)


## Stubs and candles on the ledge at her feet and on the floor before it.
static func _candles(c: PoiCanvas, spec: Dictionary, k: int, kept: bool) -> void:
	var gave := PoiBody.did(spec, "offer")
	var tended := PoiBody.marked(spec, "tended")
	c.fill("ice", c.cx - 9, c.gy, k - 1, c.cx + 9, c.gy + 2, k + 1)
	for q in 13:
		var i := c.cx - 8 + q + int(q > 6) * 3
		if c.h(q, 61) < 0.25 and not gave:
			continue
		var kk := k - 1 + int(c.h(q, 63) * 3.0)
		var hh := 1 + int(c.h(q, 65) * 2.6)
		Kit.candle(c, i, kk, c.gy + 3, hh, kept and (tended or gave or q % 4 == 0))
	if gave:
		for q in 3:
			Kit.candle(c, c.cx - 1 + q, k, c.gy + 3, 4 + (1 if q == 1 else 0), true)
		c.fill("melt", c.cx - 3, c.gy + 2, k + 1, c.cx + 3, c.gy + 2, k + 1)
	if kept:
		c.lamp_light("lamp", Vector3(0.0, 1.1, float(k - c.cz) * S + 0.4), 1.5 if gave or tended else 0.8, 5.0)
	c.fill("small", c.cx + 6, c.gy + 3, k + 1, c.cx + 7, c.gy + 3, k + 1)


## Two pairs of hollows knees have melted, one pair older and deeper.
static func _hollows(c: PoiCanvas, spec: Dictionary) -> void:
	var wet := PoiBody.did(spec, "pray") or bool(PoiSky.sky(spec)["thaw"])                # in a thaw meltwater stands in them by itself
	for q in 2:
		var i := c.cx + (-3 if q == 0 else 6)
		var k := c.vk(1.7 if q == 0 else 2.2)
		for s: int in [-2, 2]:
			c.clear(i + s - 1, c.gy, k - 1, i + s + 1, c.gy, k + 2)
			c.fill("melt" if wet and q == 0 else "ice", i + s - 1, c.gy - 1, k - 1, i + s + 1, c.gy - 1, k + 2)
			if wet and q == 0:
				c.fill("melt", i + s - 1, c.gy, k - 1, i + s + 1, c.gy, k + 2)


## Two poles by the way in, and a line of small cloths from each to the ice.
static func _flags(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> void:
	for s: int in [-1, 1]:
		if Kit.u(spec, 75 + s) < 0.35:
			continue
		var i := c.vi(float(s) * (2.5 + 0.5 * Kit.u(spec, 71 + s)))
		var k := c.vk(2.7)
		var top := c.gy + 22 + int(4.0 * Kit.u(spec, 73 + s))
		c.fill("timber", i, mini(Kit.land(c, spec, i, k), c.gy) - 4, k, i, top, k)
		c.fill("cloth", i, top - 4, k + 1, i, top - 1, k + 4)
		var to := Vector3(i + s * 2, c.gy + 15, c.vk(-1.0 if p["form"] != "cleft" else 0.9))
		if p["form"] == "cleft":
			to.x = float(c.cx + s * 10)
			to.y = float(c.gy + 18)
		else:                                                                         # to a stake of its own
			c.fill("timber", int(to.x), mini(Kit.land(c, spec, int(to.x), int(to.z)), c.gy) - 4, int(to.z), int(to.x), int(to.y) + 1, int(to.z))
		Kit.knots(c, Vector3(i, top - 1, k), to, ["cloth", "canvas", "accent", "web"], 7)
