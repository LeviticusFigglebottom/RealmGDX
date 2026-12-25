extends RefCounted
## The hot spring: a green pool on the pale crust its own water has laid down, stained where it runs over, steam standing on it. One wades
## in: the water is a part without walls, its floor falls a voxel at a time.
##   plan    terraces: two or three pools one over the other, going down any way, the vent's own cone behind the uppermost
##           cauldron: one deep pool in a horseshoe of broken rock, the spring coming out of a cleft in it
##           bath: a pool somebody dressed with cut stone, a boarded deck with a rail and a lean-to beside it
##           pots: a litter of small rims, each with its own water, one of them wide enough to sit in
##           spout: a cone taller than a man that throws water, the pool lying before it
##           in three sizes, anywhere on its plot, turned; the rail, the carters' cart and what the land has standing where there is room;
##           and one thing of its own: a giant's head breathing steam, seven pairs of boots, a tub with somebody still in it ...
##   card    bathe: wet footmarks from the pool to the rail and a wet towel on it
##   parts   the water of each pool, the bubbles over the spring, the spout's water going up

const Kit := preload("res://world/pois/bodies/y/water_kit.gd")
const S := PoiCanvas.S
const LIP := 0.125


static func plan(spec: Dictionary) -> Dictionary:
	var u := func(n: int) -> float: return Kit.u(spec, n)
	var form := String(["terraces", "cauldron", "bath", "pots", "spout"][mini(int(float(u.call(143)) * 5.0), 4)])
	var side := 1.0 if float(u.call(2)) < 0.5 else -1.0
	var big := clampi(int(float(u.call(3)) * 3.0) + Kit.wealth(spec) - 1, 0, 2)
	var k := 0.85 + 0.17 * float(big)
	var turn := (float(u.call(10)) * 2.0 - 1.0) * 0.9                                 # which way it lies
	var off_m := Vector2(float(u.call(11)) * 2.0 - 1.0, float(u.call(12)) * 2.0 - 1.0)      # where on its plot
	var pools: Array = []                      # {at, r: Vector2, h: water over the floor, deep}
	var into := 0                              # the one he comes to
	match form:
		"terraces":
			var h := 1.125 + 0.25 * float(big)
			var d := Vector2(sin(turn), cos(turn))
			var o := off_m * Vector2(1.6, 0.7) + Vector2(0.0, -0.3)
			pools = [{"at": o - d * 2.3 * k, "r": Vector2(2.2 + float(u.call(4)) * 0.7, 1.7) * k, "h": h, "deep": 0.75},
				{"at": o + d * (1.5 + h * 0.5) + Vector2(side * 0.9, 0.0), "r": Vector2(1.9 + 0.6 * float(u.call(5)), 1.5), "h": h - 0.625, "deep": 0.5},
				{"at": o + d * 1.7 + Vector2(-side * (2.6 + float(u.call(6)) * 0.8), 0.2), "r": Vector2(1.5, 1.2), "h": 0.375, "deep": 0.25}]
			if float(u.call(7)) < 0.4:
				pools.pop_back()
			into = 1
		"cauldron":
			pools = [{"at": off_m * Vector2(2.3, 1.3) + Vector2(0.0, 0.2), "r": Vector2(2.3 + float(u.call(4)) * 0.7, 2.0 + float(u.call(5)) * 0.6) * k, "h": 0.75, "deep": 0.75}]
		"bath":
			pools = [{"at": Vector2(-side * 1.4 + off_m.x * 1.6, off_m.y * 1.9 - 0.4), "r": Vector2(2.0 + float(u.call(4)) * 1.0, 1.7 + 0.7 * float(u.call(9))) * k, "h": 0.625, "deep": 0.625, "cut": 8 if float(u.call(5)) < 0.5 else 4}]
		"pots":
			pools = [{"at": off_m * Vector2(2.2, 1.6), "r": Vector2(1.7, 1.5) * k, "h": 0.625, "deep": 0.625}]
			for n in 4 + big:
				for t in 8:
					var a := TAU * float(u.call(20 + n * 9 + t))
					var r := 0.55 + 0.5 * float(u.call(60 + n))
					var o: Vector2 = pools[0]["at"] + Vector2(sin(a), cos(a)) * (3.4 + 2.2 * float(u.call(80 + n * 9 + t)))
					var free := absf(o.x) < 7.0 and absf(o.y) < 6.4 and Geometry2D.get_closest_point_to_segment(o, pools[0]["at"], Vector2(0.0, 8.0)).distance_to(o) > r + 1.7
					for q: Dictionary in pools:
						free = free and (q["at"] as Vector2).distance_to(o) > (q["r"] as Vector2).x + r + 0.6
					if free:
						pools.append({"at": o, "r": Vector2(r, r * 0.9), "h": 0.375 + 0.125 * floorf(5.0 * float(u.call(120 + n))), "deep": 0.25, "small": true})
						break
		"spout":
			pools = [{"at": off_m * Vector2(2.2, 0.8) + Vector2(0.0, 1.2), "r": Vector2(2.6 + 0.8 * float(u.call(4)), 1.7) * k, "h": 0.625, "deep": 0.625}]
	# Where one goes in: over the lip on the side he comes from.
	var q0: Dictionary = pools[into]
	var at: Vector2 = q0["at"]
	var rr: Vector2 = q0["r"]
	var to := (PoiBody.spot_of("hot_spring") - at).normalized()
	var door := at + to * (1.0 / Vector2(to.x / rr.x, to.y / rr.y).length() + 0.3)
	if form == "bath":
		door = at + Vector2(0.0, rr.y + 0.3)
	return {"form": form, "side": side, "pools": pools, "door": door, "turn": turn, "big": big, "tall": 2.0 + 0.6 * float(big)}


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
	var way := Geometry2D.get_closest_point_to_segment(Vector2(x, z), door + (door - PoiBody.spot_of("hot_spring")).normalized() * 0.8, PoiBody.spot_of("hot_spring")).distance_to(Vector2(x, z)) < 0.75 + 0.3 * Kit.noise(sd + 13, x, z, 0.7)
	for q: Dictionary in p["pools"]:
		if (q["at"] as Vector2).distance_to(Vector2(x, z)) > (q["r"] as Vector2).x + 3.6:
			continue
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
				r = "ochre"                                              # where it runs over
		if t <= 0.13 and not way and Kit.noise(sd + 51, x, z, 0.5) < 0.55:             # its thin rim frays out into the land
			continue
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
	var a := atan2(b.x - (q["at"] as Vector2).x, -(b.y - (q["at"] as Vector2).y)) - float(p["turn"])       # 0 at its back
	var way := absf(wrapf(a, -PI, PI)) / PI
	if e < 0.35 or e > 3.0 or way > 0.68:
		return Kit.NONE
	return ((2.9 + 0.8 * float(p["big"])) * (1.0 - pow(way / 0.72, 2.0)) + 0.5) * (1.0 - absf(e - 1.1) * 0.34) * (0.62 + 0.6 * b.z)


