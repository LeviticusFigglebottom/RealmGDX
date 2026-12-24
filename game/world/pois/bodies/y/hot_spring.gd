extends RefCounted
## The hot spring: a green pool on the pale crust its own water has laid down, stained with iron where it runs over, under a standing
## column of steam. One wades in: the water is a part without walls, its floor falls a voxel at a time.
##   plan    terraces: two or three pools one over the other, the water stepping down between them, the vent's own cone behind
##           cauldron: one deep pool in a horseshoe of broken rock, the spring coming out of a cleft in it
##           bath: a pool somebody dressed with cut stone, a boarded deck with a rail and a lean-to beside it
##           each with its size, its side and its edge from the seed
##   card    bathe: wet footmarks from the pool to the rail and a wet towel on it
##   parts   the water of each pool, the bubbles over the spring, three breaths of steam

const Kit := preload("res://world/pois/bodies/y/water_kit.gd")
const S := PoiCanvas.S
const LIP := 0.125


static func plan(spec: Dictionary) -> Dictionary:
	var u := func(n: int) -> float: return Kit.u(spec, n)
	var form := String(["terraces", "cauldron", "bath"][int(float(u.call(122)) * 2.999)])
	var side := 1.0 if float(u.call(2)) < 0.5 else -1.0
	var pools: Array = []                      # {at, r: Vector2, h: water over the floor, deep}
	match form:
		"terraces":
			var h := 1.375
			pools = [{"at": Vector2(-side * 0.9, -2.3), "r": Vector2(2.4 + float(u.call(4)) * 0.6, 1.8), "h": h, "deep": 0.75},
				{"at": Vector2(side * (1.5 + float(u.call(5)) * 0.8), 1.2), "r": Vector2(2.2, 1.6), "h": h - 0.625, "deep": 0.5},
				{"at": Vector2(-side * (2.5 + float(u.call(6)) * 0.6), 2.0), "r": Vector2(1.7, 1.3), "h": 0.375, "deep": 0.25}]
			if float(u.call(7)) < 0.4:
				pools.pop_back()
		"cauldron":
			pools = [{"at": Vector2(0.0, -0.4), "r": Vector2(2.6 + float(u.call(4)) * 0.6, 2.3 + float(u.call(5)) * 0.4), "h": 0.75, "deep": 0.75}]
		"bath":
			pools = [{"at": Vector2(-side * 1.2, -0.5), "r": Vector2(2.4 + float(u.call(4)) * 0.5, 2.1), "h": 0.625, "deep": 0.625, "cut": 8 if float(u.call(5)) < 0.5 else 4}]
	# Where one goes in, from the front: over the lip of the first pool one comes to.
	var q0: Dictionary = pools[1 if form == "terraces" else 0]
	return {"form": form, "side": side, "pools": pools, "door": (q0["at"] as Vector2) + Vector2(0.0, (q0["r"] as Vector2).y + 0.3)}


## How far (x, z) lies outside a pool's edge, in metres (inside: less than 0).
static func off(spec: Dictionary, p: Dictionary, x: float, z: float) -> float:
	var at: Vector2 = p["at"]
	var r: Vector2 = p["r"]
	var d := Vector2(x, z) - at
	if p.has("cut"):
		var a := absf(d.x) - r.x
		var b := absf(d.y) - r.y
		return maxf(maxf(a, b), (absf(d.x) + absf(d.y) - (r.x + r.y) * 0.78) * 0.75 if int(p["cut"]) == 8 else -9.0)
	var n := Kit.noise(int(spec["seed"]), x + at.x * 3.0, z, 1.3) - 0.5
	return (Vector2(d.x / r.x, d.y / r.y).length() - 1.0) * minf(r.x, r.y) + n * 0.75


static func bed_of(p: Dictionary, e: float) -> float:
	return float(p["h"]) - minf(0.125 * (1.0 + floorf(-e / 0.2)), float(p["deep"]))


## The height of the ground at (x, z), metres over the floor, and the role of its top: [height, role].
static func ground(spec: Dictionary, p: Dictionary, x: float, z: float) -> Array:
	var best := Kit.NONE
	var role := "sinter"
	var sd := int(spec["seed"])
	# The way feet have worn to it: there a step is one voxel, elsewhere the crust falls by two.
	var door: Vector2 = p["door"]
	var way := Geometry2D.get_closest_point_to_segment(Vector2(x, z), door + Vector2(0.0, -0.8), Vector2(0.0, 6.6)).distance_to(Vector2(x, z)) < 0.75 + 0.3 * Kit.noise(sd + 13, x, z, 0.7)
	for q: Dictionary in p["pools"]:
		var e := off(spec, q, x, z)
		var h := float(q["h"])
		var t := Kit.NONE
		var r := "sinter"
		if e < 0.0:
			if best < h:                                                # a lower pool under a higher one's slope is the slope
				t = maxf(bed_of(q, e), 0.0)
				r = "bed"
				if t > best:
					best = t
					role = r
			continue
		if q.has("cut"):
			t = h + LIP if e < 0.3 else (h if e < 0.55 else (h - 0.125 if e < 0.9 else Kit.NONE))
			r = "kerb"
			if e >= 0.9:
				var s0 := (e - 0.9) / 0.5 + Kit.noise(sd + 5, x, z, 0.9) * 0.9
				t = h - 0.25 - 0.125 * floorf(s0)
				r = "sinter" if s0 < 2.4 else "path"
		else:
			# The crust steps down in scalloped treads, each with a raised lip and a film of water behind it.
			var s := maxf(e - 0.4, 0.0) / (0.33 + 0.16 * Kit.noise(sd + 9, x, z, 3.0)) + (Kit.noise(sd + 3, x, z, 0.8) - 0.4) * 1.1
			if way:
				s = floorf(maxf(e - 0.4, 0.0) / 0.2) * 0.5
			var n := maxf(floorf(s) if not way else s, 0.0)
			var f := s - n
			t = h + LIP - 0.25 * n
			if not way and e > 0.45 and f < 0.62 and t > 0.3 and Kit.noise(sd + 21, x, z, 1.7) > 0.45:
				t -= LIP
				r = "pool"
			elif Kit.noise(sd + 31, atan2(x - (q["at"] as Vector2).x, z - (q["at"] as Vector2).y) * 4.0, e * 0.25, 0.8) > 0.7:
				r = "iron"                                              # where it runs over
		if t > best and t > 0.02:
			best = t
			role = r
	if String(p["form"]) == "cauldron":
		var c := _crag(spec, p, x, z)
		if c > best:
			return [c, "stone" if c < 1.7 or Kit.noise(sd + 41, x, z, 0.8) < 0.52 else "moss"]
	return [best, role]


## The horseshoe of rock behind the cauldron, open to the front.
static func _crag(spec: Dictionary, p: Dictionary, x: float, z: float) -> float:
	var q: Dictionary = p["pools"][0]
	var b := Kit.block(int(spec["seed"]) + 77, x, z, 1.15)
	var e := off(spec, q, b.x, b.y)
	var a := atan2(b.x - (q["at"] as Vector2).x, -(b.y - (q["at"] as Vector2).y)) - float(p["side"]) * 0.45       # 0 at its back
	var way := absf(wrapf(a, -PI, PI)) / PI
	if e < 0.35 or e > 3.0 or way > 0.68:
		return Kit.NONE
	return (3.9 * (1.0 - pow(way / 0.72, 2.0)) + 0.5) * (1.0 - absf(e - 1.1) * 0.34) * (0.62 + 0.6 * b.z)