static func _roles(c: PoiCanvas) -> void:
	Kit.role(c, "sinter", "flowstone", "karst")
	Kit.metals(c)
	Kit.role(c, "bed", "turquoise_shallows", "archipelago")
	Kit.role(c, "pool", "turquoise_shallows", "archipelago", false, VoxelPalette.Surface.GLASS)
	Kit.role(c, "green", "capteal", "fungal_forest", false, VoxelPalette.Surface.GLASS)
	Kit.role(c, "ochre", "band_ochre", "badlands")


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
	var r0: Vector2 = q0["r"]
	var door: Vector2 = p["door"]
	c.hook("act:bathe", Vector3(door.x, Kit.foot(c, spec, door.x, door.y), door.y), atan2(a0.x - door.x, a0.y - door.y))
	for n in 2:
		var w := a0 + Vector2((-0.42 if n == 0 else 0.42) * r0.x, (-0.2 + 0.3 * float(n)) * r0.y)
		c.hook("person:carter" if n == 0 else "person:carters_mate", Vector3(w.x, Kit.foot(c, spec, w.x, w.y), w.y), PI * (0.42 if n == 0 else -0.35))
	var ways: Array = [[PoiBody.spot_of("hot_spring"), door], [PoiBody.spot_of("hot_spring"), Vector2(0.0, 9.5)]]
	var held: Array = []
	for q: Dictionary in p["pools"]:
		held.append(Vector3((q["at"] as Vector2).x, (q["at"] as Vector2).y, (q["r"] as Vector2).x + (0.5 + float(q["h"]) * 1.4)))
	var v := vent(spec, p)
	match String(p["form"]):
		"terraces":
			_cone(c, spec, p, 1.4 + 0.6 * Kit.u(spec, 9))
			held.append(Vector3(v.x, v.y, 1.3))
		"cauldron":
			_cleft(c, spec, p)
			held[0].z = r0.x + 3.2
		"bath":
			if Kit.u(spec, 17) < 0.5:
				_bath(c, spec, p)
				held.append(Vector3(a0.x + float(p["side"]) * (r0.x + 1.8), a0.y, 3.0))
			else:
				_columns(c, spec, p)
		"spout":
			_cone(c, spec, p, float(p["tall"]) + 0.6)
			held.append(Vector3(v.x, v.y, 2.0))
	c.hook("steam", Vector3(v.x, Kit.foot(c, spec, v.x, v.y) if p["form"] in ["terraces", "spout"] else float(q0["h"]), v.y))
	c.hook("steam:2", Vector3(a0.x - r0.x * 0.3, float(q0["h"]), a0.y + 0.3))
	if PoiSky.ice(spec):                                                                  # in frost it stands thick over the whole pool
		for e: Vector2 in [Vector2(0.45, -0.35), Vector2(-0.2, -0.5), Vector2(0.3, 0.4)]:
			c.hook("steam:%d" % (10 + int(e.x * 10.0)), Vector3(a0.x + r0.x * e.x, float(q0["h"]), a0.y + r0.y * e.y))
	for n in range(1, (p["pools"] as Array).size()):
		var q2: Dictionary = p["pools"][n]
		if n < 4:
			c.hook("steam:%d" % (n + 2), Vector3((q2["at"] as Vector2).x, float(q2["h"]), (q2["at"] as Vector2).y))
	# Where the bathers leave their things: a rail and a wooden pail, wherever there is room.
	var cloths: Array = ["canvas", "cloth"] if not PoiBody.did(spec, "bathe") else ["canvas", "web", "cloth"]
	var to := a0 + Vector2(float(p["side"]) * 3.0, 1.9)
	if p["form"] != "bath":
		var o := _room(spec, held, ways, 1.2, 0)
		var d := Vector2.from_angle(TAU * Kit.u(spec, 13)) * 0.9
		Kit.rail(c, spec, o - d, o + d, cloths)
		_pail(c, spec, o.x + d.y * 0.9, o.y - d.x * 0.9)
		held.append(Vector3(o.x, o.y, 1.2))
		to = o + (door - o).normalized() * 0.7
	if PoiBody.did(spec, "bathe"):
		Kit.wet_feet(c, door, to)
	_own(c, spec, _room(spec, held, ways, 1.2, 40), held)
	var stand := Kit.of_land(c)
	stand.append_array(["boulders", "crag", "wain", "wain"])
	Kit.about(c, spec, "hot_spring", stand, 2 + int(4.0 * Kit.u(spec, 14)), held)
	for n in 9:                                                        # what grows in the warmth at its foot
		var o2 := a0 + Vector2.from_angle(TAU * Kit.u(spec, 80 + n)) * (r0.x + 2.6 + 0.8 * Kit.u(spec, 90 + n))
		if absf(o2.x) < 8.6 and absf(o2.y) < 8.6 and c.vol.get_column_top(c.vi(o2.x), c.vk(o2.y)) < c.gy + 2:
			Kit.tuft(c, spec, o2.x, o2.y)
	Kit.tread(c, "hot_spring")


## A free place on the plot for a thing of radius `r`, clear of what is held and of the ways.
static func _room(spec: Dictionary, held: Array, ways: Array, r: float, salt: int) -> Vector2:
	var best := Vector2(7.6, -7.6)
	var most := -INF
	for t in 40:
		var o := Vector2(Kit.u(spec, 500 + salt + t) * 2.0 - 1.0, Kit.u(spec, 600 + salt + t) * 2.0 - 1.0) * (8.7 - r)
		var m := Kit.off_lanes(o, ways) - r - 0.6
		for h: Vector3 in held:
			m = minf(m, Vector2(h.x, h.y).distance_to(o) - h.z - r)
		if m > 0.0:
			return o
		if m > most:
			most = m
			best = o
	return best


## The one thing by which people know this spring from the next.
static func _own(c: PoiCanvas, spec: Dictionary, o: Vector2, held: Array) -> void:
	held.append(Vector3(o.x, o.y, 1.3))
	var i := c.vi(o.x)
	var k := c.vk(o.y)
	var y := c.vy(Kit.foot(c, spec, o.x, o.y))
	match int(Kit.u(spec, 16) * 7.0):
		0:                                                                          # a giant's head sunk to the lip in the crust, breathing
			c.blob("stone", Vector3(i, y + 3, k), Vector3(9.0, 11.0, 9.0), 0.12)
			for s: int in [-1, 1]:
				c.fill("dark", i + s * 4 - 1, y + 6, k + 6, i + s * 4 + 1, y + 7, k + 9)
				c.fill("stone2", i + s * 4 - 2, y + 8, k + 6, i + s * 4 + 2, y + 9, k + 9)
			c.fill("stone2", i - 1, y + 3, k + 7, i + 1, y + 8, k + 10)
			c.clear(i - 3, y, k + 6, i + 3, y + 1, k + 10)
			c.fill("dark", i - 3, y, k + 5, i + 3, y + 1, k + 5)
			c.hook("steam:9", Vector3(o.x, float(y - c.gy) * S + 0.2, o.y + 1.1))
		1:                                                                          # seven pairs of boots in a row, and nobody in the water
			for q in 7:
				for s in 2:
					c.fill("hide" if q % 3 > 0 else "rust", i - 13 + q * 4 + s * 2, y, k, i - 13 + q * 4 + s * 2, y, k + 3)
					c.fill("hide" if q % 3 > 0 else "rust", i - 13 + q * 4 + s * 2, y + 1, k, i - 13 + q * 4 + s * 2, y + 3, k + 1)
		2, 3:                                                                       # a tub, and somebody still in it, his hat on
			c.ring("plank", i, k, 7.0, 5.4, y - 1, y + 6)
			c.ring("ochre", i, k, 7.4, 6.2, y + 1, y + 1)
			c.ring("ochre", i, k, 7.4, 6.2, y + 5, y + 5)
			Kit.disc(c, c.shade("green", 2), i, k, 5.4, y - 1, y + 4)
			Kit.bones(c, i, y + 3, k - 1, "straw")
		4:                                                                          # eggs boiling in a net under three poles, over a pot of its own
			c.cone("sinter", i, k, y - 1, 4, 7.0, 4.5)
			Kit.disc(c, c.shade("bed", 3), i, k, 3.0, y + 2, y + 2)
			for q in 3:
				var a := TAU * float(q) / 3.0
				Kit.line(c, "timber", Vector3(i + cos(a) * 7.0, y - 1, k + sin(a) * 7.0), Vector3(i, y + 16, k))
			c.fill("rope", i, y + 7, k, i, y + 15, k)
			c.fill("egg", i - 1, y + 4, k - 1, i + 1, y + 6, k + 1)
			c.hook("steam:9", Vector3(o.x, float(y - c.gy) * S + 0.4, o.y))
		5:                                                                          # a knight's harness on its frame; the straps have rotted through
			c.fill("timber", i, y - 2, k, i, y + 13, k)
			c.fill("timber", i - 5, y + 10, k, i + 5, y + 10, k)
			c.fill("ash", i - 3, y + 5, k - 1, i + 3, y + 11, k + 2)
			c.fill("ash", i - 5, y + 9, k - 1, i + 5, y + 11, k + 1)
			c.fill("ash", i - 2, y + 13, k - 2, i + 2, y + 17, k + 2)
			c.fill("dark", i - 1, y + 15, k + 2, i + 1, y + 15, k + 2)
			c.fill("cloth", i, y + 18, k - 2, i, y + 20, k + 1)
			c.fill("rust", i - 7, y - 1, k + 1, i - 5, y + 7, k + 1)
		_:                                                                          # a toad of green stone, a flower in its mouth
			c.fill("stone2", i - 6, y - 1, k - 6, i + 6, y + 1, k + 6)
			c.blob("moss", Vector3(i, y + 6, k - 1), Vector3(6.5, 5.5, 6.5), 0.08)
			for s: int in [-1, 1]:
				c.fill("moss", i + s * 5, y + 2, k + 1, i + s * 6, y + 5, k + 6)
				c.fill("ochre", i + s * 3, y + 11, k + 2, i + s * 4, y + 12, k + 4)
			c.fill("dark", i - 4, y + 6, k + 5, i + 4, y + 6, k + 5)
			c.fill("accent", i, y + 6, k + 6, i + 1, y + 7, k + 7)