static func _roles(c: PoiCanvas) -> void:
	Kit.role(c, "sinter", "flowstone", "karst")
	Kit.role(c, "bed", "turquoise_shallows", "archipelago")
	Kit.role(c, "pool", "turquoise_shallows", "archipelago", false, VoxelPalette.Surface.GLASS)
	Kit.role(c, "green", "capteal", "fungal_forest", false, VoxelPalette.Surface.GLASS)
	Kit.role(c, "iron", "band_ochre", "badlands")


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	_roles(c)
	c.roles["kerb"] = c.roles["stone"]
	var p := plan(spec)
	var side := float(p["side"])
	var role_at := {}
	Kit.heap(c, spec, PoiBody.half_of("hot_spring"),
		func(x: float, z: float) -> float:
			var g := ground(spec, p, x, z)
			role_at["r"] = g[1]
			return g[0],
		func(_i: int, _k: int, _y: int) -> String: return role_at["r"], "sinter" if p["form"] != "cauldron" else "stone")
	var q0: Dictionary = p["pools"][0]
	var a0: Vector2 = q0["at"]
	match String(p["form"]):
		"terraces":
			_cone(c, spec, p)
			for n in 5:
				var an := PI * (0.15 + 0.7 * Kit.u(spec, 40 + n)) * (1.0 if n % 2 == 0 else -1.0) - PI * 0.5
				Kit.boulder(c, spec, a0.x + cos(an) * 4.4, clampf(a0.y - absf(sin(an)) * 2.6, -6.4, 6.0), 0.55 + 0.5 * Kit.u(spec, 50 + n), "stone")
		"cauldron":
			_cleft(c, spec, p)
			for n in 4:
				var s := -1.0 if n % 2 == 0 else 1.0
				Kit.boulder(c, spec, s * (3.7 + Kit.u(spec, 60 + n) * 1.2), 1.2 + float(n) * 0.6, 0.45 + 0.4 * Kit.u(spec, 64 + n), "stone")
		"bath":
			_bath(c, spec, p)
	# Where the bathers leave their things: a rail in front, to one side, and a wooden pail.
	var rx := side * (4.4 if p["form"] == "terraces" else -3.6)          # by the cauldron on the side its rock leaves open
	var cloths: Array = ["canvas", "cloth"]
	if PoiBody.did(spec, "bathe"):
		cloths = ["canvas", "web", "cloth"]
	if p["form"] != "bath":
		Kit.rail(c, spec, Vector2(rx - 0.9, 4.3), Vector2(rx + 0.9, 4.0 + 0.6 * Kit.u(spec, 70)), cloths)
		_pail(c, spec, rx - signf(rx) * 1.35, 4.5)
	# Into the water: over the lip in front of the first pool one comes to.
	var bx := (p["door"] as Vector2).x
	var bz := (p["door"] as Vector2).y
	c.hook("act:bathe", Vector3(bx, Kit.foot(c, spec, bx, bz), bz), PI)
	if PoiBody.did(spec, "bathe"):
		Kit.wet_feet(c, Vector2(bx, bz), Vector2(rx - signf(rx) * 0.6, 3.6) if p["form"] != "bath" else Vector2(a0.x + side * 3.0, 1.9))
	for n in 2:
		var w: Vector2 = a0 + Vector2((-0.9 if n == 0 else 0.9), -0.5 + 0.5 * float(n))
		c.hook("person:carter" if n == 0 else "person:carters_mate", Vector3(w.x, Kit.foot(c, spec, w.x, w.y), w.y), PI * (0.42 if n == 0 else -0.35))
	PoiBody.steps(c, spec, Vector2(0.0, 6.0), Vector2(0.0, 7.4), 1.4)
	for n in 9:                                                        # what grows in the warmth at its foot
		var an2 := TAU * Kit.u(spec, 80 + n)
		var at2 := Vector2(cos(an2) * 5.9, sin(an2) * 5.6)
		if absf(at2.x) > 1.6 or at2.y < 0.0:
			Kit.tuft(c, spec, at2.x, at2.y)
	Kit.snow(c, func(x: float, z: float) -> bool: return off(spec, q0, x, z) > 2.6 + 0.8 * Kit.noise(c.seed_v, x, z, 1.0) or c.vol.get_column_top(c.vi(x), c.vk(z)) > c.vy(2.4))