## The vent behind the upper pool: a cone of crust with a dark throat, a runnel down to the water.
static func _cone(c: PoiCanvas, spec: Dictionary, p: Dictionary, high: float) -> void:
	var q: Dictionary = p["pools"][0]
	var at := vent(spec, p)
	var hv := c.vn(high)
	var foot := 8.5 if p["form"] == "terraces" else 8.0 + high * 2.2
	var base := c.vy(float(q["h"]) - 0.5)
	c.cone("sinter", c.vi(at.x), c.vk(at.y), base, hv, foot, 3.6)
	c.cone("ochre", c.vi(at.x), c.vk(at.y), base + hv - 4, 2, 4.8, 4.4)
	c.clear(c.vi(at.x) - 1, base + hv - 4, c.vk(at.y) - 1, c.vi(at.x) + 1, base + hv, c.vk(at.y) + 1)
	c.fill("dark", c.vi(at.x) - 1, base + hv - 5, c.vk(at.y) - 1, c.vi(at.x) + 1, base + hv - 5, c.vk(at.y) + 1)
	for t in range(0, hv - 2):                                         # the runnel
		var r := lerpf(foot, 3.6, float(t) / float(hv - 1))
		c.fill("pool", c.vi(at.x) - 1, base + t, c.vk(at.y) + int(r) - 1, c.vi(at.x) + 1, base + t, c.vk(at.y) + int(r))