## The vent behind the upper pool: a cone of crust with a dark throat, a runnel down to the water.
static func _cone(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> void:
	var q: Dictionary = p["pools"][0]
	var at := vent(spec, p)
	var hv := c.vn(1.5 + 0.7 * Kit.u(spec, 9))
	var base := c.vy(float(q["h"]) - 0.5)
	c.cone("sinter", c.vi(at.x), c.vk(at.y), base, hv, 8.5, 3.6)
	c.cone("iron", c.vi(at.x), c.vk(at.y), base + hv - 4, 2, 4.8, 4.4)
	c.clear(c.vi(at.x) - 1, base + hv - 4, c.vk(at.y) - 1, c.vi(at.x) + 1, base + hv, c.vk(at.y) + 1)
	c.fill("dark", c.vi(at.x) - 1, base + hv - 5, c.vk(at.y) - 1, c.vi(at.x) + 1, base + hv - 5, c.vk(at.y) + 1)
	for t in range(0, hv - 2):                                         # the runnel
		var r := lerpf(8.5, 3.6, float(t) / float(hv - 1))
		c.fill("pool", c.vi(at.x) - 1, base + t, c.vk(at.y) + int(r) - 1, c.vi(at.x) + 1, base + t, c.vk(at.y) + int(r))


## Where the hottest water comes up: the steam stands over it.
static func vent(spec: Dictionary, p: Dictionary) -> Vector2:
	var q: Dictionary = p["pools"][0]
	var at: Vector2 = q["at"]
	match String(p["form"]):
		"terraces":
			return Vector2(at.x + float(p["side"]) * (0.4 + Kit.u(spec, 8)), at.y - (q["r"] as Vector2).y - 0.7)
		"cauldron":
			return at + Vector2(sin(float(p["side"]) * 0.45), -cos(0.45)) * ((q["r"] as Vector2).y - 0.5)
	return at + Vector2(0.4, -0.6)


## The cleft in the rock the spring runs from: dark, with the water and its rust down the face.
static func _cleft(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> void:
	var q: Dictionary = p["pools"][0]
	var at: Vector2 = q["at"]
	var dir := Vector2(sin(float(p["side"]) * 0.45), -cos(0.45))
	var sd := Vector2(-dir.y, dir.x)
	var mouth := 1.9
	for w in range(-7, 8):
		var e := 0.0
		var run := false
		while e < 5.5:
			var o := at + dir * e + sd * float(w) * S * 0.7
			var i := c.vi(o.x)
			var k := c.vk(o.y)
			var top := c.vol.get_column_top(i, k)
			if top >= c.vy(mouth) and not run:                          # the face: from here down to the water
				run = true
				var ww := absi(w)
				if ww <= 3:
					c.clear(i, c.vy(mouth) - 1, k, i, c.vy(mouth) + 5 - ww, k)
					c.fill("dark", c.vi(o.x + dir.x * 0.3), c.vy(mouth), c.vk(o.y + dir.y * 0.3), c.vi(o.x + dir.x * 0.3), c.vy(mouth) + 5 - ww, c.vk(o.y + dir.y * 0.3))
				for y in range(c.vy(0.6), c.vy(mouth) - 1):
					var r := "pool" if ww < 3 else ("iron" if c.h(w, y / 5) < 0.75 else "sinter")
					if ww < 6 or c.h(w, 9) < 0.5:
						c.fill(r, i, y, k, i, y, k)
			e += 0.0625


## The dressed bath: a deck of boards on posts along one side, a lean-to with a bench under it, the rail, three steps.
static func _bath(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> void:
	var q: Dictionary = p["pools"][0]
	var at: Vector2 = q["at"]
	var r: Vector2 = q["r"]
	var side := float(p["side"])
	var h := float(q["h"]) + LIP
	var x0 := at.x + side * (r.x + 0.3)
	var x1 := at.x + side * (r.x + 2.9)
	var y := c.vy(h)
	var k0 := c.vk(at.y - r.y - 0.4)
	var k1 := c.vk(at.y + r.y + 0.3)
	var ia := mini(c.vi(x0), c.vi(x1))
	var ib := maxi(c.vi(x0), c.vi(x1))
	c.clear(ia, y, k0, ib, y + 24, k1)
	var k := k0
	while k <= k1:                                                      # boards, each its own length
		c.fill("plank", ia, y - 1, k, ib + int(c.h(k, 3) * 2.0), y - 1, mini(k + 2, k1))
		k += 3
	for e: int in [k0 + 1, (k0 + k1) / 2, k1 - 1]:
		for i: int in [ia, ib]:
			c.fill("timber", i, mini(Kit.land(c, spec, i, e), c.gy) - 4, e, i + 1, y - 2, e + 1)
	c.fill("timber", ia, y - 2, k1 - 1, ib, y - 2, k1)
	# The lean-to at its back.
	var w0 := k0
	var w1 := k0 + 12
	var hi := y + 18
	for i: int in [ia, ib - 1]:
		c.fill("timber", i, y, w0, i + 1, hi, w0 + 1)
		c.fill("timber", i, y, w1, i + 1, hi - 4, w1 + 1)
	c.bands("plank", ia + 2, y, w0, ib - 2, hi - 2, w0, 2)
	c.fill("plank", ia + 2, y + 3, w0 + 1, ib - 2, y + 3, w0 + 4)      # its bench
	for i: int in [ia + 3, ib - 3]:
		c.fill("timber", i, y, w0 + 3, i, y + 2, w0 + 3)
	for t in range(-2, w1 - w0 + 5):
		var ry := hi + 1 - int(float(t) * 0.36)
		for i in range(ia - 2, ib + 3, 4):
			c.fill("roof", i, ry, w0 + t, mini(i + 3, ib + 2), ry + 1, w0 + t)
	c.fill("cloth", ia + 5, y + 4, w0 + 2, ia + 8, y + 5, w0 + 4)      # folded clothes on it
	c.fill("hide", ia + 11, y, w0 + 5, ia + 12, y + 2, w0 + 6)          # a pair of boots under it
	c.fill("hide", ia + 14, y, w0 + 5, ia + 15, y + 2, w0 + 6)
	c.fill("lamp", ia + 2, hi - 8, w1, ia + 3, hi - 7, w1)
	c.light(c.at_m(ia + 3, hi - 8, w1 + 2), Color("#ffb868"), 1.2, 6.0)
	# The rail at its front, steps up to it and to the kerb.
	var cloths: Array = ["canvas"] if not PoiBody.did(spec, "bathe") else ["canvas", "web"]
	Kit.rail(c, spec, Vector2(at.x + side * (r.x + 1.0), at.y + r.y - 0.1), Vector2(at.x + side * (r.x + 2.6), at.y + r.y - 0.1), cloths, 1.0)
	var cx := c.vi(at.x)
	var kk := c.vk(at.y + r.y)
	for s in 6:                                                         # broad worn steps, a voxel each
		if y - 2 - s >= c.gy:
			c.courses("stone", cx - 8, c.gy, kk + 3 + s * 2, cx + 8, y - 2 - s, kk + 4 + s * 2)
	_pail(c, spec, at.x + side * (r.x + 0.7), at.y + 0.4)
	# Four short pillars at its corners, one broken: older hands than the carters'.
	for n in 4:
		var px := c.vi(at.x + (r.x + 0.2) * (1.0 if n % 2 == 0 else -1.0))
		var pz := c.vk(at.y + (r.y + 0.2) * (1.0 if n < 2 else -1.0))
		if signf(float(px - c.cx) * S - at.x) == side:
			continue
		var ph := 13 if n != 3 or side > 0.0 else 6
		c.courses("stone", px - 2, y - 2, pz - 2, px + 2, y + ph, pz + 2)
		if ph > 10:
			c.fill("stone", px - 3, y + ph + 1, pz - 3, px + 3, y + ph + 2, pz + 3)
			c.cone("stone", px, pz, y + ph + 3, 4, 2.6, 1.0)


static func _pail(c: PoiCanvas, spec: Dictionary, x: float, z: float) -> void:
	var y := c.vy(Kit.foot(c, spec, x, z))
	c.disc("plank", c.vi(x), c.vk(z), 2.2, y, y + 3, 4)
	c.disc("pool", c.vi(x), c.vk(z), 1.2, y + 3, y + 3, 1)
	c.disc("iron", c.vi(x), c.vk(z), 2.2, y + 1, y + 1, 1)


# ------------------------------------------------------------------ what moves

static func parts(spec: Dictionary) -> Array:
	var p := plan(spec)
	var out: Array = []
	for n in (p["pools"] as Array).size():
		var q: Dictionary = p["pools"][n]
		var at: Vector2 = q["at"]
		var r: Vector2 = q["r"]
		out.append({"id": "water%d" % n, "at": Vector3(at.x, float(q["h"]) - 0.14, at.y), "axis": Vector3.UP, "half": Vector3(r.x + 1.0, 0.5, r.y + 1.0),
			"motion": "bob", "rate": 1.1 + 0.2 * float(n), "amp": 0.012})
	var v := vent(spec, p)
	var q0: Dictionary = p["pools"][0]
	var a0: Vector2 = q0["at"]
	var h := float(q0["h"])
	if p["form"] != "terraces":
		out.append({"id": "bubbles", "at": Vector3(v.x, h - 0.1, v.y), "axis": Vector3.UP, "half": Vector3(0.9, 0.5, 0.9), "motion": "bob", "rate": 5.0, "amp": 0.05})
	var top := h + (1.4 if p["form"] == "terraces" else 0.15)
	out.append({"id": "steam0", "at": Vector3(v.x, top, v.y), "axis": Vector3.UP, "half": Vector3(2.4, 7.0, 2.4), "motion": "turn", "rate": 0.22})
	out.append({"id": "steam1", "at": Vector3(a0.x - 0.8, h + 0.1, a0.y + 0.4), "axis": Vector3.UP, "half": Vector3(1.6, 3.0, 1.6), "motion": "turn", "rate": -0.3})
	out.append({"id": "steam2", "at": Vector3(a0.x + 1.0, h + 0.1, a0.y - 0.2), "axis": Vector3.UP, "half": Vector3(1.6, 3.4, 1.6), "motion": "turn", "rate": 0.26})
	return out


static func draw_part(id: String, c: PoiCanvas, spec: Dictionary) -> void:
	_roles(c)
	if id.begins_with("water"):
		var q: Dictionary = plan(spec)["pools"][int(id.trim_prefix("water"))]
		var at: Vector2 = q["at"]
		for k in range(2, c.sz - 2):
			for i in range(2, c.sx - 2):
				var x := at.x + float(i - c.cx) * S
				var z := at.y + float(k - c.cz) * S
				var e := off(spec, q, x, z)
				if e < 0.06:
					var r := "green" if e < -0.75 + 0.5 * Kit.noise(c.seed_v, x, z, 0.8) else "bed"
					c.fill_id(c.shade(r, int(e * 5.0), i / 9, k / 9), i, c.gy, k, i, c.gy, k)
		return
	if id == "bubbles":
		for q2 in 16:
			var a := c.r01() * TAU
			var d := c.r01() * 5.5
			var i2 := c.cx + int(cos(a) * d)
			var k2 := c.cz + int(sin(a) * d)
			c.fill("snow" if q2 % 3 == 0 else "pool", i2, c.gy, k2, i2 + q2 % 2, c.gy, k2)
		return
	if id == "steam0":
		Kit.vapour(c, 6.6, 0.4, 1.7, 0.85)
	else:
		Kit.vapour(c, 2.6, 0.7, 1.2, 0.5)