## Where the hottest water comes up: the steam stands over it.
static func vent(spec: Dictionary, p: Dictionary) -> Vector2:
	var q: Dictionary = p["pools"][0]
	var at: Vector2 = q["at"]
	match String(p["form"]):
		"terraces":
			return at - Vector2(sin(float(p["turn"])) * ((q["r"] as Vector2).x + 0.7), cos(float(p["turn"])) * ((q["r"] as Vector2).y + 0.7))
		"spout":
			return at + Vector2(float(p["side"]) * 0.6, -(q["r"] as Vector2).y - 1.2)
		"cauldron":
			return at + Vector2(sin(float(p["turn"])), -cos(float(p["turn"]))) * ((q["r"] as Vector2).y - 0.5)
	return at + Vector2(0.4, -0.6)


## The cleft in the rock the spring runs from: dark, with the water and its rust down the face.
static func _cleft(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> void:
	var q: Dictionary = p["pools"][0]
	var at: Vector2 = q["at"]
	var dir := Vector2(sin(float(p["turn"])), -cos(float(p["turn"])))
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
					var r := "pool" if ww < 3 else ("ochre" if c.h(w, y / 5) < 0.75 else "sinter")
					if ww < 6 or c.h(w, 9) < 0.5:
						c.fill(r, i, y, k, i, y, k)
			e += 0.0625


## The bath of an older people: columns all round it, some snapped off, a beam still lying on the two behind, a bowl of fire on a stand.
static func _columns(c: PoiCanvas, spec: Dictionary, p: Dictionary) -> void:
	var q: Dictionary = p["pools"][0]
	var at: Vector2 = q["at"]
	var r: Vector2 = q["r"]
	var y := c.vy(float(q["h"]) + LIP)
	var tall := 17 + 4 * int(p["big"])
	var worn := 0.25 + 0.5 * float(spec["wear"]) - 0.2 * float(Kit.wealth(spec) - 1)
	for n in 8:
		var o: Vector2 = [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-0.36, -1)][n]
		if n == 7 and r.x < 2.4:
			continue
		var i := c.vi(at.x + o.x * (r.x + 0.35))
		var k := c.vk(at.y + o.y * (r.y + 0.35))
		var hh := tall if n in [0, 1] or c.h(n, 7) > worn else 3 + int(9.0 * c.h(n, 9))
		c.fill("stone2", i - 3, c.gy, k - 3, i + 3, y, k + 3)
		for t in range(0, hh, 3):
			Kit.disc(c, c.shade("stone", n, t), i, k, 2.5, y + 1 + t, y + mini(t + 3, hh))
		if hh == tall:
			c.fill("stone2", i - 3, y + hh + 1, k - 3, i + 3, y + hh + 2, k + 3)
		else:                                                                      # its drums lie where they rolled
			Kit.disc(c, c.shade("stone", n, 1), c.vi(at.x + o.x * (r.x + 1.7)), c.vk(at.y + o.y * (r.y + 1.6)), 2.6, c.gy - 1, c.gy + 2)
	var k0 := c.vk(at.y - r.y - 0.35)
	c.courses("stone2", c.vi(at.x - r.x - 0.7), y + tall + 3, k0 - 2, c.vi(at.x + r.x + 0.7), y + tall + 5, k0 + 2)
	var bi := c.vi(at.x + float(p["side"]) * (r.x + 1.0))
	var bk := c.vk(at.y + r.y + 0.9)
	c.fill("metal", bi, c.gy - 1, bk, bi, c.gy + 8, bk)
	Kit.disc(c, c.shade("metal", 2), bi, bk, 2.6, c.gy + 9, c.gy + 10)
	Kit.disc(c, c.shade("ember", 1), bi, bk, 1.6, c.gy + 11, c.gy + 11)
	c.lamp_light("ember", c.at_m(bi, c.gy + 13, bk), 1.4, 8.0)
	Kit.rail(c, spec, Vector2(at.x - float(p["side"]) * (r.x + 1.6), at.y - 0.8), Vector2(at.x - float(p["side"]) * (r.x + 1.6), at.y + 0.9), ["canvas"] if not PoiBody.did(spec, "bathe") else ["canvas", "web"], 1.0)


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
	c.lamp_light("lamp", c.at_m(ia + 3, hi - 8, w1 + 2), 1.2, 6.0)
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
	c.disc("ochre", c.vi(x), c.vk(z), 2.2, y + 1, y + 1, 1)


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
	if p["form"] == "spout":
		out.append({"id": "jet", "at": Vector3(v.x, h - 0.5 + float(p["tall"]) + 0.4, v.y), "axis": Vector3.UP, "half": Vector2(0.9, 0.9), "height": 3.2, "footing": 0.3, "motion": "flow", "rate": 3.2, "travel": 1.25})
	elif p["form"] != "terraces":
		out.append({"id": "bubbles", "at": Vector3(v.x, h - 0.1, v.y), "axis": Vector3.UP, "half": Vector3(0.9, 0.5, 0.9), "motion": "bob", "rate": 5.0, "amp": 0.05})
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
	if id == "jet":                                                      # drops going up and spreading; the same again every ten layers
		for y in range(0, 16):
			for q3 in 5:
				var a3 := TAU * VoxelVolume.hash3(y % 10, q3, 3)
				var d3 := 0.6 + float(y) * 0.22 * VoxelVolume.hash3(y % 10, q3, 5)
				if VoxelVolume.hash3(y % 10, q3, 7) < 0.9 - float(y) * 0.035:
					c.fill("snow" if q3 % 2 == 0 else "bed", c.cx + int(cos(a3) * d3), c.gy + y, c.cz + int(sin(a3) * d3), c.cx + int(cos(a3) * d3), c.gy + y, c.cz + int(sin(a3) * d3))
		return
	if id == "bubbles":
		for q2 in 16:
			var a := c.r01() * TAU
			var d := c.r01() * 5.5
			var i2 := c.cx + int(cos(a) * d)
			var k2 := c.cz + int(sin(a) * d)
			c.fill("snow" if q2 % 3 == 0 else "pool", i2, c.gy, k2, i2 + q2 % 2, c.gy, k2)
		return
